import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/constants/app_policy.dart';
import 'quran_http_streamer.dart';

/// Millisecond-accurate start and end boundaries for a single Ayah inside a
/// full-Surah MP3 recording.
@immutable
class AyahTimingSpan {
  final int ayah;
  final int startMs;
  final int endMs;

  const AyahTimingSpan({
    required this.ayah,
    required this.startMs,
    required this.endMs,
  });
}

/// Fetches, caches, and serves exact per-Ayah timestamps from MP3Quran's
/// `ayat_timing` endpoint so full-Surah reciters seek cleanly to the very start
/// of any chosen Ayah instead of relying on linear character-length estimates.
class QuranAyahTimingService {
  QuranAyahTimingService._();

  static const String _prefsPrefix = 'ayat_timing_v1_';
  static const int _maxPayloadBytes = 256 * 1024;
  static const Duration _fetchTimeout = AppPolicy.networkTimeout;

  static final Map<String, Map<int, AyahTimingSpan>> _memoryCache = {};
  static final Map<String, Future<Map<int, AyahTimingSpan>?>> _inFlight = {};

  static String _cacheKey(int timingReadId, int surah) =>
      '${timingReadId}_$surah';

  @visibleForTesting
  static void setTimingsForTesting(
    int timingReadId,
    int surah,
    List<AyahTimingSpan> spans,
  ) {
    final map = <int, AyahTimingSpan>{};
    for (final span in spans) {
      if (span.ayah >= 1) {
        map[span.ayah] = span;
      }
    }
    _memoryCache[_cacheKey(timingReadId, surah)] = map;
  }

  @visibleForTesting
  static void resetForTesting() {
    _memoryCache.clear();
    _inFlight.clear();
  }

  /// Synchronous cache lookup returning exact timings if already fetched or
  /// seeded, or `null` otherwise.
  static Map<int, AyahTimingSpan>? getCachedTiming(
    int? timingReadId,
    int surah,
  ) {
    if (timingReadId == null || surah < 1 || surah > 114) return null;
    return _memoryCache[_cacheKey(timingReadId, surah)];
  }

  /// Fetches and caches millisecond-accurate timings for ([timingReadId], [surah]).
  /// Returns `null` silently on timeout/offline so callers can fall back smoothly.
  static Future<Map<int, AyahTimingSpan>?> fetchSurahTimings(
    int? timingReadId,
    int surah,
  ) async {
    if (timingReadId == null || surah < 1 || surah > 114) return null;
    final key = _cacheKey(timingReadId, surah);
    final cached = _memoryCache[key];
    if (cached != null) return cached;

    final pending = _inFlight[key];
    if (pending != null) return pending;

    final future = _loadOrFetchTimings(timingReadId, surah, key);
    _inFlight[key] = future;
    try {
      return await future;
    } finally {
      _inFlight.remove(key);
    }
  }

  static Future<Map<int, AyahTimingSpan>?> _loadOrFetchTimings(
    int timingReadId,
    int surah,
    String key,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final rawCached = prefs.getString('$_prefsPrefix$key');
      if (rawCached != null && rawCached.isNotEmpty) {
        final parsed = _parseTimingJson(rawCached);
        if (parsed != null && parsed.isNotEmpty) {
          _memoryCache[key] = parsed;
          return parsed;
        }
      }

      final uri = Uri.parse(
        'https://www.mp3quran.net/api/v3/ayat_timing?surah=$surah&read=$timingReadId',
      );
      final body = await QuranHttpStreamer.fetchStreamedStringWithLimit(
        uri,
        maxBytes: _maxPayloadBytes,
        timeout: _fetchTimeout,
      );
      final parsed = _parseTimingJson(body);
      if (parsed != null && parsed.isNotEmpty) {
        _memoryCache[key] = parsed;
        unawaited(prefs.setString('$_prefsPrefix$key', body));
        return parsed;
      }
    } catch (_) {
      // Offline / timeout fallback handled smoothly by HifdhAudioRangeHelper.
    }
    return null;
  }

  static Map<int, AyahTimingSpan>? _parseTimingJson(String rawJson) {
    final decoded = jsonDecode(rawJson);
    if (decoded is! List) return null;

    final map = <int, AyahTimingSpan>{};
    for (final entry in decoded) {
      if (entry is! Map) continue;
      final ayah = (entry['ayah'] as num?)?.toInt();
      final start = (entry['start_time'] as num?)?.toInt();
      final end = (entry['end_time'] as num?)?.toInt();
      if (ayah == null || ayah < 1 || start == null || end == null) continue;
      if (start < 0 || end <= start) continue;
      map[ayah] = AyahTimingSpan(ayah: ayah, startMs: start, endMs: end);
    }
    return map.isEmpty ? null : map;
  }
}
