# -*- coding: utf-8 -*-
"""
Strict Quiz Bank Audit, Ahl al-Sunnah Doctrinal Gate, Psychometric Gate & Dart Balancer.
Usage:
  python tool/audit_quizzes.py                    # Structural + doctrinal safety audit
  python tool/audit_quizzes.py --strict-difficulty # Full psychometric & monotonic tier gate
  python tool/audit_quizzes.py --fan aqidah        # Filter strict checks to one fan
  python tool/audit_quizzes.py --fix-dart-balance  # Permute Dart options cleanly
"""
import argparse
import collections
import glob
import hashlib
import json
import os
import re
import sys

sys.stdout.reconfigure(encoding='utf-8')

EXPECTED_LEVELS_MAP = {
    'aqidah': 7,
    'fiqh': 8,
    'usul': 6,
    'hadith': 7,
    'quran': 16,
    'tajweed': 6,
    'seerah': 7,
    'sahaba': 7,
    'prophets_names': 9,
    'adab': 6,
    'arabic': 7,
}

STAGE_RANGES = {
    'aqidah': ((1, 2), (3, 5), (6, 7)),
    'fiqh': ((1, 3), (4, 6), (7, 8)),
    'usul': ((1, 2), (3, 4), (5, 6)),
    'hadith': ((1, 2), (3, 5), (6, 7)),
    'quran': ((1, 4), (5, 10), (11, 16)),
    'tajweed': ((1, 2), (3, 4), (5, 6)),
    'seerah': ((1, 2), (3, 5), (6, 7)),
    'sahaba': ((1, 2), (3, 5), (6, 7)),
    'prophets_names': ((1, 3), (4, 6), (7, 9)),
    'adab': ((1, 2), (3, 4), (5, 6)),
    'arabic': ((1, 2), (3, 5), (6, 7)),
}

DEVIANT_AQEEDAH_PATTERNS = [
    r'الاستواء\s+بمعنى\s+الاستيلاء',
    r'استولى\s+على\s+العرش',
    r'تفويض\s+المعنى',
    r'القرآن\s+مخلوق',
    r'الكلام\s+النفسي',
    r'وحدة\s+الوجود',
    r'الحلول\s+والاتحاد',
    r'الكسب\s+الأشعري',
    r'الإيمان\s+لا\s+يزيد\s+ولا\s+ينقص',
    r'الاستغاثة\s+بالأموات',
    r'التوسل\s+بجاه',
    r'بدعة\s+حسنة\s+في\s+العبادة',
    r'يجوز\s+دعاء\s+غير\s+الله',
    r'العصمة\s+للأئمة',
]

REFUTATION_MARKERS_RE = re.compile(
    r'بطلان|يبطل|إبطال|ضلال|باطل|فاسد|مذموم|تحذير|تحريف|تأويل\s+ال|يرد\s+على|الرد\s+على|مخالف|مناقض|'
    r'مذهب\s+(?:الخوارج|المرجئة|الجبرية|القدرية|المعتزلة|الأشاعرة|الجهمية)|'
    r'قول\s+(?:أهل\s+البدع|المبتدعة|الجهمية)|بزعمهم|لا\s+يجوز|منكر|مردود|غلو'
)

FABRICATED_HADITH_PATTERNS = [
    r'اطلبوا\s+العلم\s+ولو\s+بالصين',
    r'اختلاف\s+أمتي\s+رحمة',
    r'توسلوا\s+بجاهي',
    r'لولاك\s+ما\s+خلقت\s+الأفلاك',
    r'أصحابي\s+كالنجوم\s+بأيهم\s+اقتديتم',
    r'حب\s+الوطن\s+من\s+الإيمان',
    r'اعمل\s+لدنياك\s+كأنك\s+تعيش\s+أبداً',
]

STRICT_WEAK_HADITH_PATTERNS = [
    r'الدعاء\s+مخ\s+العبادة',
]

CARTOON_DISTRACTOR_PATTERNS = [
    r'خرافة\s+لا\s+أصل\s+لها',
    r'تكسير\s+الأواني',
    r'تحول\s+الجملة\s+الاسمية\s+إلى\s+حرف\s+جر',
    r'لا\s+عقوبة\s+له',
    r'غير\s+مهم',
    r'الكذب\s+والافتراء',
    r'بلا\s+فائدة',
    r'معاداة\s+الأخيار',
    r'مجرد\s+طقوس',
    r'ممنوع\s+مطلقاً',
    r'لا\s+فرق\s+بينهما\s+فهما\s+مترادفان',
]

TEMPLATE_SPAM_PATTERNS = [
    r'ما\s+هو\s+المذهب\s+السني\s+الصحيح\s+في\s+مسألة:',
    r'ما\s+هي\s+القاعدة\s+النحوية\s+أو\s+البلاغية\s+المقررة\s+في:',
    r'ما\s+هو\s+الهدي\s+الإسلامي\s+والأدب\s+الشرعي\s+الرفيع\s+في:',
    r'كم\s+عدد\s+آيات\s+سورة',
    r'ما\s+هو\s+المحور\s+الموضوعي\s+والسمة\s+البارزة',
    r'ما\s+هي\s+المقاصد\s+والمعاني\s+البارزة',
    r'من\s+هو\s+الصحابي\s+الجليل.*الملقب\s+بـ',
    r'بم\s+اشتهر\s+الصحابي\s+الجليل',
]


def _norm(s):
    s = re.sub(r'[\u064B-\u065F\u0670]', '', s)
    s = re.sub(r'[أإآ]', 'ا', s)
    s = s.replace('ة', 'ه').replace('ى', 'ي')
    s = re.sub(r'[^\w\s]', '', s)
    return re.sub(r'\s+', ' ', s).strip()


def _parse_dart_string_literal(src, pos):
    """Parses a single- or double-quoted Dart string literal starting at pos. Returns (end_pos, raw_literal)."""
    quote = src[pos]
    i = pos + 1
    while i < len(src):
        ch = src[i]
        if ch == '\\':
            i += 2
            continue
        if ch == quote:
            return i + 1, src[pos:i + 1]
        i += 1
    raise ValueError(f"Unterminated Dart string starting at {pos}")


def _unquote_dart(lit):
    return lit[1:-1].replace("\\'", "'").replace('\\"', '"').replace('\\\\', '\\')


def _find_matching_bracket(src, open_pos, open_ch='[', close_ch=']'):
    depth = 0
    i = open_pos
    while i < len(src):
        ch = src[i]
        if ch in ("'", '"'):
            i, _ = _parse_dart_string_literal(src, i)
            continue
        if ch == '/' and i + 1 < len(src) and src[i + 1] == '/':
            nl = src.find('\n', i)
            i = len(src) if nl == -1 else nl + 1
            continue
        if ch == open_ch:
            depth += 1
        elif ch == close_ch:
            depth -= 1
            if depth == 0:
                return i
        i += 1
    raise ValueError(f"Unmatched {open_ch} starting at {open_pos}")


def _extract_fan_id_from_src(txt):
    m = re.search(r"FanQuiz\([^)]*?id:\s*'([a-z_]+)'", txt, re.S)
    return m.group(1) if m else None


def extract_dart_questions(txt, src_name=''):
    out = []
    file_fan = _extract_fan_id_from_src(txt)
    level_spans = []
    for lm in re.finditer(r"QuizLevel\([^)]*?id:\s*'([a-z0-9_]+)'", txt, re.S):
        level_spans.append((lm.start(), lm.group(1)))

    idx = 0
    while True:
        start = txt.find('QuizQuestion(', idx)
        if start == -1:
            break
        open_paren = start + len('QuizQuestion')
        end_paren = _find_matching_bracket(txt, open_paren, '(', ')')
        block = txt[open_paren + 1:end_paren]

        def grab(field):
            m = re.search(rf'\b{field}\s*:\s*([\'"])', block)
            if not m:
                return None, None, ''
            lit_start = m.start(1)
            lit_end, lit = _parse_dart_string_literal(block, lit_start)
            return open_paren + 1 + lit_start, open_paren + 1 + lit_end, _unquote_dart(lit)

        _, _, qid = grab('id')
        if qid:
            _, _, qtext = grab('question')
            _, _, lesson = grab('lesson')
            _, _, evidence = grab('evidence')
            _, _, reference = grab('reference')
            _, _, explicit_lvl = grab('levelId')
            _, _, cognitive_type = grab('cognitiveType')

            dm = re.search(r'\bdifficulty\s*:\s*(\d+)', block)
            difficulty = int(dm.group(1)) if dm else None

            enclosing_lvl = None
            for pos, lid in level_spans:
                if pos < start:
                    enclosing_lvl = lid
                else:
                    break

            om = re.search(r'\boptions\s*:\s*(?:const\s*)?\[', block)
            if not om:
                raise ValueError(f"Missing options in {src_name} {qid}")
            list_open = open_paren + 1 + om.end() - 1
            list_close = _find_matching_bracket(txt, list_open, '[', ']')
            list_body = txt[list_open + 1:list_close]

            opt_lits = []
            p = 0
            while p < len(list_body):
                if list_body[p] in ("'", '"'):
                    end_p, lit = _parse_dart_string_literal(list_body, p)
                    opt_lits.append(lit)
                    p = end_p
                else:
                    p += 1

            cm = re.search(r'\bcorrectIndex\s*:\s*(\d+)', block)
            if not cm:
                raise ValueError(f"Missing correctIndex in {src_name} {qid}")
            ci = int(cm.group(1))
            ci_start = open_paren + 1 + cm.start(1)
            ci_end = open_paren + 1 + cm.end(1)

            item = {
                'src': src_name,
                'id': qid,
                'fanId': file_fan,
                'levelId': explicit_lvl or enclosing_lvl,
                'question': qtext,
                'options': [_unquote_dart(l) for l in opt_lits],
                'opt_lits': opt_lits,
                'list_open': list_open,
                'list_close': list_close,
                'correctIndex': ci,
                'ci_start': ci_start,
                'ci_end': ci_end,
                'lesson': lesson,
                'evidence': evidence,
                'reference': reference,
            }
            if difficulty is not None:
                item['difficulty'] = difficulty
            if cognitive_type:
                item['cognitiveType'] = cognitive_type
            out.append(item)
        idx = end_paren + 1
    return out


def fix_dart_balance():
    files = sorted(glob.glob('lib/features/ilm/data/catalogs/quiz_*_catalog.dart'))
    for path in files:
        txt = open(path, encoding='utf-8').read()
        qs = extract_dart_questions(txt, os.path.basename(path))
        if not qs:
            continue

        # Target a strictly balanced distribution [0,1,2,3] across every level and catalog
        import random
        rng_file = random.Random(hashlib.md5(os.path.basename(path).encode('utf-8')).hexdigest())
        # Chunk into groups of 10 (each level) or 4 so no single level skews toward index 0
        target_indices = []
        base_cycle = [0, 1, 2, 3, 0, 1, 2, 3, 1, 2]
        for level_start in range(0, len(qs), 10):
            chunk_len = min(10, len(qs) - level_start)
            pool = (base_cycle if chunk_len == 10 else [i % 4 for i in range(chunk_len)]).copy()
            rng_file.shuffle(pool)
            target_indices.extend(pool)
        # Rotate file-level remainder across 0/3 balance
        if len(qs) == 30:
            pool_30 = [0]*8 + [1]*7 + [2]*8 + [3]*7
            # Deterministic level-balanced assignment:
            lvl_cycles = [
                [0, 1, 2, 3, 0, 1, 2, 3, 0, 2],
                [1, 2, 3, 0, 1, 2, 3, 0, 1, 3],
                [2, 3, 0, 1, 2, 3, 0, 1, 2, 3],
            ]
            target_indices = []
            for li, cyc in enumerate(lvl_cycles):
                sub = cyc.copy()
                rng_file.shuffle(sub)
                target_indices.extend(sub)

        edits = []
        for idx, q in enumerate(qs):
            opts = q['opt_lits']
            assert len(opts) == 4, f"{path} {q['id']} has {len(opts)} options"
            old_ci = q['correctIndex']
            correct_lit = opts[old_ci]
            wrongs = [opts[i] for i in range(4) if i != old_ci]

            h = int(hashlib.md5(q['id'].encode('utf-8')).hexdigest()[:8], 16)
            target_ci = target_indices[idx] if idx < len(target_indices) else (idx + h) % 4
            shift = h % 3
            rotated_wrongs = wrongs[shift:] + wrongs[:shift]

            new_opts = list(rotated_wrongs)
            new_opts.insert(target_ci, correct_lit)
            assert new_opts[target_ci] == correct_lit

            # Preserve indent style from existing list slice
            indent_match = re.search(r'\n([ \t]+)', txt[q['list_open']:q['list_close']])
            item_indent = indent_match.group(1) if indent_match else '              '
            close_indent = item_indent[:-2] if len(item_indent) >= 2 else item_indent
            new_list_src = '[\n' + '\n'.join(f'{item_indent}{lit},' for lit in new_opts) + f'\n{close_indent}]'

            edits.append((q['list_open'], q['list_close'] + 1, new_list_src))
            edits.append((q['ci_start'], q['ci_end'], str(target_ci)))

        # Apply edits back-to-front so offsets stay exact
        new_txt = txt
        for start, end, repl in sorted(edits, key=lambda e: e[0], reverse=True):
            new_txt = new_txt[:start] + repl + new_txt[end:]

        # Verify parsed question count & correctness preserved
        check_qs = extract_dart_questions(new_txt, os.path.basename(path))
        assert len(check_qs) == len(qs)
        for a, b in zip(qs, check_qs):
            assert a['id'] == b['id']
            assert a['options'][a['correctIndex']] == b['options'][b['correctIndex']]

        with open(path, 'w', encoding='utf-8', newline='\n') as f:
            f.write(new_txt)

        dist = collections.Counter(q['correctIndex'] for q in check_qs)
        print(f"Balanced {os.path.basename(path):30s} n={len(check_qs)} dist={dict(sorted(dist.items()))}")


def check_ahl_sunnah_doctrinal_safety(q, strict=False):
    """Validates that correct answers and explanations uphold Ahl al-Sunnah wal-Jama'ah
    methodology and avoid fabricated or strictly flagged weak hadiths."""
    errors = []
    qid = q.get('id', '<unknown>')
    opts = q.get('options', [])
    ci = q.get('correctIndex', 0)
    correct_text = opts[ci] if 0 <= ci < len(opts) else ''
    lesson_text = q.get('lesson', '')
    evidence_text = q.get('evidence', '')

    for pat in DEVIANT_AQEEDAH_PATTERNS:
        rx = re.compile(pat)
        if rx.search(correct_text) and not REFUTATION_MARKERS_RE.search(correct_text):
            errors.append(f"{qid}: unrefuted deviant aqeedah in correct option ({pat})")
        if rx.search(lesson_text) and not REFUTATION_MARKERS_RE.search(lesson_text):
            errors.append(f"{qid}: unrefuted deviant aqeedah in lesson ({pat})")

    for pat in FABRICATED_HADITH_PATTERNS:
        if re.search(pat, correct_text + ' ' + evidence_text):
            errors.append(f"{qid}: fabricated/rejected hadith cited ({pat})")

    if strict:
        all_txt = ' '.join([q.get('question', ''), correct_text, lesson_text, evidence_text])
        for pat in STRICT_WEAK_HADITH_PATTERNS:
            if re.search(pat, all_txt):
                errors.append(f"{qid}: weak hadith wording flagged in strict mode ({pat})")

    return errors


_RAW_LEAK_STOPWORDS = (
    'في', 'من', 'عن', 'على', 'إلى', 'أن', 'إن', 'ما', 'لا', 'لم', 'لن', 'قد',
    'أو', 'ثم', 'بل', 'هذا', 'هذه', 'ذلك', 'تلك', 'هو', 'هي', 'هم', 'هن',
    'الذي', 'التي', 'الذين', 'اللتان', 'اللواتي', 'بين', 'عند', 'مع', 'بعد',
    'قبل', 'حول', 'دون', 'غير', 'سوى', 'كل', 'بعض', 'جميع', 'أحد', 'إحدى',
    'إذا', 'إذ', 'لما', 'حتى', 'منذ', 'كي', 'لكي', 'لأن', 'بسبب', 'حيث',
    'كيف', 'متى', 'أين', 'ماذا', 'هل', 'أي', 'كم', 'يكون', 'تكون', 'كان',
    'كانت', 'كانوا', 'ليس', 'ليست', 'قال', 'يقول', 'تعالى', 'عز', 'وجل',
    'صلى', 'الله', 'عليه', 'وسلم', 'رضي', 'عنه', 'عنها', 'عنهم', 'رحمه',
    'السلام', 'سبحانه', 'رسول', 'نبي', 'النبي', 'بن', 'أبو', 'أبي', 'أم',
    'ذو', 'ذي', 'ذات', 'فيها', 'فيه', 'منها', 'منه', 'عليها', 'لها', 'له',
    'بها', 'به', 'إليها', 'إليه', 'واحد', 'اثنان', 'ثلاثة', 'أربعة', 'خمسة',
    'فقط', 'أيضاً', 'وهو', 'وهي', 'وأن', 'ولا', 'وما', 'حكم', 'معنى',
    'المقصود', 'تعريف', 'سبب', 'فضل', 'دليل', 'أهم', 'أول', 'آخر', 'عدد',
    'أقسام', 'أنواع', 'شروط', 'أركان', 'واجبات', 'سنن', 'مبطلات', 'نواقض',
    'صاحب', 'لقب', 'اسم', 'سورة', 'قوله', 'القرآن', 'الكريم', 'السنة',
    'النبوية', 'الإسلام', 'المسلم', 'المسلمين', 'الشريعة', 'الشرعي',
    'الشرعية', 'الدين', 'الحق', 'الباطل', 'العبادة', 'العلم', 'أهل',
    'الجماعة', 'الكتاب', 'القول', 'الأمر', 'النهي', 'الشيء', 'الأصل',
    'الفرق', 'الجمع', 'المثال', 'الآية', 'الحديث',
)
_LEAK_STOPWORDS = frozenset(
    t for w in _RAW_LEAK_STOPWORDS
    for nw in (_norm(w),)
    for t in (nw, nw[2:] if nw.startswith('ال') and len(nw) >= 5 else nw)
)


def _distinctive_tokens(text):
    """Extract normalized content tokens excluding Arabic and domain stopwords."""
    out = set()
    for w in re.findall(r'[\u0621-\u064a]{3,}', _norm(text)):
        if w in _LEAK_STOPWORDS:
            continue
        if w.startswith('ال') and len(w) >= 5:
            w = w[2:]
        elif len(w) >= 6 and w[0] in 'وبفل' and w[1:3] == 'ال':
            w = w[3:]
        if w not in _LEAK_STOPWORDS and len(w) >= 3:
            out.add(w)
    return out


def _check_leak_and_shallow_lesson(qid, q_text, opts, ci, lesson_text):
    """Reject stem-to-correct keyword leakage and copy-answer lessons."""
    issues = []
    qt = _distinctive_tokens(q_text)
    ct = _distinctive_tokens(opts[ci])
    wt = set()
    for i, opt in enumerate(opts):
        if i != ci:
            wt |= _distinctive_tokens(opt)

    c_only = (ct & qt) - wt
    nq = _norm(q_text)
    nc = _norm(opts[ci])
    nl = _norm(lesson_text)

    if len(nc) >= 12 and nc in nq:
        issues.append(f"{qid}: stem contains correct option verbatim")
    elif len(c_only) >= 3 or (
        len(c_only) >= 2 and ct and (len(c_only) / len(ct)) >= 0.40
    ):
        issues.append(f"{qid}: stem-answer keyword leakage ({sorted(c_only)})")

    lt = _distinctive_tokens(lesson_text)
    novel = lt - ct - qt
    same_prefix = len(nq) >= 24 and nl.startswith(nq[:24])
    if len(novel) < 4 or (len(nc) >= 8 and nc in nl and len(novel) < 6) or same_prefix:
        issues.append(f"{qid}: shallow/copy-answer lesson (novel_tokens={len(novel)})")
    return issues


def check_strict_difficulty_bank(questions_by_fan, expected_levels_map=None):
    """Strict psychometric and monotonic difficulty audit across fans and levels."""
    levels_map = expected_levels_map or EXPECTED_LEVELS_MAP
    errors = []

    for fan_id, qs in sorted(questions_by_fan.items()):
        if fan_id not in levels_map:
            errors.append(f"STRICT: unknown fan '{fan_id}'")
            continue
        n_levels = levels_map[fan_id]
        level_rx = re.compile(rf'^{re.escape(fan_id)}_l(\d+)$')

        by_level = collections.defaultdict(list)
        longest_fan_count = 0

        for q in qs:
            qid = q.get('id', '<unknown>')
            errors.extend(check_ahl_sunnah_doctrinal_safety(q, strict=True))

            opts = q.get('options', [])
            ci = q.get('correctIndex', 0)
            if len(opts) != 4 or not (0 <= ci < 4):
                errors.append(f"{qid}: invalid options/correctIndex in strict mode")
                continue

            correct_len = len(opts[ci].strip())
            wrongs = [opts[i].strip() for i in range(4) if i != ci]
            mean_wrong = sum(len(w) for w in wrongs) / 3.0
            max_wrong = max(len(w) for w in wrongs)

            if correct_len >= 25 and mean_wrong > 0 and correct_len > 1.55 * mean_wrong:
                errors.append(
                    f"{qid}: length giveaway (correct={correct_len} > 1.55*mean_wrong={mean_wrong:.1f})"
                )
            if max_wrong > 0 and correct_len > 1.15 * max_wrong:
                longest_fan_count += 1

            for w in wrongs:
                for pat in CARTOON_DISTRACTOR_PATTERNS:
                    if re.search(pat, w):
                        errors.append(f"{qid}: cartoon distractor pattern ({pat})")

            q_text = q.get('question', '')
            for pat in TEMPLATE_SPAM_PATTERNS:
                if re.search(pat, q_text):
                    errors.append(f"{qid}: boilerplate template stem ({pat})")

            errors.extend(
                _check_leak_and_shallow_lesson(
                    qid, q_text, opts, ci, q.get('lesson', '')
                )
            )

            diff = q.get('difficulty')
            if not isinstance(diff, int) or not (1 <= diff <= 5):
                errors.append(f"{qid}: missing/invalid difficulty ({diff})")

            lid = str(q.get('levelId') or '')
            m = level_rx.match(lid)
            lvl_num = int(m.group(1)) if m else None
            if lvl_num is None or not (1 <= lvl_num <= n_levels):
                errors.append(f"{qid}: invalid levelId '{lid}' for {fan_id} (1..{n_levels})")
            else:
                by_level[lvl_num].append(q)

        if qs and (longest_fan_count / len(qs)) > 0.35:
            errors.append(
                f"STRICT {fan_id}: answer-length bias too high "
                f"({longest_fan_count}/{len(qs)} = {100*longest_fan_count/len(qs):.1f}% > 35%)"
            )

        for lvl_num in range(1, n_levels + 1):
            lvl_qs = by_level.get(lvl_num, [])
            if not (15 <= len(lvl_qs) <= 20):
                errors.append(
                    f"STRICT {fan_id}_l{lvl_num}: count={len(lvl_qs)} outside [15, 20]"
                )
            if not lvl_qs:
                continue

            lvl_longest = 0
            dist = collections.Counter()
            for q in lvl_qs:
                ci = q['correctIndex']
                dist[ci] += 1
                opts = q['options']
                clen = len(opts[ci].strip())
                mwrong = max(len(opts[j].strip()) for j in range(4) if j != ci)
                if mwrong > 0 and clen > 1.15 * mwrong:
                    lvl_longest += 1
            if (lvl_longest / len(lvl_qs)) > 0.35:
                errors.append(
                    f"STRICT {fan_id}_l{lvl_num}: level length bias "
                    f"({lvl_longest}/{len(lvl_qs)} > 35%)"
                )
            for idx_opt in range(4):
                if dist[idx_opt] == 0 or (dist[idx_opt] / len(lvl_qs)) > 0.40:
                    errors.append(
                        f"STRICT {fan_id}_l{lvl_num}: imbalanced correctIndex {dict(sorted(dist.items()))}"
                    )

        if fan_id in STAGE_RANGES:
            f_rng, i_rng, m_rng = STAGE_RANGES[fan_id]
            def stage_qs(rng):
                res = []
                for ln in range(rng[0], rng[1] + 1):
                    res.extend(by_level.get(ln, []))
                return res

            f_qs = [q for q in stage_qs(f_rng) if isinstance(q.get('difficulty'), int)]
            i_qs = [q for q in stage_qs(i_rng) if isinstance(q.get('difficulty'), int)]
            m_qs = [q for q in stage_qs(m_rng) if isinstance(q.get('difficulty'), int)]

            if f_qs and i_qs and m_qs:
                f_avg = sum(q['difficulty'] for q in f_qs) / len(f_qs)
                i_avg = sum(q['difficulty'] for q in i_qs) / len(i_qs)
                m_avg = sum(q['difficulty'] for q in m_qs) / len(m_qs)
                if f_avg > 2.4:
                    errors.append(f"STRICT {fan_id}: Foundation avg {f_avg:.2f} > 2.40")
                if not (i_avg > f_avg):
                    errors.append(f"STRICT {fan_id}: Intermediate avg {i_avg:.2f} <= Foundation avg {f_avg:.2f}")
                if m_avg < 4.1 or not (m_avg > i_avg):
                    errors.append(
                        f"STRICT {fan_id}: Mastery avg {m_avg:.2f} must be >= 4.10 and > Intermediate avg {i_avg:.2f}"
                    )
                easy_in_mastery = [q['id'] for q in m_qs if q['difficulty'] <= 2]
                if easy_in_mastery:
                    errors.append(
                        f"STRICT {fan_id}: easy (difficulty<=2) questions in Mastery levels: {easy_in_mastery[:5]}"
                    )

    return errors


def audit_all(strict_difficulty=False, target_fan=None):
    errors = []
    dart_qs = []
    files = sorted(glob.glob('lib/features/ilm/data/catalogs/quiz_*_catalog.dart'))
    for path in files:
        txt = open(path, encoding='utf-8').read()
        qs = extract_dart_questions(txt, os.path.basename(path))
        if not qs:
            continue
        dart_qs.extend(qs)
        dist = collections.Counter(q['correctIndex'] for q in qs)
        for i in range(4):
            if dist[i] == 0 or dist[i] / len(qs) > 0.45:
                errors.append(f"IMBALANCED DART {os.path.basename(path)}: {dict(sorted(dist.items()))}")

    with open('assets/data/quiz_questions_dump.json', encoding='utf-8') as f:
        dump_qs = json.load(f)['questions']

    by_fan = collections.defaultdict(list)
    for q in dump_qs:
        by_fan[q['fanId']].append(q)
    for fan, lst in sorted(by_fan.items()):
        dist = collections.Counter(q['correctIndex'] for q in lst)
        for i in range(4):
            if dist[i] == 0 or dist[i] / len(lst) > 0.45:
                errors.append(f"IMBALANCED DUMP {fan}: {dict(sorted(dist.items()))}")

    seen_q = {}
    for q in dart_qs + dump_qs:
        qid = q['id']
        opts = q['options']
        ci = q['correctIndex']
        if len(opts) != 4:
            errors.append(f"{qid}: expected 4 options, got {len(opts)}")
        if len(set(_norm(o) for o in opts)) != 4:
            errors.append(f"{qid}: duplicate normalized options")
        if any(len(o.strip()) < 2 for o in opts):
            errors.append(f"{qid}: option shorter than 2 chars: {opts}")
        if not (0 <= ci < 4):
            errors.append(f"{qid}: correctIndex out of range: {ci}")
        if len(q['lesson'].strip()) < 20:
            errors.append(f"{qid}: short lesson ({len(q['lesson'])})")
        if len(q['evidence'].strip()) < 10:
            errors.append(f"{qid}: short evidence ({len(q['evidence'])})")
        if len(q['reference'].strip()) < 5:
            errors.append(f"{qid}: short reference ({len(q['reference'])})")
        if 'في أي سنة هجرية وقع حدث (' in q['question'] or 'الحسيب والعظيم (' in q['question']:
            errors.append(f"{qid}: corrupted template in question")
        if re.search(r'قال تعالى:\s*\[', q['evidence']):
            errors.append(f"{qid}: empty Quran quote in evidence: {q['evidence']}")

        all_fields = [q['question'], q['lesson'], q['evidence'], q['reference']] + opts
        for txt_val in all_fields:
            if re.search(r'[A-Za-z]', txt_val):
                errors.append(f"{qid}: Latin characters found")
            if re.search(r'[\u0660-\u0669\u06f0-\u06f9]', txt_val):
                errors.append(f"{qid}: Hindi/Persian numerals found")
            if re.search(r'\b([3-9]|10)\s+آية\b', txt_val):
                errors.append(f"{qid}: Arabic singular/plural mismatch ('[3-10] آية')")
            if re.search(r'\{[^}]+\}', txt_val):
                errors.append(f"{qid}: raw curly braces found")

        errors.extend(check_ahl_sunnah_doctrinal_safety(q, strict=False))

        k = _norm(q['question'])
        if k in seen_q:
            errors.append(f"{qid}: duplicate question matches {seen_q[k]}")
        else:
            seen_q[k] = qid

    if strict_difficulty:
        combined_by_fan = collections.defaultdict(list)
        for q in dart_qs + dump_qs:
            fid = q.get('fanId')
            if target_fan and fid != target_fan:
                continue
            combined_by_fan[fid].append(q)
        lvl_map = (
            {target_fan: EXPECTED_LEVELS_MAP[target_fan]}
            if target_fan and target_fan in EXPECTED_LEVELS_MAP
            else EXPECTED_LEVELS_MAP
        )
        errors.extend(check_strict_difficulty_bank(combined_by_fan, lvl_map))

    print("=== QUIZ AUDIT SUMMARY ===")
    print(f"Dart questions: {len(dart_qs)} across 11 catalogs")
    print(f"Dump questions: {len(dump_qs)} across {len(by_fan)} disciplines")
    print(f"Total unique verified questions: {len(seen_q)}")
    print(f"Errors found: {len(errors)}")
    for e in errors[:25]:
        print("  ERROR:", e)
    return 1 if errors else 0


if __name__ == '__main__':
    ap = argparse.ArgumentParser()
    ap.add_argument('--fix-dart-balance', action='store_true')
    ap.add_argument('--strict-difficulty', action='store_true')
    ap.add_argument('--fan', type=str, default=None)
    args = ap.parse_args()
    if args.fix_dart_balance:
        fix_dart_balance()
    sys.exit(audit_all(strict_difficulty=args.strict_difficulty, target_fan=args.fan))
