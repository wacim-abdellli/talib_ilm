import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../app/app.dart';
import '../../../../app/theme/app_palette.dart';
import '../../../../app/theme/app_ui.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/app_sheet.dart';
import '../../../../shared/widgets/app_snackbar.dart';

/// Calm bottom sheet letting users switch between the full view and a minimal
/// layout focused on Quran, Prayer, and Adhkar without altering saved data.
class AppDisplayModeSheet extends StatelessWidget {
  const AppDisplayModeSheet({super.key});

  /// Opens the interface layout sheet from the current [BuildContext].
  static Future<void> show(BuildContext context) {
    return AppSheet.show<void>(
      context: context,
      builder: (_) => const AppDisplayModeSheet(),
    );
  }

  Future<void> _onToggle(BuildContext context, bool hidden) async {
    HapticFeedback.selectionClick();
    await ilmVisibilityService.setIlmHidden(hidden);
    if (!context.mounted) return;
    Navigator.of(context).pop();
    AppSnackbar.info(context, 'تم تحديث تخطيط الواجهة');
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = context.text;

    return AppSheet(
      titleText: 'تخطيط الواجهة',
      icon: Icons.view_agenda_outlined,
      showCloseButton: true,
      child: ListenableBuilder(
        listenable: ilmVisibilityService,
        builder: (context, _) {
          final isHidden = ilmVisibilityService.isIlmHidden;

          return SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppCard(
                  padding: const EdgeInsetsDirectional.all(AppSpace.lg),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: AppSize.tap),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Container(
                          width: AppSize.tap,
                          height: AppSize.tap,
                          decoration: BoxDecoration(
                            color: isHidden
                                ? palette.primarySoft
                                : palette.surfaceMuted,
                            borderRadius: AppRadius.mdRadius,
                            border: Border.all(
                              color: isHidden
                                  ? palette.primary.withValues(alpha: 0.35)
                                  : palette.border,
                            ),
                          ),
                          child: Icon(
                            Icons.view_agenda_outlined,
                            size: AppIcon.md,
                            color: isHidden ? palette.primary : palette.textMuted,
                          ),
                        ),
                        const SizedBox(width: AppSpace.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'الوضع المختصر',
                                style: textTheme.bodyBold.copyWith(
                                  color: palette.text,
                                ),
                              ),
                              const SizedBox(height: AppSpace.xxs),
                              Text(
                                'الاكتفاء بالقرآن والصلاة والأذكار في الواجهة الرئيسية مع بقاء جميع بياناتك محفوظة دون تغيير',
                                style: textTheme.caption.copyWith(
                                  color: palette.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: AppSpace.sm),
                        Semantics(
                          label: 'الوضع المختصر',
                          toggled: isHidden,
                          child: Switch(
                            value: isHidden,
                            onChanged: (value) => _onToggle(context, value),
                            activeThumbColor: palette.primary,
                            activeTrackColor: palette.primarySoft,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpace.sm),
              ],
            ),
          );
        },
      ),
    );
  }
}
