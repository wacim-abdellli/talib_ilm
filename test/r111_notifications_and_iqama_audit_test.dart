import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hijri/hijri_calendar.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:talib_ilm/app/constants/app_strings.dart';
import 'package:talib_ilm/app/theme/app_theme.dart';
import 'package:talib_ilm/core/services/adhan_service.dart';
import 'package:talib_ilm/core/services/adhan_settings_service.dart';
import 'package:talib_ilm/core/services/adhkar_reminder_service.dart';
import 'package:talib_ilm/core/services/dhikr_moment_service.dart';
import 'package:talib_ilm/core/services/fasting_reminder_service.dart';
import 'package:talib_ilm/core/services/foreground_prayer_service.dart';
import 'package:talib_ilm/core/services/iqama_timing_policy.dart';
import 'package:talib_ilm/core/services/notification_router.dart';
import 'package:talib_ilm/core/services/notification_service.dart';
import 'package:talib_ilm/core/services/prayer_schedule_service.dart';
import 'package:talib_ilm/core/services/prayer_time_service.dart';
import 'package:talib_ilm/features/prayer/data/models/prayer_models.dart';
import 'package:talib_ilm/features/prayer/presentation/prayer_settings_sheet.dart';
import 'package:talib_ilm/features/prayer/presentation/widgets/iqama_interval_settings.dart';
import 'package:talib_ilm/features/prayer/presentation/widgets/prayer_adhan_section.dart';
import 'package:talib_ilm/shared/widgets/notification_pre_permission_sheet.dart';
import 'package:timezone/data/latest_all.dart' as tz;

class _SpyNotificationService extends NotificationService {
  final Map<int, ({int id, DateTime date, DateTimeComponents? match})> fastingScheduled = {};
  final Set<int> cancelledIds = {};
  final List<({int id, String? payload})> instantAdhkar = [];
  final List<({String prayerName, DateTime time, bool isJumua})> iqamaScheduled = [];
  final List<DateTime> kahfScheduled = [];

  @override
  Future<void> init() async {}

  @override
  Future<bool> arePermissionsGranted() async => true;

  @override
  Future<bool?> canScheduleExactNotifications() async => true;

  @override
  Future<void> cancelPrayerNotificationsOnly({Set<int>? preserveIds}) async {}

  @override
  Future<void> cancelActivePrayerAlertsOnly() async {}

  @override
  Future<void> cancelNotification(int id) async {
    cancelledIds.add(id);
    fastingScheduled.remove(id);
  }

  @override
  Future<bool> tryCancelNotification(int id) async {
    cancelledIds.add(id);
    return true;
  }

  @override
  Future<ScheduleOutcome> scheduleFastingReminder({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledDate,
    String? payload,
    DateTimeComponents? matchDateTimeComponents,
  }) async {
    fastingScheduled[id] = (id: id, date: scheduledDate, match: matchDateTimeComponents);
    return ScheduleOutcome(status: ScheduleOutcomeStatus.exact, notificationId: id);
  }

  @override
  Future<void> showInstantAdhkarNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) async => instantAdhkar.add((id: id, payload: payload));

  @override
  Future<ScheduleOutcome> scheduleDailyAdhkarNotification({
    required int id,
    required String title,
    required String body,
    required int hour,
    required int minute,
    String? payload,
  }) async => ScheduleOutcome(status: ScheduleOutcomeStatus.exact, notificationId: id);

  @override
  Future<ScheduleOutcome> scheduleSurahAlKahfNotification({
    required int id,
    required DateTime scheduledTime,
  }) async {
    kahfScheduled.add(scheduledTime);
    return ScheduleOutcome(status: ScheduleOutcomeStatus.exact, notificationId: id);
  }

  @override
  Future<ScheduleOutcome> schedulePrayerNotification({
    required int id,
    required String prayerName,
    required DateTime scheduledTime,
    required PrayerNotificationMode mode,
    AdhanSound sound = AdhanSound.qatami,
    bool isJumua = false,
  }) async => ScheduleOutcome(status: ScheduleOutcomeStatus.exact, notificationId: id);

  @override
  Future<ScheduleOutcome> schedulePrePrayerNotification({
    required int id,
    required String prayerName,
    required DateTime scheduledTime,
    required int minutesBefore,
    bool isJumua = false,
  }) async => ScheduleOutcome(status: ScheduleOutcomeStatus.exact, notificationId: id);

  @override
  Future<ScheduleOutcome> scheduleIqamaNotification({
    required int id,
    required String prayerName,
    required DateTime scheduledTime,
    bool isJumua = false,
  }) async {
    iqamaScheduled.add((prayerName: prayerName, time: scheduledTime, isJumua: isJumua));
    return ScheduleOutcome(status: ScheduleOutcomeStatus.exact, notificationId: id);
  }
}

class _FixedPrayerTimeService extends PrayerTimeService {
  _FixedPrayerTimeService(DateTime Function() now) : super(now: now);

  @override
  Future<PrayerTimesDay> getPrayerTimesDay({DateTime? date, bool forceRefresh = false}) async {
    final d = date ?? DateTime(2026, 6, 12);
    final prayers = <String, DateTime>{
      AppStrings.prayerFajr: DateTime(d.year, d.month, d.day, 4, 30),
      'الشروق': DateTime(d.year, d.month, d.day, 6, 0),
      AppStrings.prayerDhuhr: DateTime(d.year, d.month, d.day, 12, 30),
      AppStrings.prayerAsr: DateTime(d.year, d.month, d.day, 16, 0),
      AppStrings.prayerMaghrib: DateTime(d.year, d.month, d.day, 19, 15),
      AppStrings.prayerIsha: DateTime(d.year, d.month, d.day, 20, 45),
    };
    return PrayerTimesDay(
      city: 'مكة المكرمة',
      date: DateTime(d.year, d.month, d.day),
      prayers: prayers,
      nextPrayer: AppStrings.prayerFajr,
      nextPrayerTime: prayers[AppStrings.prayerFajr],
    );
  }
}

AdhanSettings _baseSettings({
  bool enabled = true,
  bool iqamaReminders = false,
  Map<String, int> iqamaMinutesAfterAdhan = const {},
}) => AdhanSettings(
  enabled: enabled,
  sound: AdhanSound.qatami,
  silentNotifications: false,
  prayerToggles: const {},
  calculationMethod: 'mwl',
  volume: 1.0,
  notifyBeforeMinutes: 15,
  iqamaReminders: iqamaReminders,
  adjustments: const {},
  iqamaMinutesAfterAdhan: iqamaMinutesAfterAdhan,
);

DateTime _findHijriDay(int hMonth, int hDay, {DateTime? after}) {
  var cursor = after ?? DateTime(2026, 1, 1);
  for (var i = 0; i < 420; i++) {
    final h = HijriCalendar.fromDate(cursor);
    if (h.hMonth == hMonth && h.hDay == hDay) return cursor;
    cursor = DateTime(cursor.year, cursor.month, cursor.day + 1);
  }
  throw StateError('Hijri date $hMonth-$hDay not found within 420 days');
}

DateTime _findWeekday({required int weekday, required bool blocked, DateTime? after}) {
  var cursor = after ?? DateTime(2026, 1, 1);
  for (var i = 0; i < 420; i++) {
    if (cursor.weekday == weekday &&
        FastingReminderService.isSunnahFastingBlocked(cursor) == blocked) {
      return cursor;
    }
    cursor = DateTime(cursor.year, cursor.month, cursor.day + 1);
  }
  throw StateError('Weekday $weekday (blocked=$blocked) not found');
}

Widget _wrapTestApp(Widget child) => MaterialApp(
  theme: AppTheme.dark(),
  locale: const Locale('ar'),
  supportedLocales: const [Locale('ar'), Locale('en')],
  localizationsDelegates: const [
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ],
  home: Directionality(textDirection: TextDirection.rtl, child: Scaffold(body: child)),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tz.initializeTimeZones();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    AdhanSettingsService.resetCacheForTesting();
    NotificationService.resetSharedStateForTesting();
    PrayerScheduleService.resetSharedStateForTesting();
    DhikrMomentService.supportsFloatingOverlayOverride = null;

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('dexterous.com/flutter/local_notifications'),
      (call) async {
        if (call.method == 'initialize') return true;
        if (call.method == 'areNotificationsEnabled') return true;
        if (call.method == 'canScheduleExactNotifications') return true;
        return null;
      },
    );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('flutter_timezone'),
      (call) async => 'Asia/Riyadh',
    );
  });

  tearDown(() {
    DhikrMomentService.supportsFloatingOverlayOverride = null;
    ForegroundPrayerService().resetForTesting();
  });

  group('R111 Mission 1 — Fasting Reminders & Shari\'ah Rules', () {
    test('White Days schedule eves of 13/14/15 and roll past Day 15 at 21:00', () async {
      final spy = _SpyNotificationService();
      final day10 = _findHijriDay(5, 10);
      await FastingReminderService(
        notificationService: spy,
        now: () => DateTime(day10.year, day10.month, day10.day, 10, 0),
      ).syncSchedules(true);

      for (final id in [
        FastingReminderService.idWhiteDay1,
        FastingReminderService.idWhiteDay2,
        FastingReminderService.idWhiteDay3,
      ]) {
        expect(spy.fastingScheduled[id], isNotNull);
        expect(spy.fastingScheduled[id]!.match, isNull);
        expect(spy.fastingScheduled[id]!.date.hour, 20);
        expect(spy.fastingScheduled[id]!.date.minute, 30);
      }

      final day15 = _findHijriDay(5, 15);
      final nextInfo = FastingReminderService.getNextSchedulableWhiteDaysInfo(
        DateTime(day15.year, day15.month, day15.day, 21, 0),
      );
      expect(nextInfo.hijriMonth, 6);
    });

    test('White Days skip Ramadan completely and advance to Shawwal', () async {
      final shaban15 = _findHijriDay(8, 15);
      final info = FastingReminderService.getNextSchedulableWhiteDaysInfo(
        DateTime(shaban15.year, shaban15.month, shaban15.day, 21, 0),
      );
      expect(info.hijriMonth, 10);

      final ramadan10 = _findHijriDay(9, 10);
      expect(FastingReminderService.isRamadanDate(ramadan10), isTrue);
      expect(FastingReminderService.isSunnahFastingBlocked(ramadan10), isTrue);

      final spy = _SpyNotificationService();
      await FastingReminderService(
        notificationService: spy,
        now: () => DateTime(ramadan10.year, ramadan10.month, ramadan10.day, 10),
      ).syncSchedules(true);

      final wd1 = spy.fastingScheduled[FastingReminderService.idWhiteDay1]!.date;
      expect(HijriCalendar.fromDate(DateTime(wd1.year, wd1.month, wd1.day + 1)).hMonth, 10);
    });

    test('13 Dhu al-Hijjah is excluded (Tashreeq) while 14 & 15 Dhu al-Hijjah schedule', () async {
      final d10 = _findHijriDay(12, 10);
      final d13 = _findHijriDay(12, 13, after: d10);
      final eidFitr = _findHijriDay(10, 1);

      expect(FastingReminderService.isProhibitedFastingDay(d10), isTrue);
      expect(FastingReminderService.isProhibitedFastingDay(d13), isTrue);
      expect(FastingReminderService.isProhibitedFastingDay(eidFitr), isTrue);

      final spy = _SpyNotificationService();
      await FastingReminderService(
        notificationService: spy,
        now: () => DateTime(d10.year, d10.month, d10.day, 10),
      ).syncSchedules(true);

      expect(spy.fastingScheduled.containsKey(FastingReminderService.idWhiteDay1), isFalse);
      expect(spy.cancelledIds, contains(FastingReminderService.idWhiteDay1));
      expect(spy.fastingScheduled[FastingReminderService.idWhiteDay2], isNotNull);
      expect(spy.fastingScheduled[FastingReminderService.idWhiteDay3], isNotNull);
    });

    test('Mon/Thu use weekly recurrence when unblocked and fix 20:30-20:59 boundary', () async {
      final normalMon = _findWeekday(weekday: DateTime.monday, blocked: false);
      final sunBefore = DateTime(normalMon.year, normalMon.month, normalMon.day - 1);
      final thuAfter = DateTime(normalMon.year, normalMon.month, normalMon.day + 3);
      if (!FastingReminderService.isSunnahFastingBlocked(thuAfter)) {
        final spy = _SpyNotificationService();
        await FastingReminderService(
          notificationService: spy,
          now: () => DateTime(sunBefore.year, sunBefore.month, sunBefore.day, 10),
        ).syncSchedules(true);
        expect(spy.fastingScheduled[FastingReminderService.idMondayEve]!.match, DateTimeComponents.dayOfWeekAndTime);
        expect(spy.fastingScheduled[FastingReminderService.idThursdayEve]!.match, DateTimeComponents.dayOfWeekAndTime);
      }

      final sun2045 = DateTime(sunBefore.year, sunBefore.month, sunBefore.day, 20, 45);
      final nextSun = FastingReminderService.nextEveningTriggerForWeekday(sun2045, DateTime.sunday);
      expect(nextSun.isAfter(sun2045), isTrue);
      expect(nextSun.difference(DateTime(sunBefore.year, sunBefore.month, sunBefore.day, 20, 30)).inDays, 7);

      final sun2015 = DateTime(sunBefore.year, sunBefore.month, sunBefore.day, 20, 15);
      expect(
        FastingReminderService.nextEveningTriggerForWeekday(sun2015, DateTime.sunday),
        DateTime(sunBefore.year, sunBefore.month, sunBefore.day, 20, 30),
      );
    });

    test('Mon/Thu skip blocked Eid/Ramadan weeks without weekly recurrence', () async {
      final blockedMon = _findWeekday(weekday: DateTime.monday, blocked: true);
      final sunBefore = DateTime(blockedMon.year, blockedMon.month, blockedMon.day - 1);
      final spy = _SpyNotificationService();
      await FastingReminderService(
        notificationService: spy,
        now: () => DateTime(sunBefore.year, sunBefore.month, sunBefore.day, 10),
      ).syncSchedules(true);

      final monSchedule = spy.fastingScheduled[FastingReminderService.idMondayEve]!;
      expect(monSchedule.match, isNull);
      final scheduledFastDay = DateTime(monSchedule.date.year, monSchedule.date.month, monSchedule.date.day + 1);
      expect(FastingReminderService.isSunnahFastingBlocked(scheduledFastDay), isFalse);
    });

    test('Annual Sunnah events (510..516) schedule within 45d and cancel when disabled', () async {
      final spy = _SpyNotificationService();
      final arafah = _findHijriDay(12, 9);
      final beforeArafah = DateTime(arafah.year, arafah.month, arafah.day - 10);
      final dhulService = FastingReminderService(
        notificationService: spy,
        now: () => DateTime(beforeArafah.year, beforeArafah.month, beforeArafah.day, 10),
      );
      await dhulService.syncSchedules(true);
      expect(spy.fastingScheduled[FastingReminderService.idDhulHijjahStart], isNotNull);
      expect(spy.fastingScheduled[FastingReminderService.idArafah], isNotNull);
      expect(spy.fastingScheduled[FastingReminderService.idArafah]!.match, isNull);

      final ashura = _findHijriDay(1, 10);
      final beforeAshura = DateTime(ashura.year, ashura.month, ashura.day - 12);
      spy.fastingScheduled.clear();
      await FastingReminderService(
        notificationService: spy,
        now: () => DateTime(beforeAshura.year, beforeAshura.month, beforeAshura.day, 10),
      ).syncSchedules(true);
      expect(spy.fastingScheduled[FastingReminderService.idTasua], isNotNull);
      expect(spy.fastingScheduled[FastingReminderService.idAshura], isNotNull);

      final shawwal2 = _findHijriDay(10, 2);
      final beforeShawwal = DateTime(shawwal2.year, shawwal2.month, shawwal2.day - 5);
      spy.fastingScheduled.clear();
      await FastingReminderService(
        notificationService: spy,
        now: () => DateTime(beforeShawwal.year, beforeShawwal.month, beforeShawwal.day, 10),
      ).syncSchedules(true);
      expect(spy.fastingScheduled[FastingReminderService.idShawwalSix], isNotNull);

      final ramadan15 = _findHijriDay(9, 15);
      spy.fastingScheduled.clear();
      await FastingReminderService(
        notificationService: spy,
        now: () => DateTime(ramadan15.year, ramadan15.month, ramadan15.day, 10),
      ).syncSchedules(true);
      expect(spy.fastingScheduled[FastingReminderService.idLaylatAlQadr], isNotNull);

      final ramadan1 = _findHijriDay(9, 1);
      final beforeRamadan = DateTime(ramadan1.year, ramadan1.month, ramadan1.day - 10);
      spy.fastingScheduled.clear();
      await FastingReminderService(
        notificationService: spy,
        now: () => DateTime(beforeRamadan.year, beforeRamadan.month, beforeRamadan.day, 10),
      ).syncSchedules(true);
      expect(spy.fastingScheduled[FastingReminderService.idRamadanWelcome], isNotNull);

      spy.cancelledIds.clear();
      await dhulService.syncSchedules(false);
      for (final id in [501, 502, 503, 504, 505, 510, 511, 512, 513, 514, 515, 516]) {
        expect(spy.cancelledIds, contains(id));
      }
    });
  });

  group('R111 Mission 1 — Router, Foreground Fallbacks, Permissions, iOS Budget', () {
    test('NotificationRouter parses all fasting payloads to NotificationDestination.fasting', () {
      for (final p in [
        'fasting',
        'fasting_white_days',
        'fasting_monday',
        'fasting_thursday',
        'fasting_arafah',
        'fasting_ashura',
        'صيام الأيام البيض',
      ]) {
        expect(NotificationRouter.parseDestination(p), NotificationDestination.fasting);
      }
    });

    test('Foreground Adhkar and Friday Kahf fallbacks fire when Adhan disabled & OS unscheduled', () async {
      final spy = _SpyNotificationService();
      var fakeNow = DateTime(2026, 6, 12, 6, 30);
      await AdhanSettingsService().saveSettings(_baseSettings(enabled: false));

      final fg = ForegroundPrayerService();
      fg.configureForTesting(
        prayerTimeService: _FixedPrayerTimeService(() => fakeNow),
        adhanSettingsService: AdhanSettingsService(),
        notificationService: spy,
        now: () => fakeNow,
        skipWidgetUpdates: true,
      );
      await fg.checkForTesting();
      expect(
        spy.instantAdhkar.any((c) => c.id == AdhkarReminderService.idMorning && c.payload == 'morning'),
        isTrue,
      );

      fakeNow = DateTime(2026, 6, 12, 9, 0);
      await fg.checkForTesting();
      await fg.checkForTesting();
      expect(spy.instantAdhkar.where((c) => c.id == 4000 && c.payload == 'surah_18').length, 1);

      final fridayMorning = DateTime(2026, 6, 12, 7, 0);
      await PrayerScheduleService(
        prayerTimeService: _FixedPrayerTimeService(() => fridayMorning),
        adhanSettingsService: AdhanSettingsService(),
        notificationService: spy,
        now: () => fridayMorning,
      ).refreshSchedulesIfNeeded(force: true);
      expect(spy.kahfScheduled, isNotEmpty);
      expect(
        await PrayerScheduleStateStore.wasEventScheduled(
          date: fridayMorning,
          prayerName: 'الكهف',
          event: PrayerScheduleEvent.kahf,
        ),
        isTrue,
      );
    });

    testWidgets('NotificationPrePermissionSheet deferral preserves Adhkar toggles', (tester) async {
      SharedPreferences.setMockInitialValues({
        'adhkar_rem_morning_enabled': true,
        'adhkar_rem_evening_enabled': true,
        'adhkar_rem_sleep_enabled': true,
      });
      var declined = false;
      await tester.pumpWidget(
        _wrapTestApp(NotificationPrePermissionSheet(onDecline: () => declined = true)),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('لاحقاً'), warnIfMissed: false);
      await tester.pumpAndSettle();

      expect(declined, isTrue);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('adhkar_rem_morning_enabled'), isTrue);
      expect(prefs.getBool('adhkar_rem_evening_enabled'), isTrue);
      expect(prefs.getBool('adhkar_rem_sleep_enabled'), isTrue);
    });

    test('DhikrMomentService caps scheduledMinutes at 8 on iOS (no overlay)', () {
      DhikrMomentService.supportsFloatingOverlayOverride = false;
      const settings = DhikrMomentSettings(
        enabled: true,
        timesPerDay: 50,
        startMinutes: 480,
        endMinutes: 1320,
        content: DhikrMomentContent.mixed,
      );
      final slots = DhikrMomentService.scheduledMinutes(settings);
      expect(slots.length, DhikrMomentService.iosMaxScheduledNotifications);
      expect(slots.length, 8);
    });
  });

  group('R111 Mission 2 — Masjid Iqama Settings UI & Scheduling Integration', () {
    testWidgets('IqamaSettingsCard renders in PrayerAdhanSection even when Adhan disabled & updates steppers/reset', (tester) async {
      var current = _baseSettings(enabled: false);
      await tester.pumpWidget(
        _wrapTestApp(
          StatefulBuilder(
            builder: (context, setState) => SingleChildScrollView(
              child: PrayerAdhanSection(
                settings: current,
                isDark: true,
                adhanService: AdhanService(),
                onSettingsChanged: (next) => setState(() => current = next),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('أوقات الإقامة حسب مسجدك'), findsOneWidget);
      expect(find.text('تذكير موعد الإقامة'), findsOneWidget);
      expect(find.text('الجمعة'), findsOneWidget);
      expect(find.text('استعادة الافتراضي'), findsNothing);

      final switchFinder = find.descendant(
        of: find.byType(IqamaSettingsCard),
        matching: find.byType(Switch),
      );
      await tester.tap(switchFinder);
      await tester.pumpAndSettle();
      expect(current.iqamaReminders, isTrue);

      await tester.tap(find.byTooltip('زيادة دقيقة لـ ${AppStrings.prayerFajr}'));
      await tester.pumpAndSettle();
      expect(current.iqamaMinutesAfterAdhan[AppStrings.prayerFajr], 26);
      expect(find.text('استعادة الافتراضي'), findsOneWidget);

      await tester.tap(find.byTooltip('إنقاص دقيقة لـ ${AppStrings.prayerFajr}'));
      await tester.pumpAndSettle();
      expect(current.iqamaMinutesAfterAdhan[AppStrings.prayerFajr], 25);

      await tester.tap(find.text('استعادة الافتراضي'));
      await tester.pumpAndSettle();
      expect(current.iqamaMinutesAfterAdhan, isEmpty);
      expect(find.text('استعادة الافتراضي'), findsNothing);
    });

    test('AdhanSettings persistence & PrayerScheduleService apply custom Fajr + Jumua Iqama times', () async {
      await AdhanSettingsService().saveSettings(
        _baseSettings(
          enabled: true,
          iqamaReminders: true,
          iqamaMinutesAfterAdhan: {
            AppStrings.prayerFajr: 25,
            IqamaTimingPolicy.jumuaKey: 40,
          },
        ),
      );
      AdhanSettingsService.resetCacheForTesting();
      final reloaded = await AdhanSettingsService().getSettings();
      expect(reloaded.iqamaReminders, isTrue);
      expect(reloaded.iqamaMinutesAfterAdhan[AppStrings.prayerFajr], 25);
      expect(reloaded.iqamaMinutesAfterAdhan[IqamaTimingPolicy.jumuaKey], 40);

      final spy = _SpyNotificationService();
      final fridayMidnight = DateTime(2026, 6, 12, 0, 5);
      await PrayerScheduleService(
        prayerTimeService: _FixedPrayerTimeService(() => fridayMidnight),
        adhanSettingsService: AdhanSettingsService(),
        notificationService: spy,
        now: () => fridayMidnight,
      ).refreshSchedulesIfNeeded(force: true);

      final fajrIqama = spy.iqamaScheduled.firstWhere(
        (c) => c.prayerName == AppStrings.prayerFajr && c.time.day == 12,
      );
      expect(fajrIqama.time, DateTime(2026, 6, 12, 4, 55));

      final jumuaIqama = spy.iqamaScheduled.firstWhere((c) => c.isJumua && c.time.day == 12);
      expect(jumuaIqama.time, DateTime(2026, 6, 12, 13, 10));
    });

    for (final scale in [1.0, 1.5, 2.0]) {
      testWidgets('PrayerSettingsSheet Tab 1 with IqamaSettingsCard has zero overflow at ${scale}x', (tester) async {
        await tester.pumpWidget(
          MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(scale)),
            child: _wrapTestApp(const PrayerSettingsSheet()),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('أوقات الإقامة حسب مسجدك'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  });
}
