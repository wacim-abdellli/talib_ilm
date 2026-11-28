import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:talib_ilm/core/services/adhan_settings_service.dart';
import 'package:talib_ilm/core/services/prayer_notification_details_builder.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('All 21 adhan and tone audio assets exist and load from bundle', () async {
    const assets = [
      'assets/audio/adhan_qatami.mp3',
      'assets/audio/adhan_dosari.mp3',
      'assets/audio/adhan_islam_sobhi.mp3',
      'assets/audio/adhan_maryam_ayah.mp3',
      'assets/audio/adhan_takbeer.mp3',
      'assets/audio/adhan_makkah.mp3',
      'assets/audio/adhan_madinah.mp3',
      'assets/audio/adhan_alafasy.mp3',
      'assets/audio/adhan_abdulbasit.mp3',
      'assets/audio/adhan_aqsa.mp3',
      'assets/audio/adhan_zahrani.mp3',
      'assets/audio/adhan_alafasy_fajr.mp3',
      'assets/audio/adhan_nafees.mp3',
      'assets/audio/adhan_surehi.mp3',
      'assets/audio/adhan_soft_tone.mp3',
      'assets/audio/adhan_announcement_fajr.mp3',
      'assets/audio/adhan_announcement_dhuhr.mp3',
      'assets/audio/adhan_announcement_asr.mp3',
      'assets/audio/adhan_announcement_maghrib.mp3',
      'assets/audio/adhan_announcement_isha.mp3',
      'assets/audio/adhan_announcement_general.mp3',
    ];

    for (final path in assets) {
      final data = await rootBundle.load(path);
      expect(
        data.lengthInBytes,
        greaterThan(1000),
        reason: '$path must be > 1000 bytes',
      );
    }
  });

  test('AdhanSound preserves legacy indices 0..10 and maps unique v5 channels', () {
    expect(AdhanSound.qatami.index, equals(0));
    expect(AdhanSound.takbeer.index, equals(4));
    expect(AdhanSound.zahrani.index, equals(10));
    expect(AdhanSound.alafasyFajr.index, equals(11));
    expect(AdhanSound.nafees.index, equals(12));
    expect(AdhanSound.surehi.index, equals(13));

    final seenChannels = <String>{};
    for (final sound in AdhanSound.values) {
      if (sound == AdhanSound.takbeer) continue;
      final channelId = PrayerNotificationDetailsBuilder.channelIdForAdhan(sound);
      expect(channelId.endsWith('_v5'), isTrue, reason: 'Expected v5 channel for $sound');
      expect(
        seenChannels.add(channelId),
        isTrue,
        reason: 'Duplicate channel ID $channelId for $sound',
      );
      final darwin = PrayerNotificationDetailsBuilder.buildDarwinPrayerDetails(
        mode: PrayerNotificationMode.adhan,
        sound: sound,
      );
      expect(darwin.sound, endsWith('.caf'));
    }

    final toneAndroid = PrayerNotificationDetailsBuilder.buildAndroidPrayerDetails(
      mode: PrayerNotificationMode.tone,
      sound: AdhanSound.qatami,
    );
    expect(toneAndroid.channelId, equals('talib_prayer_tone_v5'));

    final toneDarwin = PrayerNotificationDetailsBuilder.buildDarwinPrayerDetails(
      mode: PrayerNotificationMode.tone,
      sound: AdhanSound.qatami,
    );
    expect(toneDarwin.sound, equals('adhan_soft_tone.caf'));
  });

  test('AdhanSettings softFadeIn defaults to true and persists across saves', () async {
    SharedPreferences.setMockInitialValues({});
    AdhanSettingsService.resetCacheForTesting();

    final service = AdhanSettingsService();
    final initial = await service.getSettings();
    expect(initial.softFadeIn, isTrue);

    await service.saveSettings(
      initial.copyWith(sound: AdhanSound.alafasyFajr, softFadeIn: false),
    );
    AdhanSettingsService.resetCacheForTesting();

    final reloaded = await service.getSettings(forceRefresh: true);
    expect(reloaded.sound, equals(AdhanSound.alafasyFajr));
    expect(reloaded.softFadeIn, isFalse);
  });
}
