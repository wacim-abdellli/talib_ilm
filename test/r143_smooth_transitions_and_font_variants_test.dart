import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qcf_quran_plus/qcf_quran_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:talib_ilm/app/theme/app_page_transitions.dart';
import 'package:talib_ilm/app/theme/app_palette.dart';
import 'package:talib_ilm/app/theme/app_theme.dart';
import 'package:talib_ilm/features/quran/presentation/widgets/mushaf_page_viewer.dart';
import 'package:talib_ilm/features/quran/presentation/widgets/surah_card.dart';
import 'package:talib_ilm/shared/navigation/fade_page_route.dart';

import 'helpers/mushaf_assets.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(loadMushafTestAssets);

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('R143 Smooth Transitions, Isolate Loading & Lazy Font Variants', () {
    test('Route transition defaults use snappy AppMotion.fast timing', () {
      final route = buildFadeRoute<void>(
        page: const Scaffold(body: Text('Fast Page')),
      );
      expect(route.transitionDuration, equals(AppMotion.fast));
      expect(route.reverseTransitionDuration, equals(AppMotion.fast));
      expect(
        const AppRtlPageTransitionsBuilder().transitionDuration,
        equals(AppMotion.fast),
      );
      expect(
        AppMotion.splashTimeline.inMilliseconds,
        lessThanOrEqualTo(1100),
      );
    });

    test('QcfFontLoader registers only needed font variant on initial load and loads dark/no-tajweed lazily', () async {
      // Use page 10 which is not preloaded in loadMushafTestAssets() (pages 1–7).
      expect(QcfFontLoader.isFontLoaded(10), isFalse);
      await QcfFontLoader.ensureFontLoaded(10);
      expect(QcfFontLoader.isFontLoaded(10), isTrue);
      expect(
        QcfFontLoader.isVariantLoaded(10, isTajweed: true, isDark: false),
        isTrue,
      );
      // Dark and Non-Tajweed variants must NOT be parsed upfront on Light Tajweed open.
      expect(
        QcfFontLoader.isVariantLoaded(10, isTajweed: true, isDark: true),
        isFalse,
      );
      expect(
        QcfFontLoader.isVariantLoaded(10, isTajweed: false, isDark: false),
        isFalse,
      );

      await QcfFontLoader.ensureVariantLoaded(
        10,
        isTajweed: true,
        isDark: true,
      );
      expect(
        QcfFontLoader.isVariantLoaded(10, isTajweed: true, isDark: true),
        isTrue,
      );

      await QcfFontLoader.ensureVariantLoaded(
        10,
        isTajweed: false,
        isDark: false,
      );
      expect(
        QcfFontLoader.isVariantLoaded(10, isTajweed: false, isDark: false),
        isTrue,
      );

      QcfFontLoader.cancelPreload();
    });

    test('QuranRepository.ensureLoaded parses 604 pages off the main thread via compute', () async {
      QuranRepository.instance.debugReset();
      expect(QuranRepository.instance.isReady, isFalse);

      await QuranRepository.instance.ensureLoaded(totalPagesCount);

      expect(QuranRepository.instance.isReady, isTrue);
      expect(QuranRepository.instance.pages.length, equals(604));
      expect(QuranRepository.instance.wordOffsets, isNotEmpty);
    });

    testWidgets('MushafPageViewer defers neighbor PageView pre-rendering until entrance transition completes', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.of(context).push(
                        buildFadeRoute<void>(
                          page: const MushafPageViewer(initialPage: 1),
                        ),
                      );
                    },
                    child: const Text('فتح السورة'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('فتح السورة'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      // Mid-transition: viewer is mounted cleanly and defers neighbor implicit scrolling.
      expect(find.byType(MushafPageViewer), findsOneWidget);
      final midPageView = tester.widget<PageView>(find.byType(PageView));
      expect(midPageView.allowImplicitScrolling, isFalse);

      // Once route transition finishes, implicit scrolling activates smoothly.
      await tester.pumpAndSettle();
      final settledPageView = tester.widget<PageView>(find.byType(PageView));
      expect(settledPageView.allowImplicitScrolling, isTrue);

      // Pop back exits cleanly with zero pending timers or exceptions.
      Navigator.of(tester.element(find.byType(MushafPageViewer))).pop();
      await tester.pumpAndSettle();
      expect(find.text('فتح السورة'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('SurahNumberMedallion renders with cached octagram path in Light and Dark at 2.0x scale', (tester) async {
      for (final isDark in [false, true]) {
        await tester.pumpWidget(
          MaterialApp(
            theme: isDark ? AppTheme.dark() : AppTheme.light(),
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: MediaQuery(
                data: const MediaQueryData(
                  size: Size(390, 844),
                  textScaler: TextScaler.linear(2.0),
                ),
                child: const Scaffold(
                  body: Center(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SurahNumberMedallion(number: 1, isActive: true),
                        SurahNumberMedallion(number: 114, isActive: false),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        expect(find.text('1'), findsOneWidget);
        expect(find.text('114'), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
    });
  });
}
