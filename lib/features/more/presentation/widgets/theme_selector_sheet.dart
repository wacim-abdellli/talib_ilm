import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../app/app.dart';
import '../../../../app/theme/app_palette.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/services/home_widget_service.dart';
import '../../../prayer/presentation/widgets/ios_widget_sync_notice.dart';
import '../../../../shared/animations/theme_switcher.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/app_sheet.dart';
import '../../../../shared/widgets/app_snackbar.dart';
import '../../../../shared/widgets/home_widget_theme_preview_card.dart';

class ThemeOption extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool isSelected;
  final VoidCallback onTap;

  const ThemeOption({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = context.text;

    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(AppSpace.lg),
      color: isSelected ? palette.goldSoft : palette.surface,
      border: Border.all(
        color: isSelected ? palette.gold : palette.border,
        width: isSelected ? 1.5 : 1,
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: isSelected
                  ? palette.gold.withValues(alpha: 0.2)
                  : palette.surfaceMuted,
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              color: isSelected ? palette.gold : palette.textMuted,
              size: AppIcon.md,
            ),
          ),
          const SizedBox(width: AppSpace.md),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: textTheme.labelBold.copyWith(color: palette.text),
                ),
                Text(
                  subtitle,
                  style: textTheme.caption.copyWith(color: palette.textMuted),
                ),
              ],
            ),
          ),
          if (isSelected)
            Icon(
              Icons.check_circle_rounded,
              color: palette.gold,
              size: AppIcon.lg,
            ),
        ],
      ),
    );
  }
}

class ThemeSelectorSheet extends StatefulWidget {
  const ThemeSelectorSheet({super.key});

  static Future<void> show(BuildContext context) {
    return AppSheet.show<void>(
      context: context,
      builder: (_) => const ThemeSelectorSheet(),
    );
  }

  @override
  State<ThemeSelectorSheet> createState() => _ThemeSelectorSheetState();
}

class _ThemeSelectorSheetState extends State<ThemeSelectorSheet> {
  WidgetThemeMode _widgetTheme = WidgetThemeMode.auto;
  bool _iosSyncSupported = true;

  @override
  void initState() {
    super.initState();
    _loadWidgetTheme();
  }

  Future<void> _loadWidgetTheme() async {
    final mode = await HomeWidgetService.getThemeMode();
    final syncSupported = await HomeWidgetService.isIosSyncSupported();
    if (mounted) {
      setState(() {
        _widgetTheme = mode;
        _iosSyncSupported = syncSupported;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = context.text;

    return AppSheet(
      titleText: 'المظهر والسمة',
      showCloseButton: true,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ── Section 1: App Theme ──
            Text(
              'مظهر التطبيق',
              style: textTheme.labelBold.copyWith(color: palette.textMuted),
            ),
            const SizedBox(height: AppSpace.xs),
            ThemeSwitcher(
              builder: (switcherContext) => ThemeOption(
                icon: Icons.brightness_auto_rounded,
                title: 'تلقائي',
                subtitle: 'حسب إعدادات النظام',
                isSelected: themeService.isSystem,
                onTap: () {
                  HapticFeedback.lightImpact();
                  final nextTheme = AppTheme.resolveTheme(ThemeMode.system);
                  ThemeSwitcher.of(switcherContext).changeTheme(
                    theme: nextTheme,
                    isReversed: !AppTheme.isSystemDark(),
                    onAnimationFinish: () {
                      themeService.setThemeMode(ThemeMode.system);
                    },
                  );
                  setState(() {});
                },
              ),
            ),
            const SizedBox(height: AppSpace.xs),
            ThemeSwitcher(
              builder: (switcherContext) => ThemeOption(
                icon: Icons.light_mode_rounded,
                title: 'الوضع الفاتح',
                subtitle: 'مظهر فاتح وناصع',
                isSelected: themeService.isLight,
                onTap: () {
                  HapticFeedback.lightImpact();
                  ThemeSwitcher.of(switcherContext).changeTheme(
                    theme: AppTheme.lightTheme,
                    isReversed: true,
                    onAnimationFinish: () {
                      themeService.setThemeMode(ThemeMode.light);
                    },
                  );
                  setState(() {});
                },
              ),
            ),
            const SizedBox(height: AppSpace.xs),
            ThemeSwitcher(
              builder: (switcherContext) => ThemeOption(
                icon: Icons.dark_mode_rounded,
                title: 'الوضع الداكن',
                subtitle: 'مظهر ليلي مريح للعين',
                isSelected: themeService.isDark,
                onTap: () {
                  HapticFeedback.lightImpact();
                  ThemeSwitcher.of(switcherContext).changeTheme(
                    theme: AppTheme.darkTheme,
                    isReversed: false,
                    onAnimationFinish: () {
                      themeService.setThemeMode(ThemeMode.dark);
                    },
                  );
                  setState(() {});
                },
              ),
            ),

            const SizedBox(height: AppSpace.lg),

            // ── Section 2: Home Screen Widget Theme ──
            Text(
              'مظهر أداة الشاشة الرئيسية',
              style: textTheme.labelBold.copyWith(color: palette.textMuted),
            ),
            const SizedBox(height: AppSpace.sm),
            if (!_iosSyncSupported)
              const IosWidgetSyncNotice()
            else ...[
              Text(
                'في الوضع التلقائي تتبع أداة الصلاة مظهر هاتفك (نهاري أو ليلي)، ويمكنك تثبيتها فاتحة أو داكنة من هنا.',
                style: textTheme.caption.copyWith(color: palette.textMuted),
              ),
              const SizedBox(height: AppSpace.sm),
              HomeWidgetThemePreviewCard(mode: _widgetTheme),
              const SizedBox(height: AppSpace.sm),
              Row(
                children: [
                  _buildWidgetThemeChip(
                    context: context,
                    label: 'تلقائي',
                    icon: Icons.brightness_auto_rounded,
                    mode: WidgetThemeMode.auto,
                  ),
                  const SizedBox(width: AppSpace.xs),
                  _buildWidgetThemeChip(
                    context: context,
                    label: 'فاتح',
                    icon: Icons.light_mode_rounded,
                    mode: WidgetThemeMode.light,
                  ),
                  const SizedBox(width: AppSpace.xs),
                  _buildWidgetThemeChip(
                    context: context,
                    label: 'داكن',
                    icon: Icons.dark_mode_rounded,
                    mode: WidgetThemeMode.dark,
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildWidgetThemeChip({
    required BuildContext context,
    required String label,
    required IconData icon,
    required WidgetThemeMode mode,
  }) {
    final palette = context.palette;
    final textTheme = context.text;
    final isSelected = _widgetTheme == mode;

    return Expanded(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () async {
            HapticFeedback.selectionClick();
            setState(() => _widgetTheme = mode);
            final synced = await HomeWidgetService.setThemeMode(mode);
            if (!synced) {
              if (!context.mounted) return;
              final savedMode = await HomeWidgetService.getThemeMode();
              if (!context.mounted) return;
              setState(() => _widgetTheme = savedMode);
              final isIosBlocked = HomeWidgetSnapshot.iosSyncBlocked;
              AppSnackbar.error(
                context,
                isIosBlocked
                    ? 'شهادة التثبيت أزالت المزامنة الخلفية. اضغط مطولاً على الويدجت ← «تعديل الأداة» لاختيار المظهر والمدينة مباشرة.'
                    : 'تعذر تحديث أداة الصلاة. أعد فتح التطبيق وحاول مرة أخرى.',
              );
            }
          },
          borderRadius: AppRadius.mdRadius,
          child: Ink(
            padding: const EdgeInsetsDirectional.symmetric(
              vertical: AppSpace.sm,
              horizontal: AppSpace.xs,
            ),
            decoration: BoxDecoration(
              color: isSelected ? palette.primarySoft : palette.surfaceMuted,
              borderRadius: AppRadius.mdRadius,
              border: Border.all(
                color: isSelected ? palette.primary : palette.border,
                width: isSelected ? 1.5 : 1,
              ),
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: AppSize.tap),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    icon,
                    size: AppIcon.sm,
                    color: isSelected ? palette.primary : palette.textMuted,
                  ),
                  const SizedBox(height: AppSpace.xxs),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      label,
                      style:
                          (isSelected
                                  ? textTheme.captionHeavy
                                  : textTheme.captionBold)
                              .copyWith(
                                color: isSelected
                                    ? palette.primary
                                    : palette.text,
                              ),
                      maxLines: 1,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
