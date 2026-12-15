import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:quran/quran.dart' as quran;
import '../../../../core/utils/app_share.dart';
import 'package:talib_ilm/shared/widgets/app_button.dart';

import '../../../../app/theme/app_palette.dart';
import '../../../../app/theme/app_ui.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/app_sheet.dart';
import '../../../../shared/widgets/app_snackbar.dart';
import '../../../../shared/widgets/icon_badge.dart';
import '../../data/services/bookmark_service.dart';
import '../../data/services/quran_audio_service.dart';
import '../../data/services/quran_tafsir_service.dart';
import 'ayah_action_tile.dart';
import 'ayah_details_sheet.dart';
import 'hifdh_repeat_options_sheet.dart';
import 'reciter_selection_sheet.dart';

/// Interactive Quick Action Menu displayed on Ayah Hold / Long-Press.
///
/// Gives instant access to:
/// - Tafsir (Scholarly Commentary)
/// - Word Meanings (Mufradat & Gharib al-Quran)
/// - Ayah Audio Playback
/// - Infinite Ayah Repeat (for memorization)
/// - Bookmark toggling
/// - Setting as Last Read Position
/// - Reflection / Personal Notes
/// - Copy & Share
class AyahActionMenuSheet extends StatefulWidget {
  final int surahNumber;
  final int ayahNumber;
  final QuranAudioService audioService;
  final TafsirScholar? defaultTafsir;
  final VoidCallback? onBookmarkChanged;
  final void Function(int surah, int ayah)? onNavigateToVerse;

  const AyahActionMenuSheet({
    super.key,
    required this.surahNumber,
    required this.ayahNumber,
    required this.audioService,
    this.defaultTafsir,
    this.onBookmarkChanged,
    this.onNavigateToVerse,
  });

  static Future<void> show(
    BuildContext context, {
    required int surahNumber,
    required int ayahNumber,
    required QuranAudioService audioService,
    TafsirScholar? defaultTafsir,
    VoidCallback? onBookmarkChanged,
    void Function(int surah, int ayah)? onNavigateToVerse,
  }) {
    return AppSheet.show<void>(
      context: context,
      maxHeightFactor: 0.88,
      enableDrag: true,
      builder: (_) => AyahActionMenuSheet(
        surahNumber: surahNumber,
        ayahNumber: ayahNumber,
        audioService: audioService,
        defaultTafsir: defaultTafsir,
        onBookmarkChanged: onBookmarkChanged,
        onNavigateToVerse: onNavigateToVerse,
      ),
    );
  }

  @override
  State<AyahActionMenuSheet> createState() => _AyahActionMenuSheetState();
}

class _AyahActionMenuSheetState extends State<AyahActionMenuSheet> {
  bool _isBookmarked = false;
  bool _isLastRead = false;
  bool _showMoreStudyTools = false;

  @override
  void initState() {
    super.initState();
    _checkBookmark();
  }

  Future<void> _checkBookmark() async {
    final bookmarks = await BookmarkService.getBookmarks();
    final hasSavedLastRead = await BookmarkService.hasSavedLastRead();
    final lastRead = await BookmarkService.getLastRead();
    if (!mounted) return;
    final exists = bookmarks.any(
      (b) => b.surah == widget.surahNumber && b.ayah == widget.ayahNumber,
    );
    final isLastRead =
        hasSavedLastRead &&
        lastRead.surah == widget.surahNumber &&
        lastRead.ayah == widget.ayahNumber;
    setState(() {
      _isBookmarked = exists;
      _isLastRead = isLastRead;
    });
  }

  Future<void> _toggleBookmark() async {
    HapticFeedback.selectionClick();
    final isNowBookmarked = await BookmarkService.toggleBookmark(
      widget.surahNumber,
      widget.ayahNumber,
    );
    if (!mounted) return;
    setState(() => _isBookmarked = isNowBookmarked);
    widget.onBookmarkChanged?.call();
    if (isNowBookmarked) {
      AppSnackbar.success(context, 'تمت إضافة الآية إلى المحفوظات');
    } else {
      AppSnackbar.info(context, 'تمت إزالة الآية من المحفوظات');
    }
  }

  Future<void> _toggleLastRead() async {
    HapticFeedback.selectionClick();
    if (_isLastRead) {
      final removed = await BookmarkService.clearLastReadIfMatches(
        surah: widget.surahNumber,
        ayah: widget.ayahNumber,
      );
      if (!mounted) return;
      if (!removed) {
        await _checkBookmark();
        return;
      }
      widget.onBookmarkChanged?.call();
      Navigator.of(context).pop();
      AppSnackbar.info(context, 'تمت إزالة موضع القراءة');
      return;
    }

    final page = quran.getPageNumber(widget.surahNumber, widget.ayahNumber);
    await BookmarkService.saveLastRead(
      surah: widget.surahNumber,
      ayah: widget.ayahNumber,
      page: page,
    );
    if (!mounted) return;
    setState(() => _isLastRead = true);
    widget.onBookmarkChanged?.call();
    Navigator.of(context).pop();
    final surahName = quran.getSurahNameArabic(widget.surahNumber);
    AppSnackbar.success(
      context,
      'تم حفظ موضع القراءة: $surahName • ${widget.ayahNumber}',
    );
  }

  Future<void> _copyVerse() async {
    HapticFeedback.selectionClick();
    final verse = quran.getVerse(
      widget.surahNumber,
      widget.ayahNumber,
      verseEndSymbol: true,
    );
    final surahName = quran.getSurahNameArabic(widget.surahNumber);
    await Clipboard.setData(
      ClipboardData(text: '﴿$verse﴾ [$surahName: ${widget.ayahNumber}]'),
    );
    if (!mounted) return;
    Navigator.of(context).pop();
    AppSnackbar.success(context, 'تم نسخ نص الآية الكريمة');
  }

  Future<void> _shareVerse() async {
    HapticFeedback.selectionClick();
    final verse = quran.getVerse(
      widget.surahNumber,
      widget.ayahNumber,
      verseEndSymbol: true,
    );
    final surahName = quran.getSurahNameArabic(widget.surahNumber);
    Navigator.of(context).pop();
    await AppShare.share(
      context,
      '﴿$verse﴾ [$surahName: ${widget.ayahNumber}]',
    );
  }

  void _openDetailsAtTab(int tabIndex) {
    HapticFeedback.selectionClick();
    Navigator.of(context).pop();
    AyahDetailsSheet.show(
      context,
      surahNumber: widget.surahNumber,
      ayahNumber: widget.ayahNumber,
      initialTafsirScholar: widget.defaultTafsir,
      onBookmarkChanged: widget.onBookmarkChanged,
      onNavigateToVerse: widget.onNavigateToVerse,
      initialTabIndex: tabIndex,
    );
  }

  void _playContinuous() {
    HapticFeedback.mediumImpact();
    Navigator.of(context).pop();
    widget.audioService.setRepeatMode(AudioRepeatMode.none);
    widget.audioService.playContinuous(
      surah: widget.surahNumber,
      startAyah: widget.ayahNumber,
    );
    final surahName = quran.getSurahNameArabic(widget.surahNumber);
    AppSnackbar.info(
      context,
      'بدء التلاوة المستمرة من الآية ${widget.ayahNumber} من سورة $surahName',
    );
  }

  void _playVerse() {
    HapticFeedback.mediumImpact();
    Navigator.of(context).pop();
    widget.audioService.setRepeatMode(AudioRepeatMode.none);
    final switchedToAyahReciter =
        widget.audioService.selectedReciter.isSurahBased;
    widget.audioService.playVerse(
      widget.surahNumber,
      widget.ayahNumber,
      singleVerse: true,
    );
    final surahName = quran.getSurahNameArabic(widget.surahNumber);
    AppSnackbar.info(
      context,
      switchedToAyahReciter
          ? 'تعذر بدء التلاوة من منتصف السورة بهذا القارئ؛ تم اختيار مشاري العفاسي لتلاوة الآية ${widget.ayahNumber} فقط من سورة $surahName'
          : 'تلاوة الآية ${widget.ayahNumber} فقط من سورة $surahName',
    );
  }

  void _openHifdhRepeatOptions() {
    HapticFeedback.selectionClick();
    Navigator.of(context).pop();
    HifdhRepeatOptionsSheet.show(
      context,
      audioService: widget.audioService,
      surahNumber: widget.surahNumber,
      currentAyah: widget.ayahNumber,
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = context.text;
    final surahName = quran.getSurahNameArabic(widget.surahNumber);
    final juzNum = quran.getJuzNumber(widget.surahNumber, widget.ayahNumber);
    final pageNum = quran.getPageNumber(widget.surahNumber, widget.ayahNumber);
    final verseText = quran.getVerse(
      widget.surahNumber,
      widget.ayahNumber,
      verseEndSymbol: true,
    );

    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Container(
      padding: EdgeInsetsDirectional.only(
        top: AppSpace.md,
        bottom: AppSpace.lg + bottomInset,
      ),
      decoration: BoxDecoration(
        color: palette.surfaceRaised,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppRadius.xl),
        ),
        border: Border.all(color: palette.border),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. Drag Handle
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: palette.border,
                borderRadius: AppRadius.pillRadius,
              ),
            ),
          ),
          const SizedBox(height: AppSpace.md),

          // 2. Header: Surah & Ayah Reference
          Padding(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: AppSpace.xl,
            ),
            child: Row(
              children: [
                const IconBadge(icon: Icons.menu_book_rounded),
                const SizedBox(width: AppSpace.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'سورة $surahName • الآية ${widget.ayahNumber}',
                        style: textTheme.titleSmall.copyWith(
                          color: palette.text,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        'الجزء $juzNum • الصفحة $pageNum',
                        style: textTheme.caption.copyWith(
                          color: palette.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                AppIconButton(
                  icon: Icons.close_rounded,
                  tooltip: 'إغلاق',
                  color: palette.textMuted,
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),

          const SizedBox(height: AppSpace.xs),
          Divider(height: 1, color: palette.border),
          const SizedBox(height: AppSpace.sm),

          // 3. Compact Verse Card Preview
          Padding(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: AppSpace.lg,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 96),
              child: AppCard(
                padding: const EdgeInsetsDirectional.all(AppSpace.sm),
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  child: Directionality(
                    textDirection: TextDirection.rtl,
                    child: Text(
                      '﴿$verseText﴾',
                      textAlign: TextAlign.center,
                      style: textTheme.sacred.copyWith(
                        color: palette.text,
                        height: 1.6,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),

          const SizedBox(height: AppSpace.md),

          // 4. Prioritized Actions (Tafsir & Listen -> Quick Bar -> Study Tools Tray)
          Flexible(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: AppSpace.lg,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Primary #1: Scholarly Tafsir
                  AyahPrimaryHeroCard(
                    icon: Icons.auto_stories_rounded,
                    title: 'تفسير الآية',
                    subtitle: 'تفاسير أهل السنة المعتمدة والمعاني',
                    onTap: () => _openDetailsAtTab(0),
                  ),
                  const SizedBox(height: AppSpace.sm),

                  // Primary #2: Quick Recitation Priority Trio
                  AyahListenPriorityStrip(
                    items: [
                      AyahMenuActionItem(
                        icon: Icons.playlist_play_rounded,
                        label: 'تلاوة مستمرة',
                        semanticLabel: 'تلاوة مستمرة من هذه الآية',
                        color: palette.primary,
                        isHighlighted: true,
                        onTap: _playContinuous,
                      ),
                      AyahMenuActionItem(
                        icon: Icons.play_circle_fill_rounded,
                        label: 'استماع للآية',
                        semanticLabel: 'استماع لهذه الآية فقط',
                        color: palette.primary,
                        onTap: _playVerse,
                      ),
                      AyahMenuActionItem(
                        icon: Icons.repeat_one_rounded,
                        label: 'تكرار الآية',
                        semanticLabel: 'تكرار الآية للحفظ',
                        color: palette.gold,
                        onTap: _openHifdhRepeatOptions,
                      ),
                    ],
                  ),
                  AyahReciterQuickBar(audioService: widget.audioService),
                  const SizedBox(height: AppSpace.sm),

                  // Primary #3: 4-Action Quick Everyday Dock
                  AyahQuickDock(
                    items: [
                      AyahMenuActionItem(
                        icon: _isLastRead
                            ? Icons.bookmark_added_rounded
                            : Icons.bookmark_border_rounded,
                        label: _isLastRead ? 'موضع حالي' : 'موضع قراءة',
                        semanticLabel: _isLastRead
                            ? 'إزالة موضع القراءة الحالي'
                            : 'تعيين كموضع قراءة',
                        color: _isLastRead ? palette.success : palette.text,
                        isHighlighted: _isLastRead,
                        onTap: _toggleLastRead,
                      ),
                      AyahMenuActionItem(
                        icon: _isBookmarked
                            ? Icons.bookmarks_rounded
                            : Icons.bookmark_add_outlined,
                        label: _isBookmarked ? 'محفوظة' : 'الفواصل',
                        semanticLabel: _isBookmarked
                            ? 'إزالة من الفواصل'
                            : 'حفظ في الفواصل',
                        color: _isBookmarked ? palette.gold : palette.text,
                        isHighlighted: _isBookmarked,
                        onTap: _toggleBookmark,
                      ),
                      AyahMenuActionItem(
                        icon: Icons.copy_rounded,
                        label: 'نسخ',
                        semanticLabel: 'نسخ الآية الكريمة',
                        color: palette.text,
                        onTap: _copyVerse,
                      ),
                      AyahMenuActionItem(
                        icon: Icons.share_rounded,
                        label: 'مشاركة',
                        semanticLabel: 'مشاركة الآية الكريمة',
                        color: palette.primary,
                        onTap: _shareVerse,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpace.sm),

                  // Secondary Tray: Collapsed by default to keep initial view calm
                  Container(
                    decoration: BoxDecoration(
                      color: palette.surfaceMuted,
                      borderRadius: AppRadius.lgRadius,
                      border: Border.all(color: palette.border),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Semantics(
                          button: true,
                          expanded: _showMoreStudyTools,
                          label: 'أدوات الدراسة والتدبر',
                          child: InkWell(
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setState(
                                () => _showMoreStudyTools =
                                    !_showMoreStudyTools,
                              );
                            },
                            borderRadius: AppRadius.lgRadius,
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(
                                minHeight: AppSize.tap,
                              ),
                              child: Padding(
                                padding: const EdgeInsetsDirectional.symmetric(
                                  horizontal: AppSpace.md,
                                  vertical: AppSpace.sm,
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.tune_rounded,
                                      size: AppIcon.sm,
                                      color: palette.textMuted,
                                    ),
                                    const SizedBox(width: AppSpace.sm),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'أدوات الدراسة والتدبر',
                                            style: textTheme.bodySmall.copyWith(
                                              color: palette.text,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                          Text(
                                            'المعاني • المتشابهات • الوقف • التدبر • القارئ',
                                            style: textTheme.caption.copyWith(
                                              color: palette.textMuted,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    AnimatedRotation(
                                      turns: _showMoreStudyTools ? 0.5 : 0.0,
                                      duration: AppMotion.base,
                                      child: Icon(
                                        Icons.expand_more_rounded,
                                        size: AppIcon.md,
                                        color: palette.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                        AnimatedSize(
                          duration: AppMotion.base,
                          curve: AppMotion.easeOut,
                          child: _showMoreStudyTools
                              ? Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Divider(height: 1, color: palette.border),
                                    AyahActionTile(
                                      icon: Icons.spellcheck_rounded,
                                      title: 'معاني الكلمات',
                                      subtitle: 'شرح الكلمات والتحليل اللغوي',
                                      color: palette.gold,
                                      onTap: () => _openDetailsAtTab(1),
                                    ),
                                    Divider(height: 1, color: palette.border),
                                    AyahActionTile(
                                      icon: Icons.compare_arrows_rounded,
                                      title: 'المتشابهات والضوابط',
                                      subtitle: 'ربط الآيات المتشابهة وقواعد الحفظ',
                                      color: palette.gold,
                                      onTap: () => _openDetailsAtTab(2),
                                    ),
                                    Divider(height: 1, color: palette.border),
                                    AyahActionTile(
                                      icon: Icons.pause_circle_outline_rounded,
                                      title: 'أحكام الوقف',
                                      subtitle: 'أئمة الوقف الخمسة وعلله',
                                      color: palette.gold,
                                      onTap: () => _openDetailsAtTab(3),
                                    ),
                                    Divider(height: 1, color: palette.border),
                                    AyahActionTile(
                                      icon: Icons.edit_note_rounded,
                                      title: 'تدبر وملاحظات',
                                      subtitle: 'تدوين خواطر وتأملات إيمانية',
                                      color: palette.primary,
                                      onTap: () => _openDetailsAtTab(5),
                                    ),
                                    Divider(height: 1, color: palette.border),
                                    AyahActionTile(
                                      icon: Icons.record_voice_over_rounded,
                                      title: 'خيارات التلاوة',
                                      subtitle: 'تغيير القارئ وسرعة الصوت',
                                      color: palette.primary,
                                      onTap: () => _openDetailsAtTab(4),
                                    ),
                                  ],
                                )
                              : const SizedBox.shrink(),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
