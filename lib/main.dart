import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'app/app.dart';
import 'app/theme/app_colors.dart';
import 'app/theme/app_theme.dart';
import 'core/services/home_widget_service.dart';
import 'core/services/local_diagnostics_service.dart';
import 'core/services/notification_service.dart';
import 'features/quran/data/services/removed_riwayah_cleanup.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    debugPrint('TalibIlm FlutterError: ${details.exception}');
    LocalDiagnosticsService().record(
      category: 'flutter_error',
      severity: 'error',
      message: details.exceptionAsString(),
      stackTrace: details.stack,
    );
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    debugPrint('TalibIlm PlatformError: $error\n$stack');
    LocalDiagnosticsService().record(
      category: 'platform_error',
      severity: 'error',
      message: 'Uncaught platform error',
      error: error,
      stackTrace: stack,
    );
    return true; // Prevents app crash
  };

  if (!kDebugMode) {
    debugPrint = (String? message, {int? wrapWidth}) {};
  }

  ErrorWidget.builder = (FlutterErrorDetails details) {
    LocalDiagnosticsService().record(
      category: 'widget_error',
      severity: 'error',
      message: details.exceptionAsString(),
      stackTrace: details.stack,
    );
    return const SizedBox.shrink();
  };

  themeService.primeInitialThemeSync();
  await _prewarmSplashLogo();
  runApp(const TalibIlmApp());
  WidgetsBinding.instance.addPostFrameCallback((_) {
    _initImmediateLaunchServices();
    unawaited(_initDeferredBackgroundServices());
  });
}

Future<void> _prewarmSplashLogo() async {
  try {
    final palette = AppTheme.resolveTheme(themeService.themeMode)
            .extension<AppPalette>() ??
        AppPalette.light;
    final provider = AssetImage(palette.logoSymbol);
    final stream = provider.resolve(ImageConfiguration.empty);
    final completer = Completer<void>();
    late final ImageStreamListener listener;
    listener = ImageStreamListener(
      (info, _) {
        if (!completer.isCompleted) completer.complete();
      },
      onError: (_, _) {
        if (!completer.isCompleted) completer.complete();
      },
    );
    stream.addListener(listener);
    try {
      await completer.future.timeout(AppMotion.base);
    } finally {
      stream.removeListener(listener);
    }
  } catch (_) {
    // Non-fatal: SplashPage will still decode logoSymbol normally.
  }
}

void _initImmediateLaunchServices() {
  unawaited(themeService.loadTheme());
  unawaited(ilmVisibilityService.load());
}

Future<void> _initDeferredBackgroundServices() async {
  await Future<void>.delayed(AppMotion.toastShort);
  unawaited(LocalDiagnosticsService().loadEvents());
  unawaited(RemovedRiwayahCleanup.run());
  unawaited(HomeWidgetService.initBackground());
  unawaited(NotificationService().init());

  try {
    await JustAudioBackground.init(
      androidNotificationChannelId: 'com.talibilm.app.channel.audio',
      androidNotificationChannelName: 'تلاوة القرآن الكريم والإذاعة',
      androidNotificationChannelDescription:
          'مشغل تلاوات القرآن الكريم وإذاعة طالب العلم',
      notificationColor: AppColors.notificationAccent,
      androidNotificationOngoing: false,
      androidNotificationIcon: 'drawable/ic_notification',
      androidStopForegroundOnPause: true,
      preloadArtwork: true,
      fastForwardInterval: AppMotion.networkRetry,
      rewindInterval: AppMotion.networkRetry,
    );
  } catch (e, stack) {
    debugPrint('JustAudioBackground init warning: $e');
    LocalDiagnosticsService().record(
      category: 'audio_init',
      severity: 'warn',
      message: 'JustAudioBackground init fallback',
      error: e,
      stackTrace: stack,
    );
  }
}
