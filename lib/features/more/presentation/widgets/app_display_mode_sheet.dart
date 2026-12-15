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
                AppCard(
                  color: palette.goldSoft.withValues(alpha: 0.45),
                  border: Border.all(
                    color: palette.gold.withValues(alpha: 0.3),
                  ),
                  padding: const EdgeInsetsDirectional.all(AppSpace.md),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.privacy_tip_outlined,
                        size: AppIcon.sm,
                        color: palette.gold,
                      ),
                      const SizedBox(width: AppSpace.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'طريقة الاستعادة بخصوصية تامة',
                              style: textTheme.captionBold.copyWith(
                                color: palette.text,
                              ),
                            ),
                            const SizedBox(height: AppSpace.xxs),
                            Text(
                              'عند التفعيل يختفي هذا الخيار أيضاً من صفحة المزيد للخصوصية. لاستعادة قسم العلم والكتب لاحقاً: افتح «المزيد» ثم اضغط مطولاً على شارة التطبيق أعلى الصفحة أو على «طالب علم • الإصدار 2.0.0» في الأسفل.',
                              style: textTheme.caption.copyWith(
                                color: palette.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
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
