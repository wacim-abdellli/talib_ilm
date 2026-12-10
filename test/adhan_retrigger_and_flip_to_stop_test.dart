import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:just_audio/just_audio.dart' show ProcessingState;
import 'package:sensors_plus/sensors_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:talib_ilm/app/constants/app_strings.dart';
import 'package:talib_ilm/app/theme/app_theme.dart';
import 'package:talib_ilm/core/services/adhan_service.dart';
import 'package:talib_ilm/core/services/adhan_settings_service.dart';
import 'package:talib_ilm/core/services/flip_to_stop_service.dart';
import 'package:talib_ilm/core/services/foreground_prayer_service.dart';
import 'package:talib_ilm/core/services/notification_service.dart';
import 'package:talib_ilm/core/services/prayer_schedule_service.dart';
import 'package:talib_ilm/core/services/prayer_time_service.dart';
import 'package:talib_ilm/features/prayer/data/models/prayer_models.dart';
import 'package:talib_ilm/features/prayer/presentation/widgets/prayer_adhan_section.dart';

class _FakePrayerTimeService extends PrayerTimeService {
  final DateTime Function() _clock;
  _FakePrayerTimeService(this._clock) : super(now: _clock);

  @override
  Future<PrayerTimesDay> getPrayerTimesDay({
    DateTime? date,
    bool forceRefresh = false,
  }) async {
    final d = date ?? _clock();
    final prayers = <String, DateTime>{
      AppStrings.prayerFajr: DateTime(d.year, d.month, d.day, 5, 10),
      'الشروق': DateTime(d.year, d.month, d.day, 6, 35),
      AppStrings.prayerDhuhr: DateTime(d.year, d.month, d.day, 12, 15),
      AppStrings.prayerAsr: DateTime(d.year, d.month, d.day, 15, 30),
      AppStrings.prayerMaghrib: DateTime(d.year, d.month, d.day, 18, 0),
      AppStrings.prayerIsha: DateTime(d.year, d.month, d.day, 19, 20),
    };
    return PrayerTimesDay(
      city: 'صفاقس',
      date: DateTime(d.year, d.month, d.day),
      prayers: prayers,
      nextPrayer: AppStrings.prayerAsr,
      nextPrayerTime: prayers[AppStrings.prayerAsr],
    );
  }
}

class _FakeAdhanService implements AdhanService {
  final StreamController<PlayerState> _stateController =
      StreamController<PlayerState>.broadcast();
  bool _playing = false;
  int playCount = 0;
  int stopCount = 0;

  @override
  bool get isPlaying => _playing;

  @override
  Stream<PlayerState> get playerStateStream => _stateController.stream;

  @override
  Stream<bool> get isPlayingStream =>
      _stateController.stream.map((s) => s.playing);

  void emitState(PlayerState state) {
    _playing = state.playing;
    _stateController.add(state);
  }

  @override
  Future<void> play({
    AdhanSound sound = AdhanSound.qatami,
    PrayerNotificationMode mode = PrayerNotificationMode.adhan,
    double volume = 80.0,
    String? prayerName,
    bool softFadeIn = true,
  }) async {
    playCount++;
    _playing = true;
    _stateController.add(PlayerState(true, ProcessingState.ready));
  }

  @override
  Future<void> stop() async {
    stopCount++;
    _playing = false;
    _stateController.add(PlayerState(false, ProcessingState.idle));
  }

  @override
  Future<void> setVolume(double volume) async {}

  @override
  Future<void> preload() async {}

  @override
  Future<void> test({
    AdhanSound sound = AdhanSound.qatami,
    PrayerNotificationMode mode = PrayerNotificationMode.adhan,
    double volume = 80.0,
    String? prayerName,
    bool softFadeIn = true,
  }) async {}

  @override
  Future<void> dispose() async {
    await _stateController.close();
  }
}

class _SpyNotificationService extends NotificationService {
  int cancelActiveCount = 0;
  int instantPrayerCount = 0;

  @override
  Future<void> init() async {}

  @override
  Future<void> cancelActivePrayerAlertsOnly() async {
    cancelActiveCount++;
  }

  @override
  Future<void> showInstantPrayerAlert({
    required int id,
    required String prayerName,
    required PrayerNotificationMode mode,
    AdhanSound sound = AdhanSound.qatami,
  }) async {
    instantPrayerCount++;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Adhan Re-Trigger & Stale Banner Regression Tests', () {
    late _FakeAdhanService fakeAdhan;
    late _SpyNotificationService spyNotif;

    setUp(() {
      SharedPreferences.setMockInitialValues({'adhan_enabled': true});
      fakeAdhan = _FakeAdhanService();
      spyNotif = _SpyNotificationService();
      ForegroundPrayerService().resetForTesting();
    });

    tearDown(() async {
      ForegroundPrayerService().resetForTesting();
      await fakeAdhan.dispose();
    });

    test('shouldTriggerForegroundAdhan decision matrix covers outside/inside/fallback cases', () {
      final dhuhr = DateTime(2026, 12, 10, 12, 15, 0);

      // Outside app when Dhuhr hit -> enters 35s later, OS alarm was scheduled -> NEVER replay
      expect(
        ForegroundPrayerService.shouldTriggerForegroundAdhan(
          prayerTime: dhuhr,
          now: dhuhr.add(const Duration(seconds: 35)),
          foregroundSessionStartedAt: dhuhr.add(const Duration(seconds: 34)),
          wasOsScheduled: true,
        ),
        isFalse,
      );

      // Outside app when Dhuhr hit -> enters 20s later, OS state unknown (null) -> NEVER replay
      expect(
        ForegroundPrayerService.shouldTriggerForegroundAdhan(
          prayerTime: dhuhr,
          now: dhuhr.add(const Duration(seconds: 20)),
          foregroundSessionStartedAt: dhuhr.add(const Duration(seconds: 19)),
          wasOsScheduled: null,
        ),
        isFalse,
      );

      // Outside app -> enters 20s later, OS scheduling explicitly failed (false) -> fallback once
      expect(
        ForegroundPrayerService.shouldTriggerForegroundAdhan(
          prayerTime: dhuhr,
          now: dhuhr.add(const Duration(seconds: 20)),
          foregroundSessionStartedAt: dhuhr.add(const Duration(seconds: 19)),
          wasOsScheduled: false,
        ),
        isTrue,
      );

      // Already inside app BEFORE Dhuhr (12:10) -> Dhuhr hits at 12:15:02 -> foreground takes over
      expect(
        ForegroundPrayerService.shouldTriggerForegroundAdhan(
          prayerTime: dhuhr,
          now: dhuhr.add(const Duration(seconds: 2)),
          foregroundSessionStartedAt: DateTime(2026, 12, 10, 12, 10, 0),
          wasOsScheduled: true,
        ),
        isTrue,
      );

      // Outside [0, 90s] window -> never triggers
      expect(
        ForegroundPrayerService.shouldTriggerForegroundAdhan(
          prayerTime: dhuhr,
          now: dhuhr.add(const Duration(seconds: 95)),
          foregroundSessionStartedAt: DateTime(2026, 12, 10, 12, 10, 0),
          wasOsScheduled: false,
        ),
        isFalse,
      );
    });

    test('Entering app after OS Adhan already fired/stopped outside NEVER replays Adhan or shows top banner', () async {
      final dhuhr = DateTime(2026, 12, 10, 12, 15, 0);
      final resumedAt = dhuhr.add(const Duration(seconds: 30));

      // OS scheduled Dhuhr before prayer time
      await PrayerScheduleStateStore.recordEventSchedule(
        date: dhuhr,
        prayerName: AppStrings.prayerDhuhr,
        event: PrayerScheduleEvent.adhan,
        scheduled: true,
      );

      final service = ForegroundPrayerService();
      service.configureForTesting(
        prayerTimeService: _FakePrayerTimeService(() => resumedAt),
        adhanService: fakeAdhan,
        notificationService: spyNotif,
        now: () => resumedAt,
        foregroundSessionStartedAt: resumedAt,
      );

      await service.checkForTesting();

      expect(fakeAdhan.playCount, equals(0));
      expect(service.activeAlert.value, isNull);
      expect(spyNotif.instantPrayerCount, equals(0));
      expect(service.alertedKeysForTesting, contains('2026-12-10_الظهر'));
    });

    test('App already in foreground at prayer time plays once, silences duplicate OS alert, and never replays after dismiss', () async {
      final dhuhr = DateTime(2026, 12, 10, 12, 15, 0);
      var currentTime = dhuhr.add(const Duration(seconds: 3));

      await PrayerScheduleStateStore.recordEventSchedule(
        date: dhuhr,
        prayerName: AppStrings.prayerDhuhr,
        event: PrayerScheduleEvent.adhan,
        scheduled: true,
      );

      final service = ForegroundPrayerService();
      service.configureForTesting(
        prayerTimeService: _FakePrayerTimeService(() => currentTime),
        adhanService: fakeAdhan,
        notificationService: spyNotif,
        now: () => currentTime,
        foregroundSessionStartedAt: DateTime(2026, 12, 10, 12, 10, 0),
      );

      await service.checkForTesting();

      expect(spyNotif.cancelActiveCount, greaterThanOrEqualTo(1));
      expect(fakeAdhan.playCount, equals(1));
      expect(service.activeAlert.value?.prayerName, equals(AppStrings.prayerDhuhr));

      // User stops/dismisses Adhan, leaves app, and comes back 15s later
      await service.dismissAlert();
      expect(service.activeAlert.value, isNull);
      expect(fakeAdhan.stopCount, greaterThanOrEqualTo(1));

      service.pausePolling();
      currentTime = dhuhr.add(const Duration(seconds: 20));
      service.configureForTesting(
        now: () => currentTime,
        foregroundSessionStartedAt: currentTime,
      );
      await service.checkForTesting();

      // Still played only once; banner does NOT come back
      expect(fakeAdhan.playCount, equals(1));
      expect(service.activeAlert.value, isNull);
    });

    test('Stopping in-app Adhan externally (media controls / AudioCoordinator) clears top banner automatically', () async {
      final dhuhr = DateTime(2026, 12, 10, 12, 15, 0);
      final now = dhuhr.add(const Duration(seconds: 2));

      final service = ForegroundPrayerService();
      service.configureForTesting(
        prayerTimeService: _FakePrayerTimeService(() => now),
        adhanService: fakeAdhan,
        notificationService: spyNotif,
        now: () => now,
        foregroundSessionStartedAt: DateTime(2026, 12, 10, 12, 10, 0),
      );
      service.start();

      await service.checkForTesting();
      expect(service.activeAlert.value, isNotNull);

      // Simulate audio playing, then externally stopped to idle (not completed)
      fakeAdhan.emitState(PlayerState(true, ProcessingState.ready));
      await Future<void>.delayed(Duration.zero);
      expect(service.activeAlert.value, isNotNull);

      fakeAdhan.emitState(PlayerState(false, ProcessingState.idle));
      await Future<void>.delayed(Duration.zero);
      expect(service.activeAlert.value, isNull);
    });

    test('markActivePrayerHandled suppresses replay even when OS alarm state is false', () async {
      final dhuhr = DateTime(2026, 12, 10, 12, 15, 0);
      final now = dhuhr.add(const Duration(seconds: 15));

      await PrayerScheduleStateStore.recordEventSchedule(
        date: dhuhr,
        prayerName: AppStrings.prayerDhuhr,
        event: PrayerScheduleEvent.adhan,
        scheduled: false,
      );

      final service = ForegroundPrayerService();
      service.configureForTesting(
        prayerTimeService: _FakePrayerTimeService(() => now),
        adhanService: fakeAdhan,
        notificationService: spyNotif,
        now: () => now,
        foregroundSessionStartedAt: now,
      );

      // Simulate user stopping/tapping OS notification before foreground check runs
      await service.markActivePrayerHandled(payload: 'prayer_الظهر');
      await service.checkForTesting();

      expect(fakeAdhan.playCount, equals(0));
      expect(service.activeAlert.value, isNull);
    });
  });

  group('Flip-to-Silence Separation Tests (Adhan Only vs. Quran)', () {
    late StreamController<AccelerometerEvent> accelController;
    late int adhanSilenced;
    late int quranPaused;
    late int radioPaused;
    late DateTime clock;

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      accelController = StreamController<AccelerometerEvent>.broadcast();
      adhanSilenced = 0;
      quranPaused = 0;
      radioPaused = 0;
      clock = DateTime(2026, 12, 10, 12, 15, 0);

      final flip = FlipToStopService();
      flip.resetForTesting();
      flip.configureForTesting(
        now: () => clock,
        streamFactory: () => accelController.stream,
        onSilenceAdhan: () {
          adhanSilenced++;
          return true;
        },
        onPauseQuran: () {
          quranPaused++;
          return true;
        },
        onPauseRadio: () {
          radioPaused++;
          return true;
        },
      );
    });

    tearDown(() async {
      FlipToStopService().resetForTesting();
      await accelController.close();
    });

    test('Defaults to Adhan flip ON and Quran flip OFF; flipping face-down silences Adhan without pausing Quran or Radio', () async {
      final flip = FlipToStopService();
      await flip.init();

      expect(flip.flipAdhanEnabled, isTrue);
      expect(flip.flipQuranEnabled, isFalse);
      expect(flip.isListeningForTesting, isTrue);

      // Phone upright -> placed face-down on table
      flip.handleAccelerometerEventForTesting(
        AccelerometerEvent(0.0, 0.0, 9.8, clock),
      );
      clock = clock.add(const Duration(seconds: 2));
      flip.handleAccelerometerEventForTesting(
        AccelerometerEvent(0.1, -0.2, -9.6, clock),
      );

      expect(adhanSilenced, equals(1));
      expect(quranPaused, equals(0));
      expect(radioPaused, equals(0));
    });

    test('Disabling Adhan flip stops accelerometer listener cleanly and ignores face-down flips', () async {
      final flip = FlipToStopService();
      await flip.init();
      expect(flip.isListeningForTesting, isTrue);

      await flip.setAdhanEnabled(false);
      expect(flip.flipAdhanEnabled, isFalse);
      expect(flip.isListeningForTesting, isFalse);

      clock = clock.add(const Duration(seconds: 3));
      flip.handleAccelerometerEventForTesting(
        AccelerometerEvent(0.0, 0.0, -9.8, clock),
      );

      expect(adhanSilenced, equals(0));
      expect(quranPaused, equals(0));
      expect(radioPaused, equals(0));
    });

    test('Optional Quran flip setting operates independently from Adhan flip setting', () async {
      final flip = FlipToStopService();
      await flip.init();
      await flip.setAdhanEnabled(false);
      await flip.setQuranEnabled(true);

      expect(flip.flipAdhanEnabled, isFalse);
      expect(flip.flipQuranEnabled, isTrue);
      expect(flip.isListeningForTesting, isTrue);

      flip.handleAccelerometerEventForTesting(
        AccelerometerEvent(0.0, 0.0, 9.8, clock),
      );
      clock = clock.add(const Duration(seconds: 3));
      flip.handleAccelerometerEventForTesting(
        AccelerometerEvent(0.0, 0.0, -9.7, clock),
      );

      expect(adhanSilenced, equals(0));
      expect(quranPaused, equals(1));
      expect(radioPaused, equals(1));
    });

    testWidgets('PrayerAdhanSection clearly labels flip toggle as Adhan-only without pausing Quran', (tester) async {
      final flip = FlipToStopService();
      await flip.init();

      const settings = AdhanSettings(
        enabled: true,
        sound: AdhanSound.qatami,
        silentNotifications: false,
        prayerToggles: {},
        calculationMethod: 'auto',
        volume: 80.0,
        notifyBeforeMinutes: 15.0,
        iqamaReminders: true,
        adjustments: {},
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(
              body: SingleChildScrollView(
                child: PrayerAdhanSection(
                  settings: settings,
                  isDark: true,
                  adhanService: AdhanService(),
                  onSettingsChanged: (_) {},
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('قلب الهاتف لكتم الأذان'), findsOneWidget);
      expect(
        find.text(
          'عند قلب الهاتف (الشاشة لأسفل) يتم كتم الأذان فقط دون إيقاف تلاوة القرآن',
        ),
        findsOneWidget,
      );
      expect(flip.flipAdhanEnabled, isTrue);
      expect(flip.flipQuranEnabled, isFalse);
    });
  });
}
