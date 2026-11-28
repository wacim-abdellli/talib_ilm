import 'package:flutter/material.dart';

import '../../../../core/services/adhan_settings_service.dart';

class VoiceOptionItem {
  final AdhanSound? sound;
  final PrayerNotificationMode mode;
  final String title;
  final String subtitle;
  final String tag;
  final String? durationLabel;
  final IconData? tagIcon;
  final IconData icon;
  final bool isFullAdhan;

  const VoiceOptionItem({
    this.sound,
    required this.mode,
    required this.title,
    required this.subtitle,
    required this.tag,
    this.durationLabel,
    this.tagIcon,
    required this.icon,
    this.isFullAdhan = true,
  });
}

/// Curated catalog of Muezzin voices, tranquil Fajr options, and calm alerts.
class PrayerVoiceCatalog {
  PrayerVoiceCatalog._();

  static const List<VoiceOptionItem> softAdhanVoices = [
    VoiceOptionItem(
      sound: AdhanSound.qatami,
      mode: PrayerNotificationMode.adhan,
      title: 'الشيخ ناصر القطامي',
      subtitle: 'أذان ندي خاشع بمقام حجازي وقور (نقاوة استوديو)',
      tag: 'الموصى به',
      durationLabel: '2:12',
      tagIcon: Icons.star_rounded,
      icon: Icons.record_voice_over_rounded,
    ),
    VoiceOptionItem(
      sound: AdhanSound.alafasyFajr,
      mode: PrayerNotificationMode.adhan,
      title: 'أذان الفجر — الشيخ مشاري العفاسي',
      subtitle: 'أذان فجر هادئ ومؤثر مع الصلاة خير من النوم',
      tag: 'فجر هادئ',
      durationLabel: '4:48',
      tagIcon: Icons.wb_twilight_rounded,
      icon: Icons.nights_stay_rounded,
    ),
    VoiceOptionItem(
      sound: AdhanSound.islamSobhi,
      mode: PrayerNotificationMode.adhan,
      title: 'الشيخ إسلام صبحي',
      subtitle: 'أذان هادئ ومؤثر بسكينة وخشوع مع توازن صوتي ناعم',
      tag: 'سكينة وخشوع',
      durationLabel: '2:51',
      tagIcon: Icons.spa_rounded,
      icon: Icons.graphic_eq_rounded,
    ),
    VoiceOptionItem(
      sound: AdhanSound.nafees,
      mode: PrayerNotificationMode.adhan,
      title: 'الشيخ أحمد النفيس',
      subtitle: 'أذان لين عذب بنبرة صافية مريحة للأذن',
      tag: 'نبرة لينة',
      durationLabel: '3:32',
      tagIcon: Icons.spa_outlined,
      icon: Icons.graphic_eq_rounded,
    ),
  ];

  static const List<VoiceOptionItem> classicAdhanVoices = [
    VoiceOptionItem(
      sound: AdhanSound.makkah,
      mode: PrayerNotificationMode.adhan,
      title: 'الحرم المكي الشريف (الشيخ علي ملا)',
      subtitle: 'أذان المسجد الحرام بمكة المكرمة بنقاوة عالية',
      tag: 'الحرم المكي',
      durationLabel: '3:18',
      tagIcon: Icons.mosque_rounded,
      icon: Icons.mosque_rounded,
    ),
    VoiceOptionItem(
      sound: AdhanSound.madinah,
      mode: PrayerNotificationMode.adhan,
      title: 'المسجد النبوي (الشيخ عصام بخاري)',
      subtitle: 'الأذان المدني الوقور من المسجد النبوي الشريف',
      tag: 'المسجد النبوي',
      durationLabel: '3:10',
      tagIcon: Icons.mosque_rounded,
      icon: Icons.mosque_rounded,
    ),
    VoiceOptionItem(
      sound: AdhanSound.surehi,
      mode: PrayerNotificationMode.adhan,
      title: 'الشيخ عبد المجيد السريحي',
      subtitle: 'أذان المسجد النبوي الشريف بتسجيل استوديو نقي',
      tag: 'أذان مدني نقي',
      durationLabel: '3:30',
      tagIcon: Icons.high_quality_rounded,
      icon: Icons.mosque_rounded,
    ),
    VoiceOptionItem(
      sound: AdhanSound.aqsa,
      mode: PrayerNotificationMode.adhan,
      title: 'المسجد الأقصى (الشيخ ناجي قزاز)',
      subtitle: 'صوت أذان المسجد الأقصى المبارك من القدس الشريف',
      tag: 'القدس الشريف',
      durationLabel: '3:46',
      tagIcon: Icons.location_on_rounded,
      icon: Icons.mosque_rounded,
    ),
    VoiceOptionItem(
      sound: AdhanSound.dosari,
      mode: PrayerNotificationMode.adhan,
      title: 'الشيخ ياسر الدوسري',
      subtitle: 'أذان خاشع ونبرة شجية عذبة (إمام المسجد الحرام)',
      tag: 'الحرم المكي',
      durationLabel: '3:02',
      tagIcon: Icons.mosque_rounded,
      icon: Icons.mosque_rounded,
    ),
    VoiceOptionItem(
      sound: AdhanSound.alafasy,
      mode: PrayerNotificationMode.adhan,
      title: 'الشيخ مشاري راشد العفاسي',
      subtitle: 'أذان نقي ورخيم بأداء شجي متوازن',
      tag: 'استوديو نقي',
      durationLabel: '4:01',
      tagIcon: Icons.mic_rounded,
      icon: Icons.graphic_eq_rounded,
    ),
    VoiceOptionItem(
      sound: AdhanSound.zahrani,
      mode: PrayerNotificationMode.adhan,
      title: 'الشيخ منصور الزهراني',
      subtitle: 'أذان خاشع بمقام حجازي (جامع الراجحي بالرياض)',
      tag: 'جامع الراجحي',
      durationLabel: '3:04',
      tagIcon: Icons.location_on_rounded,
      icon: Icons.mosque_rounded,
    ),
    VoiceOptionItem(
      sound: AdhanSound.abdulbasit,
      mode: PrayerNotificationMode.adhan,
      title: 'الشيخ عبد الباسط عبد الصمد',
      subtitle: 'الأذان المصري الخاشع بجودة تاريخية مصفاة',
      tag: 'تراث خالد',
      durationLabel: '3:07',
      tagIcon: Icons.auto_awesome_rounded,
      icon: Icons.record_voice_over_rounded,
    ),
  ];

  static const List<VoiceOptionItem> quranAyahVoices = [
    VoiceOptionItem(
      sound: AdhanSound.maryamAyah,
      mode: PrayerNotificationMode.adhan,
      title: 'آية الصلاة (سورة مريم: 59)',
      subtitle:
          '﴿فَخَلَفَ مِن بَعْدِهِمْ خَلْفٌ أَضَاعُوا الصَّلَاةَ﴾ تلاوة خاشعة تحث على إقامة الصلاة',
      tag: 'تنبيه قرآني',
      durationLabel: '0:10',
      tagIcon: Icons.auto_stories_rounded,
      icon: Icons.menu_book_rounded,
    ),
  ];

  static const List<VoiceOptionItem> alternativeVoices = [
    VoiceOptionItem(
      sound: AdhanSound.takbeer,
      mode: PrayerNotificationMode.takbeer,
      title: 'تكبيرات الأذان فقط',
      subtitle: 'تكبيرات الأذان بتدرج صوتي لطيف (الله أكبر الله أكبر)',
      tag: 'سريع ومختصر',
      durationLabel: '0:26',
      tagIcon: Icons.bolt_rounded,
      icon: Icons.campaign_outlined,
      isFullAdhan: false,
    ),
    VoiceOptionItem(
      sound: null,
      mode: PrayerNotificationMode.announcement,
      title: 'نداء وقت الصلاة',
      subtitle: 'نداء صوتي مسجل: "حان الآن وقت صلاة الفجر / الظهر..."',
      tag: 'نداء صوتي',
      durationLabel: '0:28',
      tagIcon: Icons.record_voice_over_outlined,
      icon: Icons.hearing_outlined,
      isFullAdhan: false,
    ),
    VoiceOptionItem(
      sound: null,
      mode: PrayerNotificationMode.tone,
      title: 'نغمة تنبيه هادئة (مخصصة)',
      subtitle: 'رنة دافئة ناعمة للسكينة عند دخول الوقت دون إزعاج',
      tag: 'هادئ جداً',
      durationLabel: '0:04',
      tagIcon: Icons.spa_rounded,
      icon: Icons.notifications_active_outlined,
      isFullAdhan: false,
    ),
  ];
}
