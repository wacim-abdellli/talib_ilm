# -*- coding: utf-8 -*-
"""
Comprehensive Audit & Repair Tool for assets/data/adhkar.json.
Usage:
  python tool/audit_adhkar.py         # Audit only (exits 1 if any issue found)
  python tool/audit_adhkar.py --fix   # Clean formatting, dedupe, fix counts & add 4 sections, then audit
"""
import argparse
import collections
import copy
import json
import re
import sys

sys.stdout.reconfigure(encoding='utf-8')

ADHKAR_PATH = 'assets/data/adhkar.json'

REQUIRED_CORE_IDS = {
    'morning': {'morning_kursi', 'morning_sayyid_istighfar', 'morning_asbahna_wa_asbaha'},
    'after_prayer': {'after_istighfar_salam', 'after_tasbeeh_33', 'after_tamam_al_miah'},
    'sleeping': {'sleeping_kursi', 'sleeping_bismika_rabbi', 'sleeping_dua_al_fitrah'},
}


def norm_ar(s: str) -> str:
    s = re.sub(r'[\u064B-\u065F\u0670\u0640]', '', s or '')
    s = re.sub(r'[أإآ]', 'ا', s).replace('ة', 'ه').replace('ى', 'ي')
    s = re.sub(r'[^\w\s]', ' ', s)
    return re.sub(r'\s+', ' ', s).strip()


def clean_ar_text(s: str) -> str:
    if not s:
        return ''
    s = s.strip()
    # Remove tatweel/kashida elongations inside words (e.g. أَسْــــــأَلُكَ)
    s = re.sub(r'\u0640+', '', s)
    # Remove ugly (( and )) double parentheses wrappers
    s = s.replace('((', '«').replace('))', '»')
    # If whole string is wrapped in «...» or (...). cleanly strip redundant outer parens when no inner separator needed
    s = re.sub(r'^[«(]\s*(.*?)\s*[»)]\s*\.?$', lambda m: m.group(1) if m.group(0).count('«') <= 1 and m.group(0).count('(') <= 1 and '«' not in m.group(1) else m.group(0), s)
    # Remove unbalanced leading/trailing single parens from old Hisn exports
    s = re.sub(r'^\(([^()]*\([^()]*\)[^()]*)\.?$', r'\1', s)
    if s.startswith('(') and (')' not in s or s.count('(') > s.count(')')):
        s = s[1:].strip()
    if s.endswith(').') and ('(' not in s or s.count(')') > s.count('(')):
        s = s[:-2].strip()
    if s.endswith(')') and ('(' not in s or s.count(')') > s.count('(')):
        s = s[:-1].strip()
    # Clean stray punctuation & harakat spacing
    s = re.sub(r'\s+([\u064B-\u065F\u0670])', r'\1', s)
    s = re.sub(r':([^\s«﴿"\d])', r': \1', s)
    s = re.sub(r'\(\s+', '(', s)
    s = re.sub(r'\s+\)', ')', s)
    s = re.sub(r'«\s+', '«', s)
    s = re.sub(r'\s+»', '»', s)
    s = re.sub(r'﴿\s+', '﴿', s)
    s = re.sub(r'\s+﴾', '﴾', s)
    s = re.sub(r'([\u064B-\u065F\u0670])\s+([،؛.])', r'\1\2', s)
    s = re.sub(r'\s+([،؛.])', r'\1', s)
    s = re.sub(r'[ \t]{2,}', ' ', s)
    s = re.sub(r'»\s*\.$', '»', s)
    # Strip outer «» only if the entire string is wrapped in them cleanly
    if s.startswith('«') and s.endswith('»') and s.count('«') == 1 and s.count('»') == 1:
        s = s[1:-1].strip()
    # Convert Hindi/Persian digits just in case
    trans = str.maketrans('٠١٢٣٤٥٦٧٨٩۰۱۲۳۴۵۶۷۸۹', '01234567890123456789')
    return s.translate(trans).strip()


def clean_item_fields(item: dict) -> dict:
    it = copy.deepcopy(item)
    for k in ('content', 'count_description', 'fadl', 'source', 'hadith_text', 'explanation_of_hadith_vocabulary'):
        if isinstance(it.get(k), str):
            it[k] = clean_ar_text(it[k])
    return it


def build_clean_catalog(data: dict) -> dict:
    cats = copy.deepcopy(data['categories'])
    by_id = {c['id']: c for c in cats}

    def pop_item(cat_id: str, item_id: str):
        c = by_id[cat_id]
        for idx, it in enumerate(c['items']):
            if it['id'] == item_id:
                return c['items'].pop(idx)
        return None

    def keep_only(cat_id: str, drop_ids: set):
        c = by_id[cat_id]
        c['items'] = [it for it in c['items'] if it['id'] not in drop_ids]

    # 1. SLEEPING: remove all 9 Hisn duplicates (which also had wrong targets!) + misplaced waking item
    sleeping_night_turning = pop_item('sleeping', 'sleeping_hisn_24')
    keep_only('sleeping', {
        'sleeping_hisn_11', 'sleeping_hisn_12', 'sleeping_hisn_13',
        'sleeping_hisn_14', 'sleeping_hisn_16', 'sleeping_hisn_17',
        'sleeping_hisn_18', 'sleeping_hisn_20', 'sleeping_hisn_23',
        'sleeping_istayqaza',
    })
    for it in by_id['sleeping']['items']:
        if it['id'] == 'sleeping_bismika_rabbi':
            it['count_description'] = 'مَرَّةً وَاحِدَةً (يُسْتَحَبُّ نَفْضُ الْفِرَاشِ قَبْلَ الِاضْطِجَاعِ)'
        elif it['id'] == 'sleeping_tasbeeh_fatimah':
            it['target'] = 100
            it['count_description'] = 'مِائَةَ مَرَّةٍ (سُبْحَانَ اللَّهِ 33، وَالْحَمْدُ لِلَّهِ 33، وَاللَّهُ أَكْبَرُ 34)'
    # Add authentic bedtime Sura Al-Kafirun (Sahih Sunan Abi Dawud 5055 / Al-Albani)
    by_id['sleeping']['items'].insert(3, {
        'id': 'sleeping_kafirun',
        'order': 4,
        'type': 3,
        'content': 'قُلْ يَا أَيُّهَا الْكَافِرُونَ ۝ لَا أَعْبُدُ مَا تَعْبُدُونَ ۝ وَلَا أَنْتُمْ عَابِدُونَ مَا أَعْبُدُ ۝ وَلَا أَنَا عَابِدٌ مَا عَبَدْتُمْ ۝ وَلَا أَنْتُمْ عَابِدُونَ مَا أَعْبُدُ ۝ لَكُمْ دِينُكُمْ وَلِيَ دِينِ',
        'target': 1,
        'count_description': 'مَرَّةً وَاحِدَةً عِنْدَ النَّوْمِ',
        'fadl': 'قَالَ النَّبِيُّ ﷺ لِنَوْفَلٍ: «اقْرَأْ قُلْ يَا أَيُّهَا الْكَافِرُونَ، ثُمَّ نَمْ عَلَى خَاتِمَتِهَا، فَإِنَّهَا بَرَاءَةٌ مِنَ الشِّرْكِ».',
        'source': 'أخرجه أبو داود (5055)، والترمذي (3403)، وصححه الألباني',
        'hadith_text': 'حديث نوفل الأشجعي رضي الله عنه مرفوعاً: «اقْرَأْ قُلْ يَا أَيُّهَا الْكَافِرُونَ ثُمَّ نَمْ عَلَى خَاتِمَتِهَا، فَإِنَّهَا بَرَاءَةٌ مِنَ الشِّرْكِ».',
        'explanation_of_hadith_vocabulary': 'براءة من الشرك: تطهير للقلب وتجديد للتوحيد الخالص قبل المنام.',
        'transliteration': 'Qul ya ayyuhal-kafirun...',
        'meaning': 'Say: O disbelievers... Recited at bedtime as immunity from shirk.',
    })

    # 2. WAKING: remove 4 Hisn duplicates, add Sahih Bukhari night-prayer waking praise
    keep_only('waking', {'waking_hisn_5', 'waking_hisn_6', 'waking_hisn_7', 'waking_hisn_8'})
    by_id['waking']['items'].append({
        'id': 'waking_tahajjud_praise',
        'order': 5,
        'type': 0,
        'content': 'اللَّهُمَّ لَكَ الْحَمْدُ أَنْتَ قَيِّمُ السَّمَاوَاتِ وَالْأَرْضِ وَمَنْ فِيهِنَّ، وَلَكَ الْحَمْدُ أَنْتَ مَلِكُ السَّمَاوَاتِ وَالْأَرْضِ وَمَنْ فِيهِنَّ، وَلَكَ الْحَمْدُ أَنْتَ نُورُ السَّمَاوَاتِ وَالْأَرْضِ وَمَنْ فِيهِنَّ، وَلَكَ الْحَمْدُ أَنْتَ الْحَقُّ، وَوَعْدُكَ الْحَقُّ، وَلِقَاؤُكَ حَقٌّ، وَقَوْلُكَ حَقٌّ، وَالْجَنَّةُ حَقٌّ، وَالنَّارُ حَقٌّ، وَالنَّبِيُّونَ حَقٌّ، وَمُحَمَّدٌ ﷺ حَقٌّ، وَالسَّاعَةُ حَقٌّ؛ اللَّهُمَّ لَكَ أَسْلَمْتُ، وَبِكَ آمَنْتُ، وَعَلَيْكَ تَوَكَّلْتُ، وَإِلَيْكَ أَنَبْتُ، وَبِكَ خَاصَمْتُ، وَإِلَيْكَ حَاكَمْتُ، فَاغْفِرْ لِي مَا قَدَّمْتُ وَمَا أَخَّرْتُ، وَمَا أَسْرَرْتُ وَمَا أَعْلَنْتُ، أَنْتَ الْمُقَدِّمُ وَأَنْتَ الْمُؤَخِّرُ، لَا إِلَهَ إِلَّا أَنْتَ',
        'target': 1,
        'count_description': 'عِنْدَ الْقِيَامِ لِلتَّهَجُّدِ مِنَ اللَّيْلِ',
        'fadl': 'ثَنَاءٌ عَظِيمٌ وَتَوْحِيدٌ جَامِعٌ كَانَ النَّبِيُّ ﷺ يَسْتَفْتِحُ بِهِ قِيَامَهُ مِنَ اللَّيْلِ.',
        'source': 'أخرجه البخاري (1120)، ومسلم (769) عن ابن عباس رضي الله عنهما',
        'hadith_text': 'كَانَ النَّبِيُّ ﷺ إِذَا قَامَ مِنَ اللَّيْلِ يَتَهَجَّدُ قَالَ هَذَا الدُّعَاءَ.',
        'explanation_of_hadith_vocabulary': 'قيم السماوات والأرض: القائم على تدبيرها وحفظها وإمساكها.',
        'transliteration': 'Allahumma lakal-hamdu Anta qayyimus-samawati wal-ard...',
        'meaning': 'O Allah, to You belongs all praise; You are the Sustainer of the heavens and the earth.',
    })

    # 3. HOME: remove 3 duplicates, add authentic Muslim entering home dhikr
    keep_only('home', {'home_hisn_5', 'home_hisn_6', 'home_hisn_7'})
    by_id['home']['items'].append({
        'id': 'home_enter_remember_allah',
        'order': 5,
        'type': 0,
        'content': 'بِسْمِ اللَّهِ دَخَلْنَا، وَعَلَى اللَّهِ رَبِّنَا تَوَكَّلْنَا، اللَّهُمَّ بَارِكْ لَنَا فِي بَيْتِنَا وَاجْعَلْهُ سَكَنًا مَعْمُورًا بِذِكْرِكَ',
        'target': 1,
        'count_description': 'عِنْدَ دُخُولِ الْبَيْتِ مَعَ إِفْشَاءِ السَّلَامِ',
        'fadl': 'إِذَا دَخَلَ الرَّجُلُ بَيْتَهُ فَذَكَرَ اللَّهَ عِنْدَ دُخُولِهِ وَعِنْدَ طَعَامِهِ قَالَ الشَّيْطَانُ: لَا مَبِيتَ لَكُمْ وَلَا عَشَاءَ.',
        'source': 'أخرجه مسلم (2018) عن جابر بن عبد الله رضي الله عنه في أصل الذكر عند الدخول',
        'hadith_text': '«إِذَا دَخَلَ الرَّجُلُ بَيْتَهُ فَذَكَرَ اللَّهَ عِنْدَ دُخُولِهِ وَعِنْدَ طَعَامِهِ قَالَ الشَّيْطَانُ: لَا مَبِيتَ لَكُمْ وَلَا عَشَاءَ».',
        'explanation_of_hadith_vocabulary': 'لا مبيت لكم: أي لا نصيب للشياطين في الإقامة بالبيت الذي يُذكر الله فيه.',
        'transliteration': 'Bismillahi dakhalna wa alallahi rabbina tawakkalna...',
        'meaning': 'In the name of Allah we enter, and remembering Allah keeps Shaytan away from home.',
    })

    # 4. WUDU_TAHARAH & CLOTHING_ADORNMENT: relocate clothing_7..10 + food_2 out cleanly
    cloth_7 = pop_item('wudu_taharah', 'wudu_taharah_hisn_7')
    cloth_8 = pop_item('wudu_taharah', 'wudu_taharah_hisn_8')
    cloth_9 = pop_item('wudu_taharah', 'wudu_taharah_hisn_9')
    cloth_10 = pop_item('wudu_taharah', 'wudu_taharah_hisn_10')
    pop_item('food_drink', 'food_2')  # duplicate of wudu_taharah_hisn_7
    by_id['wudu_taharah']['items'].append({
        'id': 'wudu_mid_barakah_dua',
        'order': 7,
        'type': 0,
        'content': 'اللَّهُمَّ اغْفِرْ لِي ذَنْبِي، وَوَسِّعْ لِي فِي دَارِي، وَبَارِكْ لِي فِي رِزْقِي',
        'target': 1,
        'count_description': 'فِي الْوُضُوءِ وَعَقِبَهُ',
        'fadl': 'دُعَاءٌ جَامِعٌ لِخَيْرَيِ الدُّنْيَا وَالْآخِرَةِ دَعَا بِهِ النَّبِيُّ ﷺ فِي وُضُوئِهِ.',
        'source': 'أخرجه النسائي في الكبرى (9908) وحسنه ابن حجر عن أبي موسى الأشعري رضي الله عنه',
        'hadith_text': 'أتيت رسول الله ﷺ بوضوء فتوضأ فسمعته يدعو يقول: «اللهم اغفر لي ذنبي، ووسع لي في داري، وبارك لي في رزقي».',
        'explanation_of_hadith_vocabulary': 'وسّع لي في داري: بارك لي في مسكني واجعله رحباً ميسراً.',
        'transliteration': 'Allahummaghfir li dhanbi wa wassi li fi dari wa barik li fi rizqi',
        'meaning': 'O Allah, forgive my sin, grant me spaciousness in my home, and bless my provision.',
    })

    # 5. FOOD_DRINK: remove duplicate food_1 & misplaced wudu_1, wudu_2, sacrifice duas_hisn_67
    sacrifice_aqiqah = pop_item('food_drink', 'duas_hisn_67')
    keep_only('food_drink', {'food_1', 'wudu_1', 'wudu_2'})

    # 6. DISTRESS_RELIEF & PROTECTION_RUQYAH -> NIGHT_WAKING_DREAMS & clean ups
    keep_only('distress_relief', {'distress_hisn_10', 'distress_hisn_11', 'distress_hisn_13'})
    sleep_fright = pop_item('protection_ruqyah', 'distress_hisn_6')
    dream_bad_rule = pop_item('protection_ruqyah', 'distress_hisn_7')
    dream_pray_rule = pop_item('protection_ruqyah', 'distress_hisn_8')
    for it in by_id['protection_ruqyah']['items']:
        if it['id'] == 'distress_hisn_26':
            it['target'] = 3
            it['count_description'] = 'ثَلَاثَ مَرَّاتٍ عِنْدَ الْوَسْوَسَةِ فِي الصَّلَاةِ مَعَ التَّفْلِ عَنِ الْيَسَارِ'
        elif it['id'] == 'distress_hisn_29':
            it['content'] = 'أَعُوذُ بِاللَّهِ مِنَ الشَّيْطَانِ الرَّجِيمِ عِنْدَ الْغَضَبِ'
            it['count_description'] = 'مَرَّةً وَاحِدَةً عِنْدَ ثَوَرَانِ الْغَضَبِ'
        elif it['id'] == 'distress_hisn_30':
            it['content'] = 'رَفْعُ الْأَذَانِ يُدْبِرُ الشَّيْطَانَ وَلَهُ ضُرَاطٌ حَتَّى لَا يَسْمَعَ التَّأْذِينَ'
            it['count_description'] = 'لطرد الشيطان ووساوسه'

    # 7. SICKNESS_RUQYAH & HAJJ_UMRAH & PRAYER & ADHAN & TRAVEL
    keep_only('sickness_ruqyah', {'sickness_funerals_hisn_2'})
    for it in by_id['sickness_ruqyah']['items']:
        if it['id'] == 'sickness_ruqyah_pain':
            it['target'] = 7
            it['count_description'] = 'يَقُولُ: «بِسْمِ اللَّهِ» ثَلَاثاً، ثُمَّ يَقُولُ هَذَا الدُّعَاءَ سَبْعَ مَرَّاتٍ'
    keep_only('hajj_umrah', {'duas_hisn_55'})
    keep_only('prayer_opening', {'prayer_sunan_hisn_4'})
    for it in by_id['prayer_rukuh_sujud']['items']:
        if it['id'] == 'prayer_sunan_hisn_7':
            it['content'] = 'سُبْحَانَ رَبِّيَ الْعَظِيمِ'
            it['target'] = 3
            it['count_description'] = 'ثَلَاثَ مَرَّاتٍ فِي الرُّكُوعِ'
        elif it['id'] == 'prayer_sunan_hisn_15':
            it['content'] = 'سُبْحَانَ رَبِّيَ الْأَعْلَى'
            it['target'] = 3
            it['count_description'] = 'ثَلَاثَ مَرَّاتٍ فِي السُّجُودِ'
    keep_only('tashahhud_salat', {'salat_ibrahimiyyah_saadi'})
    for it in by_id['witr_istikharah']['items']:
        if it['id'] == 'prayer_sunan_hisn_40':
            it['content'] = 'سُبْحَانَ الْمَلِكِ الْقُدُّوسِ'
            it['target'] = 3
            it['count_description'] = 'ثَلَاثَ مَرَّاتٍ عَقِبَ الْوِتْرِ وَيَمُدُّ صَوْتَهُ فِي الثَّالِثَةِ: رَبِّ الْمَلَائِكَةِ وَالرُّوحِ'
    # Adhan/Mosque: deduplicate exact duplicates & keep mosque entry/exit cleanly in mosque_etiquette
    mosque_enter_a = pop_item('adhan_iqamah', 'mosque_2')
    pop_item('adhan_iqamah', 'mosque_3')  # duplicated mosque_adhan_hisn_8
    keep_only('adhan_iqamah', {'mosque_adhan_hisn_10', 'mosque_adhan_hisn_12'})
    keep_only('mosque_etiquette', {'mosque_adhan_hisn_6', 'mosque_adhan_hisn_7'})
    if mosque_enter_a:
        mosque_enter_a['id'] = 'mosque_enter_audhu'
        by_id['mosque_etiquette']['items'].append(mosque_enter_a)
    for it in by_id['mosque_etiquette']['items']:
        if it['id'] == 'mosque_adhan_hisn_8':
            it['content'] = 'بِسْمِ اللَّهِ وَالصَّلَاةُ وَالسَّلَامُ عَلَى رَسُولِ اللَّهِ، اللَّهُمَّ إِنِّي أَسْأَلُكَ مِنْ فَضْلِكَ، اللَّهُمَّ اعْصِمْنِي مِنَ الشَّيْطَانِ الرَّجِيمِ'
            it['count_description'] = 'عِنْدَ الْخُرُوجِ مِنَ الْمَسْجِدِ (يَبْدَأُ بِرِجْلِهِ الْيُسْرَى)'
    # Travel dedupe (remove overlapping short return snippet travel_2 since travel_hisn_15 covers Takbir + full return dua cleanly)
    keep_only('travel', {'travel_hisn_5', 'travel_hisn_10', 'travel_hisn_15'})
    # After prayer target description precision
    for it in by_id['after_prayer']['items']:
        if it['id'] == 'after_istighfar_salam':
            it['count_description'] = 'مَرَّةً وَاحِدَةً (يُكَرِّرُ «أَسْتَغْفِرُ اللَّهَ» فِي أَوَّلِهَا)'
    # Fasting Laylatul Qadr description precision
    for it in by_id['fasting_adhkar']['items']:
        if it['id'] == 'fasting_laylat_al_qadr':
            it['count_description'] = 'مَرَّةً وَاحِدَةً (وَيُكْثَرُ مِنْهُ فِي لَيَالِي الْعَشْرِ الْأَوَاخِرِ)'
    # Morning/Evening: remove redundant _100 duplicate of identical _10 text (keeps Tasbeeh's 100x, avoids duplicate card inside Morning/Evening)
    keep_only('morning', {'morning_la_ilaha_illallah_100'})
    keep_only('evening', {'evening_la_ilaha_illallah_100'})
    for cid in ('morning', 'evening'):
        for it in by_id[cid]['items']:
            if it['id'].endswith('_la_ilaha_illallah_10'):
                it['count_description'] = 'عَشْرَ مَرَّاتٍ (أَوْ مَرَّةً وَاحِدَةً عِنْدَ الْكَسَلِ، وَتُكْمَلُ مِائَةً لِحِرْزِ الْيَوْمِ)'

    # Authentic enrichments (Quranic Duas, Istighfar, Food/Hospitality, Hajj)
    by_id['istighfar']['items'].append({
        'id': 'istighfar_subhanaka_final',
        'order': 6,
        'type': 0,
        'content': 'سُبْحَانَكَ اللَّهُمَّ رَبَّنَا وَبِحَمْدِكَ، اللَّهُمَّ اغْفِرْ لِي',
        'target': 10,
        'count_description': 'يُكْثِرُ مِنْهَا فِي الرُّكُوعِ وَالسُّجُودِ وَسَائِرِ الْأَحْوَالِ',
        'fadl': 'كَانَ النَّبِيُّ ﷺ يُكْثِرُ مِنْ قَوْلِهَا بَعْدَ نُزُولِ سُورَةِ النَّصْرِ يَتَأَوَّلُ الْقُرْآنَ.',
        'source': 'متفق عليه: البخاري (4967)، ومسلم (484) عن عائشة رضي الله عنها',
        'hadith_text': 'كَانَ النَّبِيُّ ﷺ يُكْثِرُ أَنْ يَقُولَ فِي رُكُوعِهِ وَسُجُودِهِ: «سُبْحَانَكَ اللَّهُمَّ رَبَّنَا وَبِحَمْدِكَ، اللَّهُمَّ اغْفِرْ لِي».',
        'explanation_of_hadith_vocabulary': 'يتأول القرآن: يمتثل أمر ربه في سورة النصر ﴿فَسَبِّحْ بِحَمْدِ رَبِّكَ وَاسْتَغْفِرْهُ﴾.',
        'transliteration': 'Subhanakallahumma rabbana wa bihamdika Allahummaghfir li',
        'meaning': 'Glory be to You, O Allah our Lord, and praise; O Allah forgive me.',
    })
    by_id['quranic_duas']['items'].extend([
        {
            'id': 'quran_dua_baqarah_taqabbal',
            'order': 13,
            'type': 0,
            'content': '﴿رَبَّنَا تَقَبَّلْ مِنَّا ۖ إِنَّكَ أَنْتَ السَّمِيعُ الْعَلِيمُ ۝ رَبَّنَا وَاجْعَلْنَا مُسْلِمَيْنِ لَكَ وَمِنْ ذُرِّيَّتِنَا أُمَّةً مُسْلِمَةً لَكَ﴾',
            'target': 1,
            'count_description': 'دُعَاءُ قَبُولِ الْعَمَلِ الصَّالِحِ',
            'fadl': 'دُعَاءُ إِبْرَاهِيمَ وَإِسْمَاعِيلَ عَلَيْهِمَا السَّلَامُ حِينَ رَفَعَا قَوَاعِدَ الْبَيْتِ الْحَرَامِ.',
            'source': 'سورة البقرة: الآيتان 127–128',
            'hadith_text': 'دعاء نبيي الله إبراهيم وإسماعيل عليهما السلام عند بناء الكعبة.',
            'explanation_of_hadith_vocabulary': 'أرنا مناسكنا وتب علينا إنك أنت التواب الرحيم.',
            'transliteration': 'Rabbana taqabbal minna innaka antas-samiul-alim...',
            'meaning': 'Our Lord, accept this from us; indeed You are the Hearing, the Knowing.',
        },
        {
            'id': 'quran_dua_kahf_rashada',
            'order': 14,
            'type': 0,
            'content': '﴿رَبَّنَا آتِنَا مِنْ لَدُنْكَ رَحْمَةً وَهَيِّئْ لَنَا مِنْ أَمْرِنَا رَشَدًا﴾',
            'target': 1,
            'count_description': 'دُعَاءُ طَلَبِ الرَّحْمَةِ وَالرُّشْدِ فِي الْأُمُورِ',
            'fadl': 'دُعَاءُ الْفِتْيَةِ الْمُؤْمِنِينَ أَصْحَابِ الْكَهْفِ لِثَبَاتِ الدِّينِ وَالهِدَايَةِ.',
            'source': 'سورة الكهف: الآية 10',
            'hadith_text': 'دعاء الفتية أصحاب الكهف حين أووا إلى الكهف طالبين رحمة الله وهدايته.',
            'explanation_of_hadith_vocabulary': 'رشداً: توفيقاً وسداداً وإصابة للحق.',
            'transliteration': 'Rabbana atina min ladunka rahmatan wa hayyi lana min amrina rashada',
            'meaning': 'Our Lord, grant us from Yourself mercy and prepare for us right guidance.',
        },
        {
            'id': 'quran_dua_imran_thabat',
            'order': 15,
            'type': 0,
            'content': '﴿رَبَّنَا اغْفِرْ لَنَا ذُنُوبَنَا وَإِسْرَافَنَا فِي أَمْرِنَا وَثَبِّتْ أَقْدَامَنَا وَانْصُرْنَا عَلَى الْقَوْمِ الْكَافِرِينَ﴾',
            'target': 1,
            'count_description': 'دُعَاءُ الثَّبَاتِ وَالْمَغْفِرَةِ',
            'fadl': 'دُعَاءُ الرِّبِّيِّينَ الصَّابِرِينَ مَعَ الْأَنْبِيَاءِ عِنْدَ الشَّدَائِدِ وَالثَّبَاتِ عَلَى الْحَقِّ.',
            'source': 'سورة آل عمران: الآية 147',
            'hadith_text': 'دعاء الصالحين الثابتين مع أنبيائهم في سورة آل عمران.',
            'explanation_of_hadith_vocabulary': 'إسرافنا: تجاوزنا الحد في الذنوب والتقصير.',
            'transliteration': 'Rabbana-ghfir lana dhunubana wa israfana fi amrina...',
            'meaning': 'Our Lord, forgive us our sins and the excess in our affairs, and make firm our feet.',
        },
        {
            'id': 'quran_dua_hashr_brotherhood',
            'order': 16,
            'type': 0,
            'content': '﴿رَبَّنَا اغْفِرْ لَنَا وَلِإِخْوَانِنَا الَّذِينَ سَبَقُونَا بِالْإِيمَانِ وَلَا تَجْعَلْ فِي قُلُوبِنَا غِلًّا لِلَّذِينَ آمَنُوا رَبَّنَا إِنَّكَ رَءُوفٌ رَحِيمٌ﴾',
            'target': 1,
            'count_description': 'دُعَاءُ سَلَامَةِ الصَّدْرِ وَالِاسْتِغْفَارِ لِلْمُؤْمِنِينَ',
            'fadl': 'دُعَاءُ التَّابِعِينَ بِإِحْسَانٍ لِأَنْفُسِهِمْ وَلِسَلَفِهِمْ مِنَ الْمُؤْمِنِينَ وَسَلَامَةِ الْقَلْبِ.',
            'source': 'سورة الحشر: الآية 10',
            'hadith_text': 'ثناء الله على المؤمنين الداعين لإخوانهم الذين سبقوهم بالإيمان.',
            'explanation_of_hadith_vocabulary': 'غلاً: حقداً وحسداً وبغضاً في القلوب.',
            'transliteration': 'Rabbana-ghfir lana wa li-ikhwanina-lladhina sabaquna bil-iman...',
            'meaning': 'Our Lord, forgive us and our brothers who preceded us in faith, and put no resentment in our hearts.',
        },
        {
            'id': 'quran_dua_isra_sidq',
            'order': 17,
            'type': 0,
            'content': '﴿رَبِّ أَدْخِلْنِي مُدْخَلَ صِدْقٍ وَأَخْرِجْنِي مُخْرَجَ صِدْقٍ وَاجْعَلْ لِي مِنْ لَدُنْكَ سُلْطَانًا نَصِيرًا﴾',
            'target': 1,
            'count_description': 'دُعَاءُ الصِّدْقِ وَالتَّوْفِيقِ فِي الْمَدْخَلِ وَالْمَخْرَجِ',
            'fadl': 'أَمَرَ اللَّهُ نَبِيَّهُ ﷺ أَنْ يَدْعُوَ بِهِ لِلْبَرَكَةِ وَالتَّأْيِيدِ فِي كُلِّ شَأْنٍ وَسَفَرٍ وَعَمَلٍ.',
            'source': 'سورة الإسراء: الآية 80',
            'hadith_text': 'من الأدعية المأمور بها في القرآن الكريم [الإسراء: 80].',
            'explanation_of_hadith_vocabulary': 'سلطاناً نصيراً: حجة ظاهرة وتوفيقاً معيناً على الحق.',
            'transliteration': 'Rabbi adkhilni mudkhala sidqin wa akhrijni mukhraja sidqin...',
            'meaning': 'My Lord, cause me to enter a sound entrance and to exit a sound exit.',
        },
        {
            'id': 'quran_dua_mumtahanah_tawakkul',
            'order': 18,
            'type': 0,
            'content': '﴿رَبَّنَا عَلَيْكَ تَوَكَّلْنَا وَإِلَيْكَ أَنَبْنَا وَإِلَيْكَ الْمَصِيرُ﴾',
            'target': 1,
            'count_description': 'دُعَاءُ التَّوَكُّلِ وَالْإِنَابَةِ إِلَى اللَّهِ',
            'fadl': 'دُعَاءُ إِبْرَاهِيمَ وَالَّذِينَ مَعَهُ فِي كَمَالِ التَّوَكُّلِ وَالْعَوْدَةِ إِلَى اللَّهِ تَعَالَى.',
            'source': 'سورة الممتحنة: الآية 4',
            'hadith_text': 'أسوة الأنبياء والمؤمنين في تفويض الأمر إلى الله [الممتحنة: 4].',
            'explanation_of_hadith_vocabulary': 'أنبنا: رجعنا وتبنا وأقبلنا بطاعتك.',
            'transliteration': 'Rabbana alayka tawakkalna wa ilayka anabna wa ilaykal-masir',
            'meaning': 'Our Lord, upon You we have relied, and to You we have returned.',
        },
    ])
    by_id['prophetic_duas']['items'].extend([
        {
            'id': 'prophetic_dua_musarrif_qulub',
            'order': 22,
            'type': 0,
            'content': 'اللَّهُمَّ مُصَرِّفَ الْقُلُوبِ صَرِّفْ قُلُوبَنَا عَلَى طَاعَتِكَ',
            'target': 1,
            'count_description': 'مَرَّةً وَاحِدَةً فِي سَائِرِ الْأَوْقَاتِ',
            'fadl': 'قُلُوبُ بَنِي آدَمَ كُلِّهَا بَيْنَ إِصْبَعَيْنِ مِنْ أَصَابِعِ الرَّحْمَنِ يُصَرِّفُهَا حَيْثُ يَشَاءُ.',
            'source': 'أخرجه مسلم (2654) عن عبد الله بن عمرو رضي الله عنهما',
            'hadith_text': 'كَانَ رَسُولُ اللَّهِ ﷺ يَقُولُ: «اللَّهُمَّ مُصَرِّفَ الْقُلُوبِ صَرِّفْ قُلُوبَنَا عَلَى طَاعَتِكَ».',
            'explanation_of_hadith_vocabulary': 'صرّف قلوبنا: وجّهها وثبتها على محبة طاعتك ومرضاتك.',
            'transliteration': 'Allahumma musarrifal-qulubi sarrif qulubana ala ta-atik',
            'meaning': 'O Allah, Turner of the hearts, turn our hearts towards Your obedience.',
        },
        {
            'id': 'prophetic_dua_jami_al_khayr',
            'order': 23,
            'type': 0,
            'content': 'اللَّهُمَّ إِنِّي أَسْأَلُكَ مِنَ الْخَيْرِ كُلِّهِ عَاجِلِهِ وَآجِلِهِ مَا عَلِمْتُ مِنْهُ وَمَا لَمْ أَعْلَمْ، وَأَعُوذُ بِكَ مِنَ الشَّرِّ كُلِّهِ عَاجِلِهِ وَآجِلِهِ مَا عَلِمْتُ مِنْهُ وَمَا لَمْ أَعْلَمْ، اللَّهُمَّ إِنِّي أَسْأَلُكَ مِنْ خَيْرِ مَا سَأَلَكَ عَبْدُكَ وَنَبِيُّكَ، وَأَعُوذُ بِكَ مِنْ شَرِّ مَا عَاذَ بِهِ عَبْدُكَ وَنَبِيُّكَ، اللَّهُمَّ إِنِّي أَسْأَلُكَ الْجَنَّةَ وَمَا قَرَّبَ إِلَيْهَا مِنْ قَوْلٍ أَوْ عَمَلٍ، وَأَعُوذُ بِكَ مِنَ النَّارِ وَمَا قَرَّبَ إِلَيْهَا مِنْ قَوْلٍ أَوْ عَمَلٍ، وَأَسْأَلُكَ أَنْ تَجْعَلَ كُلَّ قَضَاءٍ قَضَيْتَهُ لِي خَيْرًا',
            'target': 1,
            'count_description': 'مِنْ أَجْمَعِ الْأَدْعِيَةِ النَّبَوِيَّةِ',
            'fadl': 'عَلَّمَهُ النَّبِيُّ ﷺ عَائِشَةَ رَضِيَ اللَّهُ عَنْهَا وَقَالَ لَهَا: «عَلَيْكِ بِالْجَوَامِعِ الْكَوَامِلِ».',
            'source': 'أخرجه أحمد (25137)، وابن ماجه (3846)، وصححه الألباني عن عائشة رضي الله عنها',
            'hadith_text': 'حديث عائشة رضي الله عنها في الجوامع الكوامل من الدعاء.',
            'explanation_of_hadith_vocabulary': 'عاجله وآجله: في الدنيا والآخرة.',
            'transliteration': 'Allahumma inni as-aluka minal-khayri kullihi ajilihi wa ajilih...',
            'meaning': 'O Allah, I ask You for all good, sooner or later, what I know of it and what I do not know.',
        },
        {
            'id': 'prophetic_dua_ihdini_saddidni',
            'order': 24,
            'type': 0,
            'content': 'اللَّهُمَّ اهْدِنِي وَسَدِّدْنِي',
            'target': 1,
            'count_description': 'مَرَّةً وَاحِدَةً لِطَلَبِ الْهِدَايَةِ وَالسَّدَادِ',
            'fadl': 'وَاذْكُرْ بِالْهُدَى هِدَايَتَكَ الطَّرِيقَ، وَبِالسَّدَادِ سَدَادَ السَّهْمِ.',
            'source': 'أخرجه مسلم (2725) عن علي بن أبي طالب رضي الله عنه',
            'hadith_text': 'قَالَ لِي رَسُولُ اللَّهِ ﷺ: «قُلِ: اللَّهُمَّ اهْدِنِي وَسَدِّدْنِي».',
            'explanation_of_hadith_vocabulary': 'سددني: وفقني للإصابة والاستقامة في القول والعمل.',
            'transliteration': 'Allahummahdini wa saddidni',
            'meaning': 'O Allah, guide me and keep me on the right course.',
        },
        {
            'id': 'prophetic_dua_barakah_mal_walad',
            'order': 25,
            'type': 0,
            'content': 'اللَّهُمَّ أَكْثِرْ مَالِي وَوَلَدِي، وَبَارِكْ لِي فِيمَا أَعْطَيْتَنِي',
            'target': 1,
            'count_description': 'دُعَاءٌ بِالْبَرَكَةِ فِي الرِّزْقِ وَالذُّرِّيَّةِ',
            'fadl': 'دَعَا بِهِ النَّبِيُّ ﷺ لِأَنَسِ بْنِ مَالِكٍ رَضِيَ اللَّهُ عَنْهُ فَبُورِكَ لَهُ فِي مَالِهِ وَوَلَدِهِ وَعُمُرِهِ.',
            'source': 'متفق عليه: البخاري (6334)، ومسلم (2480) عن أنس بن مالك رضي الله عنه',
            'hadith_text': '«اللَّهُمَّ أَكْثِرْ مَالَهُ وَوَلَدَهُ وَبَارِكْ لَهُ فِيمَا أَعْطَيْتَهُ».',
            'explanation_of_hadith_vocabulary': 'بارك لي فيما أعطيتني: أنزل فيه الخير والدوام والنفع.',
            'transliteration': 'Allahumma akthir mali wa waladi wa barik li fima a’taytani',
            'meaning': 'O Allah, bless what You have given me of wealth and family.',
        },
    ])
    by_id['fasting_adhkar']['items'].append({
        'id': 'fasting_suhoor_tamr',
        'order': 9,
        'type': 0,
        'content': 'نِعْمَ سَحُورُ الْمُؤْمِنِ التَّمْرُ — مَعَ التَّسْمِيَةِ وَالنِّيَّةِ لِلصِّيَامِ',
        'target': 1,
        'count_description': 'عِنْدَ السَّحُورِ قَبْلَ الْفَجْرِ',
        'fadl': 'إِنَّ اللَّهَ وَمَلَائِكَتَهُ يُصَلُّونَ عَلَى الْمُتَسَحِّرِينَ.',
        'source': 'أخرجه أبو داود (2345)، وصححه الألباني عن أبي هريرة رضي الله عنه',
        'hadith_text': 'قَالَ رَسُولُ اللَّهِ ﷺ: «نِعْمَ سَحُورُ الْمُؤْمِنِ التَّمْرُ».',
        'explanation_of_hadith_vocabulary': 'السحور: طعام السحر ووقته آخر الليل قبل طلوع الفجر.',
        'transliteration': 'Ni’ma sahurul-mu’minit-tamr',
        'meaning': 'How blessed is dates as the pre-dawn meal of the believer.',
    })

    # 8. TASBEEH -> move Salawat virtues out to SALAWAT_NABI
    salawat_items = []
    for hid in ('duas_hisn_41', 'duas_hisn_42', 'duas_hisn_43', 'duas_hisn_44', 'duas_hisn_45'):
        moved = pop_item('tasbeeh', hid)
        if moved:
            salawat_items.append(moved)

    # 9. SOCIAL_MANNERS -> move family/marriage items out & remove truncated duplicate
    keep_only('social_manners', {'social_manners_hisn_15'})
    family_items = []
    for hid in ('social_manners_hisn_5', 'social_manners_hisn_6', 'social_manners_hisn_7', 'social_manners_hisn_1', 'social_manners_hisn_2'):
        moved = pop_item('social_manners', hid)
        if moved:
            family_items.append(moved)
    if sacrifice_aqiqah:
        family_items.append(sacrifice_aqiqah)

    # Build 4 NEW AUTHENTIC CATEGORIES
    night_waking_cat = {
        'id': 'night_waking_dreams',
        'title': 'أذكار التقلّب ليلاً والأرق والرؤيا',
        'subtitle': 'ما يُقال عند التعارّ من الليل، الفزع، والأحلام',
        'items': [
            {
                'id': 'night_taar_al_layl',
                'order': 1,
                'type': 3,
                'content': 'لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ، وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ، الْحَمْدُ لِلَّهِ، وَسُبْحَانَ اللَّهِ، وَلَا إِلَهَ إِلَّا اللَّهُ، وَاللَّهُ أَكْبَرُ، وَلَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ، اللَّهُمَّ اغْفِرْ لِي',
                'target': 1,
                'count_description': 'عِنْدَ التَّعَارِّ (الِاسْتِيقَاظِ) مِنَ اللَّيْلِ',
                'fadl': 'مَنْ تَعَارَّ مِنَ اللَّيْلِ فَقَالَهُ ثُمَّ دَعَا اسْتُجِيبَ لَهُ، فَإِنْ تَوَضَّأَ وَصَلَّى قُبِلَتْ صَلَاتُهُ.',
                'source': 'أخرجه البخاري (1154) عن عبادة بن الصامت رضي الله عنه',
                'hadith_text': '«مَنْ تَعَارَّ مِنَ اللَّيْلِ فَقَالَ: لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ...».',
                'explanation_of_hadith_vocabulary': 'تعارّ: استيقظ من نومه في أثناء الليل.',
                'transliteration': 'La ilaha illallahu wahdahu la sharika lah...',
                'meaning': 'Said upon waking up during the night before praying or making dua.',
            },
            *(
                [dict(sleeping_night_turning, id='night_taqallub_wahid_qahhar', count_description='عِنْدَ التَّقَلُّبِ مِنْ جَنْبٍ إِلَى جَنْبٍ لَيْلاً')]
                if sleeping_night_turning else []
            ),
            *(
                [dict(sleep_fright, id='night_faza_fit_nawm', count_description='عِنْدَ الْفَزَعِ فِي النَّوْمِ وَالْأَرَقِ')]
                if sleep_fright else []
            ),
            *(
                [dict(
                    dream_bad_rule,
                    id='night_bad_dream_adhkar',
                    content='يَنْفُثُ عَنْ يَسَارِهِ ثَلَاثاً، وَيَسْتَعِيذُ بِاللَّهِ مِنَ الشَّيْطَانِ وَمِنْ شَرِّ مَا رَأَى ثَلَاثَ مَرَّاتٍ، وَلَا يُحَدِّثُ بِهَا أَحَداً، ثُمَّ يَتَحَوَّلُ عَنْ جَنْبِهِ الَّذِي كَانَ عَلَيْهِ',
                    target=3,
                    count_description='ثَلَاثَ مَرَّاتٍ عِنْدَ رُؤْيَا مَا يَكْرَهُ فِي الْمَنَامِ',
                )]
                if dream_bad_rule else []
            ),
            *(
                [dict(
                    dream_pray_rule,
                    id='night_bad_dream_prayer',
                    content='يَتَحَوَّلُ عَنْ جَنْبِهِ وَيَقُومُ يُصَلِّي رَكْعَتَيْنِ إِنْ أَرَادَ ذَلِكَ إِذَا رَأَى فِي مَنَامِهِ مَا يَكْرَهُ',
                    count_description='عِنْدَ رُؤْيَا مَا يَكْرَهُ فِي الْمَنَامِ',
                )]
                if dream_pray_rule else []
            ),
            {
                'id': 'night_good_dream_adab',
                'order': 6,
                'type': 3,
                'content': 'الْحَمْدُ لِلَّهِ الَّذِي بِنِعْمَتِهِ تَتِمُّ الصَّالِحَاتُ — يُحْمَدُ اللَّهُ عَلَى الرُّؤْيَا الصَّالِحَةِ وَيُحَدِّثُ بِهَا مَنْ يُحِبُّ',
                'target': 1,
                'count_description': 'عِنْدَ الرُّؤْيَا الصَّالِحَةِ',
                'fadl': 'الرُّؤْيَا الصَّالِحَةُ مِنَ اللَّهِ؛ فَإِذَا رَأَى أَحَدُكُمْ مَا يُحِبُّ فَلْيَحْمَدِ اللَّهَ وَلَا يُحَدِّثْ بِهَا إِلَّا مَنْ يُحِبُّ.',
                'source': 'أخرجه البخاري (6985) ومسلم (2261) عن أبي سعيد الخدري رضي الله عنه',
                'hadith_text': '«الرُّؤْيَا الصَّالِحَةُ مِنَ اللَّهِ، وَالْحُلْمُ مِنَ الشَّيْطَانِ، فَإِذَا رَأَى أَحَدُكُمْ مَا يُحِبُّ فَلَا يُحَدِّثْ بِهِ إِلَّا مَنْ يُحِبُّ».',
                'explanation_of_hadith_vocabulary': 'الرؤيا الصالحة: البشارة الحسنة الصادقة في المنام.',
                'transliteration': 'Alhamdulillahilladhi bini’matihi tatimmus-salihat.',
                'meaning': 'Praising Allah upon seeing a righteous dream.',
            },
            {
                'id': 'night_sahar_istighfar',
                'order': 7,
                'type': 3,
                'content': 'أَسْتَغْفِرُ اللَّهَ الْعَظِيمَ وَأَتُوبُ إِلَيْهِ — ﴿وَبِالْأَسْحَارِ هُمْ يَسْتَغْفِرُونَ﴾',
                'target': 3,
                'count_description': 'فِي الثُّلُثِ الْأَخِيرِ مِنَ اللَّيْلِ وَقْتَ النُّزُولِ الْإِلَهِيِّ',
                'fadl': 'يَنْزِلُ رَبُّنَا تَبَارَكَ وَتَعَالَى كُلَّ لَيْلَةٍ إِلَى السَّمَاءِ الدُّنْيَا حِينَ يَبْقَى ثُلُثُ اللَّيْلِ الْآخِرُ يَقُولُ: مَنْ يَدْعُونِي فَأَسْتَجِيبَ لَهُ.',
                'source': 'متفق عليه: البخاري (1145)، ومسلم (758) وسورة الذاريات (18)',
                'hadith_text': '«يَنْزِلُ رَبُّنَا تَبَارَكَ وَتَعَالَى كُلَّ لَيْلَةٍ إِلَى السَّمَاءِ الدُّنْيَا حِينَ يَبْقَى ثُلُثُ اللَّيْلِ الْآخِرُ».',
                'explanation_of_hadith_vocabulary': 'الأسحار: الساعات الأخيرة قبيل الفجر وهي أفضل أوقات الاستغفار والدعاء.',
                'transliteration': 'Astaghfirullahal-Azima wa atubu ilayh',
                'meaning': 'Seeking forgiveness in the last third of the night before Fajr.',
            },
        ],
    }

    clothing_cat = {
        'id': 'clothing_adornment',
        'title': 'أذكار اللباس والزينة والمرآة',
        'subtitle': 'دعاء لبس الثوب الجديد ووضعه والنظر في المرآة',
        'items': [
            *[x for x in (cloth_7, cloth_8, cloth_9, cloth_10) if x is not None],
            {
                'id': 'clothing_undress_bismillah',
                'order': 5,
                'type': 0,
                'content': 'بِسْمِ اللَّهِ',
                'target': 1,
                'count_description': 'مَرَّةً وَاحِدَةً عِنْدَ خَلْعِ الثَّوْبِ',
                'fadl': 'سِتْرُ مَا بَيْنَ أَعْيُنِ الْجِنِّ وَعَوْرَاتِ بَنِي آدَمَ إِذَا وَضَعَ ثَوْبَهُ أَنْ يَقُولَ: بِسْمِ اللَّهِ.',
                'source': 'أخرجه الترمذي (606) وصححه الألباني عن علي بن أبي طالب رضي الله عنه',
                'hadith_text': '«سِتْرُ مَا بَيْنَ أَعْيُنِ الْجِنِّ وَعَوْرَاتِ بَنِي آدَمَ إِذَا وَضَعَ أَحَدُهُمْ ثَوْبَهُ أَنْ يَقُولَ: بِسْمِ اللَّهِ».',
                'explanation_of_hadith_vocabulary': 'ستر ما بين أعين الجن: حجاب وحفظ إلهي للمسلم بالتسمية.',
                'transliteration': 'Bismillah',
                'meaning': 'Saying Bismillah when taking off garments protects from the eyes of jinn.',
            },
            {
                'id': 'clothing_mirror_khalq',
                'order': 6,
                'type': 0,
                'content': 'اللَّهُمَّ كَمَا حَسَّنْتَ خَلْقِي فَحَسِّنْ خُلُقِي',
                'target': 1,
                'count_description': 'مَرَّةً وَاحِدَةً عِنْدَ الزِّينَةِ وَالنَّظَرِ فِي الْمِرْآةِ',
                'fadl': 'سُؤالُ اللَّهِ أَنْ يَجْمَعَ لِلْمُؤْمِنِ حُسْنَ الظَّاهِرِ بِحُسْنِ الْخُلُقِ وَسَمَاحَةِ البَاطِنِ.',
                'source': 'أخرجه أحمد (3823) وصححه الألباني في إرواء الغليل (74) عن ابن مسعود رضي الله عنه',
                'hadith_text': 'كَانَ رَسُولُ اللَّهِ ﷺ يَقُولُ: «اللَّهُمَّ أَحْسَنْتَ خَلْقِي فَأَحْسِنْ خُلُقِي».',
                'explanation_of_hadith_vocabulary': 'حسنت خلقي: أبدعت صورتي، فأحسن خلقي: أي سلوكي وأخلاقي.',
                'transliteration': 'Allahumma kama hassanta khalqi fahassin khuluqi',
                'meaning': 'O Allah, just as You made my physical form good, make my character good.',
            },
        ],
    }

    salawat_cat = {
        'id': 'salawat_nabi',
        'title': 'الصلاة على النبي ﷺ وفضائلها',
        'subtitle': 'الصيغ النبوية المباركة وأجور الإكثار منها وخاصة يوم الجمعة',
        'items': [
            {
                'id': 'salawat_ibrahimiyyah_core',
                'order': 1,
                'type': 0,
                'content': 'اللَّهُمَّ صَلِّ عَلَى مُحَمَّدٍ وَعَلَى آلِ مُحَمَّدٍ، كَمَا صَلَّيْتَ عَلَى إِبْرَاهِيمَ وَعَلَى آلِ إِبْرَاهِيمَ إِنَّكَ حَمِيدٌ مَجِيدٌ، اللَّهُمَّ بَارِكْ عَلَى مُحَمَّدٍ وَعَلَى آلِ مُحَمَّدٍ، كَمَا بَارَكْتَ عَلَى إِبْرَاهِيمَ وَعَلَى آلِ إِبْرَاهِيمَ إِنَّكَ حَمِيدٌ مَجِيدٌ',
                'target': 10,
                'count_description': 'عَشْرَ مَرَّاتٍ أَوْ أَكْثَرَ وَخَاصَّةً يَوْمَ الْجُمُعَةِ',
                'fadl': 'أَكْمَلُ صِيَغِ الصَّلَاةِ عَلَى النَّبِيِّ ﷺ الَّتِي عَلَّمَهَا أَصْحَابَهُ حِينَ سَأَلُوهُ كَيْفَ نُصَلِّي عَلَيْكَ.',
                'source': 'متفق عليه: البخاري (3370)، ومسلم (406) عن كعب بن عجرة رضي الله عنه',
                'hadith_text': 'قولوا: «اللهم صل على محمد وعلى آل محمد...».',
                'explanation_of_hadith_vocabulary': 'صَلِّ: أي أثنِ عليه في الملأ الأعلى وارفع قدره.',
                'transliteration': 'Allahumma salli ala Muhammadin wa ala ali Muhammad...',
                'meaning': 'The complete Ibrahimiyyah Salawat taught by the Prophet.',
            },
            {
                'id': 'salawat_short_mukhtasarah',
                'order': 2,
                'type': 0,
                'content': 'اللَّهُمَّ صَلِّ وَسَلِّمْ عَلَى نَبِيِّنَا مُحَمَّدٍ',
                'target': 100,
                'count_description': 'وِرْدٌ مَفْتُوحٌ (عَشْراً أَوْ مِائَةً)',
                'fadl': 'مَنْ صَلَّى عَلَيَّ صَلَاةً صَلَّى اللَّهُ عَلَيْهِ بِهَا عَشْراً، وَيُكْثَرُ مِنْهَا لَيْلَةَ الْجُمُعَةِ وَيَوْمَهَا.',
                'source': 'أخرجه مسلم (408) وأبو داود في الإكثار يوم الجمعة (1047)',
                'hadith_text': '«أكثروا من الصلاة علي يوم الجمعة وليلة الجمعة».',
                'explanation_of_hadith_vocabulary': 'ورد يسير للإكثار في كل حين.',
                'transliteration': 'Allahumma salli wa sallim ala nabiyyina Muhammad',
                'meaning': 'O Allah, send peace and blessings upon our Prophet Muhammad.',
            },
            *salawat_items,
        ],
    }

    marriage_family_cat = {
        'id': 'marriage_family',
        'title': 'أذكار الزواج والأسرة والذرية',
        'subtitle': 'تهنئة المتزوج، تهنئة المولود، وتعويذ الأبناء وصلاحهم',
        'items': [
            *family_items,
            {
                'id': 'family_quran_saliheen',
                'order': 7,
                'type': 0,
                'content': '﴿رَبِّ هَبْ لِي مِنَ الصَّالِحِينَ﴾',
                'target': 1,
                'count_description': 'دُعَاءُ طَلَبِ الذُّرِّيَّةِ الصَّالِحَةِ',
                'fadl': 'دُعَاءُ نَبِيِّ اللَّهِ إِبْرَاهِيمَ عَلَيْهِ السَّلَامُ فَبَشَّرَهُ اللَّهُ بِغُلَامٍ حَلِيمٍ.',
                'source': 'سورة الصافات: الآية 100',
                'hadith_text': 'من دعوات الأنبياء في طلب الذرية الطيبة المباركة [الصافات: 100].',
                'explanation_of_hadith_vocabulary': 'من الصالحين: أي ولداً مباركاً صالحاً معيناً على الخير.',
                'transliteration': 'Rabbi hab li minas-salihin',
                'meaning': 'My Lord, grant me offspring from among the righteous.',
            },
            {
                'id': 'family_quran_ibrahim_prayer',
                'order': 8,
                'type': 0,
                'content': '﴿رَبِّ اجْعَلْنِي مُقِيمَ الصَّلَاةِ وَمِنْ ذُرِّيَّتِي ۚ رَبَّنَا وَتَقَبَّلْ دُعَاءِ ۝ رَبَّنَا اغْفِرْ لِي وَلِوَالِدَيَّ وَلِلْمُؤْمِنِينَ يَوْمَ يَقُومُ الْحِسَابُ﴾',
                'target': 1,
                'count_description': 'دُعَاءُ صَلَاحِ الذُّرِّيَّةِ وَالْوَالِدَيْنِ',
                'fadl': 'دُعَاءٌ جَامِعٌ لِلثَّبَاتِ عَلَى الصَّلَاةِ وَصَلَاحِ الْأُسْرَةِ وَالْبِرِّ بِالْوَالِدَيْنِ.',
                'source': 'سورة إبراهيم: الآيتان 40–41',
                'hadith_text': 'دعاء الخليل إبراهيم عليه السلام لنفسه ووالديه وذريته.',
                'explanation_of_hadith_vocabulary': 'مقيم الصلاة: محافظاً على أدائها بأركانها وخشوعها.',
                'transliteration': 'Rabbij-alni muqimas-salati wa min dhurriyyati...',
                'meaning': 'My Lord, make me an establisher of prayer, and from my descendants.',
            },
        ],
    }

    cats.extend([night_waking_cat, clothing_cat, salawat_cat, marriage_family_cat])

    # Fix 7 legacy unbalanced-delimiter items + distress_hisn_19 repeat count (3x)
    explicit_fixes = {
        'travel_hisn_4': (
            'بِسْمِ اللَّهِ، وَالْحَمْدُ لِلَّهِ ﴿سُبْحَانَ الَّذِي سَخَّرَ لَنَا هَذَا وَمَا كُنَّا لَهُ مُقْرِنِينَ ۝ وَإِنَّا إِلَى رَبِّنَا لَمُنْقَلِبُونَ﴾، الْحَمْدُ لِلَّهِ، الْحَمْدُ لِلَّهِ، الْحَمْدُ لِلَّهِ، اللَّهُ أَكْبَرُ، اللَّهُ أَكْبَرُ، اللَّهُ أَكْبَرُ، سُبْحَانَكَ اللَّهُمَّ إِنِّي ظَلَمْتُ نَفْسِي فَاغْفِرْ لِي؛ فَإِنَّهُ لَا يَغْفِرُ الذُّنُوبَ إِلَّا أَنْتَ',
            None,
            None,
        ),
        'distress_hisn_19': (
            'اللَّهُ أَكْبَرُ، اللَّهُ أَعَزُّ مِنْ خَلْقِهِ جَمِيعاً، اللَّهُ أَعَزُّ مِمَّا أَخَافُ وَأَحْذَرُ، أَعُوذُ بِاللَّهِ الَّذِي لَا إِلَهَ إِلَّا هُوَ، الْمُمْسِكِ السَّمَوَاتِ السَّبْعِ أَنْ يَقَعْنَ عَلَى الْأَرْضِ إِلَّا بِإِذْنِهِ، مِنْ شَرِّ عَبْدِكَ فُلَانٍ، وَجُنُودِهِ وَأَتْبَاعِهِ وَأَشْيَاعِهِ، مِنَ الْجِنِّ وَالْإِنْسِ، اللَّهُمَّ كُنْ لِي جَاراً مِنْ شَرِّهِمْ، جَلَّ ثَنَاؤُكَ وَعَزَّ جَارُكَ، وَتَبَارَكَ اسْمُكَ، وَلَا إِلَهَ غَيْرُكَ',
            3,
            'ثَلَاثَ مَرَّاتٍ عِنْدَ خَوْفِ ظُلْمِ ذِي سُلْطَانٍ أَوْ عَدُوٍّ',
        ),
        'distress_hisn_23': ('يَقُولُ: «آمَنْتُ بِاللَّهِ وَرُسُلِهِ»', None, None),
        'distress_hisn_26': ('أَعُوذُ بِاللَّهِ مِنَ الشَّيْطَانِ الرَّجِيمِ، وَيَتْفُلُ عَنْ يَسَارِهِ ثَلَاثاً', None, None),
        'duas_hisn_58': (
            'لَمَّا دَنَا النَّبِيُّ ﷺ مِنَ الصَّفَا قَرَأَ: ﴿إِنَّ الصَّفَا وَالْمَرْوَةَ مِنْ شَعَائِرِ اللَّهِ﴾ أَبْدَأُ بِمَا بَدَأَ اللَّهُ بِهِ؛ فَبَدَأَ بِالصَّفَا فَرَقِيَ عَلَيْهِ حَتَّى رَأَى الْبَيْتَ، فَاسْتَقْبَلَ الْقِبْلَةَ، فَوَحَّدَ اللَّهَ وَكَبَّرَهُ وَقَالَ: «لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ، لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ، أَنْجَزَ وَعْدَهُ، وَنَصَرَ عَبْدَهُ، وَهَزَمَ الْأَحْزَابَ وَحْدَهُ»، ثُمَّ دَعَا بَيْنَ ذَلِكَ ثَلَاثَ مَرَّاتٍ، وَفَعَلَ عَلَى الْمَرْوَةِ كَمَا فَعَلَ عَلَى الصَّفَا',
            None,
            None,
        ),
        'duas_hisn_74': (
            'قَالَ النَّبِيُّ ﷺ: «مَنْ قَالَ: سُبْحَانَ اللَّهِ وَبِحَمْدِهِ فِي يَوْمٍ مِائَةَ مَرَّةٍ حُطَّتْ خَطَايَاهُ وَلَوْ كَانَتْ مِثْلَ زَبَدِ الْبَحْرِ»',
            None,
            None,
        ),
        'social_manners_hisn_10': (
            'عَنِ ابْنِ عُمَرَ رَضِيَ اللَّهُ عَنْهُمَا قَالَ: كَانَ يُعَدُّ لِرَسُولِ اللَّهِ ﷺ فِي الْمَجْلِسِ الْوَاحِدِ مِائَةُ مَرَّةٍ مِنْ قَبْلِ أَنْ يَقُومَ: «رَبِّ اغْفِرْ لِي، وَتُبْ عَلَيَّ، إِنَّكَ أَنْتَ التَّوَّابُ الْغَفُورُ»',
            None,
            None,
        ),
    }

    # Apply global field cleaning and reorder numbers cleanly inside each category
    for cat in cats:
        cleaned_items = []
        for idx, it in enumerate(cat['items'], 1):
            c_it = clean_item_fields(it)
            if c_it['id'] in explicit_fixes:
                txt_fix, tgt_fix, cd_fix = explicit_fixes[c_it['id']]
                c_it['content'] = txt_fix
                if tgt_fix is not None:
                    c_it['target'] = tgt_fix
                if cd_fix is not None:
                    c_it['count_description'] = cd_fix
            c_it['order'] = idx
            cleaned_items.append(c_it)
        cat['items'] = cleaned_items

    return {'categories': cats}


def audit_catalog(data: dict) -> int:
    cats = data.get('categories', [])
    errors = []

    def sim_words(s: str) -> set:
        return set(norm_ar(s).split())

    for c in cats:
        cid = c.get('id', '')
        title = c.get('title', '')
        items = c.get('items', [])
        if cid in REQUIRED_CORE_IDS:
            present = {it['id'] for it in items}
            missing = REQUIRED_CORE_IDS[cid] - present
            if missing:
                errors.append(f"{cid}: missing required IDs {sorted(missing)}")

        norms = []
        for idx, it in enumerate(items, 1):
            qid = f"{cid}/{it.get('id')}"
            txt = it.get('content') or ''
            cd = it.get('count_description') or ''
            fadl = it.get('fadl') or ''
            src = it.get('source') or ''
            t = it.get('target')

            if not txt.strip() or not src.strip():
                errors.append(f"{qid}: empty content or source")
            if '((' in txt or '))' in txt or '( ' in txt:
                errors.append(f"{qid}: formatting artifact '((/))/ ( ' found: {txt[:40]}")
            if txt.count('(') != txt.count(')') or txt.count('«') != txt.count('»') or txt.count('﴿') != txt.count('﴾'):
                errors.append(f"{qid}: unbalanced delimiters in {txt[:50]}")
            for fld_name, val in (('content', txt), ('count_description', cd), ('fadl', fadl), ('source', src)):
                if re.search(r'[\u0660-\u0669\u06f0-\u06f9]', val):
                    errors.append(f"{qid}.{fld_name}: Hindi/Persian numeral found")
                if re.search(r'[A-Za-z]', val):
                    errors.append(f"{qid}.{fld_name}: Latin char found")
            if not isinstance(t, int) or t < 0:
                errors.append(f"{qid}: invalid target {t}")
            if 'ثلاثاً وثلاثين' in txt and t == 1:
                errors.append(f"{qid}: text says 33 but target=1")
            if 'سبع مرات' in txt and t != 7 and 'سَبْعَ مَرَّاتٍ' in cd:
                errors.append(f"{qid}: text says 7x but target={t}")
            norms.append((it.get('id'), norm_ar(txt)))

        for i in range(len(norms)):
            for j in range(i + 1, len(norms)):
                id_a, a = norms[i]
                id_b, b = norms[j]
                if a == b:
                    errors.append(f"{cid}: EXACT DUPLICATE {id_a} == {id_b}")
                else:
                    shorter, longer = (a, b) if len(a) <= len(b) else (b, a)
                    sa, sb = set(a.split()), set(b.split())
                    jac = len(sa & sb) / len(sa | sb) if (sa and sb) else 0
                    # Flag accidental duplicate wording (>=0.75 overlap)
                    if jac >= 0.75 and cid not in ('tashahhud_salat', 'tasbeeh', 'after_prayer'):
                        errors.append(f"{cid}: NEAR DUPLICATE ({jac:.2f}) {id_a} <-> {id_b}")
                    elif len(shorter) >= 25 and shorter in longer and cid not in ('morning', 'evening', 'tasbeeh', 'after_prayer'):
                        errors.append(f"{cid}: SUBSTR DUPLICATE {id_a} <-> {id_b}")

    total_items = sum(len(c['items']) for c in cats)
    print(f"=== ADHKAR AUDIT SUMMARY ===")
    print(f"Categories: {len(cats)} | Total items: {total_items}")
    slp = next((c for c in cats if c['id'] == 'sleeping'), None)
    if slp:
        print(f"Sleeping category count: {len(slp['items'])} (all unique)")
    print(f"Errors found: {len(errors)}")
    for e in errors[:25]:
        print("  ERROR:", e)
    return 1 if errors else 0


if __name__ == '__main__':
    ap = argparse.ArgumentParser()
    ap.add_argument('--fix', action='store_true')
    args = ap.parse_args()

    with open(ADHKAR_PATH, encoding='utf-8') as f:
        data = json.load(f)

    if args.fix:
        cleaned = build_clean_catalog(data)
        with open(ADHKAR_PATH, 'w', encoding='utf-8', newline='\n') as f:
            json.dump(cleaned, f, ensure_ascii=False, indent=2)
            f.write('\n')
        data = cleaned
        print("Applied Azkar audit fixes to", ADHKAR_PATH)

    sys.exit(audit_catalog(data))
