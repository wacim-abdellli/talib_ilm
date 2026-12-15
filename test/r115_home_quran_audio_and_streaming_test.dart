import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:talib_ilm/app/theme/app_theme.dart';
import 'package:talib_ilm/core/services/asset_service.dart';
import 'package:talib_ilm/core/services/offline_connectivity_service.dart';
import 'package:talib_ilm/features/adhkar/data/adhkar_service.dart';
import 'package:talib_ilm/features/hadith/data/services/hadith_service.dart';
import 'package:talib_ilm/features/home/presentation/home_page.dart';
import 'package:talib_ilm/features/home/presentation/widgets/home_quran_audio_card.dart';
import 'package:talib_ilm/features/home/presentation/widgets/home_quran_radio_card.dart';
import 'package:talib_ilm/features/quran/data/services/quran_audio_service.dart';
import 'package:talib_ilm/features/quran/presentation/quran_audio_downloads_page.dart';
import 'package:talib_ilm/features/quran/presentation/widgets/quran_audio_download_item.dart';
import 'package:talib_ilm/features/salaf_gems/data/repositories/salaf_gems_repository.dart';

Widget _wrapTestApp(Widget child, {double textScale = 1.0}) {
  return MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: AppTheme.lightTheme,
    locale: const Locale('ar'),
    supportedLocales: const [Locale('ar'), Locale('en')],
    localizationsDelegates: const [
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    builder: (context, c) => MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
      child: Directionality(textDirection: TextDirection.rtl, child: c!),
    ),
    home: child,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      const MethodChannel('dev.fluttercommunity.plus/connectivity'),
      (_) async => ['wifi'],
    );
    messenger.setMockStreamHandler(
      const EventChannel('dev.fluttercommunity.plus/connectivity_status'),
      MockStreamHandler.inline(onListen: (_, _) {}),
    );
    messenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (_) async => Directory.systemTemp.path,
    );
    SharedPreferences.setMockInitialValues({
      'has_prompted_location_first_run': true,
      'manual_location_enabled': true,
      'manual_city': 'مكة المكرمة',
      'manual_lat': 21.4225,
      'manual_lon': 39.8262,
    });
    OfflineConnectivityService.setOverrideForTesting(null);
    QuranAudioService().activeSurahNotifier.value = null;
    QuranAudioService().isPlayingNotifier.value = false;
  });

  tearDown(() {
    OfflineConnectivityService.setOverrideForTesting(null);
    QuranAudioService().activeSurahNotifier.value = null;
    QuranAudioService().isPlayingNotifier.value = false;
  });

  group('R115 — HomeQuranAudioCard & HomePage Placement', () {
    for (final scale in [1.0, 1.5, 2.0]) {
      testWidgets('HomeQuranAudioCard shows default and live states cleanly at ${scale}x', (tester) async {
        await tester.pumpWidget(
          _wrapTestApp(
            Scaffold(body: HomeQuranAudioCard(onTap: () {})),
            textScale: scale,
          ),
        );
        await tester.pump();
        expect(find.text('تلاوات القرآن الكريم'), findsOneWidget);
        expect(find.text('استماع وتنزيل'), findsOneWidget);

        QuranAudioService().activeSurahNotifier.value = 61;
        QuranAudioService().isPlayingNotifier.value = true;
        await tester.pump();
        expect(find.text('سورة الصف'), findsOneWidget);
        expect(find.text('جارٍ الاستماع'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('HomePage places HomeQuranAudioCard above HomeQuranRadioCard and opens QuranAudioDownloadsPage', (tester) async {
      await tester.runAsync(() async {
        await HadithService().getAllHadiths();
        await AthkarService().loadCatalog();
        await AssetService.loadMutunProgram();
        await SalafGemsRepository.instance.getDailyGem();
      });

      await tester.pumpWidget(_wrapTestApp(HomePage(currentTime: DateTime(2026, 10, 24, 11, 5))));
      await tester.pump();
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
      await tester.pump(const Duration(milliseconds: 300));

      final audioCard = find.byType(HomeQuranAudioCard);
      await tester.scrollUntilVisible(audioCard, 250);
      await tester.pump(const Duration(milliseconds: 200));
      expect(audioCard, findsOneWidget);

      final radioCard = find.byType(HomeQuranRadioCard);
      await tester.scrollUntilVisible(radioCard, 250);
      await tester.pump(const Duration(milliseconds: 200));
      expect(radioCard, findsOneWidget);

      expect(tester.getTopLeft(audioCard).dy, lessThan(tester.getTopLeft(radioCard).dy));

      await tester.ensureVisible(audioCard);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(audioCard);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(QuranAudioDownloadsPage), findsOneWidget);
    });
  });

  group('R115 — Pre-Download Surah Streaming & Offline Guard', () {
    for (final scale in [1.0, 1.5, 2.0]) {
      testWidgets('QuranAudioDownloadItem exposes stream play button before download at ${scale}x', (tester) async {
        var streamed = false;
        final reciter = QuranAudioService.reciters.first;

        await tester.pumpWidget(
          _wrapTestApp(
            Scaffold(
              body: QuranAudioDownloadItem(
                surah: 1,
                surahName: 'الفاتحة',
                verseCount: 7,
                isDownloaded: false,
                downloadedBytes: 0,
                reciter: reciter,
                progress: null,
                isPlaying: false,
                onPlay: () => streamed = true,
                onStartDownload: () {},
                onPauseDownload: () {},
                onCancelDownload: () {},
                onDelete: () {},
              ),
            ),
            textScale: scale,
          ),
        );
        await tester.pump();

        final streamFinder = find.byTooltip('استماع مباشر عبر الإنترنت');
        expect(streamFinder, findsOneWidget);
        expect(find.byIcon(Icons.play_circle_outline_rounded), findsOneWidget);
        expect(tester.getSize(streamFinder).width, greaterThanOrEqualTo(48));
        expect(tester.getSize(streamFinder).height, greaterThanOrEqualTo(48));

        await tester.tap(streamFinder);
        expect(streamed, isTrue);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('QuranAudioDownloadsPage guards non-downloaded streaming when offline', (tester) async {
      OfflineConnectivityService.setOverrideForTesting(true);
      await tester.pumpWidget(_wrapTestApp(const QuranAudioDownloadsPage()));
      await tester.pump();
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
      await tester.pump();

      final streamBtn = find.byTooltip('استماع مباشر عبر الإنترنت').first;
      await tester.tap(streamBtn);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(
        find.text('هذه السورة غير منزّلة بعد؛ اتصل بالإنترنت للاستماع أو نزّلها أولاً'),
        findsOneWidget,
      );
      expect(QuranAudioService().activeSurahNotifier.value, isNull);
    });
  });
}
