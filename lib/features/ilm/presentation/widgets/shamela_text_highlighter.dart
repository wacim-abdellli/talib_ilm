import 'package:flutter/material.dart';

import '../../../../app/theme/app_ui.dart';

/// Intelligent scholarly text formatting, titling, and multi-tier syntax coloring
/// for classical Islamic books, mutun, hadith collections, and commentaries.
class ShamelaTextHighlighter {
  static const String _arLetters = r'[ء-يآأإؤئىة\u0640-\u065F\u0670\u0671]';
  static const String _d = r'[\u064B-\u065F\u0670]*';

  // ── 1. Quranic Verses & Divine Speech (﴿...﴾, {...}, Basmalah, قال تعالى:) ──
  static const String _divinePattern =
      '(?:﴿[^﴾\\n\\r]+﴾|\\{[^}\\n\\r]+\\}|(?:^|\\n)\\s*(?:بِسْمِ\\s+اللَّهِ\\s+الرَّحْمَنِ\\s+الرَّحِيمِ|بسم\\s+الله\\s+الرحمن\\s+الرحيم)|(?:(?<!'
      '$_arLetters'
      r')(?:(?:كـ?مَا|كـ?ما)\s+)?(?:وَ|و|فَ|ف)?(?:قَالَ|قال|قَوْلُهُ|قوله|لِقَوْلِهِ|لقوله|كَقَوْلِهِ|كقوله)\s+(?:اللَّهُ\s+|الله\s+)?(?:تَعَالَى|تعالى|عَزَّ\s+وَجَلَّ|عز\s+وجل|جَلَّ\s+وَعَلَا|جل\s+وعلا):?(?!'
      '$_arLetters'
      r')))';

  // ── 2. Prophetic Hadiths, Takhrij & Citations («...», "...", قال رسول الله ﷺ) ──
  static const String _hadithPattern =
      '(?:«[^»\\n\\r]+»|"[^"\\n\\r]+"|(?:(?<!'
      '$_arLetters'
      r')(?:وَ|و|فَ|ف)?(?:قَالَ|قال)\s+(?:رَسُولُ|رسول|النَّبِيُّ|النبي)\s+(?:اللَّهِ|الله)\s*(?:ﷺ|\(ﷺ\)|صلى\s+الله\s+عليه\s+وسلم)?\s*:?(?!'
      '$_arLetters'
      r'))|(?:(?<!'
      '$_arLetters'
      r')(?:وَ|و|فَ|ف)?(?:عَنِ?|عن)\s+(?:النَّبِيِّ|النبي|رَسُولِ|رسول)\s+(?:اللَّهِ|الله)\s*(?:ﷺ|\(ﷺ\)|صلى\s+الله\s+عليه\s+وسلم)?\s*(?:أَنَّهُ|أنه)?\s*(?:قَالَ|قال):?(?!'
      '$_arLetters'
      r'))|(?:(?<!'
      '$_arLetters'
      r')(?:سَمِعْتُ|سمعت)\s+(?:رَسُولَ|رسول)\s+(?:اللَّهِ|الله)\s*(?:ﷺ|\(ﷺ\)|صلى\s+الله\s+عليه\s+وسلم)?\s*(?:يَقُولُ|يقول):?(?!'
      '$_arLetters'
      r'))|(?:(?<!'
      '$_arLetters'
      r')(?:رَوَاهُ|رواه|رَوَى|روى|أَخْرَجَهُ|أخرجه)\s+(?:البُخَارِيُّ|البخاري|مُسْلِمٌ|مسلم|أَحْمَدُ|أحمد|التِّرْمِذِيُّ|الترمذي|أَبُو\s+دَاوُدَ|أبو\s+داود|النَّسَائِيُّ|النسائي|ابْنُ\s+مَاجَهْ|ابن\s+ماجه|مَالِكٌ|مالك|الشَّيْخَانِ|الشيخان|مُتَّفَقٌ\s+عَلَيْهِ|متفق\s+عليه)(?!'
      '$_arLetters'
      r'))|(?:(?<!'
      '$_arLetters'
      r')(?:صَحِيحُ\s+البُخَارِيِّ|صحيح\s+البخاري|صَحِيحُ\s+مُسْلِمٍ|صحيح\s+مسلم|مُتَّفَقٌ\s+عَلَيْهِ|متفق\s+عليه)(?!'
      '$_arLetters'
      r')))';

  // ── 3. Prominent Line Headings (باب / فصل / كتاب / مسألة / الأدلة) ──
  // Note: Partial-tashkeel tolerant with strict word boundary; negative lookahead
  // ensures poetic verses with breaks (...) are never treated as headings.
  static const String _headingsPattern =
      '(?:(?:^|\\n)\\s*(?:(?:ا$_dل$_d)?(?:'
      'ب$_dا$_dب|ف$_dص$_dل|ك$_dت$_dا$_dب|م$_dس$_dأ$_dل$_dة|'
      'ف$_dر$_dع|ف$_dا$_dئ$_dد$_dة|ت$_dن$_dب$_dي$_dه|'
      'خ$_dا$_dت$_dم$_dة|م$_dق$_dد$_dم$_dة|ت$_dت$_dم$_dة|'
      'أ$_dص$_dل|ق$_dا$_dع$_dد$_dة|ض$_dا$_dب$_dط|'
      'م$_dب$_dح$_dث|م$_dط$_dل$_dب'
      ')$_d|ا$_dل$_dأ$_dد$_dل$_dة$_d\\s+ا$_dل$_d(?:ن$_dق$_dل$_dي$_dة|ع$_dق$_dل$_dي$_dة)$_d)'
      r'(?=\s|:|$)(?![^\n\r]*(?:\.{3,}|…|[·•]{2,}|\*{3,}))[^\n\r]{0,90}(?=\n|$))';

  // ── 4. Bracketed Section Titles / Chapter Headers [...] ──
  static const String _bracketedPattern = r'(\[[^\]\r\n]+\])';

  // ── 5. Matn Citations in Commentaries (قوله: ... / الشرح:) ──
  static const String _matnPattern =
      '(?:\\(قَوْلُهُ:?[^)]+\\)|\\(قوله:?[^)]+\\)|(?<!'
      '$_arLetters'
      r')(?:قَوْلُهُ:|قوله:|\(الشَّرْحُ:?[^)]+\)|\(الشرح:?[^)]+\)|الشَّرْحُ:|الشرح:|\(المَتْنُ:?[^)]+\)|\(المتن:?[^)]+\)|المَتْنُ:|المتن:|\(الأَصْلُ:?[^)]+\)|\(الأصل:?[^)]+\)|الأَصْلُ:|الأصل:)(?!'
      '$_arLetters'
      r'))';

  // ── 6. Scholarly Attribution & Fiqh Dialogues (قال المصنف / الشارح / قلنا) ──
  // Note: Strict boundaries prevent sub-word collisions (e.g., عقلتا, نقلت, ثقيل, عقلنا)
  static const String _scholarsPattern =
      '(?:(?:(?<!'
      '$_arLetters'
      r')(?:وَ|و|فَ|ف)?(?:قَالَ|قال)\s+(?:المُصَنِّفُ|المصنف|الشَّارِحُ|الشارح|الإِمَامُ|الإمام|الشَّيْخُ|الشيخ|الشَّافِعِيُّ|الشافعي|مَالِكٌ|مالك|أَحْمَدُ|أحمد|أَبُو\s+حَنِيفَةَ|أبو\s+حنيفة|ابْنُ\s+تَيْمِيَّةَ|ابن\s+تيمية|ابْنُ\s+القَيِّمِ|ابن\s+القيم|النَّوَوِيُّ|النووي|ابْنُ\s+حَجَرٍ|ابن\s+حجر|ابْنُ\s+كَثِيرٍ|ابن\s+كثير|القُرْطُبِيُّ|القرطبي|ابْنُ\s+رَجَبٍ|ابن\s+رجب|الذَّهَبِيُّ|الذهبي|الطَّبَرِيُّ|الطبري|السَّعْدِيُّ|السعدي|العُثَيْمِينُ|العثيمين|ابْنُ\s+بَازٍ|ابن\s+باز|الأَلْبَانِيُّ|الألباني|شَيْخُ\s+الإِسْلَامِ|شيخ\s+الإسلام|القَاضِي|القاضي)(?:\s+رَحِمَهُ\s+اللَّهُ|\s+رحمه\s+الله)?(?:\s+تَعَالَى|\s+تعالى)?(?:\s*:)?(?!'
      '$_arLetters'
      r'))|'
      r'(?:(?:(?<!'
      '$_arLetters'
      r')(?:وَ|و|فَ|ف)?(?:قُلْتُ|قلت)\s*:)|(?:(?:^|\n)\s*(?:وَ|و|فَ|ف)?(?:قُلْتُ|قلت)(?:\s*:|(?=\s*(?:رَحِمَهُ|رحمه|وبالله|هذا|وهذا|والله)))(?!'
      '$_arLetters'
      r')))|'
      r'(?:(?<!'
      '$_arLetters'
      r')(?:(?:فَإِنْ\s+قِيلَ|فإن\s+قيل|فَإِنْ\s+قَالُوا|فإن\s+قالوا)(?:\s*:)?|(?:وَ|و|فَ|ف)?(?:قِيلَ|قيل)\s*:|(?:(?:^|\n)\s*(?:وَ|و|فَ|ف)?(?:قِيلَ|قيل)(?:\s*:)?))(?!'
      '$_arLetters'
      r'))|'
      r'(?:(?<!'
      '$_arLetters'
      r')(?:(?:وَ|و|فَ|ف)?(?:قُلْنَا|قلنا)\s*:|(?:(?:^|\n)\s*(?:وَ|و|فَ|ف)?(?:قُلْنَا|قلنا)(?:\s*:)?)|(?:فَالجَوَابُ|فالجواب|وَالجَوَابُ|والجواب|أُجِيبَ|أجيب)(?:\s*:)?)(?!'
      '$_arLetters'
      r')))';

  // ── 7. Hadith Transmission Chains (حدثنا / أخبرنا / عن أبي هريرة) ──
  static const String _chainsPattern =
      '(?:(?:(?<!'
      '$_arLetters'
      r')(?:(?:حَدَّثَنَا|حدثنا|حَدَّثَنِي|حدثني|أَخْبَرَنَا|أخبرنا|أَخْبَرَنِي|أخبرني|أَنْبَأَنَا|أنبأنا)(?=\s))|(?:(?<!'
      '$_arLetters'
      r')(?:عَنْ\s+أَبِي|عن\s+أبي|عَنِ\s+ابْنِ|عن\s+ابن|عَنْ\s+عَائِشَةَ|عن\s+عائشة|عَنْ\s+أَنَسٍ|عن\s+أنس|عَنْ\s+عُمَرَ|عن\s+عمر|عَنْ\s+عَلِيٍّ|عن\s+علي|عَنْ\s+جَابِرٍ|عن\s+جابر)(?=\s))))';

  // ── 8. Sacred Honorifics & Du'a (ﷺ / رضي الله عنه / رحمه الله / سبحانه) ──
  static const String _honorificsPattern =
      '(?:ﷺ|(?<!'
      '$_arLetters'
      r')(?:\()?(?:صَلَّى\s+اللَّهُ\s+عَلَيْهِ\s+وَسَلَّمَ|صلى\s+الله\s+عليه\s+وسلم|عَلَيْهِ\s+الصَّلَاةُ\s+وَالسَّلَامُ|عليه\s+الصلاة\s+والسلام|عَلَيْهِ\s+السَّلَامُ|عليه\s+السلام|عَلَيْهِمَا\s+السَّلَامُ|عليهما\s+السلام|رَضِيَ\s+اللَّهُ\s+عَنْهُ|رضي\s+الله\s+عنه|رَضِيَ\s+اللَّهُ\s+عَنْهَا|رضي\s+الله\s+عنها|رَضِيَ\s+اللَّهُ\s+عَنْهُمْ|رضي\s+الله\s+عنهم|رَضِيَ\s+اللَّهُ\s+عَنْهُمَا|رضي\s+الله\s+عنهما|رَحِمَهُ\s+اللَّهُ|رحمه\s+الله|رَحِمَهُمُ\s+اللَّهُ|رحمهم\s+الله|رَحِمَنَا\s+اللَّهُ|رحمنا\s+الله|حَفِظَهُ\s+اللَّهُ|حفظه\s+الله|سُبْحَانَهُ\s+وَتَعَالَى|سبحانه\s+وتعالى|سُبْحَانَهُ|سبحانه|عَزَّ\s+وَجَلَّ|عز\s+وجل|جَلَّ\s+وَعَلَا|جل\s+وعلا|تَبَارَكَ\s+وَتَعَالَى|تبارك\s+وتعالى|جَلَّ\s+جَلَالُهُ|جل\s+جلاله)(?:\))?(?!'
      '$_arLetters'
      r'))';

  // ── 9. Divisions, Principles & Numerals (CRITICAL: Full unbroken words!) ──
  static const String _ordNouns =
      r'(?:المَسْأَلَةُ?|المسألة|الشَّرْطُ?|الشرط|الرُّكْنُ?|الركن|الأَصْلُ?|الأصل|القَاعِدَةُ?|القاعدة|الوَجْهُ?|الوجه|الفَرْعُ?|الفرع|الفَائِدَةُ?|الفائدة|التَّنْبِيهُ?|التنبيه|المَبْحَثُ?|المبحث|المَطْلَبُ?|المطلب|البَابُ?|الباب|الفَصْلُ?|الفصل|الصُّورَةُ?|الصورة|الحَالَةُ?|الحالة|النَّوْعُ?|النوع)';
  static const String _ordFem =
      r'(?:الأُولَى|الأولى|الثَّانِيَةُ?|الثانية|الثَّالِثَةُ?|الثالثة|الرَّابِعَةُ?|الرابعة|الخَامِسَةُ?|الخامسة|السَّادِسَةُ?|السادسة|السَّابِعَةُ?|السابعة|الثَّامِنَةُ?|الثامنة|التَّاسِعَةُ?|التاسعة|العَاشِرَةُ?|العاشرة|الحَادِيَةَ\s+عَشْرَةَ?|الحادية\s+عشرة|الثَّانِيَةَ\s+عَشْرَةَ?|الثانية\s+عشرة)';
  static const String _ordMasc =
      r'(?:الأَوَّلُ?|الأول|الثَّانِي|الثاني|الثَّالِثُ?|الثالث|الرَّابِعُ?|الرابع|الخَامِسُ?|الخامس|السَّادِسُ?|السادس|السَّابِعُ?|السابع|الثَّامِنُ?|الثامن|التَّاسِعُ?|التاسع|العَاشِرُ?|العاشر|الحَادِي\s+عَشَرَ?|الحادي\s+عشر|الثَّانِي\s+عَشَرَ?|الثاني\s+عشر)';
  static const String _adverbs =
      r'(?:أَوَّلًا|أولاً|أولا|ثَانِيًا|ثانياً|ثانيا|ثَالِثًا|ثالثاً|ثالثا|رَابِعًا|رابعاً|رابعا|خَامِسًا|خامساً|خامسا|سَادِسًا|سادساً|سادسا|سَابِعًا|سابعاً|سابعا|ثَامِنًا|ثامناً|ثامنا|تَاسِعًا|تاسعاً|تاسعا|عَاشِرًا|عاشراً|عاشرا)';
  static const String _standaloneTitles =
      r'(?:فَائِدَةٌ?|فائدة|تَنْبِيهٌ?|تنبيه|فَرْعٌ?|فرع|مَسْأَلَةٌ?|مسألة|خَاتِمَةٌ?|خاتمة|تَتِمَّةٌ?|تتمة|قَاعِدَةٌ?|قاعدة|ضَابِطٌ?|ضابط)';

  static const String _divisionsPattern =
      '(?:'
      r'(?:\(|\[)\s*(?:'
      '$_ordNouns'
      r'\s+)?(?:'
      '$_ordFem|$_ordMasc|$_standaloneTitles'
      r')\s*(?:\)|\])(?:\s*:)?|'
      '(?<!$_arLetters)'
      '$_ordNouns'
      r'\s+(?:'
      '$_ordFem|$_ordMasc'
      r')(?!'
      '$_arLetters'
      r')(?:\s*:)?|'
      '(?<!$_arLetters)'
      '$_adverbs'
      r'(?!'
      '$_arLetters'
      r')(?:\s*:)?|'
      r'(?:(?:^|\n)\s*[٠-٩0-9]+[\s\-–.:]+)'
      ')';

  // ── 10. Poetic Breaks (..., …, ···, //, ***) without matching (146/1), (2 / 95), or dates ──
  static const String _poeticPattern =
      r'((?:\s*(?:\.{3,}|…|[·•]{2,}|/{2,3}|\*{3,})\s*)|(?:(?<![0-9٠-٩\s])[ \t]+/[ \t]+(?![ \t]*[0-9٠-٩])))';

  // ── 11. Footnote Markers ──
  static const String _footnotesPattern =
      r'''(?:\([٠-٩0-9]+\)|\[[٠-٩0-9]+\]|(?<=[ء-يآأإؤئىة\u064B-\u065F\u0670\}»"'\)])[٠-٩0-9]+|(?:\s|^)[.·][٠-٩0-9]+|[٠-٩0-9]+[\.·](?=\s|$))''';

  static final RegExp _tokenRegex = RegExp(
    '($_divinePattern)|($_hadithPattern)|($_headingsPattern)|$_bracketedPattern|($_matnPattern)|($_scholarsPattern)|($_chainsPattern)|($_honorificsPattern)|($_divisionsPattern)|$_poeticPattern|($_footnotesPattern)',
    unicode: true,
  );

  /// Parse raw Arabic text and produce styled TextSpan with authentic colors
  static TextSpan buildSpans({
    required String text,
    required AppPalette palette,
    required AppTextTheme textTheme,
    required String fontFamily,
    required double fontSizeDelta,
    double lineHeight = 1.85,
    ShamelaAccentColor accentColor = ShamelaAccentColor.emerald,
    ShamelaReaderSurface surface = ShamelaReaderSurface.normal,
  }) {
    final isEffectiveDark = surface.isEffectiveDark(palette.isDark);
    final surfaceTokens = ReaderSurfaceColors.getTokens(surface, isDark: isEffectiveDark);
    final accent = ReaderAccentColors.getTokens(accentColor, isDark: isEffectiveDark);
    final baseFontSize =
        ((textTheme.body.fontSize ?? 18.0) + fontSizeDelta).clamp(12.0, 48.0).toDouble();
    final baseStyle = textTheme.body.copyWith(
      fontFamily: fontFamily,
      fontSize: baseFontSize,
      height: lineHeight,
      color: surfaceTokens.text,
    );

    final List<InlineSpan> spans = [];
    int lastIndex = 0;

    for (final match in _tokenRegex.allMatches(text)) {
      if (match.start > lastIndex) {
        spans.add(TextSpan(
          text: text.substring(lastIndex, match.start),
          style: baseStyle,
        ));
      }

      final matchedText = match.group(0)!;

      if (match.group(1) != null) {
        // ── 1. Quranic Verse & Divine Speech ──
        final isVerseOnly = matchedText.startsWith('{') || matchedText.startsWith('﴿');
        spans.add(TextSpan(
          text: matchedText,
          style: baseStyle.copyWith(
            fontFamily: isVerseOnly ? textTheme.sacred.fontFamily : fontFamily,
            color: accent.primary,
            fontWeight: FontWeight.bold,
          ),
        ));
      } else if (match.group(2) != null) {
        // ── 2. Prophetic Hadith & Takhrij Citation ──
        spans.add(TextSpan(
          text: matchedText,
          style: baseStyle.copyWith(
            color: surfaceTokens.hadithGreen,
            fontWeight: AppFontWeight.bold,
          ),
        ));
      } else if (match.group(3) != null) {
        // ── 3. Prominent Line Heading (باب / فصل / مسألة) ──
        spans.add(TextSpan(
          text: matchedText,
          style: baseStyle.copyWith(
            fontFamily: fontFamily,
            color: accent.primary,
            fontWeight: FontWeight.bold,
            fontSize: baseFontSize * 1.08,
            height: lineHeight * 1.2,
          ),
        ));
      } else if (match.group(4) != null) {
        // ── 4. Bracketed Section Title / Chapter Header [...] ──
        spans.add(TextSpan(
          text: matchedText,
          style: baseStyle.copyWith(
            color: accent.primary,
            fontWeight: FontWeight.bold,
          ),
        ));
      } else if (match.group(5) != null) {
        // ── 5. Matn Citation in Commentary (قوله: ...) ──
        spans.add(TextSpan(
          text: matchedText,
          style: baseStyle.copyWith(
            color: surfaceTokens.citationBlue,
            fontWeight: AppFontWeight.extraBold,
            decoration: TextDecoration.underline,
            decorationColor: surfaceTokens.citationBlue.withValues(alpha: 0.45),
            decorationThickness: 1.5,
          ),
        ));
      } else if (match.group(6) != null) {
        // ── 6. Scholarly Attribution & Fiqh Dialogues (قال المصنف / الشارح / قلنا) ──
        spans.add(TextSpan(
          text: matchedText,
          style: baseStyle.copyWith(
            color: surfaceTokens.citationBlue,
            fontWeight: FontWeight.bold,
          ),
        ));
      } else if (match.group(7) != null) {
        // ── 7. Hadith Transmission Chains (حدثنا / أخبرنا / عن أبي هريرة) ──
        spans.add(TextSpan(
          text: matchedText,
          style: baseStyle.copyWith(
            color: surfaceTokens.textMuted,
            fontWeight: AppFontWeight.semiBold,
          ),
        ));
      } else if (match.group(8) != null) {
        // ── 8. Sacred Honorifics & Du'a (ﷺ / رضي الله عنه / رحمه الله / سبحانه) ──
        spans.add(TextSpan(
          text: matchedText,
          style: baseStyle.copyWith(
            color: accent.primary,
            fontSize: baseFontSize * 0.9,
            fontWeight: AppFontWeight.semiBold,
          ),
        ));
      } else if (match.group(9) != null) {
        // ── 9. Divisions, Principles & Numerals (أولاً / المسألة الأولى / الشرط الأول) ──
        spans.add(TextSpan(
          text: matchedText,
          style: baseStyle.copyWith(
            color: accent.primary,
            fontWeight: FontWeight.bold,
          ),
        ));
      } else if (match.group(10) != null) {
        // ── 10. Poetic Breaks (/ or ***) ──
        spans.add(TextSpan(
          text: ' ✤ ',
          style: baseStyle.copyWith(
            color: accent.primary,
            fontWeight: FontWeight.bold,
          ),
        ));
      } else if (match.group(11) != null) {
        // ── 11. Footnote Markers ──
        spans.add(TextSpan(
          text: matchedText,
          style: baseStyle.copyWith(
            color: accent.primary,
            fontSize: baseFontSize * 0.72,
            fontWeight: FontWeight.bold,
          ),
        ));
      }

      lastIndex = match.end;
    }

    if (lastIndex < text.length) {
      spans.add(TextSpan(
        text: text.substring(lastIndex),
        style: baseStyle,
      ));
    }

    return TextSpan(children: spans, style: baseStyle);
  }
}

