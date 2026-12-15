import 'dart:async' show unawaited;

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/ilm/data/services/mutun_audio_service.dart';

/// Persists whether the library, books, and quizzes (`العلم`) surfaces are
/// temporarily hidden in favor of a compact Quran, Prayer, and Adhkar view.
///
/// Switching this flag never deletes reading progress, bookmarks, downloads,
/// or favorites; disabling it restores the full workspace intact.
class IlmVisibilityService extends ChangeNotifier {
  static const String _prefKey = 'ui_compact_worship_mode_v1';

  bool _isIlmHidden = false;

  bool get isIlmHidden => _isIlmHidden;

  /// Loads the saved display mode preference from local storage.
  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getBool(_prefKey) ?? false;
      if (_isIlmHidden != saved) {
        _isIlmHidden = saved;
        notifyListeners();
      }
    } catch (_) {}
  }

  /// Updates the compact display mode preference and persists it locally.
  Future<void> setIlmHidden(bool hidden) async {
    if (_isIlmHidden == hidden) return;
    _isIlmHidden = hidden;
    notifyListeners();

    if (hidden) {
      try {
        unawaited(MutunAudioService().stop());
      } catch (_) {}
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_prefKey, hidden);
    } catch (_) {}
  }

  /// Resets in-memory visibility state for deterministic test isolation.
  @visibleForTesting
  void resetForTesting() {
    _isIlmHidden = false;
    notifyListeners();
  }
}
