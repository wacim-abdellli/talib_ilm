import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

/// Defers secondary work until the enclosing [ModalRoute] entrance transition
/// finishes, keeping first-frame push and crossfade animations stall-free.
class PostRouteTransitionRunner {
  Animation<double>? _routeAnimation;
  VoidCallback? _onSettled;
  bool _scheduled = false;
  bool _settled = false;
  bool _disposed = false;

  /// Whether the route entrance animation has already settled.
  bool get isSettled => _settled;

  /// Registers [onTransitionSettled] cleanly from `didChangeDependencies`.
  ///
  /// The route animation's completion check is deferred to the end of Frame 0
  /// so [TransitionRoute.didPush] has already attached its animation
  /// controller (before that, [ModalRoute.animation] wraps
  /// [kAlwaysCompleteAnimation]).
  void attach(BuildContext context, VoidCallback onTransitionSettled) {
    if (_scheduled || _disposed) return;
    _scheduled = true;
    _onSettled = onTransitionSettled;
    final anim = ModalRoute.of(context)?.animation;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (_disposed || _settled) return;
      if (anim == null || anim.isCompleted) {
        _fire();
        return;
      }
      _routeAnimation = anim;
      anim.addStatusListener(_handleStatus);
    });
  }

  void _handleStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed ||
        status == AnimationStatus.dismissed) {
      _routeAnimation?.removeStatusListener(_handleStatus);
      _routeAnimation = null;
      if (status == AnimationStatus.completed && !_disposed) {
        _fire();
      }
    }
  }

  void _fire() {
    if (_settled || _disposed) return;
    _settled = true;
    final callback = _onSettled;
    _onSettled = null;
    callback?.call();
  }

  /// Cancels pending listeners and callbacks when the owning state disposes.
  void dispose() {
    _disposed = true;
    _routeAnimation?.removeStatusListener(_handleStatus);
    _routeAnimation = null;
    _onSettled = null;
  }
}
