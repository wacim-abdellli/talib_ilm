import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../app/constants/app_strings.dart';
import '../constants/app_policy.dart';
import '../../features/prayer/data/models/prayer_models.dart';
import '../../features/prayer/presentation/widgets/prayer_widget_state_evaluator.dart';
import 'adhan_service.dart';
import 'adhan_settings_service.dart';
import 'adhkar_reminder_service.dart';
import 'home_widget_service.dart';
import 'iqama_timing_policy.dart';
import 'notification_service.dart';
import 'prayer_notification_details_builder.dart';
import 'prayer_schedule_service.dart';
import 'prayer_time_service.dart';

part 'foreground_prayer_adhkar_helper.dart';

class ActivePrayerAlert {
  final String prayerName;
  final DateTime prayerTime;
  final PrayerNotificationMode mode;
  final AdhanSound sound;

  const ActivePrayerAlert({
    required this.prayerName,
    required this.prayerTime,
    required this.mode,
    required this.sound,
  });
}

/// App-wide foreground prayer monitoring service.
///
/// Ensures that when the user has the app open (or opens the app during prayer time),
/// the Adhan audio plays reliably, the instant system heads-up notification is posted,
/// and an in-app dignified prayer alert banner is displayed with mute/stop controls.
class ForegroundPrayerService {
  static final ForegroundPrayerService _instance =
      ForegroundPrayerService._internal();
  factory ForegroundPrayerService() => _instance;
  ForegroundPrayerService._internal();

  Timer? _initialTimer;
  Timer? _timer;
  Timer? _widgetTimer;
  Timer? _activeAlertExpiryTimer;
  StreamSubscription<PlayerState>? _playerSub;
  PrayerTimeService _prayerTimeService = PrayerTimeService();
  AdhanSettingsService _adhanSettingsService = AdhanSettingsService();
  AdhanService _adhanService = AdhanService();
  NotificationService _notificationService = NotificationService();
  DateTime Function() _now = DateTime.now;
  bool _skipWidgetUpdatesForTesting = false;
  DateTime? _foregroundSessionStartedAt;
  bool _sawAdhanPlayingForActiveAlert = false;

  final ValueNotifier<ActivePrayerAlert?> activeAlert =
      ValueNotifier<ActivePrayerAlert?>(null);
  final Set<String> _alertedKeys = <String>{};
  final Set<String> _inFlightAlertKeys = <String>{};
  bool _initialized = false;

  bool get isPolling => _timer != null && _timer!.isActive;

  /// Determines whether the foreground app should play in-app Adhan audio
  /// and display the top prayer banner for a prayer inside the [0, 90s] window.
  ///
  /// When the user was outside the app at [prayerTime] and opens/resumes the
  /// app afterward, the OS alarm already handled the Adhan — never replay
  /// audio or pop up the top banner unless OS scheduling explicitly failed.
  @visibleForTesting
  static bool shouldTriggerForegroundAdhan({
    required DateTime prayerTime,
    required DateTime now,
    required DateTime? foregroundSessionStartedAt,
    required bool? wasOsScheduled,
  }) {
    final diffSec = now.difference(prayerTime).inSeconds;
    if (diffSec < 0 || diffSec > 90) return false;

    final appWasAlreadyForeground =
        foregroundSessionStartedAt != null &&
        !foregroundSessionStartedAt.isAfter(prayerTime);
    if (appWasAlreadyForeground) {
      return true;
    }

    return wasOsScheduled == false;
  }

  Future<void> init() async {
    if (!_initialized) {
      _initialized = true;
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getStringList('adhan_alerted_keys') ?? [];
      _alertedKeys.addAll(saved);
    }

    _attachPlayerSubscription();
  }

  void _attachPlayerSubscription() {
    // Auto-dismiss alert when audio finishes or is stopped via external media controls
    _playerSub?.cancel();
    _playerSub = _adhanService.playerStateStream.listen((state) {
      if (state.playing && activeAlert.value != null) {
        _sawAdhanPlayingForActiveAlert = true;
      }
      final stoppedAfterPlaying =
          _sawAdhanPlayingForActiveAlert &&
          !state.playing &&
          state.processingState == ProcessingState.idle;
      if (state.processingState == ProcessingState.completed ||
          stoppedAfterPlaying) {
        _sawAdhanPlayingForActiveAlert = false;
        _activeAlertExpiryTimer?.cancel();
        _activeAlertExpiryTimer = null;
        if (activeAlert.value != null) {
          activeAlert.value = null;
        }
        unawaited(_notificationService.cancelActivePrayerAlertsOnly());
      }
    });
  }

  void start() {
    unawaited(init());
    _foregroundSessionStartedAt ??= _now();
    _attachPlayerSubscription();
    _initialTimer?.cancel();
    _timer?.cancel();
    _widgetTimer?.cancel();
    _initialTimer = Timer(AppPolicy.oneSecond, _check);
    _timer = Timer.periodic(AppPolicy.pollingStandard, (_) => _check());
    _widgetTimer = Timer.periodic(
      AppPolicy.pollingActive,
      (_) => _checkAndUpdateWidgetsIfNeeded(),
    );
    _checkAndUpdateWidgetsIfNeeded();
  }

  /// Pauses foreground periodic UI polling when app is minimized/paused/hidden.
  /// Preserves active alerts and audio completion subscriptions.
  void pausePolling() {
    _foregroundSessionStartedAt = null;
    _initialTimer?.cancel();
    _initialTimer = null;
    _timer?.cancel();
    _timer = null;
    _widgetTimer?.cancel();
    _widgetTimer = null;
    _lastWidgetPhaseKey = null;
  }

  void stop() {
    pausePolling();
    _sawAdhanPlayingForActiveAlert = false;
    _activeAlertExpiryTimer?.cancel();
    _activeAlertExpiryTimer = null;
    _playerSub?.cancel();
    _playerSub = null;
    activeAlert.value = null;
  }

  @visibleForTesting
  void configureForTesting({
    PrayerTimeService? prayerTimeService,
    AdhanSettingsService? adhanSettingsService,
    AdhanService? adhanService,
    NotificationService? notificationService,
    DateTime Function()? now,
    DateTime? foregroundSessionStartedAt,
    bool skipWidgetUpdates = true,
  }) {
    if (prayerTimeService != null) _prayerTimeService = prayerTimeService;
    if (adhanSettingsService != null) {
      _adhanSettingsService = adhanSettingsService;
    }
    if (adhanService != null) _adhanService = adhanService;
    if (notificationService != null) _notificationService = notificationService;
    if (now != null) _now = now;
    _foregroundSessionStartedAt = foregroundSessionStartedAt;
    _skipWidgetUpdatesForTesting = skipWidgetUpdates;
  }

  @visibleForTesting
  void resetForTesting() {
    stop();
    _prayerTimeService = PrayerTimeService();
    _adhanSettingsService = AdhanSettingsService();
    _adhanService = AdhanService();
    _notificationService = NotificationService();
    _now = DateTime.now;
    _skipWidgetUpdatesForTesting = false;
    _foregroundSessionStartedAt = null;
    _sawAdhanPlayingForActiveAlert = false;
    _alertedKeys.clear();
    _inFlightAlertKeys.clear();
    _initialized = false;
    _lastWidgetPhaseKey = null;
    activeAlert.value = null;
  }

  @visibleForTesting
  Set<String> get alertedKeysForTesting => Set.unmodifiable(_alertedKeys);

  @visibleForTesting
  Future<void> checkForTesting() => _check();

  void _trimAlertedKeys() {
    if (_alertedKeys.length > 50) {
      final list = _alertedKeys.toList();
      _alertedKeys.clear();
      _alertedKeys.addAll(list.sublist(list.length - 50));
    }
  }

  Future<void> _markAlerted(String key) async {
    _alertedKeys.add(key);
    _trimAlertedKeys();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('adhan_alerted_keys', _alertedKeys.toList());
  }

  String? _lastWidgetPhaseKey;

  void _checkAndUpdateWidgetsIfNeeded() {
    if (_skipWidgetUpdatesForTesting) return;
    final now = _now();
    _prayerTimeService
        .getPrayerTimesDay()
        .then((day) async {
          final iqamaOverrides = (await _adhanSettingsService.getSettings())
              .iqamaMinutesAfterAdhan;
          final eval = PrayerWidgetStateEvaluator.evaluate(
            now: now,
            all: day.prayers,
            iqamaOverrides: iqamaOverrides,
          );
          final key =
              '${eval.activePrayerName}_${eval.phase.name}_${now.hour}:${now.minute}';
          if (key != _lastWidgetPhaseKey) {
            _lastWidgetPhaseKey = key;
            unawaited(
              HomeWidgetService.updateAllWidgets(
                prayerDay: day,
                referenceTime: now,
              ),
            );
          }
        })
        .catchError((_) {});
  }

  /// Marks any prayer currently in the active notification window (or matching
  /// [payload]) as already handled so returning to the app never replays Adhan
  /// or re-opens the top prayer banner.
  Future<void> markActivePrayerHandled({String? payload}) async {
    try {
      await init();
      final now = _now();
      final day = await _prayerTimeService.getPrayerTimesDay();
      final todayStr = _formatDate(day.date);
      final normalizedPayload = payload?.trim().toLowerCase() ?? '';
      for (final entry in day.prayers.entries) {
        final name = entry.key;
        if (name.contains('الشروق')) continue;
        final diffSec = now.difference(entry.value).inSeconds;
        final inActiveWindow = diffSec >= -60 && diffSec <= 360;
        final matchesPayload =
            normalizedPayload.isNotEmpty &&
            (normalizedPayload.contains(name.toLowerCase()) ||
                (name == 'الظهر' && normalizedPayload.contains('جمعة')));
        if (inActiveWindow || (matchesPayload && diffSec >= -60 && diffSec <= 900)) {
          await _markAlerted('${todayStr}_$name');
        }
      }
    } catch (e) {
      debugPrint('markActivePrayerHandled error: $e');
    }
  }

  Future<void> dismissAlert() async {
    final current = activeAlert.value;
    _sawAdhanPlayingForActiveAlert = false;
    _activeAlertExpiryTimer?.cancel();
    _activeAlertExpiryTimer = null;
    await _adhanService.stop();
    await _notificationService.cancelActivePrayerAlertsOnly();
    activeAlert.value = null;
    if (current != null) {
      final dateStr = _formatDate(current.prayerTime);
      final baseName = current.prayerName.contains('الجمعة')
          ? 'الظهر'
          : current.prayerName;
      await _markAlerted('${dateStr}_$baseName');
    }
  }

  String _formatDate(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  void _showActiveAlert(ActivePrayerAlert alert) {
    _sawAdhanPlayingForActiveAlert = false;
    _activeAlertExpiryTimer?.cancel();
    activeAlert.value = alert;
    _activeAlertExpiryTimer = Timer(
      const Duration(
        milliseconds:
            PrayerNotificationDetailsBuilder.prayerNotificationTimeoutMs,
      ),
      () => unawaited(_expireActiveAlert(alert)),
    );
  }

  Future<void> _expireActiveAlert(ActivePrayerAlert expected) async {
    final current = activeAlert.value;
    if (current == null ||
        current.prayerName != expected.prayerName ||
        current.prayerTime != expected.prayerTime) {
      return;
    }
    _sawAdhanPlayingForActiveAlert = false;
    _activeAlertExpiryTimer = null;
    activeAlert.value = null;
    await _adhanService.stop();
    await _notificationService.cancelActivePrayerAlertsOnly();
  }

  Future<void> _check() async {
    try {
      await init();
      final now = _now();
      try {
        await _checkAdhkarReminders(now);
      } catch (e) {
        debugPrint('Foreground Adhkar check failed: $e');
      }
      try {
        await _checkSurahAlKahfFallback(now);
      } catch (e) {
        debugPrint('Foreground Surah Al-Kahf check failed: $e');
      }

      final settings = await _adhanSettingsService.getSettings();
      if (!settings.enabled) {
        if (activeAlert.value != null || _adhanService.isPlaying) {
          await dismissAlert();
        }
        return;
      }

      final day = await _prayerTimeService.getPrayerTimesDay();
      final todayStr = _formatDate(day.date);

      // Keep only keys from today
      _alertedKeys.removeWhere((k) => !k.startsWith(todayStr));

      for (final entry in day.prayers.entries) {
        final name = entry.key;
        final time = entry.value;

        // Skip Sunrise (الشروق) for adhan
        if (name.contains('الشروق')) continue;

        final mode = settings.modeForPrayer(name);
        if (mode == PrayerNotificationMode.off) continue;

        final isJumua =
            day.date.weekday == DateTime.friday &&
            (name.contains('الظهر') || name == 'الظهر');
        final effectiveName = isJumua ? 'صلاة الجمعة' : name;

        // 1. Advance reminder check in foreground (e.g. 15 minutes before)
        final notifyBefore = settings.notifyBeforeMinutes.toInt();
        if (notifyBefore > 0) {
          final preTime = time.subtract(Duration(minutes: notifyBefore));
          final preDiff = now.difference(preTime);
          if (preDiff.inSeconds >= -60 && preDiff.inSeconds <= 60) {
            final preAlertKey = '${todayStr}_pre_$name';
            if (!_alertedKeys.contains(preAlertKey) &&
                _inFlightAlertKeys.add(preAlertKey)) {
              try {
                final scheduled = await _eventWasScheduled(
                  date: day.date,
                  prayerName: name,
                  event: PrayerScheduleEvent.prePrayer,
                );
                if (PrayerScheduleService.shouldUseForegroundFallback(
                  scheduled,
                )) {
                  final orderIndex = AppStrings.prayerOrder.indexOf(name);
                  final preNotifId = 750 + (orderIndex >= 0 ? orderIndex : 0);
                  try {
                    await _notificationService.showInstantPrePrayerNotification(
                      id: preNotifId,
                      prayerName: effectiveName,
                      minutesBefore: notifyBefore,
                      isJumua: isJumua,
                    );
                  } catch (e) {
                    debugPrint('Foreground pre-prayer notification failed: $e');
                  }
                }
                await _markAlerted(preAlertKey);
              } finally {
                _inFlightAlertKeys.remove(preAlertKey);
              }
            }
          }
        }

        // Recover Iqama delivery only when the OS did not confirm ownership.
        // Iqama offsets match the schedule service and Friday Dhuhr is Jumua.
        if (settings.iqamaReminders) {
          final iqamaMinutes = IqamaTimingPolicy.minutesAfterAdhan(
            name,
            isJumua: isJumua,
            configuredMinutes: settings.iqamaMinutesAfterAdhan,
          );
          final iqamaTime = time.add(Duration(minutes: iqamaMinutes));
          final iqamaDiff = now.difference(iqamaTime).inSeconds;
          if (iqamaDiff >= -60 && iqamaDiff <= 60) {
            final iqamaAlertKey = '${todayStr}_iqama_$name';
            if (!_alertedKeys.contains(iqamaAlertKey) &&
                _inFlightAlertKeys.add(iqamaAlertKey)) {
              try {
                final scheduled = await _eventWasScheduled(
                  date: day.date,
                  prayerName: name,
                  event: PrayerScheduleEvent.iqama,
                );
                if (PrayerScheduleService.shouldUseForegroundFallback(
                  scheduled,
                )) {
                  final orderIndex = _prayerScheduleIndex(day, name);
                  await _notificationService.showInstantIqamaNotification(
                    id: 3000 + (orderIndex >= 0 ? orderIndex : 0),
                    prayerName: effectiveName,
                    isJumua: isJumua,
                  );
                }
                await _markAlerted(iqamaAlertKey);
              } catch (e) {
                debugPrint('Foreground Iqama notification failed: $e');
              } finally {
                _inFlightAlertKeys.remove(iqamaAlertKey);
              }
            }
          }
        }

        // 2. Check if now is within [prayerTime, prayerTime + 90 seconds]
        final diff = now.difference(time);
        if (diff.inSeconds >= 0 && diff.inSeconds <= 90) {
          final alertKey = '${todayStr}_$name';
          if (!_alertedKeys.contains(alertKey) &&
              _inFlightAlertKeys.add(alertKey)) {
            try {
              final scheduled = await _eventWasScheduled(
                date: day.date,
                prayerName: name,
                event: PrayerScheduleEvent.adhan,
              );
              final shouldTrigger = shouldTriggerForegroundAdhan(
                prayerTime: time,
                now: now,
                foregroundSessionStartedAt: _foregroundSessionStartedAt,
                wasOsScheduled: scheduled,
              );

              if (!shouldTrigger) {
                // Prayer occurred while app was outside foreground and OS alarm
                // handled it (or state is unknown). Mark handled without
                // replaying Adhan audio or showing a stale top banner.
                await _markAlerted(alertKey);
                if (!_skipWidgetUpdatesForTesting) {
                  unawaited(HomeWidgetService.updateAllWidgets(prayerDay: day));
                }
                continue;
              }

              final effectiveSound = settings.effectiveMuezzinSound;
              final shouldFallback =
                  PrayerScheduleService.shouldUseForegroundFallback(scheduled);

              final orderIndex = AppStrings.prayerOrder.indexOf(name);
              final notifId = 700 + (orderIndex >= 0 ? orderIndex : 0);
              final useNotificationTone = mode == PrayerNotificationMode.tone;

              // When the app was already open in foreground at prayer time,
              // silence any simultaneous OS Adhan notification before starting
              // in-app playback so the user never hears two overlapping Adhans.
              if (mode != PrayerNotificationMode.silent &&
                  !useNotificationTone &&
                  !_adhanService.isPlaying) {
                if (scheduled == true) {
                  try {
                    await _notificationService.cancelActivePrayerAlertsOnly();
                  } catch (e) {
                    debugPrint('Failed to silence duplicate OS Adhan: $e');
                  }
                }
                unawaited(
                  _adhanService.play(
                    sound: effectiveSound,
                    mode: mode,
                    volume: settings.volume,
                    prayerName: effectiveName,
                    softFadeIn: settings.softFadeIn,
                  ),
                );
              }

              // Post instant system notification if not confirmed by OS platform alarm
              if (shouldFallback) {
                try {
                  await _notificationService.showInstantPrayerAlert(
                    id: notifId,
                    prayerName: effectiveName,
                    mode: useNotificationTone
                        ? mode
                        : PrayerNotificationMode.silent,
                    sound: effectiveSound,
                  );
                } catch (e) {
                  debugPrint('Foreground prayer notification failed: $e');
                }
              }

              // 3. Post in-app alert banner with stop controls
              _showActiveAlert(
                ActivePrayerAlert(
                  prayerName: effectiveName,
                  prayerTime: time,
                  mode: mode,
                  sound: effectiveSound,
                ),
              );
              await _markAlerted(alertKey);

              if (!_skipWidgetUpdatesForTesting) {
                unawaited(HomeWidgetService.updateAllWidgets(prayerDay: day));
              }
            } finally {
              _inFlightAlertKeys.remove(alertKey);
            }
          }
        }
      }

      // Periodically refresh the Home Screen Widget so time and prayer states stay active
      if (!_skipWidgetUpdatesForTesting) {
        unawaited(
          HomeWidgetService.updateAllWidgets(prayerDay: day, referenceTime: now),
        );
      }
    } catch (e) {
      debugPrint('ForegroundPrayerService._check error: $e');
    }
  }

  Future<bool?> _eventWasScheduled({
    required DateTime date,
    required String prayerName,
    required PrayerScheduleEvent event,
  }) async {
    try {
      return await PrayerScheduleService.wasEventScheduled(
        date: date,
        prayerName: prayerName,
        event: event,
      );
    } catch (e) {
      debugPrint('Unable to read prayer schedule state; using fallback: $e');
      return null;
    }
  }

  int _prayerScheduleIndex(PrayerTimesDay day, String prayerName) {
    final entries = day.prayers.entries.toList()
      ..sort((a, b) => a.value.compareTo(b.value));
    return entries.indexWhere((entry) => entry.key == prayerName);
  }
}
