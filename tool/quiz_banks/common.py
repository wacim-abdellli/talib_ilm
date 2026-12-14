# -*- coding: utf-8 -*-
"""Shared builders, Ahl al-Sunnah cleaners, and psychometric normalizers for quiz banks."""
import hashlib
import random
import re

WESTERN_DIGITS = str.maketrans('٠١٢٣٤٥٦٧٨٩۰۱۲۳۴۵۶۷۸۹', '01234567890123456789')


def clean_ar(text):
    text = str(text).translate(WESTERN_DIGITS).strip()
    text = re.sub(r'\{([^{}]+)\}', r'﴿\1﴾', text)
    text = re.sub(r'((?:قال|قوله)\s+تعالى\s*:\s*)\[([^\[\]:]{10,})\]', r'\1﴿\2﴾', text)
    text = re.sub(r'\s+', ' ', text)
    return text


def q_tuple(
    level_id,
    difficulty,
    cognitive_type,
    question,
    correct,
    wrongs,
    lesson,
    evidence,
    reference,
):
    """Defines one raw question tuple before option permutation and ID assignment."""
    assert 1 <= difficulty <= 5, f"Bad difficulty {difficulty} in {question}"
    assert cognitive_type in ('recall', 'distinction', 'application', 'daleel', 'critique'), (
        f"Bad cognitive_type {cognitive_type} in {question}"
    )
    assert isinstance(wrongs, (list, tuple)) and len(wrongs) == 3, (
        f"Need 3 wrongs for: {question}"
    )
    return {
        'levelId': level_id,
        'difficulty': difficulty,
        'cognitiveType': cognitive_type,
        'question': clean_ar(question),
        'correct': clean_ar(correct),
        'wrongs': [clean_ar(w) for w in wrongs],
        'lesson': clean_ar(lesson),
        'evidence': clean_ar(evidence),
        'reference': clean_ar(reference),
    }


def materialize_fan_bank(fan_id, dart_prefix, dart_items, dump_items):
    """Validates and materializes Dart anchor questions (30 across l1..l3)
    plus supplemental Dump questions cleanly with balanced per-level correctIndex."""
    assert len(dart_items) == 30, f"{fan_id} expected 30 Dart questions, got {len(dart_items)}"
    all_raw = [('dart', dart_items), ('dump', dump_items)]

    # Group combined questions per levelId to assign balanced target correctIndex per level
    by_level = {}
    for source, lst in all_raw:
        for idx, item in enumerate(lst):
            lid = item['levelId']
            by_level.setdefault(lid, []).append((source, idx, item))

    # Build balanced index pools for each level
    target_indices = {}
    for lid, entries in sorted(by_level.items()):
        n = len(entries)
        assert 15 <= n <= 20, f"Level {lid} has {n} items (expected 15..20)"
        base = n // 4
        rem = n % 4
        pool = []
        h_seed = int(hashlib.md5(lid.encode('utf-8')).hexdigest()[:8], 16)
        for c in range(4):
            pool.extend([c] * base)
        for r in range(rem):
            pool.append((r + h_seed) % 4)
        rng = random.Random(h_seed)
        rng.shuffle(pool)
        for k, entry in enumerate(entries):
            target_indices[(entry[0], entry[1])] = pool[k]

    def build_record(source, idx, item, qid):
        correct = item['correct']
        wrongs = list(item['wrongs'])
        assert len(set([correct] + wrongs)) == 4, f"Duplicate option in {qid}: {item['question']}"
        # Ensure strict psychometric balance on option lengths upfront
        clen = len(correct)
        mean_w = sum(len(w) for w in wrongs) / 3.0
        assert not (clen >= 25 and clen > 1.55 * mean_w), (
            f"{qid} fails 1.55x mean wrong length ({clen} vs mean {mean_w:.1f}): {item['question']}"
        )

        target_ci = target_indices[(source, idx)]
        h = int(hashlib.md5(qid.encode('utf-8')).hexdigest()[:8], 16)
        shift = h % 3
        rotated_wrongs = wrongs[shift:] + wrongs[:shift]
        options = list(rotated_wrongs)
        options.insert(target_ci, correct)

        return {
            'id': qid,
            'levelId': item['levelId'],
            'fanId': fan_id,
            'difficulty': item['difficulty'],
            'cognitiveType': item['cognitiveType'],
            'question': item['question'],
            'options': options,
            'correctIndex': target_ci,
            'lesson': item['lesson'],
            'evidence': item['evidence'],
            'reference': item['reference'],
        }

    # Dart IDs preserve deterministic xx_1_1..xx_3_10 format
    dart_per_lvl = {'1': 0, '2': 0, '3': 0}
    dart_records = []
    for idx, item in enumerate(dart_items):
        lvl_suffix = item['levelId'].split('_l')[-1]
        assert lvl_suffix in dart_per_lvl, f"Dart item {item['levelId']} must belong to l1..l3"
        dart_per_lvl[lvl_suffix] += 1
        qid = f"{dart_prefix}_{lvl_suffix}_{dart_per_lvl[lvl_suffix]}"
        dart_records.append(build_record('dart', idx, item, qid))

    assert all(dart_per_lvl[k] == 10 for k in ('1', '2', '3')), (
        f"{fan_id} Dart must have 10 per level l1..l3, got {dart_per_lvl}"
    )

    dump_records = []
    for idx, item in enumerate(dump_items):
        qid = f"dump_{fan_id}_{idx + 1:04d}"
        dump_records.append(build_record('dump', idx, item, qid))

    return dart_records, dump_records
