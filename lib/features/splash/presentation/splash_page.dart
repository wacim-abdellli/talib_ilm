import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../app/app.dart';
import '../../../app/theme/app_palette.dart';
import '../../../shared/navigation/app_shell.dart';
import '../../../shared/navigation/fade_page_route.dart';
import '../../hadith/data/services/hadith_service.dart';
import '../../onboarding/presentation/onboarding_page.dart';
import '../../salaf_gems/data/repositories/salaf_gems_repository.dart';

/// Clean, serene Islamic splash screen with smoothly animated Basmala,
/// high-resolution Mihrab emblem, title, and progress sweep before entering Home.
class SplashPage extends StatefulWidget {
  final bool autoNavigate;

  const SplashPage({
    super.key,
    this.autoNavigate = true,
  });

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animController;
  late final Animation<double> _progressAnim;
  late final Animation<double> _contentFade;
  late final Animation<Offset> _contentSlide;
  late final Animation<double> _emblemScale;

  Future<bool>? _onboardingFuture;
  Timer? _timer;
  Timer? _prewarmTimer;
  bool _navigated = false;
  bool _timelineStarted = false;
  String? _precachedSymbol;

  @override
  void initState() {
    super.initState();

    _animController = AnimationController(
      vsync: this,
      duration: AppMotion.oneSecond + AppMotion.base,
    );

    if (widget.autoNavigate) {
      _progressAnim = CurvedAnimation(
        parent: _animController,
        curve: Curves.easeInOutCubic,
      );
      _contentFade = CurvedAnimation(
        parent: _animController,
        curve: const Interval(0.0, 0.35, curve: Curves.easeOut),
      );
      _contentSlide = Tween<Offset>(
        begin: const Offset(0, 0.06),
        end: Offset.zero,
      ).animate(
        CurvedAnimation(
          parent: _animController,
          curve: const Interval(0.0, 0.42, curve: Curves.easeOutCubic),
        ),
      );
      _emblemScale = Tween<double>(begin: 0.96, end: 1.0).animate(
        CurvedAnimation(
          parent: _animController,
          curve: const Interval(0.0, 0.45, curve: Curves.easeOutCubic),
        ),
      );

      _animController.addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          _proceedToHome();
        }
      });

      _onboardingFuture = _resolveOnboardingCompleted();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _navigated || _timelineStarted) return;
        _timelineStarted = true;
        _animController.forward();
        _startStartupInitialization();
      });
    } else {
      _progressAnim = const AlwaysStoppedAnimation<double>(0.5);
      _contentFade = const AlwaysStoppedAnimation<double>(1.0);
      _contentSlide = const AlwaysStoppedAnimation<Offset>(Offset.zero);
      _emblemScale = const AlwaysStoppedAnimation<double>(1.0);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final symbolAsset = context.palette.logoSymbol;
    if (_precachedSymbol != symbolAsset) {
      _precachedSymbol = symbolAsset;
      precacheImage(AssetImage(symbolAsset), context);
    }
  }

  Future<bool> _resolveOnboardingCompleted() async {
    try {
      await ilmVisibilityService.load();
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(OnboardingPage.prefKey) ?? false;
    } catch (_) {
      return false;
    }
  }

  void _startStartupInitialization() {
    _prewarmTimer = Timer(AppMotion.base, () {
      if (!mounted || _navigated) return;
      unawaited(HadithService().getDailyHadith());
      if (!ilmVisibilityService.isIlmHidden) {
        unawaited(SalafGemsRepository.instance.getDailyGem());
      }
    });

    _timer = Timer(AppMotion.oneSecond + AppMotion.base, _proceedToHome);
  }

  void _proceedToHome() {
    if (_navigated || !mounted) return;
    _navigated = true;
    _timer?.cancel();
    _timer = null;
    _prewarmTimer?.cancel();
    _prewarmTimer = null;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final hasCompletedOnboarding =
          await (_onboardingFuture ?? _resolveOnboardingCompleted());
      if (!mounted) return;

      final targetPage = hasCompletedOnboarding
          ? const AppShell()
          : const OnboardingPage();

      Navigator.of(context).pushReplacement(
        buildFadeRoute(
          page: targetPage,
          duration: AppMotion.base,
        ),
      );
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _timer = null;
    _prewarmTimer?.cancel();
    _prewarmTimer = null;
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = context.text;

    return Scaffold(
      backgroundColor: palette.splashBg,
      body: SafeArea(
        child: InkWell(
          onTap: _proceedToHome,
          splashColor: Colors.transparent,
          highlightColor: Colors.transparent,
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Padding(
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: AppSpace.xl,
                    vertical: AppSpace.xxl,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      const SizedBox(height: AppSpace.lg),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Semantics(
                            header: true,
                            label: 'بسم الله الرحمن الرحيم',
                            child: FadeTransition(
                              opacity: _contentFade,
                              child: SlideTransition(
                                position: _contentSlide,
                                child: Text(
                                  'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
                                  textAlign: TextAlign.center,
                                  style: textTheme.sacredLarge.copyWith(
                                    color: palette.gold,
                                    fontWeight: FontWeight.bold,
                                    height: 1.4,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpace.xxl),
                          Semantics(
                            label: 'شعار تطبيق طالب العلم',
                            image: true,
                            child: ScaleTransition(
                              scale: _emblemScale,
                              child: Container(
                                width: 136,
                                height: 136,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: palette.splashCardBg,
                                  border: Border.all(
                                    color: palette.splashCardBorder,
                                    width: 1.0,
                                  ),
                                ),
                                child: Image.asset(
                                  palette.logoSymbol,
                                  width: 92,
                                  height: 92,
                                  fit: BoxFit.contain,
                                  filterQuality: FilterQuality.high,
                                  isAntiAlias: true,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpace.xl),
                          FadeTransition(
                            opacity: _contentFade,
                            child: SlideTransition(
                              position: _contentSlide,
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    'طَالِبُ العِلْمِ',
                                    textAlign: TextAlign.center,
                                    style: textTheme.displayHeavy.copyWith(
                                      color: palette.text,
                                    ),
                                  ),
                                  const SizedBox(height: AppSpace.xs),
                                  Text(
                                    'زَادُ الْمُسْلِمِ فِي طَلَبِ الْعِلْمِ الشَّرْعِيِّ',
                                    textAlign: TextAlign.center,
                                    style: textTheme.bodySmall.copyWith(
                                      color: palette.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      FadeTransition(
                        opacity: _contentFade,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const SizedBox(height: AppSpace.xl),
                            SizedBox(
                              width: 132,
                              child: ClipRRect(
                                borderRadius: AppRadius.pillRadius,
                                child: AnimatedBuilder(
                                  animation: _progressAnim,
                                  builder: (context, _) =>
                                      LinearProgressIndicator(
                                    value: _progressAnim.value,
                                    backgroundColor: palette.progressTrack,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      palette.gold,
                                    ),
                                    minHeight: 3,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: AppSpace.md),
                            Text(
                              'رَبِّ زِدْنِي عِلْمًا',
                              textAlign: TextAlign.center,
                              style: textTheme.captionBold.copyWith(
                                color: palette.gold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
