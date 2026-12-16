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

/// Clean, serene Islamic splash screen with smoothly choreographed Basmala,
/// expanding golden halo ring, Mihrab emblem, title, and progress sweep.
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
  late final Animation<double> _emblemScale;
  late final Animation<double> _haloScale;
  late final Animation<double> _haloOpacity;
  late final Animation<double> _basmalaFade;
  late final Animation<Offset> _basmalaSlide;
  late final Animation<double> _titleFade;
  late final Animation<Offset> _titleSlide;
  late final Animation<double> _footerFade;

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
      duration: AppMotion.oneSecond,
    );

    if (widget.autoNavigate) {
      _emblemScale = Tween<double>(begin: 0.84, end: 1.0).animate(
        CurvedAnimation(
          parent: _animController,
          curve: const Interval(0.0, 0.50, curve: Curves.easeOutBack),
        ),
      );
      _haloScale = Tween<double>(begin: 0.94, end: 1.34).animate(
        CurvedAnimation(
          parent: _animController,
          curve: const Interval(0.05, 0.85, curve: Curves.easeOutCubic),
        ),
      );
      _haloOpacity = TweenSequence<double>([
        TweenSequenceItem(
          tween: Tween<double>(begin: 0.0, end: 0.42)
              .chain(CurveTween(curve: Curves.easeOut)),
          weight: 25,
        ),
        TweenSequenceItem(
          tween: Tween<double>(begin: 0.42, end: 0.0)
              .chain(CurveTween(curve: Curves.easeOutCubic)),
          weight: 75,
        ),
      ]).animate(
        CurvedAnimation(
          parent: _animController,
          curve: const Interval(0.04, 0.88),
        ),
      );
      _basmalaFade = CurvedAnimation(
        parent: _animController,
        curve: const Interval(0.08, 0.42, curve: Curves.easeOut),
      );
      _basmalaSlide = Tween<Offset>(
        begin: const Offset(0, 0.14),
        end: Offset.zero,
      ).animate(
        CurvedAnimation(
          parent: _animController,
          curve: const Interval(0.08, 0.46, curve: Curves.easeOutCubic),
        ),
      );
      _titleFade = CurvedAnimation(
        parent: _animController,
        curve: const Interval(0.22, 0.56, curve: Curves.easeOut),
      );
      _titleSlide = Tween<Offset>(
        begin: const Offset(0, 0.16),
        end: Offset.zero,
      ).animate(
        CurvedAnimation(
          parent: _animController,
          curve: const Interval(0.22, 0.60, curve: Curves.easeOutCubic),
        ),
      );
      _footerFade = CurvedAnimation(
        parent: _animController,
        curve: const Interval(0.18, 0.48, curve: Curves.easeOut),
      );
      _progressAnim = CurvedAnimation(
        parent: _animController,
        curve: const Interval(0.10, 1.0, curve: Curves.easeInOutCubic),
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
      _emblemScale = const AlwaysStoppedAnimation<double>(1.0);
      _haloScale = const AlwaysStoppedAnimation<double>(1.0);
      _haloOpacity = const AlwaysStoppedAnimation<double>(0.0);
      _basmalaFade = const AlwaysStoppedAnimation<double>(1.0);
      _basmalaSlide = const AlwaysStoppedAnimation<Offset>(Offset.zero);
      _titleFade = const AlwaysStoppedAnimation<double>(1.0);
      _titleSlide = const AlwaysStoppedAnimation<Offset>(Offset.zero);
      _footerFade = const AlwaysStoppedAnimation<double>(1.0);
      _progressAnim = const AlwaysStoppedAnimation<double>(0.5);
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
    _prewarmTimer = Timer(AppMotion.deliberate, () {
      if (!mounted || _navigated) return;
      unawaited(HadithService().getDailyHadith());
      if (!ilmVisibilityService.isIlmHidden) {
        unawaited(SalafGemsRepository.instance.getDailyGem());
      }
    });

    _timer = Timer(AppMotion.oneSecond + AppMotion.fast, _proceedToHome);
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
          duration: AppMotion.sectionSwitch,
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
              physics: const ClampingScrollPhysics(),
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
                            excludeSemantics: true,
                            label: 'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
                            child: FadeTransition(
                              opacity: _basmalaFade,
                              child: SlideTransition(
                                position: _basmalaSlide,
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      width: AppSpace.xl,
                                      height: 1,
                                      color: palette.splashCardBorder,
                                    ),
                                    const SizedBox(width: AppSpace.md),
                                    Flexible(
                                      child: SizedBox(
                                        height: 46,
                                        child: FittedBox(
                                          fit: BoxFit.scaleDown,
                                          child: Text(
                                            '齃𧻓𥳐𥉉',
                                            textAlign: TextAlign.center,
                                            maxLines: 1,
                                            softWrap: false,
                                            overflow: TextOverflow.visible,
                                            style: textTheme
                                                .basmallahCalligraphy
                                                .copyWith(
                                                  color: palette.gold,
                                                ),
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: AppSpace.md),
                                    Container(
                                      width: AppSpace.xl,
                                      height: 1,
                                      color: palette.splashCardBorder,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpace.xxl),
                          Semantics(
                            label: 'شعار تطبيق طالب العلم',
                            image: true,
                            child: RepaintBoundary(
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  FadeTransition(
                                    opacity: _haloOpacity,
                                    child: ScaleTransition(
                                      scale: _haloScale,
                                      child: Container(
                                        width: 136,
                                        height: 136,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                            color: palette.gold,
                                            width: 1.5,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  ScaleTransition(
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
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpace.xl),
                          FadeTransition(
                            opacity: _titleFade,
                            child: SlideTransition(
                              position: _titleSlide,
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
                        opacity: _footerFade,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const SizedBox(height: AppSpace.xl),
                            RepaintBoundary(
                              child: SizedBox(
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
