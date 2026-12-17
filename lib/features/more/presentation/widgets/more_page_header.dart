import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../app/app.dart';
import '../../../../app/theme/app_palette.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../shared/animations/theme_switcher.dart';
import '../../../../shared/widgets/app_page_header.dart';

/// Clean single-row Calm Scholar header for the More & Settings tab matching
/// sibling tab headers across alignment, typography, and trailing theme pill.
class MorePageHeader extends StatelessWidget {
  final int streak;
  final int minutesToday;
  final VoidCallback onThemeLongPress;

  const MorePageHeader({
    super.key,
    required this.streak,
    required this.minutesToday,
    required this.onThemeLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = context.text;
    final isIlmHidden = ilmVisibilityService.isIlmHidden;

    return AppHeaderContainer(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          AppHeaderBadge(
            assetPath: palette.logoSymbol,
            icon: Icons.settings_suggest_rounded,
            goldAccent: true,
          ),
          const SizedBox(width: AppSpace.md),
          Expanded(
            child: AppHeaderTitleBlock(
              title: 'الإعدادات والمزيد',
              subtitle: isIlmHidden
                  ? 'ذكر الله وطمأنينة القلب 🌿'
                  : 'طالب علم • سائر في الطلب 🌿',
              subtitleMaxLines: 2,
            ),
          ),
          const SizedBox(width: AppSpace.xs),
          ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: AppSize.navH + AppSpace.xxxl,
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerEnd,
              child: ThemeSwitcher(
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
                                  color: palette.surfaceMuted,
                                  borderRadius: AppRadius.pillRadius,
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
                                    Text(
                                      themeService.themeDisplayName,
                                      style: textTheme.captionBold.copyWith(
                                        color: palette.text,
                                      ),
                                      maxLines: 1,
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
            ),
          ),
        ],
      ),
    );
  }
}
