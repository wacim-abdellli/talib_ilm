import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../app/app.dart';
import '../../../../app/theme/app_palette.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../shared/animations/theme_switcher.dart';
import '../../../../shared/widgets/app_page_header.dart';

/// Unified Calm Scholar header for the More & Settings tab matching sibling
/// headers with the 40x40 brand emblem, title+subtitle lockup, pill theme toggle,
/// and compact streak/learning status strip.
class MorePageHeader extends StatelessWidget {
  final int streak;
  final int minutesToday;
  final VoidCallback onThemeLongPress;
  final VoidCallback? onEmblemLongPress;

  const MorePageHeader({
    super.key,
    required this.streak,
    required this.minutesToday,
    required this.onThemeLongPress,
    this.onEmblemLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = context.text;
    final isIlmHidden = ilmVisibilityService.isIlmHidden;

    return Container(
      width: double.infinity,
      color: palette.bg,
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpace.xl,
        AppSpace.md,
        AppSpace.xl,
        AppSpace.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              AppHeaderBadge(
                assetPath: palette.logoSymbol,
                icon: Icons.settings_suggest_rounded,
                goldAccent: true,
                onLongPress: onEmblemLongPress,
              ),
              const SizedBox(width: AppSpace.md),
              Expanded(
                child: AppHeaderTitleBlock(
                  title: 'الإعدادات والمزيد',
                  subtitle: isIlmHidden
                      ? 'ذكر الله وطمأنينة القلب 🌿'
                      : 'طالب علم • سائر في الطلب 🌿',
                ),
              ),
              const SizedBox(width: AppSpace.xs),
              ThemeSwitcher(
                builder: (switcherContext) {
                  return Semantics(
                    button: true,
                    label: 'تبديل المظهر: ${themeService.themeDisplayName}',
                    child: Tooltip(
                      message: 'تبديل المظهر (اضغط مطولاً للخيارات)',
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: () {
                            HapticFeedback.selectionClick();
                            final currentlyDark = themeService.isDark;
                            final nextMode = currentlyDark
                                ? ThemeMode.light
                                : ThemeMode.dark;
                            final nextTheme = nextMode == ThemeMode.dark
                                ? AppTheme.darkTheme
                                : AppTheme.lightTheme;
                            ThemeSwitcher.of(switcherContext).changeTheme(
                              theme: nextTheme,
                              isReversed: currentlyDark,
                              onAnimationFinish: () {
                                themeService.setThemeMode(nextMode);
                              },
                            );
                          },
                          onLongPress: onThemeLongPress,
                          borderRadius: AppRadius.pillRadius,
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(
                              minHeight: AppSize.tap,
                              minWidth: AppSize.tap,
                            ),
                            child: Center(
                              widthFactor: 1,
                              heightFactor: 1,
                              child: Container(
                                constraints: const BoxConstraints(
                                  minHeight: AppSize.headerPill,
                                ),
                                padding: const EdgeInsetsDirectional.symmetric(
                                  horizontal: AppSpace.md,
                                  vertical: AppSpace.xs,
                                ),
                                decoration: BoxDecoration(
                                  color: palette.surfaceRaised,
                                  borderRadius: AppRadius.pillRadius,
                                  border: Border.all(color: palette.border),
                                  boxShadow: palette.shadow,
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      themeService.themeIcon,
                                      size: AppIcon.sm,
                                      color: palette.gold,
                                    ),
                                    const SizedBox(width: AppSpace.xs),
                                    Flexible(
                                      child: Text(
                                        themeService.themeDisplayName,
                                        style: textTheme.captionBold.copyWith(
                                          color: palette.text,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: AppSpace.sm),
          Container(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: AppSpace.md,
              vertical: AppSpace.sm,
            ),
            decoration: BoxDecoration(
              color: palette.surfaceRaised,
              borderRadius: AppRadius.pillRadius,
              border: Border.all(color: palette.border),
              boxShadow: palette.shadow,
            ),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpace.sm,
              runSpacing: AppSpace.xs,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.local_fire_department_rounded,
                      size: AppIcon.sm,
                      color: palette.gold,
                    ),
                    const SizedBox(width: AppSpace.xs),
                    Flexible(
                      child: Text(
                        '$streak أيام تتابع',
                        style: textTheme.captionBold.copyWith(
                          color: palette.text,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.access_time_rounded,
                      size: AppIcon.sm,
                      color: palette.primary,
                    ),
                    const SizedBox(width: AppSpace.xs),
                    Flexible(
                      child: Text(
                        isIlmHidden
                            ? '$minutesToday دقيقة قراءة اليوم'
                            : '$minutesToday دقيقة تعلّم اليوم',
                        style: textTheme.captionBold.copyWith(
                          color: palette.text,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
