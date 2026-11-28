import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Registers all Android notification channels used across the application.
class NotificationChannelManager {
  const NotificationChannelManager._();

  /// Creates and configures all required high-priority notification channels.
  static Future<void> registerChannels(
    AndroidFlutterLocalNotificationsPlugin androidPlugin,
  ) async {
    // ── Clean up legacy cached channels from previous versions ───────────
    final legacyChannels = [
      'talib_prayer_qatami_v4',
      'talib_prayer_dosari_v4',
      'talib_prayer_islam_sobhi_v4',
      'talib_prayer_maryam_ayah_v4',
      'talib_prayer_makkah_v4',
      'talib_prayer_madinah_v4',
      'talib_prayer_alafasy_v4',
      'talib_prayer_zahrani_v4',
      'talib_prayer_abdulbasit_v4',
      'talib_prayer_aqsa_v4',
      'talib_prayer_takbeer_v4',
      'talib_prayer_announcement_fajr_v4',
      'talib_prayer_announcement_dhuhr_v4',
      'talib_prayer_announcement_asr_v4',
      'talib_prayer_announcement_maghrib_v4',
      'talib_prayer_announcement_isha_v4',
      'talib_prayer_announcement_general_v4',
      'talib_prayer_tone_v4',
      'talib_prayer_silent_v4',
      'talib_prayer_makkah_v3',
      'talib_prayer_madinah_v3',
      'talib_prayer_alafasy_v3',
      'talib_prayer_abdulbasit_v3',
      'talib_prayer_qatami_v3',
      'talib_prayer_aqsa_v3',
      'talib_prayer_takbeer_v3',
      'talib_prayer_announcement_fajr_v3',
      'talib_prayer_announcement_dhuhr_v3',
      'talib_prayer_announcement_asr_v3',
      'talib_prayer_announcement_maghrib_v3',
      'talib_prayer_announcement_isha_v3',
      'talib_prayer_announcement_general_v3',
      'talib_prayer_pre_reminder_v3',
      'talib_prayer_iqama_v3',
      'talib_prayer_tone_v3',
      'talib_prayer_silent_v3',
      'talib_prayer_makkah_v2',
      'talib_prayer_madinah_v2',
      'talib_prayer_alafasy_v2',
      'talib_prayer_abdulbasit_v2',
      'talib_prayer_qatami_v2',
      'talib_prayer_aqsa_v2',
    ];
    for (final legacyId in legacyChannels) {
      try {
        await androidPlugin.deleteNotificationChannel(legacyId);
      } catch (_) {}
    }

    // ── Muezzin Full Adhan Channels (v5 — studio soft-mastered) ──────────
    const adhanChannels = <(String, String, String, String)>[
      (
        'talib_prayer_qatami_v5',
        'أذان الشيخ ناصر القطامي',
        'صوت أذان الشيخ ناصر القطامي الهادئ عند دخول وقت الصلاة',
        'adhan_qatami',
      ),
      (
        'talib_prayer_alafasy_fajr_v5',
        'أذان الفجر — الشيخ مشاري العفاسي',
        'أذان الفجر الخاشع بصوت الشيخ مشاري العفاسي',
        'adhan_alafasy_fajr',
      ),
      (
        'talib_prayer_islam_sobhi_v5',
        'أذان الشيخ إسلام صبحي',
        'صوت أذان هادئ وخاشع بصوت الشيخ إسلام صبحي',
        'adhan_islam_sobhi',
      ),
      (
        'talib_prayer_nafees_v5',
        'أذان الشيخ أحمد النفيس',
        'صوت أذان لين وهادئ بصوت الشيخ أحمد النفيس',
        'adhan_nafees',
      ),
      (
        'talib_prayer_dosari_v5',
        'أذان الشيخ ياسر الدوسري',
        'صوت أذان الشيخ ياسر الدوسري (إمام المسجد الحرام)',
        'adhan_dosari',
      ),
      (
        'talib_prayer_makkah_v5',
        'أذان مكة المكرمة (الشيخ علي ملا)',
        'صوت أذان المسجد الحرام بمكة المكرمة',
        'adhan_makkah',
      ),
      (
        'talib_prayer_madinah_v5',
        'أذان المسجد النبوي الشريف',
        'صوت أذان المدينة المنورة (الشيخ عصام بخاري)',
        'adhan_madinah',
      ),
      (
        'talib_prayer_surehi_v5',
        'أذان الشيخ عبد المجيد السريحي',
        'صوت أذان المسجد النبوي بصوت الشيخ عبد المجيد السريحي',
        'adhan_surehi',
      ),
      (
        'talib_prayer_alafasy_v5',
        'أذان الشيخ مشاري العفاسي',
        'صوت أذان الشيخ مشاري العفاسي عند دخول وقت الصلاة',
        'adhan_alafasy',
      ),
      (
        'talib_prayer_zahrani_v5',
        'أذان الشيخ منصور الزهراني (جامع الراجحي)',
        'صوت أذان الشيخ منصور الزهراني عند دخول وقت الصلاة',
        'adhan_zahrani',
      ),
      (
        'talib_prayer_abdulbasit_v5',
        'أذان الشيخ عبد الباسط عبد الصمد',
        'صوت أذان الشيخ عبد الباسط عبد الصمد عند دخول وقت الصلاة',
        'adhan_abdulbasit',
      ),
      (
        'talib_prayer_aqsa_v5',
        'أذان المسجد الأقصى (القدس الشريف)',
        'صوت أذان المسجد الأقصى المبارك عند دخول وقت الصلاة',
        'adhan_aqsa',
      ),
      (
        'talib_prayer_maryam_ayah_v5',
        'تنبيه قرآني: آية الصلاة (سورة مريم)',
        'تلاوة خاشعة لسورة مريم الآية 59 عند دخول وقت الصلاة',
        'adhan_maryam_ayah',
      ),
      (
        'talib_prayer_takbeer_v5',
        'تكبيرات الأذان المباركة',
        'تكبيرات الأذان فقط عند دخول وقت الصلاة',
        'adhan_takbeer',
      ),
    ];

    for (final (id, name, desc, rawSound) in adhanChannels) {
      await androidPlugin.createNotificationChannel(
        AndroidNotificationChannel(
          id,
          name,
          description: desc,
          importance: Importance.max,
          sound: RawResourceAndroidNotificationSound(rawSound),
          playSound: true,
          enableVibration: true,
          enableLights: true,
          audioAttributesUsage: AudioAttributesUsage.alarm,
        ),
      );
    }

    // ── Prayer-Specific Voice Announcement Channels (v5) ──────────────────
    const announcementChannels = <(String, String, String, String)>[
      (
        'talib_prayer_announcement_fajr_v5',
        'نداء صلاة الفجر (صوت)',
        'نداء حان الآن وقت صلاة الفجر.. الصلاة خير من النوم',
        'adhan_announcement_fajr',
      ),
      (
        'talib_prayer_announcement_dhuhr_v5',
        'نداء صلاة الظهر (صوت)',
        'نداء حان الآن وقت صلاة الظهر',
        'adhan_announcement_dhuhr',
      ),
      (
        'talib_prayer_announcement_asr_v5',
        'نداء صلاة العصر (صوت)',
        'نداء حان الآن وقت صلاة العصر',
        'adhan_announcement_asr',
      ),
      (
        'talib_prayer_announcement_maghrib_v5',
        'نداء صلاة المغرب (صوت)',
        'نداء حان الآن وقت صلاة المغرب',
        'adhan_announcement_maghrib',
      ),
      (
        'talib_prayer_announcement_isha_v5',
        'نداء صلاة العشاء (صوت)',
        'نداء حان الآن وقت صلاة العشاء',
        'adhan_announcement_isha',
      ),
      (
        'talib_prayer_announcement_general_v5',
        'نداء وقت الصلاة (صوت)',
        'نداء حان الآن وقت الصلاة',
        'adhan_announcement_general',
      ),
    ];

    for (final (id, name, desc, rawSound) in announcementChannels) {
      await androidPlugin.createNotificationChannel(
        AndroidNotificationChannel(
          id,
          name,
          description: desc,
          importance: Importance.max,
          sound: RawResourceAndroidNotificationSound(rawSound),
          playSound: true,
          enableVibration: true,
          enableLights: true,
          audioAttributesUsage: AudioAttributesUsage.alarm,
        ),
      );
    }

    // ── Dedicated Pre-Prayer Advance Reminder Channel (v4) ───────────────
    await androidPlugin.createNotificationChannel(
      const AndroidNotificationChannel(
        'talib_prayer_pre_reminder_v4',
        'تنبيهات اقتراب وقت الصلاة',
        description: 'تنبيه مسبق قبل دخول وقت الصلاة للاستعداد والوضوء',
        importance: Importance.max,
        playSound: true,
        enableVibration: true,
        enableLights: true,
        audioAttributesUsage: AudioAttributesUsage.notification,
      ),
    );

    // ── Dedicated Iqama Channel (v4) ─────────────────────────────────────
    await androidPlugin.createNotificationChannel(
      const AndroidNotificationChannel(
        'talib_prayer_iqama_v4',
        'تنبيهات إقامة الصلاة',
        description: 'تنبيه بحلول موعد إقامة الصلاة في المسجد',
        importance: Importance.high,
        playSound: true,
        enableVibration: true,
        audioAttributesUsage: AudioAttributesUsage.notification,
      ),
    );

    // ── Custom Soft Acoustic Tone & Silent Channels (v5) ──────────────────
    await androidPlugin.createNotificationChannel(
      const AndroidNotificationChannel(
        'talib_prayer_tone_v5',
        'نغمة التنبيه الهادئة',
        description: 'نغمة رنين ناعمة وهادئة عند دخول وقت الصلاة',
        importance: Importance.max,
        sound: RawResourceAndroidNotificationSound('adhan_soft_tone'),
        playSound: true,
        enableVibration: true,
        enableLights: true,
        audioAttributesUsage: AudioAttributesUsage.alarm,
      ),
    );
    await androidPlugin.createNotificationChannel(
      const AndroidNotificationChannel(
        'talib_prayer_silent_v5',
        'تنبيه مرئي صامت',
        description: 'إشعار مرئي بدون صوت لمواقيت الصلاة',
        importance: Importance.high,
        playSound: false,
        enableVibration: false,
      ),
    );

    // ── Daily Adhkar Reminders Channel ────────────────────────────────────
    await androidPlugin.createNotificationChannel(
      const AndroidNotificationChannel(
        'talib_adhkar_reminders',
        'تنبيهات الأذكار اليومية',
        description: 'تذكير بأذكار الصباح والمساء والنوم في أوقاتها المسنونة',
        importance: Importance.max,
        playSound: true,
        enableVibration: true,
        enableLights: true,
        audioAttributesUsage: AudioAttributesUsage.notification,
      ),
    );

    // ── Sunnah Fasting Reminders Channel ──────────────────────────────────
    await androidPlugin.createNotificationChannel(
      const AndroidNotificationChannel(
        'talib_fasting_reminders',
        'تنبيهات صيام السنن والأيام البيض',
        description: 'تذكير مسنون بصيام الأيام البيض والإثنين والخميس في موعدها',
        importance: Importance.max,
        playSound: true,
        enableVibration: true,
        enableLights: true,
        audioAttributesUsage: AudioAttributesUsage.notification,
      ),
    );
  }
}
