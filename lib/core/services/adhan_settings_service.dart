import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../app/constants/app_strings.dart';
import 'iqama_timing_policy.dart';

enum AdhanSound {
  qatami,
  dosari,
  islamSobhi,
  maryamAyah,
  takbeer,
  makkah,
  madinah,
  alafasy,
  abdulbasit,
  aqsa,
  zahrani,
  alafasyFajr,
  nafees,
  surehi,
}

/// Rich notification options for prayer times
enum PrayerNotificationMode {
  adhan,        // أذان كامل بصوت المؤذن المختار
  takbeer,      // تكبيرات الأذان فقط
  announcement, // نداء وقت الصلاة (حان الآن وقت صلاة...)
  tone,         // نغمة تنبيه هادئة
  silent,       // إشعار مرئي فقط بدون صوت
  off,          // إيقاف التنبيه
  maryamAyah,   // تلاوة آية الصلاة (سورة مريم: 59)
}

class AdhanSettings {
  final bool enabled;
  final AdhanSound sound;
  final bool silentNotifications;
  final Map<String, bool> prayerToggles;
  final String calculationMethod;
  final String madhab;
  final double volume;
  final double notifyBeforeMinutes;
  final bool iqamaReminders;
  /// User-entered minutes from Adhan to local congregation. The `jumua` key
  /// overrides Friday Dhuhr. Missing values retain the app's estimates.
  final Map<String, int> iqamaMinutesAfterAdhan;
  final Map<String, int> adjustments;
  final PrayerNotificationMode defaultMode;
  final Map<String, PrayerNotificationMode> prayerModes;
  final bool softFadeIn;

  const AdhanSettings({
    required this.enabled,
    required this.sound,
    required this.silentNotifications,
    required this.prayerToggles,
    required this.calculationMethod,
    this.madhab = 'shafi',
    required this.volume,
    required this.notifyBeforeMinutes,
    required this.iqamaReminders,
    required this.adjustments,
    this.iqamaMinutesAfterAdhan = const {},
    this.defaultMode = PrayerNotificationMode.adhan,
    this.prayerModes = const {},
    this.softFadeIn = true,
  });

  AdhanSettings copyWith({
    bool? enabled,
    AdhanSound? sound,
    bool? silentNotifications,
    Map<String, bool>? prayerToggles,
    String? calculationMethod,
    String? madhab,
    double? volume,
    double? notifyBeforeMinutes,
    bool? iqamaReminders,
    Map<String, int>? iqamaMinutesAfterAdhan,
    Map<String, int>? adjustments,
    PrayerNotificationMode? defaultMode,
    Map<String, PrayerNotificationMode>? prayerModes,
    bool? softFadeIn,
  }) {
    return AdhanSettings(
      enabled: enabled ?? this.enabled,
      sound: sound ?? this.sound,
      silentNotifications: silentNotifications ?? this.silentNotifications,
      prayerToggles: prayerToggles ?? this.prayerToggles,
      calculationMethod: calculationMethod ?? this.calculationMethod,
      madhab: madhab ?? this.madhab,
      volume: volume ?? this.volume,
      notifyBeforeMinutes: notifyBeforeMinutes ?? this.notifyBeforeMinutes,
      iqamaReminders: iqamaReminders ?? this.iqamaReminders,
      iqamaMinutesAfterAdhan:
          iqamaMinutesAfterAdhan ?? this.iqamaMinutesAfterAdhan,
      adjustments: adjustments ?? this.adjustments,
      defaultMode: defaultMode ?? this.defaultMode,
      prayerModes: prayerModes ?? this.prayerModes,
      softFadeIn: softFadeIn ?? this.softFadeIn,
    );
  }

  /// Returns the effective muezzin sound for full adhan playback.
  /// If legacy takbeer was stored as sound, falls back to the default Sheikh Qatami.
  AdhanSound get effectiveMuezzinSound =>
      (sound == AdhanSound.takbeer) ? AdhanSound.qatami : sound;

  /// Resolves the specific notification mode for a given prayer.
  PrayerNotificationMode modeForPrayer(String name) {
    if (!enabled) return PrayerNotificationMode.off;
    final specific = prayerModes[name] ?? _findModeFuzzy(name);
    if (specific != null) return specific;
    final isToggled = prayerToggles[name] ?? _findToggleFuzzy(name) ?? true;
    if (!isToggled) return PrayerNotificationMode.off;
    if (silentNotifications) return PrayerNotificationMode.silent;
    return defaultMode;
  }

  PrayerNotificationMode? _findModeFuzzy(String name) {
    for (final entry in prayerModes.entries) {
      if (entry.key.contains(name) || name.contains(entry.key)) {
        return entry.value;
      }
    }
    return null;
  }

  bool? _findToggleFuzzy(String name) {
    for (final entry in prayerToggles.entries) {
      if (entry.key.contains(name) || name.contains(entry.key)) {
        return entry.value;
      }
    }
    return null;
  }

  /// Whether a prayer notification is actively enabled (non-silent or silent)
  bool isPrayerEnabled(String name) {
    return modeForPrayer(name) != PrayerNotificationMode.off;
  }
}

class AdhanSettingsService {
  static const _keyEnabled = 'adhan_enabled';
  static const _keySound = 'adhan_sound';
  static const _keySilent = 'adhan_silent';
  static const _keyPrayerPrefix = 'adhan_prayer_';
  // Advanced notification keys
  static const _keyDefaultMode = 'adhan_default_mode';
  static const _keyPrayerModePrefix = 'adhan_prayer_mode_';
  static const _keyCalcMethod = 'adhan_calc_method';
  static const _keyMadhab = 'adhan_madhab';
  static const _keyVolume = 'adhan_volume';
  static const _keyNotifyBefore = 'adhan_notify_before';
  static const _keyIqama = 'adhan_iqama';
  static const _keyIqamaMinutesPrefix = 'adhan_iqama_minutes_';
  static const _keyAdjPrefix = 'adhan_adj_';
  static const _keySoftFadeIn = 'adhan_soft_fade_in';

  static const List<String> prayerNames = AppStrings.prayerOrder;
  static const Map<String, String> calculationMethods = {
    'auto': 'تلقائي (حسب الدولة الحالية)',
    'tunisia': 'وزارة الشؤون الدينية (تونس)',
    'algeria': 'وزارة الشؤون الدينية والأوقاف (الجزائر)',
    'mwl': 'رابطة العالم الإسلامي (دولي - 18°/17°)',
    'umm_al_qura': 'جامعة أم القرى (مكة المكرمة)',
    'egyptian': 'الهيئة المصرية العامة للمساحة',
  };

  static const Map<String, String> madhabs = {
    'shafi': 'جمهور الفقهاء (المالكي، الشافعي، الحنبلي) • مثل الظل',
    'hanafi': 'المذهب الحنفي • مثلا الظل',
  };

  // In-memory memoized settings cache
  static AdhanSettings? _cachedSettings;

  /// Invalidates the memoized settings cache so the next read refreshes from storage.
  static void invalidateCache() {
    _cachedSettings = null;
  }

  @visibleForTesting
  static void resetCacheForTesting() {
    invalidateCache();
  }

  Future<AdhanSettings> getSettings({bool forceRefresh = false}) async {
    if (!forceRefresh && _cachedSettings != null) {
      return _cachedSettings!;
    }

    final prefs = await SharedPreferences.getInstance();
    final enabled = prefs.getBool(_keyEnabled) ?? true;
    final soundIndex = prefs.getInt(_keySound);
    final AdhanSound sound;
    if (soundIndex != null && soundIndex >= 0 && soundIndex < AdhanSound.values.length) {
      sound = AdhanSound.values[soundIndex];
    } else {
      sound = AdhanSound.qatami;
    }

    final silent = prefs.getBool(_keySilent) ?? false;
    final calcMethod = prefs.getString(_keyCalcMethod) ?? 'auto';
    final madhab = prefs.getString(_keyMadhab) ?? 'shafi';
    final volume = prefs.getDouble(_keyVolume) ?? 80.0;
    final notifyBefore = prefs.getDouble(_keyNotifyBefore) ?? 15.0;
    final iqama = prefs.getBool(_keyIqama) ?? false;
    final softFadeIn = prefs.getBool(_keySoftFadeIn) ?? true;
    final iqamaMinutes = <String, int>{};
    for (final prayer in prayerNames) {
      final value = prefs.getInt('$_keyIqamaMinutesPrefix$prayer');
      if (value != null && value >= 0 && value <= 180) {
        iqamaMinutes[prayer] = value;
      }
    }
    final jumuaMinutes = prefs.getInt(
      '$_keyIqamaMinutesPrefix${IqamaTimingPolicy.jumuaKey}',
    );
    if (jumuaMinutes != null && jumuaMinutes >= 0 && jumuaMinutes <= 180) {
      iqamaMinutes[IqamaTimingPolicy.jumuaKey] = jumuaMinutes;
    }

    final defaultModeIndex = prefs.getInt(_keyDefaultMode);
    final PrayerNotificationMode defaultMode;
    if (defaultModeIndex != null && defaultModeIndex >= 0 && defaultModeIndex < PrayerNotificationMode.values.length) {
      defaultMode = PrayerNotificationMode.values[defaultModeIndex];
    } else {
      defaultMode = silent ? PrayerNotificationMode.silent : PrayerNotificationMode.adhan;
    }

    final toggles = <String, bool>{};
    final adjustments = <String, int>{};
    final prayerModes = <String, PrayerNotificationMode>{};

    for (final name in prayerNames) {
      final isToggled = prefs.getBool('$_keyPrayerPrefix$name') ?? true;
      toggles[name] = isToggled;
      adjustments[name] = prefs.getInt('$_keyAdjPrefix$name') ?? 0;

      final modeIdx = prefs.getInt('$_keyPrayerModePrefix$name');
      if (modeIdx != null && modeIdx >= 0 && modeIdx < PrayerNotificationMode.values.length) {
        prayerModes[name] = PrayerNotificationMode.values[modeIdx];
      } else {
        prayerModes[name] = isToggled ? defaultMode : PrayerNotificationMode.off;
      }
    }

    final settings = AdhanSettings(
      enabled: enabled,
      sound: sound,
      silentNotifications: silent,
      prayerToggles: toggles,
      calculationMethod: calcMethod,
      madhab: madhab,
      volume: volume,
      notifyBeforeMinutes: notifyBefore,
      iqamaReminders: iqama,
      iqamaMinutesAfterAdhan: iqamaMinutes,
      adjustments: adjustments,
      defaultMode: defaultMode,
      prayerModes: prayerModes,
      softFadeIn: softFadeIn,
    );

    _cachedSettings = settings;
    return settings;
  }

  Future<void> saveSettings(AdhanSettings settings) async {
    _cachedSettings = settings;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyEnabled, settings.enabled);
    await prefs.setInt(_keySound, settings.sound.index);
    await prefs.setBool(_keySilent, settings.silentNotifications);
    await prefs.setString(_keyCalcMethod, settings.calculationMethod);
    await prefs.setString(_keyMadhab, settings.madhab);
    await prefs.setDouble(_keyVolume, settings.volume);
    await prefs.setDouble(_keyNotifyBefore, settings.notifyBeforeMinutes);
    await prefs.setBool(_keyIqama, settings.iqamaReminders);
    await prefs.setBool(_keySoftFadeIn, settings.softFadeIn);
    for (final key in [...prayerNames, IqamaTimingPolicy.jumuaKey]) {
      final value = settings.iqamaMinutesAfterAdhan[key];
      final preferenceKey = '$_keyIqamaMinutesPrefix$key';
      if (value != null && value >= 0 && value <= 180) {
        await prefs.setInt(preferenceKey, value);
      } else {
        await prefs.remove(preferenceKey);
      }
    }
    await prefs.setInt(_keyDefaultMode, settings.defaultMode.index);

    for (final entry in settings.prayerToggles.entries) {
      await prefs.setBool('$_keyPrayerPrefix${entry.key}', entry.value);
    }
    for (final entry in settings.adjustments.entries) {
      await prefs.setInt('$_keyAdjPrefix${entry.key}', entry.value);
    }
    for (final entry in settings.prayerModes.entries) {
      await prefs.setInt('$_keyPrayerModePrefix${entry.key}', entry.value.index);
    }
  }
}

