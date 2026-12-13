# -*- coding: utf-8 -*-
"""
Strict Quiz Bank Audit & Dart Answer-Distribution Balancer.
Usage:
  python tool/audit_quizzes.py                    # Audit all Dart catalogs + JSON dump
  python tool/audit_quizzes.py --fix-dart-balance # Permute Dart options cleanly for balanced correctIndex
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


def extract_dart_questions(txt, src_name=''):
    out = []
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

            out.append({
                'src': src_name,
                'id': qid,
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
            })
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


def audit_all():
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

        k = _norm(q['question'])
        if k in seen_q:
            errors.append(f"{qid}: duplicate question matches {seen_q[k]}")
        else:
            seen_q[k] = qid

    print(f"=== QUIZ AUDIT SUMMARY ===")
    print(f"Dart questions: {len(dart_qs)} across 11 catalogs")
    print(f"Dump questions: {len(dump_qs)} across {len(by_fan)} disciplines")
    print(f"Total unique verified questions: {len(seen_q)}")
    print(f"Errors found: {len(errors)}")
    for e in errors[:20]:
        print("  ERROR:", e)
    return 1 if errors else 0


if __name__ == '__main__':
    ap = argparse.ArgumentParser()
    ap.add_argument('--fix-dart-balance', action='store_true')
    args = ap.parse_args()
    if args.fix_dart_balance:
        fix_dart_balance()
    sys.exit(audit_all())
