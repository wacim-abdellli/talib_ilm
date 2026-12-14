import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../app/theme/app_palette.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_sheet.dart';

/// Calm Scholar modal filter sheet for the Heritage Library pillar
/// (Sullam learning level, audio editions, and offline availability).
class IlmLibraryFilterSheet extends StatefulWidget {
  final int initialLevel;
  final bool initialAudioOnly;
  final bool initialDownloadedOnly;
  final bool initialIncludeShuruh;
  final List<({int id, String label})> levels;
  final int audioCount;
  final int downloadedCount;
  final int shuruhCount;
  final int Function(
    int level,
    bool audioOnly,
    bool downloadedOnly,
    bool includeShuruh,
  ) countMatcher;
  final void Function(
    int level,
    bool audioOnly,
    bool downloadedOnly,
    bool includeShuruh,
  ) onApply;
  final VoidCallback onReset;

  const IlmLibraryFilterSheet({
    super.key,
    required this.initialLevel,
    required this.initialAudioOnly,
    required this.initialDownloadedOnly,
    required this.initialIncludeShuruh,
    required this.levels,
    required this.audioCount,
    required this.downloadedCount,
    required this.shuruhCount,
    required this.countMatcher,
    required this.onApply,
    required this.onReset,
  });

  static Future<void> show(
    BuildContext context, {
    required int initialLevel,
    required bool initialAudioOnly,
    required bool initialDownloadedOnly,
    required bool initialIncludeShuruh,
    required List<({int id, String label})> levels,
    required int audioCount,
    required int downloadedCount,
    required int shuruhCount,
    required int Function(
      int level,
      bool audioOnly,
      bool downloadedOnly,
      bool includeShuruh,
    ) countMatcher,
    required void Function(
      int level,
      bool audioOnly,
      bool downloadedOnly,
      bool includeShuruh,
    ) onApply,
    required VoidCallback onReset,
  }) {
    HapticFeedback.selectionClick();
    return AppSheet.show<void>(
      context: context,
      builder: (_) => IlmLibraryFilterSheet(
        initialLevel: initialLevel,
        initialAudioOnly: initialAudioOnly,
        initialDownloadedOnly: initialDownloadedOnly,
        initialIncludeShuruh: initialIncludeShuruh,
        levels: levels,
        audioCount: audioCount,
        downloadedCount: downloadedCount,
        shuruhCount: shuruhCount,
        countMatcher: countMatcher,
        onApply: onApply,
        onReset: onReset,
      ),
    );
  }

  @override
  State<IlmLibraryFilterSheet> createState() => _IlmLibraryFilterSheetState();
}

class _IlmLibraryFilterSheetState extends State<IlmLibraryFilterSheet> {
  late int _level = widget.initialLevel;
  late bool _audioOnly = widget.initialAudioOnly;
  late bool _downloadedOnly = widget.initialDownloadedOnly;
  late bool _includeShuruh = widget.initialIncludeShuruh;

  bool get _hasSecondary =>
      _level > 0 || _audioOnly || _downloadedOnly || _includeShuruh;

  void _updateFilters({
    int? level,
    bool? audioOnly,
    bool? downloadedOnly,
    bool? includeShuruh,
  }) {
    setState(() {
      if (level != null) _level = level;
      if (audioOnly != null) _audioOnly = audioOnly;
      if (downloadedOnly != null) _downloadedOnly = downloadedOnly;
      if (includeShuruh != null) _includeShuruh = includeShuruh;
    });
    widget.onApply(_level, _audioOnly, _downloadedOnly, _includeShuruh);
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final matchCount = widget.countMatcher(
      _level,
      _audioOnly,
      _downloadedOnly,
      _includeShuruh,
    );

    return AppSheet(
      titleText: 'تصفية كتب المكتبة',
      icon: Icons.tune_rounded,
      showCloseButton: true,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'المستوى العلمي (سُلّم الطلب)',
              style:
                  context.text.captionBold.copyWith(color: palette.textMuted),
            ),
            const SizedBox(height: AppSpace.xs),
            Wrap(
              spacing: AppSpace.xs,
              runSpacing: AppSpace.xs,
              children: [
                for (final lvl in widget.levels)
                  _buildOptionChip(
                    context: context,
                    palette: palette,
                    label: lvl.label,
                    isSelected: _level == lvl.id,
                    onTap: () => _updateFilters(level: lvl.id),
                  ),
              ],
            ),
            const SizedBox(height: AppSpace.md),
            Text(
              'التوفّر والوسائط',
              style:
                  context.text.captionBold.copyWith(color: palette.textMuted),
            ),
            const SizedBox(height: AppSpace.xs),
            Wrap(
              spacing: AppSpace.xs,
              runSpacing: AppSpace.xs,
              children: [
                _buildOptionChip(
                  context: context,
                  palette: palette,
                  icon: Icons.graphic_eq_rounded,
                  label: 'صوتي (${widget.audioCount})',
                  isSelected: _audioOnly,
                  onTap: () => _updateFilters(audioOnly: !_audioOnly),
                ),
                _buildOptionChip(
                  context: context,
                  palette: palette,
                  icon: Icons.download_done_rounded,
                  label: 'محمّل (${widget.downloadedCount})',
                  isSelected: _downloadedOnly,
                  onTap: () =>
                      _updateFilters(downloadedOnly: !_downloadedOnly),
                ),
                _buildOptionChip(
                  context: context,
                  palette: palette,
                  icon: Icons.layers_outlined,
                  label: 'تضمين الشروح (${widget.shuruhCount})',
                  isSelected: _includeShuruh,
                  onTap: () =>
                      _updateFilters(includeShuruh: !_includeShuruh),
                ),
              ],
            ),
            const SizedBox(height: AppSpace.lg),
            Row(
              children: [
                if (_hasSecondary) ...[
                  AppButton.outline(
                    label: 'إعادة ضبط',
                    size: AppButtonSize.sm,
                    fullWidth: false,
                    onPressed: () {
                      setState(() {
                        _level = 0;
                        _audioOnly = false;
                        _downloadedOnly = false;
                        _includeShuruh = false;
                      });
                      widget.onReset();
                    },
                  ),
                  const SizedBox(width: AppSpace.sm),
                ],
                Expanded(
                  child: AppButton(
                    label: 'عرض $matchCount كتاباً',
                    size: AppButtonSize.sm,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOptionChip({
    required BuildContext context,
    required AppPalette palette,
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
    IconData? icon,
  }) {
    final bgColor = isSelected ? palette.primarySoft : palette.surfaceMuted;
    final fgColor = isSelected ? palette.onPrimarySoft : palette.textMuted;
    final borderColor = isSelected
        ? palette.primary
        : palette.border.withValues(alpha: 0.45);

    return Semantics(
      button: true,
      selected: isSelected,
      label: label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: AppRadius.pillRadius,
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSize.tap),
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: Container(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: AppSpace.md,
                  vertical: AppSpace.sm,
                ),
                decoration: BoxDecoration(
                  color: bgColor,
                  borderRadius: AppRadius.pillRadius,
                  border: Border.all(color: borderColor),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (icon != null) ...[
                      Icon(icon, size: AppIcon.sm, color: fgColor),
                      const SizedBox(width: AppSpace.xs),
                    ],
                    Text(
                      label,
                      style: (isSelected
                              ? context.text.captionBold
                              : context.text.caption)
                          .copyWith(color: fgColor),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
