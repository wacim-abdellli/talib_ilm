import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:talib_ilm/app/app.dart';
import 'package:talib_ilm/app/theme/app_palette.dart';
import 'package:talib_ilm/app/theme/app_theme.dart';
import 'package:talib_ilm/features/adhkar/data/adhkar_models.dart';
import 'package:talib_ilm/features/adhkar/presentation/widgets/adhkar_session_card.dart';

void main() {
  group('R92 — Fixed Compact App Font Scale (OS Font Independent)', () {
    test('TalibIlmApp.resolveAppTextScaler locks every device OS font scale to 0.80', () {
      expect(AppSize.fixedAppTextScale, 0.80);
      for (final osScale in [0.75, 0.80, 0.85, 1.0, 1.15, 1.3, 1.5, 2.0]) {
        final mq = MediaQueryData(
          size: const Size(390, 844),
          textScaler: TextScaler.linear(osScale),
        );
        final resolved = TalibIlmApp.resolveAppTextScaler(mq);
        expect(
          resolved.scale(1.0),
          closeTo(0.80, 0.001),
          reason: 'Expected fixed 0.80 scale regardless of OS font scale $osScale',
        );
      }
    });

    testWidgets(
      'App builder keeps chrome text compact at 0.80 while reader cards keep in-app zoom',
      (tester) async {
        late BuildContext capturedContext;

        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(
              size: Size(390, 844),
              textScaler: TextScaler.linear(1.45),
            ),
            child: MaterialApp(
              theme: AppTheme.light(),
              locale: const Locale('ar'),
              supportedLocales: const [Locale('ar'), Locale('en')],
              localizationsDelegates: const [
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              builder: (context, child) {
                final mq = MediaQuery.of(context);
                return MediaQuery(
                  data: mq.copyWith(
                    textScaler: TalibIlmApp.resolveAppTextScaler(mq),
                  ),
                  child: Directionality(
                    textDirection: TextDirection.rtl,
                    child: child!,
                  ),
                );
              },
              home: Builder(
                builder: (context) {
                  capturedContext = context;
                  return Scaffold(
                    body: SingleChildScrollView(
                      child: AdhkarSessionCard(
                        item: const AthkarItem(
                          id: 'test_sleep_1',
                          arabic: 'بِاسْمِكَ رَبِّي وَضَعْتُ جَنْبِي وَبِكَ أَرْفَعُهُ',
                          transliteration: '',
                          meaning: '',
                          target: 1,
                          countDescription: 'مرة واحدة',
                          fadl: 'ذكر النوم الصحيح',
                          source: 'متفق عليه',
                          audio: '',
                          hadithText: '',
                          hadithExplanation: '',
                          order: 1,
                          type: 1,
                        ),
                        repeat: 1,
                        isDone: false,
                        fontScale: 1.40,
                        defaultFontScale: 1.0,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        );

        expect(
          MediaQuery.textScalerOf(capturedContext).scale(1.0),
          closeTo(0.80, 0.001),
        );

        final arabicText = tester.widget<Text>(
          find.textContaining('بِاسْمِكَ رَبِّي وَضَعْتُ جَنْبِي'),
        );
        expect(arabicText.textScaler, equals(const TextScaler.linear(1.40)));
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('R92 — Fixed-Size Universal Home Screen Widgets', () {
    test('all Android widget XML configs lock resizeMode=none and proper fixed cell minimums', () {
      final ribbonXml =
          File('android/app/src/main/res/xml/widget_ribbon.xml').readAsStringSync();
      final largeXml =
          File('android/app/src/main/res/xml/widget_large.xml').readAsStringSync();
      final compactXml =
          File('android/app/src/main/res/xml/widget_compact.xml').readAsStringSync();
      final standardXml =
          File('android/app/src/main/res/xml/widget_standard.xml').readAsStringSync();
      final infoXml =
          File('android/app/src/main/res/xml/prayer_widget_info.xml').readAsStringSync();

      for (final xml in [ribbonXml, largeXml, compactXml, standardXml, infoXml]) {
        expect(xml, contains('android:resizeMode="none"'));
        expect(xml, isNot(contains('horizontal|vertical')));
      }

      // Ribbon locks to 4x1 (40dp pre-Android-12 row floor, targetCellHeight=1)
      expect(ribbonXml, contains('android:minWidth="250dp"'));
      expect(ribbonXml, contains('android:minHeight="40dp"'));
      expect(ribbonXml, contains('android:targetCellWidth="4"'));
      expect(ribbonXml, contains('android:targetCellHeight="1"'));
      expect(ribbonXml, isNot(contains('minResizeWidth')));
      expect(ribbonXml, isNot(contains('maxResizeHeight')));

      // Large locks to 4x2 (110dp pre-Android-12 2-row ceiling so it fits 2 rows everywhere)
      expect(largeXml, contains('android:minWidth="250dp"'));
      expect(largeXml, contains('android:minHeight="110dp"'));
      expect(largeXml, contains('android:targetCellWidth="4"'));
      expect(largeXml, contains('android:targetCellHeight="2"'));
      expect(largeXml, isNot(contains('minResizeWidth')));
      expect(largeXml, isNot(contains('maxResizeHeight')));
    });

    test('Kotlin providers and XML layouts ignore OS fontScale and preserve all 5 columns', () {
      final ribbonKt =
          File('android/app/src/main/kotlin/com/talibilm/app/RibbonWidgetProvider.kt')
              .readAsStringSync();
      final largeKt =
          File('android/app/src/main/kotlin/com/talibilm/app/LargeWidgetProvider.kt')
              .readAsStringSync();
      final helperKt =
          File('android/app/src/main/kotlin/com/talibilm/app/WidgetChronometerHelper.kt')
              .readAsStringSync();
      final ribbonLayout =
          File('android/app/src/main/res/layout/widget_ribbon_layout.xml')
              .readAsStringSync();
      final largeLayout =
          File('android/app/src/main/res/layout/widget_large_layout.xml')
              .readAsStringSync();

      expect(ribbonKt, isNot(contains('talibilm://resize')));
      expect(largeKt, isNot(contains('talibilm://resize')));
      expect(helperKt, isNot(contains('configuration.fontScale')));
      expect(helperKt, contains('val hideLargeNextLabel = false'));
      expect(helperKt, contains('heightDp in 1..76'));

      for (final layout in [ribbonLayout, largeLayout]) {
        for (final colId in ['col_fajr', 'col_dhuhr', 'col_asr', 'col_maghrib', 'col_isha']) {
          expect(layout, contains(colId));
        }
      }
      expect(ribbonLayout, contains('android:includeFontPadding="false"'));
      expect(largeLayout, isNot(contains('android:includeFontPadding="false"')));
    });
  });
}
