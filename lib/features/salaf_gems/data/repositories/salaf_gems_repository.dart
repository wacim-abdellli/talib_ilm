import 'package:flutter/foundation.dart';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/salaf_filter_models.dart';
import '../models/salaf_gem.dart';

List<SalafGem> _parseSalafGemsJson(String jsonString) {
  final dynamic decoded = json.decode(jsonString);
  if (decoded is Map<String, dynamic> && decoded['gems'] is List) {
    final rawList = decoded['gems'] as List;
    final list = rawList
        .whereType<Map<String, dynamic>>()
        .map(SalafGem.fromJson)
        .where((g) => g.text.isNotEmpty)
        .toList();
    // Deterministically mix gems so that every browsing view displays
    // a rich, diverse mix of sahaba, scholars, and topics.
    list.shuffle(Random(114));
    return List<SalafGem>.unmodifiable(list);
  }
  return const [];
}

class SalafGemsRepository {
  SalafGemsRepository._();
  static final SalafGemsRepository instance = SalafGemsRepository._();

  static const String _favStorageKey = 'talib_ilm_salaf_gems_favorites_v1';
  static const String _dailyCacheKey = 'talib_ilm_daily_gem_v1';
  static const String _assetPath = 'assets/data/salaf_gems.json';

  static const SalafGem fallbackGem = SalafGem(
    id: 'gem_default_01',
    author: 'عمر بن الخطاب رضي الله عنه',
    role: 'أمير المؤمنين وصحابي جليل',
    category: 'أقوال الصحابة',
    topic: 'الصدق والأمانة',
    text: 'لَا تَنْظُرُوا إِلَى صِيَامِ أَحَدٍ وَلَا صَلَاتِهِ، وَلَكِنِ انْظُرُوا إِلَى صِدْقِ حَدِيثِهِ إِذَا حَدَّثَ، وَأَمَانَتِهِ إِذَا ائْتُمِنَ، وَوَرَعِهِ إِذَا أَشْفَى.',
    sourceRef: 'حلية الأولياء لأبي نعيم (3/ 27)',
  );

  SalafGem getFallbackGem() {
    if (_cachedGems != null && _cachedGems!.isNotEmpty) {
      return _cachedGems!.first;
    }
    if (_cachedDailyDateKey == _todayDateKey() && _cachedDailyGem != null) {
      return _cachedDailyGem!;
    }
    return fallbackGem;
  }

  List<SalafGem>? _cachedGems;
  Future<List<SalafGem>>? _loadingFuture;
  SalafGem? _cachedDailyGem;
  String? _cachedDailyDateKey;
  Set<String>? _favoriteIds;
  Map<String, int>? _cachedScholarCounts;
  Map<String, int>? _cachedTopicCounts;
  final Random _random = Random();

  static String _todayDateKey() {
    final now = DateTime.now();
    return '${now.year}-${now.month}-${now.day}';
  }

  /// For testing overrides
  @visibleForTesting
  void setMockGems(List<SalafGem> gems) {
    _loadingFuture = null;
    _cachedGems = List.unmodifiable(gems);
    _cachedDailyGem = null;
    _cachedDailyDateKey = null;
    _cachedScholarCounts = null;
    _cachedTopicCounts = null;
  }

  /// For testing overrides
  @visibleForTesting
  void setMockFavorites(Set<String> favs) {
    _favoriteIds = Set.from(favs);
  }

  Future<List<SalafGem>> getAllGems() async {
    if (_cachedGems != null) {
      return _cachedGems!;
    }
    if (_loadingFuture != null) {
      return _loadingFuture!;
    }
    _loadingFuture = _loadAllGemsInternal();
    return _loadingFuture!;
  }

  Future<List<SalafGem>> _loadAllGemsInternal() async {
    try {
      final jsonString = await rootBundle.loadString(_assetPath);
      final parsed = await compute(_parseSalafGemsJson, jsonString);
      if (parsed.isNotEmpty) {
        _cachedGems = parsed;
        return _cachedGems!;
      }
    } catch (_) {
      _cachedGems = const [fallbackGem];
    } finally {
      _loadingFuture = null;
    }
    return _cachedGems ?? const [fallbackGem];
  }

  Future<SalafGem> getDailyGem({DateTime? customDate}) async {
    final existing = _cachedGems;
    if (existing == null && customDate == null) {
      final dateKey = _todayDateKey();
      if (_cachedDailyDateKey == dateKey && _cachedDailyGem != null) {
        return _cachedDailyGem!;
      }
      try {
        final prefs = await SharedPreferences.getInstance();
        final raw = prefs.getString(_dailyCacheKey);
        if (raw != null && raw.isNotEmpty) {
          final map = json.decode(raw);
          if (map is Map<String, dynamic> &&
              map['date'] == dateKey &&
              map['gem'] is Map<String, dynamic>) {
            final restored = SalafGem.fromJson(
              map['gem'] as Map<String, dynamic>,
            );
            if (restored.text.isNotEmpty) {
              _cachedDailyGem = restored;
              _cachedDailyDateKey = dateKey;
              return restored;
            }
          }
        }
      } catch (_) {}
    }

    final gems = await getAllGems();
    if (gems.isEmpty) {
      return const SalafGem(
        id: 'gem_empty',
        author: 'من درر السلف',
        role: '',
        category: 'درر السلف',
        topic: 'طلب العلم',
        text: 'العلم ما نفع، ليس العلم ما حفظ.',
        sourceRef: 'الإمام الشافعي',
      );
    }
    final now = customDate ?? DateTime.now();
    final dayOfYear = now.difference(DateTime(now.year, 1, 1)).inDays;
    final index = (now.year * 365 + dayOfYear) % gems.length;
    final selected = gems[index];

    if (customDate == null) {
      final dateKey = _todayDateKey();
      _cachedDailyGem = selected;
      _cachedDailyDateKey = dateKey;
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(
          _dailyCacheKey,
          json.encode({'date': dateKey, 'gem': selected.toJson()}),
        );
      } catch (_) {}
    }
    return selected;
  }

  Future<SalafGem> getRandomGem({String? excludingId}) async {
    final gems = await getAllGems();
    if (gems.isEmpty) return (await getDailyGem());
    if (gems.length == 1) return gems.first;

    SalafGem candidate;
    int tries = 0;
    do {
      candidate = gems[_random.nextInt(gems.length)];
      tries++;
    } while (candidate.id == excludingId && tries < 5);

    return candidate;
  }

  List<SalafScholarItem> getScholars() {
    return SalafFilterData.scholars;
  }

  List<SalafTopicItem> getTopics() {
    return SalafFilterData.topics;
  }

  Future<Map<String, int>> getScholarCounts() async {
    if (_cachedScholarCounts != null) return _cachedScholarCounts!;
    final gems = await getAllGems();
    final counts = <String, int>{};

    for (final s in SalafFilterData.scholars) {
      if (s.id == 'all') {
        counts[s.id] = gems.length;
      } else {
        counts[s.id] = gems.where((g) => g.author.contains(s.queryKeyword)).length;
      }
    }
    _cachedScholarCounts = counts;
    return counts;
  }

  Future<Map<String, int>> getTopicCounts() async {
    if (_cachedTopicCounts != null) return _cachedTopicCounts!;
    final gems = await getAllGems();
    final counts = <String, int>{};

    for (final t in SalafFilterData.topics) {
      if (t.id == 'all') {
        counts[t.id] = gems.length;
      } else {
        counts[t.id] = gems.where((g) {
          for (final kw in t.matchKeywords) {
            if (g.topic.contains(kw) ||
                g.category.contains(kw) ||
                (t.id == 'sifat_al_safwah' && g.sourceRef.contains('صفة الصفوة'))) {
              return true;
            }
          }
          return false;
        }).length;
      }
    }
    _cachedTopicCounts = counts;
    return counts;
  }

  static const List<String> canonicalCategoryOrder = [
    'الكل',
    'أقوال الصحابة',
    'درر السلف',
    'درر الدعاة المعاصرين',
    'فوائد من كتب ابن تيمية',
    'فوائد من كتب ابن القيم',
    'خواطر قرآنية ووقفات تدبرية',
    'فوائد المحققين',
    'في طلب العلم',
    'فضائل الأعمال',
    'وصايا نبوية',
    'أحاديث قدسية',
  ];

  Future<List<String>> getAllCategories() async {
    final gems = await getAllGems();
    final set = <String>{};
    for (final g in gems) {
      if (g.category.isNotEmpty) set.add(g.category);
    }
    final ordered = <String>['الكل'];
    for (final cat in canonicalCategoryOrder) {
      if (cat != 'الكل' && set.contains(cat)) {
        ordered.add(cat);
      }
    }
    for (final cat in set) {
      if (!ordered.contains(cat)) {
        ordered.add(cat);
      }
    }
    return ordered;
  }

  Future<List<String>> getTopAuthors() async {
    return SalafFilterData.scholars.map((s) => s.displayName).toList();
  }

  Future<List<SalafGem>> searchGems({
    String? query,
    String? category,
    String? author,
  }) {
    return filterGems(
      query: query,
      category: category,
      scholarQuery: author,
    );
  }

  Future<List<SalafGem>> filterGems({
    String? query,
    String? category,
    String? scholarQuery,
    SalafTopicItem? topic,
    bool onlyFavorites = false,
  }) async {
    final gems = await getAllGems();
    final favIds = await getFavoriteIds();

    final cleanQuery = query?.trim().toLowerCase();
    final hasQuery = cleanQuery != null && cleanQuery.isNotEmpty;

    return gems.where((gem) {
      if (onlyFavorites && !favIds.contains(gem.id)) {
        return false;
      }

      if (category != null && category != 'الكل') {
        if (category == 'فوائد من كتب ابن تيمية') {
          if (gem.category != 'فوائد من كتب ابن تيمية' && !gem.author.contains('ابن تيمية')) {
            return false;
          }
        } else if (category == 'فوائد من كتب ابن القيم') {
          if (gem.category != 'فوائد من كتب ابن القيم' && !gem.author.contains('ابن القيم')) {
            return false;
          }
        } else if (category == 'خواطر قرآنية ووقفات تدبرية') {
          if (gem.category != 'خواطر قرآنية ووقفات تدبرية' && !gem.topic.contains('تدبر')) {
            return false;
          }
        } else if (category == 'درر الدعاة المعاصرين') {
          if (gem.category != 'درر الدعاة المعاصرين') {
            return false;
          }
        } else if (gem.category != category) {
          return false;
        }
      }

      // STRICT AUTHOR MATCHING: Only check gem.author, never text or sourceRef!
      if (scholarQuery != null && scholarQuery != 'الكل') {
        if (!gem.author.contains(scholarQuery)) {
          return false;
        }
      }

      // STRICT TOPIC MATCHING
      if (topic != null && topic.id != 'all') {
        bool match = false;
        for (final kw in topic.matchKeywords) {
          if (gem.topic.contains(kw) ||
              gem.category.contains(kw) ||
              (topic.id == 'sifat_al_safwah' && gem.sourceRef.contains('صفة الصفوة'))) {
            match = true;
            break;
          }
        }
        if (!match) return false;
      }

      if (hasQuery) {
        final matchesText = gem.text.toLowerCase().contains(cleanQuery);
        final matchesAuthor = gem.author.toLowerCase().contains(cleanQuery);
        final matchesTopic = gem.topic.toLowerCase().contains(cleanQuery);
        final matchesRef = gem.sourceRef.toLowerCase().contains(cleanQuery);
        if (!matchesText && !matchesAuthor && !matchesTopic && !matchesRef) {
          return false;
        }
      }

      return true;
    }).toList();
  }

  Future<Set<String>> getFavoriteIds() async {
    if (_favoriteIds != null) return _favoriteIds!;
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = prefs.getStringList(_favStorageKey) ?? [];
      _favoriteIds = list.toSet();
    } catch (_) {
      _favoriteIds = <String>{};
    }
    return _favoriteIds!;
  }

  Future<bool> isFavorite(String id) async {
    final ids = await getFavoriteIds();
    return ids.contains(id);
  }

  Future<bool> toggleFavorite(String id) async {
    final ids = await getFavoriteIds();
    final willFavorite = !ids.contains(id);
    if (willFavorite) {
      ids.add(id);
    } else {
      ids.remove(id);
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_favStorageKey, ids.toList(growable: false));
    } catch (_) {}
    return willFavorite;
  }
}
