import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../app/app.dart';
import '../../../../app/theme/app_palette.dart';
import '../../../../app/theme/app_ui.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/app_sheet.dart';
import '../../../../shared/widgets/app_snackbar.dart';

/// Discreet bottom sheet allowing users to switch between the full layout and
/// a compact Quran/Prayer/Adhkar-only layout without modifying any stored data.
class AppDisplayModeSheet extends StatelessWidget {
  const AppDisplayModeSheet({super.key});

  /// Opens the display customization sheet from the current [BuildContext].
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
    AppSnackbar.info(context, 'تم تحديث عرض الواجهة');
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = context.text;

    return AppSheet(
      titleText: 'تخصيص واجهة التطبيق',
      icon: Icons.tune_rounded,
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
                            isHidden
                                ? Icons.visibility_off_outlined
                                : Icons.view_compact_alt_outlined,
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
                                'الوضع المبسط',
                                style: textTheme.bodyBold.copyWith(
                                  color: palette.text,
                                ),
                              ),
                              const SizedBox(height: AppSpace.xxs),
                              Text(
                                'عرض القرآن والصلاة والأذكار فقط وإخفاء قسم المكتبة والكتب مؤقتاً دون حذف أي بيانات أو تقدم',
                                style: textTheme.caption.copyWith(
                                  color: palette.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: AppSpace.sm),
                        Semantics(
                          label: 'الوضع المبسط',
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
                const SizedBox(height: AppSpace.md),
                Padding(
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: AppSpace.xs,
                  ),
                  child: Text(
                    'لفتح هذه القائمة لاحقاً، اضغط 5 مرات متتالية على رقم الإصدار أسفل صفحة المزيد.',
                    style: textTheme.caption.copyWith(
                      color: palette.textSubtle,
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
