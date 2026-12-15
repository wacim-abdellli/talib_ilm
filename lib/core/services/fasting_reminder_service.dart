import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:hijri/hijri_calendar.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'notification_service.dart';

/// Information regarding the White Days (Ayyam al-Bid: 13, 14, 15) for a Hijri month.
class WhiteDaysInfo {
  final int hijriYear;
  final int hijriMonth;
  final String monthName;
  final DateTime day13;
  final DateTime day14;
  final DateTime day15;
  final bool isRamadan;
  final bool isDhuAlHijjah;

  const WhiteDaysInfo({
    required this.hijriYear,
    required this.hijriMonth,
    required this.monthName,
    required this.day13,
    required this.day14,
    required this.day15,
    required this.isRamadan,
    required this.isDhuAlHijjah,
  });

  /// True if [date] falls on 13, 14, or 15 of this Hijri month
  bool isWhiteDay(DateTime date) {
    final d = DateTime(date.year, date.month, date.day);
    final d13 = DateTime(day13.year, day13.month, day13.day);
    final d14 = DateTime(day14.year, day14.month, day14.day);
    final d15 = DateTime(day15.year, day15.month, day15.day);
    return d == d13 || d == d14 || d == d15;
  }

  /// Returns 13, 14, or 15 if [date] matches, or null otherwise
  int? getWhiteDayNumber(DateTime date) {
    final d = DateTime(date.year, date.month, date.day);
    if (d == DateTime(day13.year, day13.month, day13.day)) return 13;
    if (d == DateTime(day14.year, day14.month, day14.day)) return 14;
    if (d == DateTime(day15.year, day15.month, day15.day)) return 15;
    return null;
  }
}

/// Information regarding Monday and Thursday Sunnah fasting.
class NextSunnahFastInfo {
  final bool isTodaySunnah;
  final bool isTomorrowSunnah;
  final String? todayName;
  final String nextDayName;
  final int daysToNext;

  const NextSunnahFastInfo({
    required this.isTodaySunnah,
    required this.isTomorrowSunnah,
    this.todayName,
    required this.nextDayName,
    required this.daysToNext,
  });
}

class _AnnualSunnahSeasonEvent {
  final int id;
  final int hijriMonth;
  final int hijriDay;
  final int eveOffsetDays;
  final String title;
  final String body;
  final String payload;

  const _AnnualSunnahSeasonEvent({
    required this.id,
    required this.hijriMonth,
    required this.hijriDay,
    this.eveOffsetDays = -1,
    required this.title,
    required this.body,
    required this.payload,
  });
}

/// Service managing Sunnah fasting dates, interactive tracker persistence, and notifications.
class FastingReminderService {
  static const String _keyReminderEnabled = 'sunnah_fasting_reminder_enabled';
  static const String _keyTrackerPrefix = 'sunnah_fasting_completed_';
  static const int _annualLookaheadDays = 45;

  static const int idWhiteDay1 = 501;
  static const int idWhiteDay2 = 502;
  static const int idWhiteDay3 = 503;
  static const int idMondayEve = 504;
  static const int idThursdayEve = 505;

  static const int idDhulHijjahStart = 510;
  static const int idArafah = 511;
  static const int idTasua = 512;
  static const int idAshura = 513;
  static const int idShawwalSix = 514;
  static const int idRamadanWelcome = 515;
  static const int idLaylatAlQadr = 516;

  static const List<int> _allNotificationIds = [
    idWhiteDay1,
    idWhiteDay2,
    idWhiteDay3,
    idMondayEve,
    idThursdayEve,
    idDhulHijjahStart,
    idArafah,
    idTasua,
    idAshura,
    idShawwalSix,
    idRamadanWelcome,
    idLaylatAlQadr,
  ];

  static const List<_AnnualSunnahSeasonEvent> _annualEvents = [
    _AnnualSunnahSeasonEvent(
      id: idDhulHijjahStart,
      hijriMonth: 12,
      hijriDay: 1,
      title: 'استقبال العشر الأوائل من ذي الحجة',
      body: '«ما من أيام العمل الصالح فيهن أحب إلى الله من هذه الأيام العشر» — بادر بالصيام والذكر والعمل الصالح',
      payload: 'fasting_dhul_hijjah',
    ),
    _AnnualSunnahSeasonEvent(
      id: idArafah,
      hijriMonth: 12,
      hijriDay: 9,
      title: 'تذكير: غداً صيام يوم عرفة (9 ذو الحجة)',
      body: '«صيام يوم عرفة أحتسب على الله أن يكفر السنة التي قبله والسنة التي بعده» — رواه مسلم',
      payload: 'fasting_arafah',
    ),
    _AnnualSunnahSeasonEvent(
      id: idTasua,
      hijriMonth: 1,
      hijriDay: 9,
      title: 'تذكير: غداً تاسوعاء (9 محرم)',
      body: '«لئن بقيت إلى قابل لأصومن التاسع» — استعد لصيام تاسوعاء وعاشوراء اتباعاً للسنة',
      payload: 'fasting_tasua',
    ),
    _AnnualSunnahSeasonEvent(
      id: idAshura,
      hijriMonth: 1,
      hijriDay: 10,
      title: 'تذكير: غداً يوم عاشوراء (10 محرم)',
      body: '«صيام يوم عاشوراء أحتسب على الله أن يكفر السنة التي قبله» — رواه مسلم',
      payload: 'fasting_ashura',
    ),
    _AnnualSunnahSeasonEvent(
      id: idShawwalSix,
      hijriMonth: 10,
      hijriDay: 2,
      eveOffsetDays: 0,
      title: 'تذكير: صيام الست من شوال',
      body: '«من صام رمضان ثم أتبعه ستاً من شوال كان كصيام الدهر» — رواه مسلم',
      payload: 'fasting_shawwal',
    ),
    _AnnualSunnahSeasonEvent(
      id: idRamadanWelcome,
      hijriMonth: 9,
      hijriDay: 1,
      title: 'اقترب دخول شهر رمضان المبارك',
      body: 'اللهم بلغنا رمضان وأعنا فيه على الصيام والقيام وتلاوة القرآن',
      payload: 'fasting_ramadan',
    ),
    _AnnualSunnahSeasonEvent(
      id: idLaylatAlQadr,
      hijriMonth: 9,
      hijriDay: 21,
      title: 'بدء العشر الأواخر وتحري ليلة القدر',
      body: '«تحروا ليلة القدر في العشر الأواخر من رمضان» — متفق عليه',
      payload: 'fasting_laylat_alqadr',
    ),
  ];

  final NotificationService _notificationService;
  final DateTime Function() _now;

  FastingReminderService({
    NotificationService? notificationService,
    DateTime Function()? now,
  }) : _notificationService = notificationService ?? NotificationService(),
       _now = now ?? DateTime.now;

  static HijriCalendar _hijriFor(DateTime date) {
    try {
      HijriCalendar.setLocal('ar');
    } catch (_) {}
    final civil = DateTime(date.year, date.month, date.day);
    return HijriCalendar.fromDate(civil);
  }

  /// True if [date] falls inside Ramadan (obligatory fasting month).
  static bool isRamadanDate(DateTime date) => _hijriFor(date).hMonth == 9;

  /// True if fasting is prohibited by Shari'ah on [date]
  /// (1 Shawwal Eid al-Fitr, 10 Dhu al-Hijjah Eid al-Adha, and 11–13 Dhu al-Hijjah Tashreeq).
  static bool isProhibitedFastingDay(DateTime date) {
    final h = _hijriFor(date);
    if (h.hMonth == 10 && h.hDay == 1) return true;
    if (h.hMonth == 12 && h.hDay >= 10 && h.hDay <= 13) return true;
    return false;
  }

  /// True if voluntary Sunnah fasting reminders should not be sent for [date]
  /// (Ramadan, Eid days, or Tashreeq days).
  static bool isSunnahFastingBlocked(DateTime date) =>
      isRamadanDate(date) || isProhibitedFastingDay(date);

  /// Finds the next Gregorian date matching ([hijriMonth], [hijriDay]) within
  /// [maxLookaheadDays] civil days starting from [from].
  static DateTime? findNextHijriDate(
    DateTime from, {
    required int hijriMonth,
    required int hijriDay,
    int maxLookaheadDays = _annualLookaheadDays,
  }) {
    final start = DateTime(from.year, from.month, from.day);
    for (var i = 0; i <= maxLookaheadDays; i++) {
      final candidate = DateTime(start.year, start.month, start.day + i);
      final h = _hijriFor(candidate);
      if (h.hMonth == hijriMonth && h.hDay == hijriDay) {
        return candidate;
      }
    }
    return null;
  }

  /// Gets White Days data based on current or upcoming Hijri month.
  static WhiteDaysInfo getWhiteDaysInfo([DateTime? referenceDate]) {
    final ref = referenceDate ?? DateTime.now();
    final h = _hijriFor(ref);

    DateTime? d13;
    DateTime? d14;
    DateTime? d15;
    final cur = DateTime(ref.year, ref.month, ref.day);

    if (h.hDay <= 15) {
      d13 = DateTime(cur.year, cur.month, cur.day + (13 - h.hDay));
      d14 = DateTime(cur.year, cur.month, cur.day + (14 - h.hDay));
      d15 = DateTime(cur.year, cur.month, cur.day + (15 - h.hDay));
    } else {
      final targetMonth = h.hMonth == 12 ? 1 : h.hMonth + 1;
      for (var i = 1; i <= 35; i++) {
        final candidate = DateTime(cur.year, cur.month, cur.day + i);
        final hCand = _hijriFor(candidate);
        if (hCand.hMonth == targetMonth && hCand.hDay == 13) {
          d13 = candidate;
          d14 = DateTime(candidate.year, candidate.month, candidate.day + 1);
          d15 = DateTime(candidate.year, candidate.month, candidate.day + 2);
          break;
        }
      }
    }

    d13 ??= cur;
    d14 ??= DateTime(cur.year, cur.month, cur.day + 1);
    d15 ??= DateTime(cur.year, cur.month, cur.day + 2);

    final targetH = _hijriFor(d13);
    return WhiteDaysInfo(
      hijriYear: targetH.hYear,
      hijriMonth: targetH.hMonth,
      monthName: targetH.longMonthName,
      day13: d13,
      day14: d14,
      day15: d15,
      isRamadan: targetH.hMonth == 9,
      isDhuAlHijjah: targetH.hMonth == 12,
    );
  }

  /// Computes the next upcoming White Days period whose final eve is still in
  /// the future and not inside Ramadan, advancing to Shawwal when needed.
  @visibleForTesting
  static WhiteDaysInfo getNextSchedulableWhiteDaysInfo(DateTime now) {
    var info = getWhiteDaysInfo(now);
    for (var guard = 0; guard < 3; guard++) {
      final lastEve = DateTime(
        info.day15.year,
        info.day15.month,
        info.day15.day - 1,
        20,
        30,
      );
      if (!info.isRamadan && lastEve.isAfter(now)) {
        return info;
      }
      // Advance past day 15 of the current month so getWhiteDaysInfo picks the following month.
      final afterDay15 = DateTime(
        info.day15.year,
        info.day15.month,
        info.day15.day + 2,
      );
      info = getWhiteDaysInfo(afterDay15);
    }
    return info;
  }

  /// Computes the next 20:30 eve DateTime for [eveWeekday] strictly after [now].
  @visibleForTesting
  static DateTime nextEveningTriggerForWeekday(
    DateTime now,
    int eveWeekday,
  ) {
    final daysUntil = (eveWeekday - now.weekday + 7) % 7;
    var candidate = DateTime(
      now.year,
      now.month,
      now.day + daysUntil,
      20,
      30,
    );
    if (!candidate.isAfter(now)) {
      candidate = DateTime(
        candidate.year,
        candidate.month,
        candidate.day + 7,
        20,
        30,
      );
    }
    return candidate;
  }

  /// Checks Monday & Thursday status.
  static NextSunnahFastInfo getNextSunnahFast([DateTime? referenceDate]) {
    final ref = referenceDate ?? DateTime.now();
    final weekday = ref.weekday;
    final isTodayMonday = (weekday == DateTime.monday);
    final isTodayThursday = (weekday == DateTime.thursday);
    final isTomorrowMonday = (weekday == DateTime.sunday);
    final isTomorrowThursday = (weekday == DateTime.wednesday);

    int daysToNext;
    String nextDayName;

    if (isTodayMonday || isTodayThursday) {
      daysToNext = 0;
      nextDayName = isTodayMonday ? 'اليوم الإثنين' : 'اليوم الخميس';
    } else if (weekday < DateTime.thursday && weekday > DateTime.monday) {
      daysToNext = DateTime.thursday - weekday;
      nextDayName = 'الخميس';
    } else {
      daysToNext = (DateTime.monday + 7 - weekday) % 7;
      if (daysToNext == 0) daysToNext = 7;
      nextDayName = 'الإثنين';
    }

    return NextSunnahFastInfo(
      isTodaySunnah: isTodayMonday || isTodayThursday,
      isTomorrowSunnah: isTomorrowMonday || isTomorrowThursday,
      todayName: isTodayMonday ? 'الإثنين' : (isTodayThursday ? 'الخميس' : null),
      nextDayName: nextDayName,
      daysToNext: daysToNext,
    );
  }

  /// Whether fasting reminder notifications are enabled (defaults to true).
  Future<bool> isReminderEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyReminderEnabled) ?? true;
  }

  /// Sets fasting reminder toggle and reschedules notifications.
  Future<List<ScheduleOutcome>> setReminderEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyReminderEnabled, enabled);
    return syncSchedules(enabled);
  }

  /// Gets tracker completion status for a specific White Day of a given Hijri month.
  static Future<bool> isDayCompleted(int year, int month, int day) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('$_keyTrackerPrefix${year}_${month}_$day') ?? false;
  }

  /// Toggles tracker completion status for a specific White Day.
  static Future<bool> toggleDayCompleted(
    int year,
    int month,
    int day,
    bool currentVal,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final newVal = !currentVal;
    await prefs.setBool('$_keyTrackerPrefix${year}_${month}_$day', newVal);
    return newVal;
  }

  /// Syncs all upcoming fasting notifications (White Days, Mon/Thu, and annual Sunnah seasons).
  Future<List<ScheduleOutcome>> syncSchedules([bool? forceState]) async {
    final enabled = forceState ?? await isReminderEnabled();
    await _notificationService.init();
    if (!enabled) {
      await _cancelAll();
      return const [];
    }

    final outcomes = <ScheduleOutcome>[];
    final now = _now();

    // 1. White Days (13, 14, 15) — never schedule 13 Dhu al-Hijjah (Tashreeq) or Ramadan.
    final info = getNextSchedulableWhiteDaysInfo(now);
    final whiteDayPlans = <(int, DateTime, String, String, bool)>[
      (
        idWhiteDay1,
        info.day13,
        'تذكير: غداً صيام أول الأيام البيض (13)',
        '«صيام ثلاثة أيام من كل شهر صيام الدهر» — استعد لصيام الغد',
        info.isDhuAlHijjah,
      ),
      (
        idWhiteDay2,
        info.day14,
        'تذكير: غداً صيام ثاني الأيام البيض (14)',
        info.isDhuAlHijjah
            ? 'تقبل الله طاعتكم — يُستحب صيام 14 و15 ذي الحجة ويوم آخر بدلاً عن 13'
            : 'تقبل الله طاعتكم — واصل صيام الأيام البيض المسنونة',
        false,
      ),
      (
        idWhiteDay3,
        info.day15,
        'تذكير: غداً صيام ثالث الأيام البيض (15)',
        'اليوم الأخير من الأيام البيض لشهر ${info.monthName} — نيل أجر صيام الشهر',
        false,
      ),
    ];

    for (final (id, dayDate, title, body, forbiddenByTashreeq) in whiteDayPlans) {
      final eve = DateTime(dayDate.year, dayDate.month, dayDate.day - 1, 20, 30);
      if (forbiddenByTashreeq ||
          isSunnahFastingBlocked(dayDate) ||
          !eve.isAfter(now)) {
        await _notificationService.cancelNotification(id);
        continue;
      }
      outcomes.add(
        await _notificationService.scheduleFastingReminder(
          id: id,
          title: title,
          body: body,
          scheduledDate: eve,
          payload: 'fasting_white_days',
        ),
      );
    }

    // 2. Monday & Thursday weekly recurring reminders (skip Eid/Tashreeq/Ramadan safely).
    final weeklyPlans = <(int, int, String, String)>[
      (
        idMondayEve,
        DateTime.sunday,
        'تذكير: غداً الإثنين سنة الصيام',
        'fasting_monday',
      ),
      (
        idThursdayEve,
        DateTime.wednesday,
        'تذكير: غداً الخميس سنة الصيام',
        'fasting_thursday',
      ),
    ];

    for (final (id, eveWeekday, title, payload) in weeklyPlans) {
      final immediateEve = nextEveningTriggerForWeekday(now, eveWeekday);
      final immediateFastDate = DateTime(
        immediateEve.year,
        immediateEve.month,
        immediateEve.day + 1,
      );

      if (!isSunnahFastingBlocked(immediateFastDate)) {
        outcomes.add(
          await _notificationService.scheduleFastingReminder(
            id: id,
            title: title,
            body: '«تُعرَض الأعمالُ يومَ الاثنين والخميس، فأحب أن يُعرَض عملي وأنا صائم»',
            scheduledDate: immediateEve,
            matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
            payload: payload,
          ),
        );
      } else {
        // Cancel any prior weekly repeating alarm so Eid/Tashreeq/Ramadan never fires falsely,
        // and schedule a one-shot on the first safe weekday after the blocked window.
        await _notificationService.cancelNotification(id);
        DateTime? firstSafeEve;
        for (var week = 1; week <= 6; week++) {
          final candidateEve = DateTime(
            immediateEve.year,
            immediateEve.month,
            immediateEve.day + (week * 7),
            20,
            30,
          );
          final candidateFastDate = DateTime(
            candidateEve.year,
            candidateEve.month,
            candidateEve.day + 1,
          );
          if (!isSunnahFastingBlocked(candidateFastDate)) {
            firstSafeEve = candidateEve;
            break;
          }
        }
        if (firstSafeEve != null && firstSafeEve.isAfter(now)) {
          outcomes.add(
            await _notificationService.scheduleFastingReminder(
              id: id,
              title: title,
              body: '«تُعرَض الأعمالُ يومَ الاثنين والخميس، فأحب أن يُعرَض عملي وأنا صائم»',
              scheduledDate: firstSafeEve,
              payload: payload,
            ),
          );
        }
      }
    }

    // 3. Annual Sunnah Seasons & Fasting Events within the next 45 days.
    for (final event in _annualEvents) {
      final targetDate = findNextHijriDate(
        now,
        hijriMonth: event.hijriMonth,
        hijriDay: event.hijriDay,
        maxLookaheadDays: _annualLookaheadDays,
      );
      if (targetDate == null) {
        await _notificationService.cancelNotification(event.id);
        continue;
      }
      final trigger = DateTime(
        targetDate.year,
        targetDate.month,
        targetDate.day + event.eveOffsetDays,
        20,
        30,
      );
      if (!trigger.isAfter(now)) {
        await _notificationService.cancelNotification(event.id);
        continue;
      }
      outcomes.add(
        await _notificationService.scheduleFastingReminder(
          id: event.id,
          title: event.title,
          body: event.body,
          scheduledDate: trigger,
          payload: event.payload,
        ),
      );
    }

    return outcomes;
  }

  Future<void> _cancelAll() async {
    for (final id in _allNotificationIds) {
      await _notificationService.cancelNotification(id);
    }
  }
}
