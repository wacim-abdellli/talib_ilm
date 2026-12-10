part of 'foreground_prayer_service.dart';

extension _ForegroundPrayerAdhkarReminders on ForegroundPrayerService {
  Future<void> _checkAdhkarReminders(DateTime now) async {
    final service = AdhkarReminderService();
    final settings = await service.getSettings();
    final todayStr =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-'
        '${now.day.toString().padLeft(2, '0')}';
    final reminders =
        <(AdhkarReminderType, bool, int, int, int, String, String)>[
          (
            AdhkarReminderType.morning,
            settings.morningEnabled,
            AdhkarReminderService.idMorning,
            settings.morningHour,
            settings.morningMinute,
            'أذكار الصباح',
            'أصبحنا وأصبح الملك لله.. ابدأ يومك بحفظ الله وذكره',
          ),
          (
            AdhkarReminderType.evening,
            settings.eveningEnabled,
            AdhkarReminderService.idEvening,
            settings.eveningHour,
            settings.eveningMinute,
            'أذكار المساء',
            'أمسينا وأمسى الملك لله.. حصّن نفسك بحفظ الله وذكره',
          ),
          (
            AdhkarReminderType.sleep,
            settings.sleepEnabled,
            AdhkarReminderService.idSleep,
            settings.sleepHour,
            settings.sleepMinute,
            'أذكار النوم',
            'باسمك ربي وضعت جنبي وبك أرفعه.. لا تنسَ أذكار النوم وسورة الملك',
          ),
        ];

    for (final reminder in reminders) {
      final (type, enabled, id, hour, minute, title, body) = reminder;
      if (!enabled) continue;
      final reminderTime = DateTime(now.year, now.month, now.day, hour, minute);
      final secondsFromReminder = now.difference(reminderTime).inSeconds;
      if (secondsFromReminder < -60 || secondsFromReminder > 60) continue;

      final alertKey = '${todayStr}_adhkar_${type.name}';
      if (_alertedKeys.contains(alertKey) ||
          !_inFlightAlertKeys.add(alertKey)) {
        continue;
      }
      try {
        final scheduled = await AdhkarReminderService.wasReminderScheduled(
          date: now,
          reminder: type,
        );
        if (scheduled == true) {
          await _markAlerted(alertKey);
          continue;
        }
        await _notificationService.showInstantAdhkarNotification(
          id: id,
          title: title,
          body: body,
          payload: type.name,
        );
        await _markAlerted(alertKey);
      } catch (e) {
        debugPrint(
          'Foreground Adhkar notification failed for ${type.name}: $e',
        );
      } finally {
        _inFlightAlertKeys.remove(alertKey);
      }
    }
  }
}
