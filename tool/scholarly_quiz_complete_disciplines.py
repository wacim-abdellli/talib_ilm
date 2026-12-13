# -*- coding: utf-8 -*-
"""
Authentic Classical Islamic Sciences Comprehensive Quiz Bank.
Normalizes all curated source datasets cleanly into verified 8-element tuples:
(fan_id, level_id, question, correct, [w1, w2, w3], lesson, evidence, reference)
and deduplicates against the hardcoded Dart quiz catalogs.
"""

import glob
import os
import re
import sys

sys.path.append(os.path.dirname(os.path.abspath(__file__)))

from data_quiz_fiqh_usul import FIQH_60, USUL_30
from data_quiz_aqidah_hadith import AQIDAH_FULL, HADITH_FULL
from data_quiz_tajweed_adab_arabic import TAJWEED_40, ADAB_30, ARABIC_45
from data_quiz_massive_expansion import (
    AQIDAH_EXPANDED, FIQH_EXPANDED, USUL_EXPANDED, HADITH_EXPANDED,
    TAJWEED_EXPANDED, ADAB_EXPANDED, ARABIC_EXPANDED
)
from data_quiz_massive_generator import SCHOLARLY_QUESTIONS
from data_quiz_massive_generator_v2 import DEEP_SCHOLARLY_QUESTIONS
from data_quiz_qiraat_and_scholars import ALL_EXTRA_SCHOLARLY
from data_quiz_comprehensive_scholarly import COMPREHENSIVE_SCHOLARLY
from data_quiz_massive_scholarly_pack import MASSIVE_SCHOLARLY_PACK, generate_additional_scholarly
from data_quiz_scholarly_final_fill import FINAL_SCHOLARLY_FILL


def normalize_arabic_key(text):
    text = re.sub(r'[\u064B-\u065F\u0670]', '', text)
    text = re.sub(r'[أإآ]', 'ا', text)
    text = text.replace('ة', 'ه').replace('ى', 'ي')
    text = re.sub(r'[^\w\s]', '', text)
    return re.sub(r'\s+', ' ', text).strip()


def load_dart_catalog_questions():
    """Returns normalized question keys already present in lib/features/ilm/data/catalogs/quiz_*_catalog.dart."""
    root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    pattern = os.path.join(root, 'lib', 'features', 'ilm', 'data', 'catalogs', 'quiz_*_catalog.dart')
    seen = set()
    for path in glob.glob(pattern):
        txt = open(path, encoding='utf-8').read()
        for part in txt.split('QuizQuestion(')[1:]:
            m = re.search(r"question:\s*'((?:[^'\\]|\\.)*)'", part, re.S)
            if not m:
                m = re.search(r'question:\s*"((?:[^"\\]|\\.)*)"', part, re.S)
            if m:
                seen.add(normalize_arabic_key(m.group(1)))
    return seen


def _normalize_item(item, default_fan=None, default_level=None):
    if len(item) == 8 and isinstance(item[4], list):
        fan, lvl, q, correct, wrongs, lesson, ev, ref = item
    elif len(item) == 8 and isinstance(item[4], str):
        assert default_fan is not None, f"Missing default_fan for 8-str tuple: {item[0]}"
        fan = default_fan
        lvl = default_level or f"{fan}_l1"
        q, correct, w1, w2, w3, lesson, ev, ref = item
        wrongs = [w1, w2, w3]
    elif len(item) == 10:
        fan, lvl, q, correct, w1, w2, w3, lesson, ev, ref = item
        wrongs = [w1, w2, w3]
    else:
        raise ValueError(f"Unsupported tuple shape (len={len(item)}): {item[:2]}")

    assert isinstance(wrongs, list) and len(wrongs) >= 3, f"Bad wrongs list for {q}"
    for w in wrongs[:3]:
        assert isinstance(w, str) and len(w.strip()) >= 2, f"Garbage wrong option '{w}' in {q}"
    assert isinstance(lesson, str) and len(lesson.strip()) >= 15, f"Short lesson '{lesson}' in {q}"
    assert isinstance(ev, str) and len(ev.strip()) >= 5, f"Short evidence '{ev}' in {q}"
    assert isinstance(ref, str) and len(ref.strip()) >= 4, f"Short reference '{ref}' in {q}"
    return (fan, lvl, q.strip(), correct.strip(), [w.strip() for w in wrongs], lesson.strip(), ev.strip(), ref.strip())


def get_curated_pool(fan_id):
    """Gathers normalized, deduplicated questions for a discipline."""
    pool = []
    seen = load_dart_catalog_questions()

    def add_q(raw_item, default_fan=None, default_level=None):
        normed = _normalize_item(raw_item, default_fan=default_fan, default_level=default_level)
        if normed[0] != fan_id:
            return
        q_key = normalize_arabic_key(normed[2])
        if q_key and q_key not in seen:
            seen.add(q_key)
            pool.append(normed)

    base_map = {
        'fiqh': (FIQH_60, FIQH_EXPANDED),
        'aqidah': (AQIDAH_FULL, AQIDAH_EXPANDED),
        'hadith': (HADITH_FULL, HADITH_EXPANDED),
        'usul': (USUL_30, USUL_EXPANDED),
        'tajweed': (TAJWEED_40, TAJWEED_EXPANDED),
        'adab': (ADAB_30, ADAB_EXPANDED),
        'arabic': (ARABIC_45, ARABIC_EXPANDED),
    }
    if fan_id in base_map:
        primary, expanded = base_map[fan_id]
        for item in primary:
            add_q(item, default_fan=fan_id, default_level=f"{fan_id}_l1")
        for item in expanded:
            add_q(item, default_fan=fan_id, default_level=f"{fan_id}_l2")

    for src in (
        SCHOLARLY_QUESTIONS,
        DEEP_SCHOLARLY_QUESTIONS,
        ALL_EXTRA_SCHOLARLY,
        COMPREHENSIVE_SCHOLARLY,
        MASSIVE_SCHOLARLY_PACK,
        generate_additional_scholarly(),
        FINAL_SCHOLARLY_FILL,
    ):
        for item in src:
            add_q(item)

    return pool


if __name__ == '__main__':
    for f in ['aqidah', 'fiqh', 'hadith', 'usul', 'tajweed', 'adab', 'arabic']:
        p = get_curated_pool(f)
        print(f"{f:10}: {len(p)} verified items collected")
