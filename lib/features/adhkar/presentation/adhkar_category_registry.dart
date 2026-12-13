import 'package:flutter/material.dart';

import '../../../shared/navigation/fade_page_route.dart';
import '../data/adhkar_models.dart';
import 'adhkar_session_page.dart';
import 'after_prayer_athkar_page.dart';
import 'duas_misc_page.dart';
import 'evening_athkar_page.dart';
import 'morning_athkar_page.dart';
import 'sleeping_athkar_page.dart';
import 'tasbeeh_istighfar_page.dart';

enum AdhkarPriorityTier {
  dailyCore,
  prayerMasjid,
  reliefProtection,
  dailyMoments,
  duasOccasions,
}

class AdhkarTierSpec {
  final AdhkarPriorityTier tier;
  final String title;
  final String subtitle;
  final bool isPrimaryGrid;
  final List<String> categoryIds;

  const AdhkarTierSpec({
    required this.tier,
    required this.title,
    required this.subtitle,
    this.isPrimaryGrid = false,
    required this.categoryIds,
  });
}

class AdhkarGroupedSection {
  final AdhkarTierSpec spec;
  final List<AthkarCategoryData> categories;

  const AdhkarGroupedSection({
    required this.spec,
    required this.categories,
  });
}

class AdhkarFilterTab {
  final String id;
  final String label;
  final IconData icon;

  const AdhkarFilterTab({
    required this.id,
    required this.label,
    required this.icon,
  });
}

/// Priority tiers, discovery chips, icon resolution, and route launcher for Adhkar.
class AdhkarCategoryRegistry {
  AdhkarCategoryRegistry._();

  static const List<AdhkarTierSpec> tierSpecs = [
    AdhkarTierSpec(
      tier: AdhkarPriorityTier.dailyCore,
      title: 'الأوراد اليومية الأكثر استخداماً',
      subtitle: 'وصول سريع لأذكار الصباح والمساء وبعد الصلاة والنوم والتسبيح',
      isPrimaryGrid: true,
      categoryIds: [
        'morning',
        'evening',
        'after_prayer',
        'sleeping',
        'tasbeeh',
        'istighfar',
      ],
    ),
    AdhkarTierSpec(
      tier: AdhkarPriorityTier.prayerMasjid,
      title: 'أذكار الصلاة والمسجد',
      subtitle: 'من الأذان والاستفتاح إلى التشهد والوتر',
      categoryIds: [
        'adhan_iqamah',
        'mosque_etiquette',
        'prayer_opening',
        'prayer_rukuh_sujud',
        'tashahhud_salat',
        'prayer_before_salam',
        'witr_istikharah',
      ],
    ),
    AdhkarTierSpec(
      tier: AdhkarPriorityTier.reliefProtection,
      title: 'الحفظ والكرب والرقية',
      subtitle: 'تفريج الهموم والتحصين والرقية الشرعية',
      categoryIds: [
        'distress_relief',
        'protection_ruqyah',
        'sickness_ruqyah',
      ],
    ),
    AdhkarTierSpec(
      tier: AdhkarPriorityTier.dailyMoments,
      title: 'أحوال اليوم والآداب',
      subtitle: 'الاستيقاظ والوضوء والمنزل واللباس والطعام والسفر والمجالس',
      categoryIds: [
        'waking',
        'night_waking_dreams',
        'wudu_taharah',
        'home',
        'clothing_adornment',
        'food_drink',
        'travel',
        'social_manners',
        'nature_weather',
      ],
    ),
    AdhkarTierSpec(
      tier: AdhkarPriorityTier.duasOccasions,
      title: 'جوامع الدعاء والمناسبات',
      subtitle: 'الصلاة على النبي ﷺ وأدعية القرآن والسنة والأسرة والصيام والحج',
      categoryIds: [
        'salawat_nabi',
        'prophetic_duas',
        'quranic_duas',
        'marriage_family',
        'fasting_adhkar',
        'hajj_umrah',
        'funerals_graves',
      ],
    ),
  ];

  static const List<AdhkarFilterTab> filterTabs = [
    AdhkarFilterTab(
      id: 'all',
      label: 'الكل',
      icon: Icons.grid_view_rounded,
    ),
    AdhkarFilterTab(
      id: 'daily_core',
      label: 'الأوراد اليومية',
      icon: Icons.wb_sunny_rounded,
    ),
    AdhkarFilterTab(
      id: 'prayer_masjid',
      label: 'الصلاة والمسجد',
      icon: Icons.mosque_rounded,
    ),
    AdhkarFilterTab(
      id: 'relief_protection',
      label: 'الكرب والرقية',
      icon: Icons.shield_rounded,
    ),
    AdhkarFilterTab(
      id: 'daily_moments',
      label: 'أحوال اليوم',
      icon: Icons.wb_twilight_rounded,
    ),
    AdhkarFilterTab(
      id: 'duas_occasions',
      label: 'أدعية ومناسبات',
      icon: Icons.menu_book_rounded,
    ),
  ];

  static final Map<String, int> _priorityRankMap = _buildRankMap();

  static Map<String, int> _buildRankMap() {
    final map = <String, int>{};
    var rank = 0;
    for (final spec in tierSpecs) {
      for (final id in spec.categoryIds) {
        map[id] = rank++;
      }
    }
    return map;
  }

  /// True when [id] is already featured in the Tier 1 daily core grid.
  static bool isDailyCore(String id) =>
      tierSpecs.first.categoryIds.contains(normalizeId(id));

  /// Maps a header filter tab id to its canonical tier specification.
  static AdhkarTierSpec? tierForFilter(String filterId) {
    switch (filterId) {
      case 'daily_core':
        return tierSpecs[0];
      case 'prayer_masjid':
        return tierSpecs[1];
      case 'relief_protection':
        return tierSpecs[2];
      case 'daily_moments':
        return tierSpecs[3];
      case 'duas_occasions':
        return tierSpecs[4];
      default:
        return null;
    }
  }

  /// Returns catalog categories matching [filterId], sorted by priority.
  static List<AthkarCategoryData> categoriesForFilter(
    AthkarCatalog catalog,
    String filterId,
  ) {
    final List<AthkarCategoryData> matched;
    switch (filterId) {
      case 'all':
        matched = [...catalog.categories];
        break;
      case 'daily_core':
        matched = catalog.categories
            .where((c) => tierSpecs[0].categoryIds.contains(normalizeId(c.id)))
            .toList();
        break;
      case 'prayer_masjid':
        const ids = {
          'after_prayer',
          'adhan_iqamah',
          'mosque_etiquette',
          'prayer_opening',
          'prayer_rukuh_sujud',
          'tashahhud_salat',
          'prayer_before_salam',
          'witr_istikharah',
          'prayer_sunan',
          'mosque_adhan',
        };
        matched = catalog.categories
            .where((c) => ids.contains(normalizeId(c.id)))
            .toList();
        break;
      case 'relief_protection':
        const ids = {
          'distress_relief',
          'protection_ruqyah',
          'sickness_ruqyah',
          'distress',
          'sickness_funerals',
        };
        matched = catalog.categories
            .where((c) => ids.contains(normalizeId(c.id)))
            .toList();
        break;
      case 'daily_moments':
        const ids = {
          'waking',
          'night_waking_dreams',
          'wudu_taharah',
          'home',
          'clothing_adornment',
          'food_drink',
          'travel',
          'social_manners',
          'nature_weather',
          'wudu_food',
        };
        matched = catalog.categories
            .where((c) => ids.contains(normalizeId(c.id)))
            .toList();
        break;
      case 'duas_occasions':
        const ids = {
          'salawat_nabi',
          'prophetic_duas',
          'quranic_duas',
          'marriage_family',
          'fasting_adhkar',
          'hajj_umrah',
          'funerals_graves',
          'duas',
          'fasting_hajj',
        };
        matched = catalog.categories
            .where((c) => ids.contains(normalizeId(c.id)))
            .toList();
        break;
      default:
        final target = normalizeId(filterId);
        matched = catalog.categories
            .where((c) => normalizeId(c.id) == target)
            .toList();
        break;
    }

    matched.sort(
      (a, b) => priorityRank(a.id).compareTo(priorityRank(b.id)),
    );
    return matched;
  }

  /// Lower number means higher daily frequency / priority.
  static int priorityRank(String id) {
    final normalized = normalizeId(id);
    if (normalized == 'prayer_sunan') return 6;
    if (normalized == 'mosque_adhan') return 7;
    if (normalized == 'distress') return 13;
    if (normalized == 'sickness_funerals') return 15;
    if (normalized == 'wudu_food') return 17;
    if (normalized == 'duas') return 23;
    if (normalized == 'fasting_hajj') return 25;
    return _priorityRankMap[normalized] ?? 999;
  }

  /// Groups all catalog categories into non-empty priority sections without
  /// dropping any unexpected or newly added categories.
  static List<AdhkarGroupedSection> partitionByTier(AthkarCatalog catalog) {
    final byNormalizedId = <String, AthkarCategoryData>{};
    for (final cat in catalog.categories) {
      byNormalizedId[normalizeId(cat.id)] = cat;
    }

    final placed = <String>{};
    final result = <AdhkarGroupedSection>[];

    for (final spec in tierSpecs) {
      final matched = <AthkarCategoryData>[];
      for (final id in spec.categoryIds) {
        final cat = byNormalizedId[id];
        if (cat != null && placed.add(id)) {
          matched.add(cat);
        }
      }
      if (matched.isNotEmpty) {
        result.add(AdhkarGroupedSection(spec: spec, categories: matched));
      }
    }

    // Preserve any uncategorized entries inside the last section so nothing is hidden.
    final extras = catalog.categories
        .where((c) => !placed.contains(normalizeId(c.id)))
        .toList();
    if (extras.isNotEmpty) {
      if (result.isNotEmpty) {
        final last = result.removeLast();
        result.add(
          AdhkarGroupedSection(
            spec: last.spec,
            categories: [...last.categories, ...extras],
          ),
        );
      } else {
        result.add(
          AdhkarGroupedSection(spec: tierSpecs.last, categories: extras),
        );
      }
    }

    return result;
  }

  static String normalizeId(String id) {
    final normalized = id.trim().toLowerCase();
    switch (normalized) {
      case 'afterprayer':
      case 'after prayer':
        return 'after_prayer';
      case 'beforeprayer':
        return 'before_prayer';
      case 'tasbih':
        return 'tasbeeh';
      case 'misc':
        return 'duas';
    }
    return normalized;
  }

  static String countLabel(String id, int total) {
    if (id == 'tasbeeh') return 'تسبيح';
    if (id == 'istighfar') return 'استغفار';
    if (id == 'salawat_nabi') return '$total صلاة';
    if (id == 'duas' || id == 'quranic_duas' || id == 'prophetic_duas') {
      return '$total دعاء';
    }
    return '$total ذكراً';
  }

  static void openCategory(
    BuildContext context,
    AthkarCategoryData? category, {
    ValueChanged<String>? onOpened,
  }) {
    if (category == null) return;
    final id = normalizeId(category.id);
    onOpened?.call(id);

    switch (id) {
      case 'morning':
        Navigator.push(
          context,
          buildFadeRoute(page: const MorningAthkarPage()),
        );
        return;
      case 'evening':
        Navigator.push(
          context,
          buildFadeRoute(page: const EveningAthkarPage()),
        );
        return;
      case 'after_prayer':
        Navigator.push(
          context,
          buildFadeRoute(page: const AfterPrayerAthkarPage()),
        );
        return;
      case 'tasbeeh':
        Navigator.push(
          context,
          buildFadeRoute(page: const TasbeehIstighfarPage(initialTabIndex: 0)),
        );
        return;
      case 'istighfar':
        Navigator.push(
          context,
          buildFadeRoute(page: const TasbeehIstighfarPage(initialTabIndex: 1)),
        );
        return;
      case 'duas':
        Navigator.push(context, buildFadeRoute(page: const DuasMiscPage()));
        return;
      case 'sleeping':
        Navigator.push(context, buildFadeRoute(page: const SleepingAthkarPage()));
        return;
    }
    final parsed = adhkarCategoryFromId(category.id) ?? AdhkarCategory.general;
    Navigator.push(
      context,
      buildFadeRoute(
        page: AdhkarSessionPage(
          category: parsed,
          categoryId: category.id,
          titleOverride: category.title,
          categoryData: category,
        ),
      ),
    );
  }

  static String fallbackSubtitle(String id) {
    switch (id) {
      case 'morning':
        return 'حصن اليوم وأوراد البركة';
      case 'evening':
        return 'حفظ النفس والسكينة والأمان';
      case 'after_prayer':
        return 'تسبيحات دبر الصلوات المكتوبة';
      case 'prayer_sunan':
        return 'أدعية الاستفتاح والركوع والوتر';
      case 'prayer_opening':
        return 'استفتاح الفريضة وقيام الليل';
      case 'prayer_rukuh_sujud':
        return 'تسبيحات الركوع وسجود التلاوة';
      case 'tashahhud_salat':
        return 'التحيات والصلاة الإبراهيمية';
      case 'prayer_before_salam':
        return 'الاستعاذة من الأربع والمأثور';
      case 'witr_istikharah':
        return 'دعاء الاستخارة وقنوت الوتر';
      case 'waking':
        return 'حمد الله والثناء بعد الانتباه';
      case 'night_waking_dreams':
        return 'دعاء التعار من الليل والفزع والرؤيا';
      case 'sleeping':
        return 'آية الكرسي وأدعية الفطرة';
      case 'clothing_adornment':
        return 'دعاء الثوب الجديد والمرآة ووضع الثياب';
      case 'marriage_family':
        return 'تهنئة المتزوج والمولود وتعويذ الذرية';
      case 'salawat_nabi':
        return 'الصيغ المباركة وأجر الصلاة على النبي ﷺ';
      case 'mosque_adhan':
        return 'إجابة المؤذن وآداب المسجد';
      case 'adhan_iqamah':
        return 'إجابة المؤذن ودعاء الوسيلة';
      case 'mosque_etiquette':
        return 'آداب المسجد والدخول باليمين';
      case 'home':
        return 'أذكار الدخول ولبس الثوب';
      case 'wudu_taharah':
        return 'سنن الوضوء وأذكار الخلاء';
      case 'wudu_food':
        return 'سنن الوضوء وطهارة البدن';
      case 'food_drink':
        return 'آداب الطعام والشراب والحمد';
      case 'travel':
        return 'دعاء الركوب وتوديع المسافر';
      case 'distress':
      case 'distress_relief':
        return 'دعاء ذي النون وتفريج الكرب';
      case 'protection_ruqyah':
        return 'التحصين ودفع العين والحسد';
      case 'sickness_funerals':
        return 'عيادة المريض وصلاة الجنازة';
      case 'sickness_ruqyah':
        return 'عيادة المريض والرقية النبوية';
      case 'funerals_graves':
        return 'صلاة الجنازة وزيارة المقابر';
      case 'nature_weather':
        return 'دعاء الغيث والرياح والكسوف';
      case 'social_manners':
        return 'كفارة المجلس وإفشاء السلام';
      case 'fasting_hajj':
        return 'أدعية الصيام ومناسك الحج';
      case 'fasting_adhkar':
        return 'دعاء الإفطار وليلة القدر';
      case 'hajj_umrah':
        return 'التلبية ومناسك الحج والعمرة';
      case 'tasbeeh':
        return 'الباقيات الصالحات والأجور';
      case 'istighfar':
        return 'سيد الاستغفار ومحو الذنوب';
      case 'quranic_duas':
        return 'دعوات الأنبياء في التنزيل';
      case 'prophetic_duas':
        return 'جوامع الأدعية النبوية الشريفة';
      case 'duas':
      default:
        return 'جوامع الدعاء من السنة والقرآن';
    }
  }

  static IconData iconForCategory(String id) {
    return switch (id) {
      'morning' => Icons.wb_sunny_rounded,
      'evening' => Icons.nights_stay_rounded,
      'after_prayer' || 'mosque_etiquette' => Icons.mosque_rounded,
      'prayer_sunan' => Icons.access_time_filled_rounded,
      'prayer_opening' || 'salawat_nabi' => Icons.auto_awesome_rounded,
      'prayer_rukuh_sujud' => Icons.accessibility_new_rounded,
      'tashahhud_salat' => Icons.favorite_border_rounded,
      'prayer_before_salam' => Icons.mark_chat_read_rounded,
      'witr_istikharah' || 'night_waking_dreams' => Icons.nights_stay_outlined,
      'waking' => Icons.wb_twilight_rounded,
      'sleeping' => Icons.bedtime_rounded,
      'clothing_adornment' => Icons.checkroom_rounded,
      'marriage_family' => Icons.family_restroom_rounded,
      'mosque_adhan' || 'adhan_iqamah' => Icons.notifications_active_rounded,
      'home' => Icons.cottage_rounded,
      'wudu_taharah' || 'wudu_food' => Icons.clean_hands_rounded,
      'food_drink' => Icons.restaurant_rounded,
      'travel' || 'hajj_umrah' => Icons.explore_rounded,
      'distress' || 'distress_relief' => Icons.shield_rounded,
      'protection_ruqyah' => Icons.verified_user_rounded,
      'sickness_funerals' || 'sickness_ruqyah' => Icons.healing_rounded,
      'funerals_graves' => Icons.hourglass_bottom_rounded,
      'nature_weather' => Icons.cloud_queue_rounded,
      'social_manners' => Icons.diversity_3_rounded,
      'fasting_hajj' || 'fasting_adhkar' => Icons.brightness_medium_rounded,
      'tasbeeh' => Icons.fingerprint_rounded,
      'istighfar' => Icons.restart_alt_rounded,
      'prophetic_duas' => Icons.format_quote_rounded,
      _ => Icons.menu_book_rounded,
    };
  }
}
