import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../app/theme/app_palette.dart';
import '../../../../app/theme/app_ui.dart';
import '../../../../core/utils/arabic_digits.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../data/services/quran_audio_service.dart';

/// Reusable count pill button for Hifdh repetition counts (1x, 2x, 3x, etc.).
class HifdhCountPill extends StatelessWidget {
  final String label;
  final int count;
  final bool isSelected;
  final VoidCallback onTap;

  const HifdhCountPill({
    super.key,
    required this.label,
    required this.count,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = context.text;

    return Semantics(
      button: true,
      selected: isSelected,
      label: label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: AppRadius.pillRadius,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AppSize.tap,
              minWidth: AppSize.tap,
            ),
            child: Center(
              widthFactor: 1.0,
              child: Container(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: AppSpace.md,
                  vertical: AppSpace.xs,
                ),
                decoration: BoxDecoration(
                  color: isSelected ? palette.primary : palette.surfaceRaised,
                  borderRadius: AppRadius.pillRadius,
                  border: Border.all(
                    color: isSelected ? palette.primary : palette.border,
                  ),
                ),
                child: Text(
                  label,
                  style: textTheme.caption.copyWith(
                    color: isSelected ? palette.onPrimary : palette.text,
                    fontWeight:
                        isSelected ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Quick preset chip for selecting common Hifdh verse ranges in one tap.
class HifdhScopeChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const HifdhScopeChip({
    super.key,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = context.text;

    return Semantics(
      button: true,
      selected: isSelected,
      label: label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: AppRadius.pillRadius,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AppSize.tap,
              minWidth: AppSize.tap,
            ),
            child: Center(
              widthFactor: 1.0,
              child: Container(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: AppSpace.sm,
                  vertical: AppSpace.xs,
                ),
                decoration: BoxDecoration(
                  color:
                      isSelected ? palette.primarySoft : palette.surfaceRaised,
                  borderRadius: AppRadius.pillRadius,
                  border: Border.all(
                    color: isSelected ? palette.primary : palette.border,
                  ),
                ),
                child: Text(
                  label,
                  style: textTheme.caption.copyWith(
                    color: isSelected ? palette.primary : palette.textMuted,
                    fontWeight:
                        isSelected ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Stepper widget with plus/minus buttons and tap-to-enter direct ayah jump.
class HifdhAyahStepper extends StatelessWidget {
  final String label;
  final int value;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;

  const HifdhAyahStepper({
    super.key,
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  Future<void> _promptAyahNumber(BuildContext context) async {
    final chosen = await showDialog<int>(
      context: context,
      builder: (_) => _AyahNumberEntryDialog(
        label: label,
        initialValue: value,
        min: min,
        max: max,
      ),
    );
    if (chosen != null) {
      onChanged(chosen.clamp(min, max));
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = context.text;

    return Container(
      padding: const EdgeInsetsDirectional.all(AppSpace.xs),
      decoration: BoxDecoration(
        color: palette.surfaceRaised,
        borderRadius: AppRadius.smRadius,
        border: Border.all(color: palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            label,
            style: textTheme.caption.copyWith(color: palette.textMuted),
          ),
          const SizedBox(height: AppSpace.xxs),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                tooltip: 'إنقاص الآية',
                icon: const Icon(Icons.remove_circle_outline_rounded),
                iconSize: AppIcon.md,
                color: value > min ? palette.primary : palette.textMuted,
                onPressed: value > min ? () => onChanged(value - 1) : null,
              ),
              Flexible(
                child: Semantics(
                  button: true,
                  label: '$label: $value، اضغط لإدخال الرقم',
                  child: Tooltip(
                    message: 'اضغط لإدخال رقم الآية',
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          _promptAyahNumber(context);
                        },
                        borderRadius: AppRadius.smRadius,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            minHeight: AppSize.tap,
                            minWidth: AppSize.tap,
                          ),
                          child: Center(
                            widthFactor: 1.0,
                            child: Padding(
                              padding: const EdgeInsetsDirectional.symmetric(
                                horizontal: AppSpace.xs,
                              ),
                              child: Text(
                                '$value',
                                style: textTheme.titleSmall.copyWith(
                                  color: palette.primary,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              IconButton(
                tooltip: 'زيادة الآية',
                icon: const Icon(Icons.add_circle_outline_rounded),
                iconSize: AppIcon.md,
                color: value < max ? palette.primary : palette.textMuted,
                onPressed: value < max ? () => onChanged(value + 1) : null,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Section card for choosing single-ayah repeat counts and playing immediately.
class HifdhSingleVerseSection extends StatelessWidget {
  final QuranAudioService audioService;
  final ValueChanged<int> onSelectCount;
  final VoidCallback onPlayCurrentAyah;

  const HifdhSingleVerseSection({
    super.key,
    required this.audioService,
    required this.onSelectCount,
    required this.onPlayCurrentAyah,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = context.text;
    return Container(
      padding: const EdgeInsetsDirectional.all(AppSpace.md),
      decoration: BoxDecoration(
        color: palette.surfaceMuted,
        borderRadius: AppRadius.mdRadius,
        border: Border.all(color: palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.repeat_one_rounded,
                size: AppIcon.md,
                color: palette.gold,
              ),
              const SizedBox(width: AppSpace.xs),
              Expanded(
                child: Text(
                  'تكرار الآية الواحدة',
                  style: textTheme.label.copyWith(
                    color: palette.text,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.xxs),
          Text(
            'تكرار الآية الحالية عدة مرات لتثبيتها قبل الانتقال للتالية:',
            style: textTheme.caption.copyWith(color: palette.textMuted),
          ),
          const SizedBox(height: AppSpace.sm),
          AnimatedBuilder(
            animation: Listenable.merge([
              audioService.verseRepeatTargetNotifier,
              audioService.repeatModeNotifier,
            ]),
            builder: (context, _) {
              final activeTarget = audioService.verseRepeatTargetNotifier.value;
              final repeatMode = audioService.repeatModeNotifier.value;
              final currentCount = repeatMode == AudioRepeatMode.infinite
                  ? 0
                  : activeTarget;

              return Wrap(
                spacing: AppSpace.xs,
                runSpacing: AppSpace.xs,
                children: [
                  HifdhCountPill(
                    label: 'معطل (1×)',
                    count: 1,
                    isSelected: currentCount == 1,
                    onTap: () => onSelectCount(1),
                  ),
                  HifdhCountPill(
                    label: 'مرتان (2×)',
                    count: 2,
                    isSelected: currentCount == 2,
                    onTap: () => onSelectCount(2),
                  ),
                  HifdhCountPill(
                    label: '3 مرات (سنة)',
                    count: 3,
                    isSelected: currentCount == 3,
                    onTap: () => onSelectCount(3),
                  ),
                  HifdhCountPill(
                    label: '5 مرات',
                    count: 5,
                    isSelected: currentCount == 5,
                    onTap: () => onSelectCount(5),
                  ),
                  HifdhCountPill(
                    label: '10 مرات (حفظ)',
                    count: 10,
                    isSelected: currentCount == 10,
                    onTap: () => onSelectCount(10),
                  ),
                  HifdhCountPill(
                    label: 'مستمر (∞)',
                    count: 0,
                    isSelected: currentCount == 0,
                    onTap: () => onSelectCount(0),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: AppSpace.sm),
          AppButton.tonal(
            label: 'تشغيل الآية الحالية بالتكرار المختار',
            icon: Icons.play_circle_fill_rounded,
            onPressed: onPlayCurrentAyah,
          ),
        ],
      ),
    );
  }
}

class _AyahNumberEntryDialog extends StatefulWidget {
  final String label;
  final int initialValue;
  final int min;
  final int max;

  const _AyahNumberEntryDialog({
    required this.label,
    required this.initialValue,
    required this.min,
    required this.max,
  });

  @override
  State<_AyahNumberEntryDialog> createState() => _AyahNumberEntryDialogState();
}

class _AyahNumberEntryDialogState extends State<_AyahNumberEntryDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: '${widget.initialValue}');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit(String raw) {
    final parsed = int.tryParse(toWesternDigits(raw.trim()));
    Navigator.of(context).pop(parsed);
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = context.text;
    return AlertDialog(
      backgroundColor: palette.surfaceRaised,
      title: Text(
        '${widget.label} (${widget.min} – ${widget.max})',
        style: textTheme.titleSmall.copyWith(
          color: palette.text,
          fontWeight: FontWeight.bold,
        ),
      ),
      content: TextField(
        controller: _controller,
        autofocus: true,
        keyboardType: TextInputType.number,
        style: textTheme.body.copyWith(color: palette.text),
        decoration: InputDecoration(
          hintText: 'أدخل رقم الآية',
          hintStyle: textTheme.caption.copyWith(color: palette.textMuted),
          border: OutlineInputBorder(borderRadius: AppRadius.smRadius),
        ),
        onSubmitted: _submit,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(
            'إلغاء',
            style: textTheme.label.copyWith(color: palette.textMuted),
          ),
        ),
        TextButton(
          onPressed: () => _submit(_controller.text),
          child: Text(
            'تحديد',
            style: textTheme.label.copyWith(
              color: palette.primary,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }
}
