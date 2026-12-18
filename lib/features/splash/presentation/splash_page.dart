import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../app/app.dart';
import '../../../app/theme/app_palette.dart';
import '../../../app/theme/app_theme.dart';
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
  bool? _resolvedOnboarding;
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
      duration: AppMotion.splashTimeline,
    );

    if (widget.autoNavigate) {
      _emblemScale = TweenSequence<double>([
        TweenSequenceItem(
          tween: Tween<double>(begin: 1.0, end: 1.045)
              .chain(CurveTween(curve: Curves.easeOutCubic)),
          weight: 45,
        ),
        TweenSequenceItem(
          tween: Tween<double>(begin: 1.045, end: 1.0)
              .chain(CurveTween(curve: Curves.easeInOutCubic)),
          weight: 55,
        ),
      ]).animate(
        CurvedAnimation(
          parent: _animController,
          curve: const Interval(0.04, 0.56),
        ),
      );
      _haloScale = Tween<double>(begin: 0.96, end: 1.42).animate(
        CurvedAnimation(
          parent: _animController,
          curve: const Interval(0.04, 0.74, curve: Curves.easeOutCubic),
        ),
      );
      _haloOpacity = TweenSequence<double>([
        TweenSequenceItem(
          tween: Tween<double>(begin: 0.0, end: 0.34)
              .chain(CurveTween(curve: Curves.easeOut)),
          weight: 25,
        ),
        TweenSequenceItem(
          tween: Tween<double>(begin: 0.34, end: 0.0)
              .chain(CurveTween(curve: Curves.easeOutCubic)),
          weight: 75,
        ),
      ]).animate(
        CurvedAnimation(
          parent: _animController,
          curve: const Interval(0.04, 0.74),
        ),
      );
      _basmalaFade = CurvedAnimation(
        parent: _animController,
        curve: const Interval(0.0, 0.28, curve: Curves.easeOut),
      );
      _basmalaSlide = Tween<Offset>(
        begin: const Offset(0, 0.12),
        end: Offset.zero,
      ).animate(
        CurvedAnimation(
          parent: _animController,
          curve: const Interval(0.0, 0.32, curve: Curves.easeOutCubic),
        ),
      );
      _titleFade = CurvedAnimation(
        parent: _animController,
        curve: const Interval(0.10, 0.38, curve: Curves.easeOut),
      );
      _titleSlide = Tween<Offset>(
        begin: const Offset(0, 0.14),
        end: Offset.zero,
      ).animate(
        CurvedAnimation(
          parent: _animController,
          curve: const Interval(0.10, 0.42, curve: Curves.easeOutCubic),
        ),
      );
      _footerFade = CurvedAnimation(
        parent: _animController,
        curve: const Interval(0.08, 0.32, curve: Curves.easeOut),
      );
      _progressAnim = CurvedAnimation(
        parent: _animController,
        curve: const Interval(0.06, 0.96, curve: Curves.easeInOutCubic),
      );

      _animController.addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          _proceedToHome();
        }
      });

      _onboardingFuture = _resolveOnboardingCompleted().then((value) {
        _resolvedOnboarding = value;
        return value;
      });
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
    final symbolAsset = AppPalette.light.logoSymbol;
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

    _timer = Timer(AppMotion.splashTimeline + AppMotion.fast, _proceedToHome);
  }

  void _proceedToHome() {
    if (_navigated || !mounted) return;
    _navigated = true;
    _timer?.cancel();
    _timer = null;
    _prewarmTimer?.cancel();
    _prewarmTimer = null;
    final resolved = _resolvedOnboarding;
    if (resolved != null) {
      _pushNextRoute(resolved);
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final hasCompletedOnboarding =
          await (_onboardingFuture ?? _resolveOnboardingCompleted());
      if (!mounted) return;
      _pushNextRoute(hasCompletedOnboarding);
    });
  }

  void _pushNextRoute(bool hasCompletedOnboarding) {
    final targetPage = hasCompletedOnboarding
        ? const AppShell()
        : const OnboardingPage();

    Navigator.of(context).pushReplacement(
      buildFadeRoute(
        page: targetPage,
        duration: AppMotion.fast,
      ),
    );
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

  Widget _buildBasmala(AppPalette palette, AppTextTheme textTheme) {
    return Semantics(
      container: true,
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
                  height: 48,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      '齃𧻓𥳐𥉉',
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.visible,
                      style: textTheme.basmallahCalligraphy.copyWith(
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
    );
  }

  Widget _buildEmblem(AppPalette palette) {
    return Semantics(
      container: true,
      label: 'شعار تطبيق طالب العلم',
      image: true,
      child: RepaintBoundary(
        child: Stack(
          alignment: AlignmentDirectional.center,
          children: [
            FadeTransition(
              opacity: _haloOpacity,
              child: ScaleTransition(
                scale: _haloScale,
                child: Container(
                  width: 138,
                  height: 138,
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
              child: Image.asset(
                palette.logoSymbol,
                width: 138,
                height: 138,
                fit: BoxFit.contain,
                filterQuality: FilterQuality.high,
                isAntiAlias: true,
                gaplessPlayback: true,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTitle(AppPalette palette, AppTextTheme textTheme) {
    return FadeTransition(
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
    );
  }

  Widget _buildFooter(AppPalette palette, AppTextTheme textTheme) {
    return FadeTransition(
      opacity: _footerFade,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          RepaintBoundary(
            child: SizedBox(
              width: 132,
              child: ClipRRect(
                borderRadius: AppRadius.pillRadius,
                child: AnimatedBuilder(
                  animation: _progressAnim,
                  builder: (context, _) => LinearProgressIndicator(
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
    );
  }

  @override
  Widget build(BuildContext context) {
    const palette = AppPalette.light;

    // Splash always renders in serene white Light mode regardless of OS/app
    // theme settings, handing off cleanly to the user's chosen theme afterwards.
    return Theme(
      data: AppTheme.lightTheme,
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark,
        child: Builder(
          builder: (lightContext) {
            final textTheme = lightContext.text;

            return Scaffold(
              backgroundColor: palette.splashBg,
              body: InkWell(
                onTap: _proceedToHome,
                splashColor: Colors.transparent,
                highlightColor: Colors.transparent,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final mediaPadding = MediaQuery.paddingOf(context);
                    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
                    final centerY = constraints.maxHeight / 2;
                    final availableBelow = constraints.maxHeight -
                        (centerY + 69 + AppSpace.xl) -
                        mediaPadding.bottom -
                        AppSpace.xl;

                    if (constraints.maxHeight >= 560 &&
                        availableBelow >= 175 &&
                        textScale <= 1.25) {
                      return Stack(
                        fit: StackFit.expand,
                        children: [
                          Align(
                            alignment: AlignmentDirectional.center,
                            child: _buildEmblem(palette),
                          ),
                          PositionedDirectional(
                            top: mediaPadding.top + AppSpace.lg,
                            start: AppSpace.xl,
                            end: AppSpace.xl,
                            bottom: centerY + 69 + AppSpace.xxl,
                            child: Align(
                              alignment: AlignmentDirectional.bottomCenter,
                              child: _buildBasmala(palette, textTheme),
                            ),
                          ),
                          PositionedDirectional(
                            top: centerY + 69 + AppSpace.xl,
                            start: AppSpace.xl,
                            end: AppSpace.xl,
                            bottom: mediaPadding.bottom + AppSpace.xxl,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                _buildTitle(palette, textTheme),
                                _buildFooter(palette, textTheme),
                              ],
                            ),
                          ),
                        ],
                      );
                    }

                    return SafeArea(
                      child: SingleChildScrollView(
                        physics: const ClampingScrollPhysics(),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: (constraints.maxHeight -
                                    mediaPadding.top -
                                    mediaPadding.bottom)
                                .clamp(0.0, double.infinity),
                          ),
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
                                    _buildBasmala(palette, textTheme),
                                    const SizedBox(height: AppSpace.xxl),
                                    _buildEmblem(palette),
                                    const SizedBox(height: AppSpace.xl),
                                    _buildTitle(palette, textTheme),
                                  ],
                                ),
                                Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const SizedBox(height: AppSpace.xl),
                                    _buildFooter(palette, textTheme),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
