import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../app/theme/app_palette.dart';

/// Builds a route with native iOS interactive swipe-to-back gesture support
/// and smooth fade/slide transitions on Android and other platforms.
PageRoute<T> buildFadeRoute<T>({
  required Widget page,
  Duration duration = AppMotion.fast,
  RouteSettings? settings,
}) {
  return AppFadePageRoute<T>(
    builder: (context) => page,
    duration: duration,
    settings: settings,
  );
}

/// Custom [PageRoute] mixing in [CupertinoRouteTransitionMixin] so iOS users
/// enjoy the native edge-swipe back gesture ([popGestureEnabled]), while
/// maintaining elegant transitions aligned with the design system.
class AppFadePageRoute<T> extends PageRoute<T>
    with CupertinoRouteTransitionMixin<T> {
  AppFadePageRoute({
    required this.builder,
    this.duration = AppMotion.fast,
    super.settings,
  });

  final WidgetBuilder builder;
  final Duration duration;

  @override
  Duration get transitionDuration => duration;

  @override
  Duration get reverseTransitionDuration => AppMotion.fast;

  static final Animatable<Offset> _offsetTween = Tween<Offset>(
    begin: const Offset(0.0, 0.016),
    end: Offset.zero,
  );

  @override
  Widget buildContent(BuildContext context) => builder(context);

  @override
  String? get title => null;

  @override
  bool get maintainState => true;

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final platform = Theme.of(context).platform;
    if (platform == TargetPlatform.iOS || platform == TargetPlatform.macOS) {
      return CupertinoRouteTransitionMixin.buildPageTransitions<T>(
        this,
        context,
        animation,
        secondaryAnimation,
        RepaintBoundary(child: child),
      );
    }
    final curved = CurvedAnimation(
      parent: animation,
      curve: AppMotion.easeOut,
      reverseCurve: AppMotion.easeIn,
    );
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: _offsetTween.animate(curved),
        child: RepaintBoundary(child: child),
      ),
    );
  }
}
