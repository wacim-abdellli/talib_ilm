# -*- coding: utf-8 -*-
"""
Generates tiered Ahl al-Sunnah Dart catalogs and merges updated fans into
assets/data/quiz_questions_dump.json.

Usage:
  python tool/build_tiered_quiz_bank.py --pillar 1
  python tool/build_tiered_quiz_bank.py --pillar 2
  python tool/build_tiered_quiz_bank.py --pillar 3
  python tool/build_tiered_quiz_bank.py --all
"""
from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
if str(ROOT) not in sys.path:
    sys.path.insert(0, str(ROOT))

from tool.quiz_banks.common import materialize_fan_bank  # noqa: E402
from tool.quiz_banks import (  # noqa: E402
    bank_adab,
    bank_aqidah,
    bank_arabic,
    bank_fiqh,
    bank_hadith,
    bank_prophets_names,
    bank_quran,
    bank_sahaba,
    bank_seerah,
    bank_tajweed,
    bank_usul,
)

DUMP_PATH = ROOT / 'assets' / 'data' / 'quiz_questions_dump.json'


def dart_str(value: str) -> str:
    escaped = (
        value.replace('\\', '\\\\')
        .replace("'", "\\'")
        .replace('$', '\\$')
        .replace('\r', ' ')
        .replace('\n', ' ')
    )
    return f"'{escaped}'"


PILLAR_1_SPECS = [
    {
        'fan_id': 'aqidah',
        'dart_prefix': 'aq',
        'class_name': 'QuizAqidahCatalog',
        'field_name': 'aqidahFan',
        'doc': 'Authentic quiz questions and educational lessons for Aqidah and Tawheed.',
        'title': 'العقيدة والتوحيد',
        'subtitle': 'أركان الإيمان، أقسام التوحيد، الأسماء والصفات، ومنهج السلف',
        'icon': 'Icons.shield_outlined',
        'out_dart': ROOT / 'lib' / 'features' / 'ilm' / 'data' / 'catalogs' / 'quiz_aqidah_catalog.dart',
        'dart_items': bank_aqidah.AQIDAH_DART,
        'dump_items': bank_aqidah.AQIDAH_DUMP,
        'levels': [
            {
                'id': 'aqidah_l1',
                'num': 1,
                'title': 'المستوى الأول: أصول التوحيد والإيمان',
                'desc': 'أقسام التوحيد الثلاثة، شروط الشهادتين، وأركان الإيمان الستة',
                'tier': 1,
            },
            {
                'id': 'aqidah_l2',
                'num': 2,
                'title': 'المستوى الثاني: توحيد الأسماء والصفات وقواعدها',
                'desc': 'منهج السلف الصالح في الإثبات بلا تمثيل والتنزيه بلا تعطيل',
                'tier': 2,
            },
            {
                'id': 'aqidah_l3',
                'num': 3,
                'title': 'المستوى الثالث: مسائل القدر واليوم الآخر',
                'desc': 'مراتب القدر الأربع، أشراط الساعة، والحساب والميزان والجنة والنار',
                'tier': 3,
            },
        ],
    },
    {
        'fan_id': 'fiqh',
        'dart_prefix': 'fq',
        'class_name': 'QuizFiqhCatalog',
        'field_name': 'fiqhFan',
        'doc': 'Authentic quiz questions and educational lessons for Islamic Fiqh and Jurisprudence.',
        'title': 'الفقه الإسلامي وأصوله',
        'subtitle': 'أحكام الطهارة، الصلاة، الزكاة، الصيام، المعاملات، والقواعد الكبرى',
        'icon': 'Icons.balance_rounded',
        'out_dart': ROOT / 'lib' / 'features' / 'ilm' / 'data' / 'catalogs' / 'quiz_fiqh_catalog.dart',
        'dart_items': bank_fiqh.FIQH_DART,
        'dump_items': bank_fiqh.FIQH_DUMP,
        'levels': [
            {
                'id': 'fiqh_l1',
                'num': 1,
                'title': 'المستوى الأول: فقه الطهارة والوضوء والغسل',
                'desc': 'أحكام المياه، سنن الفطرة، صفة الوضوء، ونواقض الطهارة وموجبات الغسل',
                'tier': 1,
            },
            {
                'id': 'fiqh_l2',
                'num': 2,
                'title': 'المستوى الثاني: فقه الصلاة وأركانها وشروطها',
                'desc': 'شروط الصلاة، أركانها، واجباتها، وسننها وآداب الخشوع فيها',
                'tier': 2,
            },
            {
                'id': 'fiqh_l3',
                'num': 3,
                'title': 'المستوى الثالث: سجود السهو وصلاة الجماعة وأهل الأعذار',
                'desc': 'أحكام سجود السهو، صلاة الجماعة، القصر والجمع، وصلاة الخوف والمريض',
                'tier': 2,
            },
        ],
    },
    {
        'fan_id': 'usul',
        'dart_prefix': 'us',
        'class_name': 'QuizUsulCatalog',
        'field_name': 'usulFan',
        'doc': 'Authentic quiz questions and educational lessons for Usul al-Fiqh and Maxims.',
        'title': 'أصول الفقه والقواعد الفقهية',
        'subtitle': 'قواعد الاستنباط، دلالات الألفاظ، الأدلة الشرعية ومقاصد الشريعة',
        'icon': 'Icons.account_tree_rounded',
        'out_dart': ROOT / 'lib' / 'features' / 'ilm' / 'data' / 'catalogs' / 'quiz_usul_catalog.dart',
        'dart_items': bank_usul.USUL_DART,
        'dump_items': bank_usul.USUL_DUMP,
        'levels': [
            {
                'id': 'usul_l1',
                'num': 1,
                'title': 'المستوى الأول: مبادئ الأصول والأحكام التكليفية والوضعية',
                'desc': 'تعريف أصول الفقه، الواجب والمندوب والمحظور والمكروه والمباح والسبب والشرط والمانع',
                'tier': 1,
            },
            {
                'id': 'usul_l2',
                'num': 2,
                'title': 'المستوى الثاني: الأدلة الشرعية المتفق عليها',
                'desc': 'الكتاب العزيز، السنة النبوية، الإجماع القطعي والظني، والقياس وأركانه',
                'tier': 2,
            },
            {
                'id': 'usul_l3',
                'num': 3,
                'title': 'المستوى الثالث: الأدلة الشرعية المختلف فيها',
                'desc': 'الاستصحاب، المصالح المرسلة، الاستحسان، سد الذرائع، وعمل أهل المدينة',
                'tier': 3,
            },
        ],
    },
    {
        'fan_id': 'hadith',
        'dart_prefix': 'hd',
        'class_name': 'QuizHadithCatalog',
        'field_name': 'hadithFan',
        'doc': 'Authentic quiz questions and educational lessons for Hadith and Mustalah.',
        'title': 'الحديث الشريف وعلومه',
        'subtitle': 'الأربعين النووية، مصطلح الحديث، رجال الأسانيد، وكتب الصحاح والسنن',
        'icon': 'Icons.format_quote_rounded',
        'out_dart': ROOT / 'lib' / 'features' / 'ilm' / 'data' / 'catalogs' / 'quiz_hadith_catalog.dart',
        'dart_items': bank_hadith.HADITH_DART,
        'dump_items': bank_hadith.HADITH_DUMP,
        'levels': [
            {
                'id': 'hadith_l1',
                'num': 1,
                'title': 'المستوى الأول: جوامع الكلم والأربعون النووية',
                'desc': 'الأحاديث الكبرى التي عليها مدار الإسلام وقواعد الأحكام والأخلاق',
                'tier': 1,
            },
            {
                'id': 'hadith_l2',
                'num': 2,
                'title': 'المستوى الثاني: مصطلح الحديث وأقسام الأخبار',
                'desc': 'الصحيح لذاته ولغيره، الحسن، الضعيف، المتواتر، والآحاد وأقسام السند',
                'tier': 2,
            },
            {
                'id': 'hadith_l3',
                'num': 3,
                'title': 'المستوى الثالث: أئمة الحديث وأصحاب الكتب الستة',
                'desc': 'الإمام البخاري، مسلم، أبو داود، الترمذي، النسائي، وابن ماجه وتراجمهم ومصنفاتهم',
                'tier': 3,
            },
        ],
    },
]

PILLAR_2_SPECS = [
    {
        'fan_id': 'quran',
        'dart_prefix': 'qr',
        'class_name': 'QuizQuranCatalog',
        'field_name': 'quranFan',
        'doc': 'Authentic quiz questions and educational lessons for Quranic Sciences and Tafsir.',
        'title': 'القرآن الكريم وعلومه',
        'subtitle': 'فضائل السور، أسباب النزول، أحكام التجويد، وغريب القرآن ومعاني الآيات',
        'icon': 'Icons.auto_stories_outlined',
        'out_dart': ROOT / 'lib' / 'features' / 'ilm' / 'data' / 'catalogs' / 'quiz_quran_catalog.dart',
        'dart_items': bank_quran.QURAN_DART,
        'dump_items': bank_quran.QURAN_DUMP,
        'levels': [
            {
                'id': 'quran_l1',
                'num': 1,
                'title': 'المستوى الأول: فضائل سور وآيات القرآن الكريم',
                'desc': 'أم الكتاب، آية الكرسي، المعوذات، وفضائل سور التنزيل الحكيم',
                'tier': 1,
            },
            {
                'id': 'quran_l2',
                'num': 2,
                'title': 'المستوى الثاني: معاني غريب المفردات القرآنية (1)',
                'desc': 'معاني الألفاظ المشكلة في جزء عمّ وسور المفصل',
                'tier': 1,
            },
            {
                'id': 'quran_l3',
                'num': 3,
                'title': 'المستوى الثالث: معاني غريب المفردات القرآنية (2)',
                'desc': 'مفردات السور المتوسطة وغريب الألفاظ والتراكيب القرآنية',
                'tier': 2,
            },
        ],
    },
    {
        'fan_id': 'tajweed',
        'dart_prefix': 'tj',
        'class_name': 'QuizTajweedCatalog',
        'field_name': 'tajweedFan',
        'doc': 'Authentic quiz questions and educational lessons for Tajweed, Quran Recitation, and Phonetics.',
        'title': 'علم التجويد وأحكام التلاوة',
        'subtitle': 'أحكام النون والميم والمدود، مخارج الحروف وصفاتها، والوقف والابتداء',
        'icon': 'Icons.record_voice_over_rounded',
        'out_dart': ROOT / 'lib' / 'features' / 'ilm' / 'data' / 'catalogs' / 'quiz_tajweed_catalog.dart',
        'dart_items': bank_tajweed.TAJWEED_DART,
        'dump_items': bank_tajweed.TAJWEED_DUMP,
        'levels': [
            {
                'id': 'tajweed_l1',
                'num': 1,
                'title': 'المستوى الأول: أحكام النون الساكنة والتنوين',
                'desc': 'الإظهار الحلقي، الإدغام بغنة وبغير غنة، الإقلاب، والإخفاء الحقيقي',
                'tier': 1,
            },
            {
                'id': 'tajweed_l2',
                'num': 2,
                'title': 'المستوى الثاني: أحكام الميم الساكنة والنون والميم المشددتين',
                'desc': 'الإخفاء الشفوي، الإدغام الشفوي، الإظهار الشفوي، وغنة المشددتين',
                'tier': 2,
            },
            {
                'id': 'tajweed_l3',
                'num': 3,
                'title': 'المستوى الثالث: أحكام المدود وأقسامها ومقاديرها',
                'desc': 'المد الأصلي الطبيعي والفرعي بسبب الهمز أو السكون، وأزمنة المدود',
                'tier': 3,
            },
        ],
    },
    {
        'fan_id': 'arabic',
        'dart_prefix': 'ar',
        'class_name': 'QuizArabicCatalog',
        'field_name': 'arabicFan',
        'doc': 'Authentic quiz questions and educational lessons for Arabic language sciences (Nahw, Sarf, Balagha).',
        'title': 'اللغة العربية وعلومها',
        'subtitle': 'النحو، الصرف، البلاغة ومفتاح فهم الكتاب والسنة',
        'icon': 'Icons.translate_rounded',
        'out_dart': ROOT / 'lib' / 'features' / 'ilm' / 'data' / 'catalogs' / 'quiz_arabic_catalog.dart',
        'dart_items': bank_arabic.ARABIC_DART,
        'dump_items': bank_arabic.ARABIC_DUMP,
        'levels': [
            {
                'id': 'arabic_l1',
                'num': 1,
                'title': 'المستوى الأول: أقسام الكلمة وعلامات الإعراب الأصلية والفرعية',
                'desc': 'الاسم والفعل والحرف، علامات الرفع والنصب والجر والجزم في الكلام',
                'tier': 1,
            },
            {
                'id': 'arabic_l2',
                'num': 2,
                'title': 'المستوى الثاني: مرفوعات الأسماء وضوابطها النحوية',
                'desc': 'الفاعل ونائبه، المبتدأ والخبر، كان وأخواتها، وإن وأخواتها',
                'tier': 2,
            },
            {
                'id': 'arabic_l3',
                'num': 3,
                'title': 'المستوى الثالث: منصوبات الأسماء وتطبيقاتها القرآنية',
                'desc': 'المفاعيل الخمسة، الحال، التمييز، المستثنى، واسم لا النافية للجنس',
                'tier': 3,
            },
        ],
    },
]

PILLAR_3_SPECS = [
    {
        'fan_id': 'seerah',
        'dart_prefix': 'sr',
        'class_name': 'QuizSeerahCatalog',
        'field_name': 'seerahFan',
        'doc': 'Authentic quiz questions and educational lessons for Prophetic Seerah and Islamic History.',
        'title': 'السيرة النبوية والتاريخ',
        'subtitle': 'العهد المكي، الهجرة، الغزوات النبوية، الخلفاء الراشدون، وتاريخ الإسلام',
        'icon': 'Icons.history_edu_rounded',
        'out_dart': ROOT / 'lib' / 'features' / 'ilm' / 'data' / 'catalogs' / 'quiz_seerah_catalog.dart',
        'dart_items': bank_seerah.SEERAH_DART,
        'dump_items': bank_seerah.SEERAH_DUMP,
        'levels': [
            {
                'id': 'seerah_l1',
                'num': 1,
                'title': 'المستوى الأول: المولد النبوي الشريف والنشأة والعهد المكي',
                'desc': 'نسب النبي ﷺ الشريف، طفولته المباركة، حلف الفضول، وزواجه بخديجة رضي الله عنها',
                'tier': 1,
            },
            {
                'id': 'seerah_l2',
                'num': 2,
                'title': 'المستوى الثاني: بعثة النبي ﷺ والدعوة المكية والابتلاء',
                'desc': 'نزول الوحي في غار حراء، الدعوة السرية والجهرية، وصبر المستضعفين والهجرة إلى الحبشة',
                'tier': 2,
            },
            {
                'id': 'seerah_l3',
                'num': 3,
                'title': 'المستوى الثالث: الإسراء والمعراج والهجرة المباركة للمدينة',
                'desc': 'حادثة الإسراء والمعراج، بيعة العقبة الأولى والثانية، ومعالم طريق الهجرة النبوية',
                'tier': 3,
            },
        ],
    },
    {
        'fan_id': 'sahaba',
        'dart_prefix': 'sh',
        'class_name': 'QuizSahabaCatalog',
        'field_name': 'sahabaFan',
        'doc': 'Authentic quiz questions and educational lessons for the Companions of the Prophet (Sahaba).',
        'title': 'سير الصحابة والخلفاء الراشدين',
        'subtitle': 'مناقب الصديق والفاروق وذي النورين وعلي، والمبشرين وأعلام الصحابة',
        'icon': 'Icons.shield_rounded',
        'out_dart': ROOT / 'lib' / 'features' / 'ilm' / 'data' / 'catalogs' / 'quiz_sahaba_catalog.dart',
        'dart_items': bank_sahaba.SAHABA_DART,
        'dump_items': bank_sahaba.SAHABA_DUMP,
        'levels': [
            {
                'id': 'sahaba_l1',
                'num': 1,
                'title': 'المستوى الأول: الخلفاء الراشدون الأربعة ومناقبهم العظيمة',
                'desc': 'سير ومناقب أبي بكر الصديق، عمر الفاروق، عثمان ذي النورين، وعلي المرتضى رضي الله عنهم',
                'tier': 1,
            },
            {
                'id': 'sahaba_l2',
                'num': 2,
                'title': 'المستوى الثاني: العشرة المبشرون بالجنة وكبار المهاجرين',
                'desc': 'طلحة بن عبيد الله، الزبير بن العوام، سعد بن أبي وقاص، سعيد بن زيد، أبو عبيدة، وابن عوف',
                'tier': 2,
            },
            {
                'id': 'sahaba_l3',
                'num': 3,
                'title': 'المستوى الثالث: فضلاء الأنصار وأهل بدر الأبرار',
                'desc': 'سعد بن معاذ، أسيد بن حضير، أهل بدر الكرام، ومواقف النصرة والتضحية الخالدة',
                'tier': 3,
            },
        ],
    },
    {
        'fan_id': 'prophets_names',
        'dart_prefix': 'pn',
        'class_name': 'QuizProphetsCatalog',
        'field_name': 'prophetsNamesFan',
        'doc': "Authentic quiz questions and educational lessons for Stories of the Prophets and Asma' Allah Al-Husna.",
        'title': 'قصص الأنبياء وأسماء الله الحسنى',
        'subtitle': 'أولو العزم من الرسل، معجزات الأنبياء، معاني أسماء الله وآثارها الإيمانية',
        'icon': 'Icons.auto_awesome_rounded',
        'out_dart': ROOT / 'lib' / 'features' / 'ilm' / 'data' / 'catalogs' / 'quiz_prophets_catalog.dart',
        'dart_items': bank_prophets_names.PROPHETS_DART,
        'dump_items': bank_prophets_names.PROPHETS_DUMP,
        'levels': [
            {
                'id': 'prophets_names_l1',
                'num': 1,
                'title': 'المستوى الأول: آدم، إدريس، نوح، وهود عليهم السلام',
                'desc': 'أبو البشر وتوبة الله عليه، أول من خط بالقلم، شيخ المرسلين والطوفان، ونبي عاد',
                'tier': 1,
            },
            {
                'id': 'prophets_names_l2',
                'num': 2,
                'title': 'المستوى الثاني: صالح، إبراهيم الخليل، ولوط عليهم السلام',
                'desc': 'نبي ثمود وناقة الله، إمام الحنفاء وبناء الكعبة، وبلاء المؤتفكات ونجاة لوط',
                'tier': 1,
            },
            {
                'id': 'prophets_names_l3',
                'num': 3,
                'title': 'المستوى الثالث: إسماعيل، إسحاق، يعقوب، ويوسف عليهم السلام',
                'desc': 'الذبيح وبئر زمزم، وبشرى إسحاق، والصبر الجميل وملك مصر في أحسن القصص',
                'tier': 2,
            },
        ],
    },
    {
        'fan_id': 'adab',
        'dart_prefix': 'ad',
        'class_name': 'QuizAdabCatalog',
        'field_name': 'adabFan',
        'doc': 'Authentic quiz questions and educational lessons for Islamic Etiquette, Heart Purification, and Adhkar.',
        'title': 'الآداب والتزكية والأذكار',
        'subtitle': 'آداب طالب العلم، بر الوالدين، تزكية النفس، وأذكار اليوم والليلة',
        'icon': 'Icons.favorite_border_rounded',
        'out_dart': ROOT / 'lib' / 'features' / 'ilm' / 'data' / 'catalogs' / 'quiz_adab_catalog.dart',
        'dart_items': bank_adab.ADAB_DART,
        'dump_items': bank_adab.ADAB_DUMP,
        'levels': [
            {
                'id': 'adab_l1',
                'num': 1,
                'title': 'المستوى الأول: حلية طالب العلم وآداب الطلب',
                'desc': 'إخلاص النية، توقير العلماء، حفظ الوقت، علو الهمة، والعمل بالعلم النافع',
                'tier': 1,
            },
            {
                'id': 'adab_l2',
                'num': 2,
                'title': 'المستوى الثاني: أعمال القلوب والورع والخشوع والإخلاص',
                'desc': 'محبة الله ورجاؤه وخوفه، التوكل، الإنابة، وتطهير القلب من الغل والحسد والرياء',
                'tier': 2,
            },
            {
                'id': 'adab_l3',
                'num': 3,
                'title': 'المستوى الثالث: حفظ اللسان وحقوق الإخوة والمعاشرة',
                'desc': 'آفات اللسان من الغيبة والنميمة، حسن الخلق، الوفاء بالعهود، وبشاشة الوجه',
                'tier': 3,
            },
        ],
    },
]


def render_dart_catalog(spec: dict, dart_records: list[dict]) -> str:
    by_level = {}
    for rec in dart_records:
        by_level.setdefault(rec['levelId'], []).append(rec)

    lines = [
        "import 'package:flutter/material.dart';",
        '',
        "import '../models/islamic_quiz_models.dart';",
        '',
        f"/// {spec['doc']}",
        f"class {spec['class_name']} {{",
        f"  {spec['class_name']}._();",
        '',
        f"  static const FanQuiz {spec['field_name']} = FanQuiz(",
        f"    id: {dart_str(spec['fan_id'])},",
        f"    title: {dart_str(spec['title'])},",
        f"    subtitle: {dart_str(spec['subtitle'])},",
        f"    icon: {spec['icon']},",
        '    levels: [',
    ]

    for lvl in spec['levels']:
        lines.extend([
            '      QuizLevel(',
            f"        id: {dart_str(lvl['id'])},",
            f"        levelNumber: {lvl['num']},",
            f"        title: {dart_str(lvl['title'])},",
            f"        description: {dart_str(lvl['desc'])},",
            '        passingPercentage: 70,',
            f"        difficultyTier: {lvl['tier']},",
            '        questions: [',
        ])
        for q in by_level[lvl['id']]:
            lines.extend([
                '          QuizQuestion(',
                f"            id: {dart_str(q['id'])},",
                f"            levelId: {dart_str(q['levelId'])},",
                f"            fanId: {dart_str(q['fanId'])},",
                f"            question: {dart_str(q['question'])},",
                '            options: [',
                *(f"              {dart_str(opt)}," for opt in q['options']),
                '            ],',
                f"            correctIndex: {q['correctIndex']},",
                f"            lesson: {dart_str(q['lesson'])},",
                f"            evidence: {dart_str(q['evidence'])},",
                f"            reference: {dart_str(q['reference'])},",
                f"            difficulty: {q['difficulty']},",
                f"            cognitiveType: {dart_str(q['cognitiveType'])},",
                '          ),',
            ])
        lines.extend([
            '        ],',
            '      ),',
        ])

    lines.extend([
        '    ],',
        '  );',
        '}',
        '',
    ])
    return '\n'.join(lines)


def build_specs(specs: list[dict]) -> None:
    replaced_fans = {s['fan_id'] for s in specs}
    new_dump_by_fan: dict[str, list[dict]] = {}

    for spec in specs:
        dart_records, dump_records = materialize_fan_bank(
            spec['fan_id'],
            spec['dart_prefix'],
            spec['dart_items'],
            spec['dump_items'],
        )
        dart_source = render_dart_catalog(spec, dart_records)
        spec['out_dart'].write_text(dart_source, encoding='utf-8')
        new_dump_by_fan[spec['fan_id']] = dump_records
        print(
            f"[OK] {spec['fan_id']}: wrote {len(dart_records)} Dart -> {spec['out_dart'].name}, "
            f"{len(dump_records)} Dump items."
        )

    existing_payload = json.loads(DUMP_PATH.read_text(encoding='utf-8'))
    preserved = [
        q for q in existing_payload.get('questions', [])
        if q.get('fanId') not in replaced_fans
    ]
    # Preserve clean fan grouping ordering in dump
    fan_order = [
        'quran', 'prophets_names', 'sahaba', 'seerah',
        'aqidah', 'fiqh', 'hadith', 'usul', 'tajweed', 'adab', 'arabic',
    ]
    by_fan: dict[str, list[dict]] = {f: [] for f in fan_order}
    for q in preserved:
        by_fan.setdefault(q['fanId'], []).append(q)
    for fan_id, lst in new_dump_by_fan.items():
        by_fan[fan_id] = lst

    merged_questions: list[dict] = []
    for fan_id in fan_order:
        merged_questions.extend(by_fan.get(fan_id, []))
    for fan_id, lst in by_fan.items():
        if fan_id not in fan_order:
            merged_questions.extend(lst)

    updated_payload = {
        'version': '2.2.0',
        'description': existing_payload.get(
            'description',
            'بنك أسئلة الاختبارات الميسرة لطالب العلم وفق منهج أهل السنة والجماعة',
        ),
        'questions': merged_questions,
    }
    DUMP_PATH.write_text(
        json.dumps(updated_payload, ensure_ascii=False, indent=2) + '\n',
        encoding='utf-8',
    )
    print(f"[OK] Updated {DUMP_PATH.name}: total dump questions = {len(merged_questions)}")


def main() -> int:
    parser = argparse.ArgumentParser(description='Generate tiered Ahl al-Sunnah quiz banks.')
    group = parser.add_mutually_exclusive_group(required=True)
    group.add_argument('--pillar', type=int, choices=[1, 2, 3])
    group.add_argument('--all', action='store_true')
    args = parser.parse_args()

    if args.all:
        build_specs(PILLAR_1_SPECS + PILLAR_2_SPECS + PILLAR_3_SPECS)
    elif args.pillar == 1:
        build_specs(PILLAR_1_SPECS)
    elif args.pillar == 2:
        build_specs(PILLAR_2_SPECS)
    elif args.pillar == 3:
        build_specs(PILLAR_3_SPECS)
    return 0


if __name__ == '__main__':
    raise SystemExit(main())
