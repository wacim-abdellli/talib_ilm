import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:talib_ilm/app/constants/app_strings.dart';

void main() {
  group('R122 Publish Configuration & Store Readiness Audit', () {
    test('pubspec version matches AppStrings.appVersion and light-only white splash is configured', () {
      final pubspec = File('pubspec.yaml').readAsStringSync();
      expect(pubspec, contains('version: ${AppStrings.appVersion}+'));
      expect(pubspec, contains('color: "#FFFFFF"'));
      expect(
        pubspec,
        contains('image: "assets/branding/native_badge_light.png"'),
      );
      expect(pubspec, isNot(contains('color_dark')));
      expect(pubspec, isNot(contains('image_dark')));
      expect(
        File('assets/branding/native_badge_light.png').existsSync(),
        isTrue,
      );
    });

    test('iOS Info.plist declares ITSAppUsesNonExemptEncryption=false and location purpose', () {
      final infoPlist = File('ios/Runner/Info.plist').readAsStringSync().replaceAll('\r\n', '\n');
      expect(
        infoPlist,
        contains('<key>ITSAppUsesNonExemptEncryption</key>\n\t\t<false/>'),
      );
      expect(infoPlist, contains('<key>NSLocationWhenInUseUsageDescription</key>'));
    });

    test('iOS PrivacyInfo.xcprivacy files exist for Runner and TalibIlmWidgets and are registered in pbxproj', () {
      final appPrivacy = File('ios/Runner/PrivacyInfo.xcprivacy');
      final widgetPrivacy = File('ios/TalibIlmWidgets/PrivacyInfo.xcprivacy');
      final pbxproj = File('ios/Runner.xcodeproj/project.pbxproj').readAsStringSync();

      expect(appPrivacy.existsSync(), isTrue);
      expect(widgetPrivacy.existsSync(), isTrue);

      final appText = appPrivacy.readAsStringSync();
      for (final reason in ['CA92.1', '1C8F.1', 'C617.1', '35F9.1', 'E174.1']) {
        expect(appText, contains('<string>$reason</string>'));
      }

      final widgetText = widgetPrivacy.readAsStringSync();
      expect(widgetText, contains('NSPrivacyAccessedAPICategoryUserDefaults'));
      expect(widgetText, contains('<string>CA92.1</string>'));
      expect(widgetText, contains('<string>1C8F.1</string>'));

      expect(pbxproj, contains('B20000000000000000000001 /* PrivacyInfo.xcprivacy in Resources */'));
      expect(pbxproj, contains('B20000000000000000000002 /* PrivacyInfo.xcprivacy in Resources */'));
    });

    test('Android network security enforces HTTPS and dark widget drawables match obsidian palette', () {
      final netSec = File('android/app/src/main/res/xml/network_security_config.xml')
          .readAsStringSync();
      expect(netSec, contains('cleartextTrafficPermitted="false"'));

      final cardDark = File('android/app/src/main/res/drawable/widget_card_dark.xml')
          .readAsStringSync();
      final colActiveDark = File('android/app/src/main/res/drawable/widget_col_active_dark.xml')
          .readAsStringSync();
      final badgeDark = File('android/app/src/main/res/drawable/widget_countdown_badge_dark.xml')
          .readAsStringSync();
      final heroDark = File('android/app/src/main/res/drawable/widget_hero_box_dark.xml')
          .readAsStringSync();

      expect(cardDark, contains('#FF141210'));
      expect(cardDark, contains('#FF3E3830'));
      expect(colActiveDark, contains('#FF26221D'));
      expect(colActiveDark, contains('#FF544939'));
      expect(badgeDark, contains('#FF1E1B17'));
      expect(badgeDark, contains('#FF3E3830'));
      expect(heroDark, contains('#FF1E1B17'));
      expect(heroDark, contains('#FF3E3830'));
    });
  });
}
