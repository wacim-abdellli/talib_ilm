import 'package:flutter/material.dart';
import '../../../../app/theme/app_palette.dart';
import '../../../../shared/widgets/app_back_button.dart';
import '../../../../shared/widgets/app_page_header.dart';
import '../adhkar_category_registry.dart';

class AdhkarHeader extends StatefulWidget {
  final int streak;
  final String selectedCategory;
  final ValueChanged<String> onSelectCategory;
  final ValueChanged<String>? onSearch;
  final VoidCallback? onNotifications;
  final bool showBack;
  final VoidCallback? onBack;
  final bool showSearchButton;
  final List<AdhkarFilterTab>? filterTabs;

  const AdhkarHeader({
    super.key,
    required this.streak,
    required this.selectedCategory,
    required this.onSelectCategory,
    this.onSearch,
    this.onNotifications,
    this.showBack = false,
    this.onBack,
    this.showSearchButton = true,
    this.filterTabs,
  });

  @override
  State<AdhkarHeader> createState() => _AdhkarHeaderState();
}

class _AdhkarHeaderState extends State<AdhkarHeader> {
  bool _isSearching = false;
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String query) {
    widget.onSearch?.call(query);
  }

  void _stopSearching() {
    _searchController.clear();
    widget.onSearch?.call('');
    setState(() => _isSearching = false);
  }

  Widget _buildCategoryTab(
    BuildContext context,
    String label,
    IconData icon,
    bool isActive,
    VoidCallback onTap,
  ) {
    final palette = context.palette;
    final activeBg = palette.primary;
    final activeText = palette.onPrimary;

    final inactiveBg = palette.surfaceRaised;
    final inactiveBorder = palette.border;
    final inactiveText = palette.textMuted;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.pillRadius,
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
                color: isActive ? activeBg : inactiveBg,
                borderRadius: AppRadius.pillRadius,
                border: Border.all(
                  color: isActive ? palette.primary : inactiveBorder,
                  width: 1,
                ),
                boxShadow: isActive ? const [] : palette.shadow,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    icon,
                    size: AppIcon.sm,
                    color: isActive ? activeText : inactiveText,
                  ),
                  const SizedBox(width: AppSpace.xs),
                  Text(
                    label,
                    style: (isActive
                            ? context.text.labelBold
                            : context.text.labelMedium)
                        .copyWith(
                      color: isActive ? activeText : inactiveText,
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

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Container(
      color: palette.bg,
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpace.xl,
        AppSpace.sm,
        AppSpace.xl,
        AppSpace.xs,
      ),
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppHeaderShell(
              child: _isSearching
                  ? Row(
                      children: [
                        Expanded(
                          child: SizedBox(
                            height: AppSize.inputH,
                            child: TextField(
                              key: const ValueKey('adhkar_search_text_field'),
                              controller: _searchController,
                              autofocus: true,
                              textInputAction: TextInputAction.search,
                              textDirection: TextDirection.rtl,
                              onTapOutside: (_) => FocusManager
                                  .instance
                                  .primaryFocus
                                  ?.unfocus(),
                              onChanged: (val) {
                                _onSearchChanged(val);
                                setState(() {});
                              },
                              style: context.text.body.copyWith(
                                color: palette.text,
                              ),
                              cursorColor: palette.primary,
                              decoration: InputDecoration(
                                hintText: 'ابحث في الأذكار والأدعية...',
                                hintStyle: context.text.bodySmall.copyWith(
                                  color: palette.textMuted,
                                ),
                                filled: true,
                                fillColor: palette.surfaceMuted,
                                isDense: true,
                                contentPadding:
                                    const EdgeInsetsDirectional.symmetric(
                                  horizontal: AppSpace.md,
                                  vertical: AppSpace.sm,
                                ),
                                prefixIcon: Icon(
                                  Icons.search_rounded,
                                  size: AppIcon.md,
                                  color: palette.primary,
                                ),
                                suffixIcon: _searchController.text.isNotEmpty
                                    ? IconButton(
                                        icon: Icon(
                                          Icons.close_rounded,
                                          size: AppIcon.sm,
                                          color: palette.textMuted,
                                        ),
                                        tooltip: 'مسح البحث',
                                        splashColor: Colors.transparent,
                                        highlightColor: Colors.transparent,
                                        onPressed: () {
                                          _searchController.clear();
                                          _onSearchChanged('');
                                          setState(() {});
                                        },
                                      )
                                    : null,
                                border: OutlineInputBorder(
                                  borderRadius: AppRadius.pillRadius,
                                  borderSide: BorderSide(color: palette.border),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: AppRadius.pillRadius,
                                  borderSide: BorderSide(color: palette.border),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: AppRadius.pillRadius,
                                  borderSide: BorderSide(
                                    color: palette.primary,
                                    width: AppSpace.xxs * 0.75,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpace.xs),
                        TextButton(
                          onPressed: _stopSearching,
                          style: TextButton.styleFrom(
                            foregroundColor: palette.textMuted,
                            minimumSize: const Size(
                              AppSize.tap,
                              AppSize.inputH,
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpace.sm,
                            ),
                          ),
                          child: Text(
                            'إلغاء',
                            style: context.text.labelMedium.copyWith(
                              color: palette.textMuted,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    )
                  : Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        if (widget.showBack || Navigator.canPop(context)) ...[
                          AppBackButton(onTap: widget.onBack),
                          const SizedBox(width: AppSpace.xs),
                        ],
                        const AppHeaderBadge(
                          icon: Icons.auto_awesome_rounded,
                        ),
                        const SizedBox(width: AppSpace.md),
                        const Expanded(
                          child: AppHeaderTitleBlock(
                            title: 'الأذكار والأدعية',
                            subtitle: 'احفظ أذكار اليوم والليلة من السنة',
                            subtitleMaxLines: 2,
                          ),
                        ),
                        if (widget.onNotifications != null)
                          AppHeaderIconAction(
                            icon: Icons.notifications_active_outlined,
                            tooltip: 'تنبيهات الأذكار',
                            iconColor: palette.gold,
                            onPressed: widget.onNotifications!,
                          ),
                        if (widget.showSearchButton)
                          AppHeaderIconAction(
                            icon: Icons.search_rounded,
                            tooltip: 'بحث في الأذكار',
                            onPressed: () => setState(() => _isSearching = true),
                          ),
                        if (widget.onNotifications == null &&
                            !widget.showSearchButton)
                          const SizedBox(width: AppSpace.sm),
                        AppHeaderPillChip(
                          icon: Icons.local_fire_department_rounded,
                          label: '${widget.streak}',
                          tooltip: widget.streak > 0
                              ? 'مواظبة ${widget.streak} أيام متتالية'
                              : 'سجل التتابع يبدأ بأول ورد اليوم',
                          bgColor: widget.streak > 0
                              ? palette.goldSoft
                              : palette.surfaceRaised,
                          fgColor: widget.streak > 0
                              ? palette.gold
                              : palette.textMuted,
                          borderColor: widget.streak > 0
                              ? palette.gold.withValues(alpha: 0.35)
                              : palette.border,
                        ),
                      ],
                    ),
            ),
            const SizedBox(height: AppSpace.sm),
            // Category tabs
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: const ClampingScrollPhysics(),
              child: Row(
                children: widget.filterTabs != null
                    ? [
                        for (var i = 0; i < widget.filterTabs!.length; i++) ...[
                          if (i > 0) const SizedBox(width: AppSpace.sm),
                          _buildCategoryTab(
                            context,
                            widget.filterTabs![i].label,
                            widget.filterTabs![i].icon,
                            widget.selectedCategory == widget.filterTabs![i].id,
                            () => widget.onSelectCategory(
                              widget.filterTabs![i].id,
                            ),
                          ),
                        ],
                      ]
                    : [
                        _buildCategoryTab(
                          context,
                          'الكل',
                          Icons.grid_view_rounded,
                          widget.selectedCategory == 'all',
                          () => widget.onSelectCategory('all'),
                        ),
                        const SizedBox(width: AppSpace.sm),
                        _buildCategoryTab(
                          context,
                          'الصباح',
                          Icons.wb_sunny_rounded,
                          widget.selectedCategory == 'morning',
                          () => widget.onSelectCategory('morning'),
                        ),
                        const SizedBox(width: AppSpace.sm),
                        _buildCategoryTab(
                          context,
                          'المساء',
                          Icons.nights_stay_rounded,
                          widget.selectedCategory == 'evening',
                          () => widget.onSelectCategory('evening'),
                        ),
                        const SizedBox(width: AppSpace.sm),
                        _buildCategoryTab(
                          context,
                          'بعد الصلاة',
                          Icons.mosque_outlined,
                          widget.selectedCategory == 'after_prayer',
                          () => widget.onSelectCategory('after_prayer'),
                        ),
                        const SizedBox(width: AppSpace.sm),
                        _buildCategoryTab(
                          context,
                          'سنن الصلاة',
                          Icons.access_time_filled_rounded,
                          widget.selectedCategory == 'prayer_sunan',
                          () => widget.onSelectCategory('prayer_sunan'),
                        ),
                        const SizedBox(width: AppSpace.sm),
                        _buildCategoryTab(
                          context,
                          'أحوال اليوم',
                          Icons.wb_twilight_rounded,
                          widget.selectedCategory == 'daily',
                          () => widget.onSelectCategory('daily'),
                        ),
                        const SizedBox(width: AppSpace.sm),
                        _buildCategoryTab(
                          context,
                          'الكرب والهم',
                          Icons.shield_outlined,
                          widget.selectedCategory == 'distress',
                          () => widget.onSelectCategory('distress'),
                        ),
                        const SizedBox(width: AppSpace.sm),
                        _buildCategoryTab(
                          context,
                          'تسبيح واستغفار',
                          Icons.circle_outlined,
                          widget.selectedCategory == 'tasbeeh',
                          () => widget.onSelectCategory('tasbeeh'),
                        ),
                        const SizedBox(width: AppSpace.sm),
                        _buildCategoryTab(
                          context,
                          'أدعية جامعة',
                          Icons.menu_book_rounded,
                          widget.selectedCategory == 'duas',
                          () => widget.onSelectCategory('duas'),
                        ),
                      ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
