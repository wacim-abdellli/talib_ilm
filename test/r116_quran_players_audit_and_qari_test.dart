import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:just_audio/just_audio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:talib_ilm/app/theme/app_theme.dart';
import 'package:talib_ilm/features/quran/data/models/quran_reader_index.dart';
import 'package:talib_ilm/features/quran/data/services/quran_audio_service.dart';
import 'package:talib_ilm/features/quran/data/services/quran_reader_preferences.dart';
import 'package:talib_ilm/features/quran/data/services/quran_surah_queue_resolver.dart';
import 'package:talib_ilm/features/quran/data/services/quran_tafsir_service.dart';
import 'package:talib_ilm/features/quran/presentation/widgets/ayah_action_menu_sheet.dart';
import 'package:talib_ilm/features/quran/presentation/widgets/mushaf_reader_overlays.dart';
import 'package:talib_ilm/features/quran/presentation/widgets/mushaf_settings_sheet.dart';
import 'package:talib_ilm/features/quran/presentation/widgets/reciter_selection_sheet.dart';

class _FakePlayer implements AudioPlayer {
  final states = StreamController<PlayerState>.broadcast(sync: true);
  final positions = StreamController<Duration>.broadcast(sync: true);
  final durations = StreamController<Duration?>.broadcast(sync: true);
  final List<String> loadedUris = [];
  final List<String> playedUris = [];
  int stopCount = 0;
  bool running = false;
  ProcessingState phase = ProcessingState.idle;
  Duration pos = Duration.zero;
  Duration? dur = const Duration(minutes: 45);

  @override
  Stream<PlayerState> get playerStateStream => states.stream;
  @override
  Stream<Duration> get positionStream => positions.stream;
  @override
  Stream<Duration?> get durationStream => durations.stream;
  @override
  Duration get position => pos;
  @override
  Duration? get duration => dur;
  @override
  ProcessingState get processingState => phase;
  @override
  bool get playing => running;

  @override
  Future<Duration?> setAudioSource(
    AudioSource audioSource, {
    bool preload = true,
    int? initialIndex,
    Duration? initialPosition,
  }) async {
    if (audioSource is UriAudioSource) {
      loadedUris.add(audioSource.uri.toString());
    }
    phase = ProcessingState.loading;
    states.add(PlayerState(running, phase));
    phase = ProcessingState.ready;
    states.add(PlayerState(running, phase));
    durations.add(dur);
    return dur;
  }

  @override
  Future<void> play() async {
    running = true;
    if (loadedUris.isNotEmpty) playedUris.add(loadedUris.last);
    states.add(PlayerState(true, ProcessingState.ready));
  }

  @override
  Future<void> pause() async {
    running = false;
    states.add(PlayerState(false, phase));
  }

  @override
  Future<void> stop() async {
    stopCount++;
    running = false;
    phase = ProcessingState.idle;
    states.add(PlayerState(false, ProcessingState.idle));
  }

  @override
  Future<void> seek(Duration? position, {int? index}) async {
    pos = position ?? Duration.zero;
  }

  @override
  Future<void> setSpeed(double speed) async {}

  @override
  Future<void> dispose() async {
    await states.close();
    await positions.close();
    await durations.close();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Widget _wrapTestApp(
  Widget child, {
  double textScale = 1.0,
  Size size = const Size(390, 844),
}) {
  return MaterialApp(
    theme: AppTheme.light(),
    home: Directionality(
      textDirection: TextDirection.rtl,
      child: MediaQuery(
        data: MediaQueryData(
          size: size,
          textScaler: TextScaler.linear(textScale),
        ),
        child: Scaffold(body: child),
      ),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    QuranReaderPreferences.resetCacheForTesting();
  });

  group('R116 — Full-Surah Playback & Player State Audit', () {
    test('dual-capable reciters resolve full-surah URLs in full-surah mode and per-ayah URLs in verse mode', () {
      final alafasy = QuranReciter.defaultReciters.firstWhere((r) => r.id == 'alafasy');
      expect(alafasy.supportsVerseAudio, isTrue);
      expect(alafasy.supportsFullSurahUrl, isTrue);
      expect(alafasy.isSurahBased, isFalse);

      expect(
        QuranSurahQueueResolver.buildAudioUrl(2, 1, reciter: alafasy, fullSurah: true),
        equals('https://cdn.mp3quran.net/audio/mishary-alafasy/r1/002.mp3'),
      );
      expect(
        QuranSurahQueueResolver.buildAudioUrl(2, 5, reciter: alafasy, fullSurah: false),
        equals('https://everyayah.com/data/Alafasy_128kbps/002005.mp3'),
      );

      // Count how many reciters now support full-surah streaming cleanly
      final surahStreamCapableCount = QuranReciter.defaultReciters
          .where((r) => r.supportsFullSurahUrl)
          .length;
      expect(surahStreamCapableCount, greaterThanOrEqualTo(43));
    });

    test('playFullSurah plays single continuous whole-surah stream for default Alafasy reciter and keeps online queue non-downloaded-only', () async {
      final player = _FakePlayer();
      final alafasy = QuranReciter.defaultReciters.firstWhere((r) => r.id == 'alafasy');
      final service = QuranAudioService.forTesting(
        player: player,
        sourceResolver: (surah, ayah, reciter) async => AudioSource.uri(
          Uri.parse(
            QuranSurahQueueResolver.buildAudioUrl(
              surah,
              ayah,
              reciter: reciter,
              fullSurah: false,
            ),
          ),
        ),
        retryDelay: () async {},
      );

      await service.playFullSurah(
        surah: 2,
        reciter: alafasy,
        queue: const [1, 2, 3],
        downloadedOnly: false,
      );

      expect(service.isFullSurahModeNotifier.value, isTrue);
      expect(service.activeSurahNotifier.value, equals(2));
      expect(service.isDownloadedQueueOnly, isFalse);
      expect(
        player.loadedUris.last,
        equals('https://cdn.mp3quran.net/audio/mishary-alafasy/r1/002.mp3'),
      );

      // Next surah in online queue advances to 3, not blocked by downloadedOnly
      await service.nextSurah();
      expect(service.activeSurahNotifier.value, equals(3));
      expect(
        player.loadedUris.last,
        equals('https://cdn.mp3quran.net/audio/mishary-alafasy/r1/003.mp3'),
      );

      // stop() clears downloaded/surah queue so Mushaf never inherits stale queue
      await service.stop();
      expect(service.surahPlaybackQueue, isNull);
      expect(service.isDownloadedQueueOnly, isFalse);

      service.dispose();
    });

    test('switchReciter switches back to _selectedReciter when _playbackReciter differs', () async {
      final player = _FakePlayer();
      final alafasy = QuranReciter.defaultReciters.firstWhere((r) => r.id == 'alafasy');
      final ahmadTalib = QuranReciter.defaultReciters.firstWhere((r) => r.id == 'ahmad_talib');
      final service = QuranAudioService.forTesting(
        player: player,
        sourceResolver: (surah, ayah, reciter) async =>
            AudioSource.uri(Uri.parse('https://example.com/$surah/$ayah')),
        retryDelay: () async {},
      );
      service.setSelectedReciter(alafasy);

      // Play full surah with a different playback reciter (downloads page flow)
      await service.playFullSurah(surah: 18, reciter: ahmadTalib);
      expect(service.activeReciter.id, equals('ahmad_talib'));

      // Switching back to alafasy must NOT no-op just because _selectedReciter was alafasy
      await service.switchReciter(alafasy);
      expect(service.activeReciter.id, equals('alafasy'));
      expect(
        player.loadedUris.last,
        equals('https://cdn.mp3quran.net/audio/mishary-alafasy/r1/018.mp3'),
      );

      service.dispose();
    });
  });

  group('R116 — Mushaf Player Qari Switcher & Settings Cleanup', () {
    QuranAudioService createWidgetAudioService(_FakePlayer player) {
      return QuranAudioService.forTesting(
        player: player,
        sourceResolver: (surah, ayah, reciter) async => AudioSource.uri(
          Uri.parse('https://example.com/$surah/$ayah/${reciter.id}.mp3'),
        ),
        retryDelay: () async {},
      );
    }

    for (final scale in [1.0, 1.5, 2.0]) {
      testWidgets('MushafReaderBottomBar shows Qari picker and opens ReciterSelectionSheet cleanly at ${scale}x', (tester) async {
        final player = _FakePlayer();
        final audioService = createWidgetAudioService(player);
        final qatami = QuranReciter.defaultReciters.firstWhere((r) => r.id == 'qatami');
        audioService.activeSurahNotifier.value = 1;
        audioService.activeAyahNotifier.value = 2;
        audioService.isPlayingNotifier.value = false;

        await tester.pumpWidget(
          _wrapTestApp(
            MushafReaderBottomBar(
              currentPage: 1,
              themeMode: MushafThemeMode.sepia,
              onPageChanged: (_) {},
              audioService: audioService,
            ),
            textScale: scale,
          ),
        );
        await tester.pump();

        expect(find.byType(ReciterQuickSwitchPill), findsOneWidget);
        expect(find.textContaining('مشاري راشد العفاسي'), findsOneWidget);
        expect(tester.takeException(), isNull);

        if (scale == 1.0) {
          await tester.tap(find.byType(ReciterQuickSwitchPill));
          await tester.pumpAndSettle();

          expect(find.byType(ReciterSelectionSheet), findsOneWidget);
          await tester.enterText(find.byType(TextField), 'القطامي');
          await tester.pumpAndSettle();
          await tester.tap(find.text(qatami.name));
          await tester.pumpAndSettle();

          expect(audioService.selectedReciter.id, equals('qatami'));
          final saved = await QuranReaderPreferences.load(forceRefresh: true);
          expect(saved.reciter.id, equals('qatami'));
          expect(find.textContaining(qatami.name), findsOneWidget);
        }

        audioService.dispose();
      });

      testWidgets('AyahActionMenuSheet renders AyahReciterQuickBar cleanly at ${scale}x', (tester) async {
        final player = _FakePlayer();
        final audioService = createWidgetAudioService(player);

        await tester.pumpWidget(
          _wrapTestApp(
            AyahActionMenuSheet(
              surahNumber: 1,
              ayahNumber: 1,
              audioService: audioService,
            ),
            textScale: scale,
          ),
        );
        await tester.pump();

        expect(find.byType(AyahReciterQuickBar), findsOneWidget);
        expect(find.textContaining('مشاري راشد العفاسي'), findsOneWidget);
        expect(tester.takeException(), isNull);
        audioService.dispose();
      });
    }

    testWidgets('MushafSettingsSheet no longer shows Default Qari selector', (tester) async {
      await tester.pumpWidget(
        _wrapTestApp(
          MushafSettingsSheet(
            currentTheme: MushafThemeMode.sepia,
            isTajweedEnabled: true,
            keepScreenAwake: true,
            selectedTafsir: TafsirScholar.muyassar,
            onThemeChanged: (_) {},
            onTajweedChanged: (_) {},
            onKeepScreenAwakeChanged: (_) {},
            onTafsirChanged: (_) {},
          ),
        ),
      );
      await tester.pump();

      expect(find.text('القارئ الافتراضي'), findsNothing);
      expect(find.text('اختر القارئ'), findsNothing);
      await tester.drag(find.byType(ListView), const Offset(0, -300));
      await tester.pumpAndSettle();
      expect(find.text('القارئ الافتراضي'), findsNothing);
      expect(find.text('مرجع التفسير المعتمد'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    test('switching Qari while an ayah is actively playing switches immediately to new Qari (both verse-based and surah-only) without repeating old Qari', () async {
      final player = _FakePlayer();
      final alafasy = QuranReciter.defaultReciters.firstWhere((r) => r.id == 'alafasy');
      final qatami = QuranReciter.defaultReciters.firstWhere((r) => r.id == 'qatami');
      final islamSobhi = QuranReciter.defaultReciters.firstWhere((r) => r.id == 'islam_sobhi');
      final service = QuranAudioService.forTesting(
        player: player,
        sourceResolver: (surah, ayah, reciter) async => AudioSource.uri(
          Uri.parse(
            QuranSurahQueueResolver.buildAudioUrl(
              surah,
              ayah,
              reciter: reciter,
              fullSurah: false,
            ),
          ),
        ),
        retryDelay: () async {},
      );
      service.setSelectedReciter(alafasy);

      // Start playing single ayah 3 of Surah 1 with Alafasy
      await service.playVerse(1, 3, singleVerse: true);
      expect(player.playing, isTrue);
      expect(
        player.playedUris.last,
        equals('https://everyayah.com/data/Alafasy_128kbps/001003.mp3'),
      );

      final stopsBeforeSwitch = player.stopCount;

      // Switch mid-playback to verse-capable Qatami -> stops old player & plays Qatami
      await service.switchReciter(qatami);
      expect(player.stopCount, greaterThan(stopsBeforeSwitch));
      expect(service.activeReciter.id, equals('qatami'));
      expect(player.playing, isTrue);
      expect(
        player.playedUris.last,
        equals('https://everyayah.com/data/Nasser_Alqatami_128kbps/001003.mp3'),
      );

      // Switch mid-playback to surah-only Islam Sobhi -> honors Islam Sobhi, never falls back to Alafasy
      await service.switchReciter(islamSobhi);
      expect(service.activeReciter.id, equals('islam_sobhi'));
      expect(player.playing, isTrue);
      expect(
        player.playedUris.last,
        equals('https://cdn.mp3quran.net/audio/islam-sobhi/r1/001.mp3'),
      );
      expect(service.hifdhRangeNotifier.value?.startAyah, equals(3));
      expect(service.hifdhRangeNotifier.value?.endAyah, equals(3));

      // Pausing then switching Qari keeps paused state while selecting new Qari
      await service.pause();
      expect(player.playing, isFalse);
      await service.switchReciter(alafasy);
      expect(service.activeReciter.id, equals('alafasy'));
      expect(player.playing, isFalse);

      service.dispose();
    });

    testWidgets('AyahActionMenuSheet study tools tray no longer includes خيارات التلاوة', (tester) async {
      final player = _FakePlayer();
      final audioService = createWidgetAudioService(player);

      await tester.pumpWidget(
        _wrapTestApp(
          AyahActionMenuSheet(
            surahNumber: 1,
            ayahNumber: 1,
            audioService: audioService,
          ),
        ),
      );
      await tester.pump();

      expect(find.text('المعاني • المتشابهات • الوقف • التدبر'), findsOneWidget);
      await tester.tap(find.text('أدوات الدراسة والتدبر'));
      await tester.pumpAndSettle();

      expect(find.text('معاني الكلمات'), findsOneWidget);
      expect(find.text('تدبر وملاحظات'), findsOneWidget);
      expect(find.text('خيارات التلاوة'), findsNothing);
      expect(find.text('تغيير القارئ وسرعة الصوت'), findsNothing);
      audioService.dispose();
    });

    testWidgets('MushafReaderBottomBar multi-function player toggles continuous mode, speed sheet, and sleep timer cleanly across themes', (tester) async {
      final player = _FakePlayer();
      final audioService = createWidgetAudioService(player);
      await audioService.playVerse(1, 2, singleVerse: true);
      expect(audioService.isSingleVerseNotifier.value, isTrue);

      for (final themeMode in MushafThemeMode.values) {
        await tester.pumpWidget(
          _wrapTestApp(
            MushafReaderBottomBar(
              currentPage: 1,
              themeMode: themeMode,
              onPageChanged: (_) {},
              audioService: audioService,
            ),
          ),
        );
        await tester.pump();
        expect(tester.takeException(), isNull);
      }

      // Toggle آية فقط -> متابعة
      expect(find.text('آية فقط'), findsOneWidget);
      await tester.tap(find.text('آية فقط'));
      await tester.pump();
      expect(audioService.isSingleVerseNotifier.value, isFalse);
      expect(find.text('متابعة'), findsOneWidget);

      // Speed sheet -> pick 1.5×
      await tester.tap(find.text('1×'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('1.5×'));
      await tester.pumpAndSettle();
      expect(audioService.speedNotifier.value, equals(1.5));
      expect(find.text('1.5×'), findsOneWidget);

      // Sleep timer sheet -> 15 دقيقة then cancel
      await tester.tap(find.text('المؤقت'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('15 دقيقة'));
      await tester.pumpAndSettle();
      expect(audioService.sleepTimerMinutesNotifier.value, equals(15));

      await tester.tap(find.text('15:00'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('إلغاء المؤقت'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('إلغاء المؤقت'));
      await tester.pumpAndSettle();
      expect(audioService.sleepTimerMinutesNotifier.value, isNull);

      await audioService.stop();
      audioService.dispose();
    });

    testWidgets('MushafViewerOverlayStack hides top and bottom bars completely with ClipRect, opacity 0, and 1-tap fullscreen toggle', (tester) async {
      final player = _FakePlayer();
      final audioService = createWidgetAudioService(player);
      audioService.activeSurahNotifier.value = 2;
      audioService.activeAyahNotifier.value = 10;
      final notifier = ValueNotifier(
        const QuranPosition(surah: 2, ayah: 10, page: 3, juz: 1),
      );
      bool showOverlays = true;

      await tester.pumpWidget(
        _wrapTestApp(
          SafeArea(
            child: StatefulBuilder(
              builder: (context, setModalState) => MushafViewerOverlayStack(
                showOverlays: showOverlays,
                positionNotifier: notifier,
                themeMode: MushafThemeMode.sepia,
                onJumpToPage: (_) {},
                onOpenSettings: () {},
                onToggleTheme: () {},
                onToggleOverlays: () => setModalState(() => showOverlays = !showOverlays),
                audioService: audioService,
                child: const SizedBox.expand(),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // When overlays are visible, 1-tap Hide Menus button & QuickJump tooltip are present
      expect(find.byTooltip('إخفاء القوائم للقراءة'), findsOneWidget);
      expect(find.byTooltip('انتقال سريع وفهرس السور'), findsOneWidget);
      expect(find.byIcon(Icons.fullscreen_rounded), findsOneWidget);

      var opacities = tester.widgetList<AnimatedOpacity>(find.byType(AnimatedOpacity)).toList();
      expect(opacities.every((o) => o.opacity == 1.0), isTrue);

      // Tapping Hide Menus collapses both bars completely with zero opacity & ClipRect
      await tester.tap(find.byTooltip('إخفاء القوائم للقراءة'));
      await tester.pumpAndSettle();
      expect(showOverlays, isFalse);

      expect(
        find.descendant(
          of: find.byType(MushafViewerOverlayStack),
          matching: find.byType(ClipRect),
        ),
        findsOneWidget,
      );
      final slides = tester.widgetList<AnimatedSlide>(find.byType(AnimatedSlide)).toList();
      expect(slides.length, equals(2));
      expect(slides[0].offset.dy, lessThanOrEqualTo(-1.3));
      expect(slides[1].offset.dy, greaterThanOrEqualTo(1.3));

      opacities = tester.widgetList<AnimatedOpacity>(find.byType(AnimatedOpacity)).toList();
      expect(opacities.every((o) => o.opacity == 0.0), isTrue);

      audioService.dispose();
      notifier.dispose();
    });
  });
}
