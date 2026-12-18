part of 'app_snackbar.dart';

class _ToastWidget extends StatefulWidget {
  final String message;
  final AppSnackbarType type;
  final bool hasNavBar;
  final double? explicitBottomMargin;
  final bool deferUntilKeyboardClosed;
  final Duration displayDuration;
  final ValueChanged<_ToastWidgetState> onStateCreated;
  final ValueChanged<_ToastWidgetState> onStateDisposed;
  final VoidCallback onDismissed;

  const _ToastWidget({
    super.key,
    required this.message,
    required this.type,
    required this.hasNavBar,
    this.explicitBottomMargin,
    required this.deferUntilKeyboardClosed,
    required this.displayDuration,
    required this.onStateCreated,
    required this.onStateDisposed,
    required this.onDismissed,
  });

  @override
  State<_ToastWidget> createState() => _ToastWidgetState();
}

class _ToastWidgetState extends State<_ToastWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<Offset> _slideAnimation;
  late final Animation<double> _fadeAnimation;
  late String _message;
  late AppSnackbarType _type;
  late bool _hasNavBar;
  double? _explicitBottomMargin;
  late Duration _displayDuration;

  Timer? _timer;
  Timer? _keyboardWaitTimer;
  bool _waitingForKeyboard = false;
  bool _isDismissing = false;
  bool _swipedOut = false;

  @override
  void initState() {
    super.initState();
    _message = widget.message;
    _type = widget.type;
    _hasNavBar = widget.hasNavBar;
    _explicitBottomMargin = widget.explicitBottomMargin;
    _displayDuration = widget.displayDuration;
    _waitingForKeyboard = widget.deferUntilKeyboardClosed;
    widget.onStateCreated(this);

    _controller = AnimationController(
      vsync: this,
      duration: AppMotion.base,
      reverseDuration: AppMotion.toastDismiss,
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.45),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      ),
    );

    _fadeAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );

    if (_waitingForKeyboard) {
      _keyboardWaitTimer = Timer(AppMotion.themeReveal, _revealToast);
    } else {
      _revealToast();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_waitingForKeyboard) {
      final liveKeyboardInset = MediaQuery.viewInsetsOf(context).bottom;
      if (liveKeyboardInset <= 8.0) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _waitingForKeyboard) {
            setState(() => _waitingForKeyboard = false);
            _revealToast();
          }
        });
      }
    }
  }

  void _revealToast() {
    _keyboardWaitTimer?.cancel();
    _keyboardWaitTimer = null;
    if (!mounted || _isDismissing || _swipedOut) return;
    if (_waitingForKeyboard) {
      setState(() => _waitingForKeyboard = false);
    }
    _controller.forward();
    _timer?.cancel();
    _timer = Timer(_displayDuration, dismiss);
  }

  void update({
    required String message,
    required AppSnackbarType type,
    required Duration duration,
    required bool hasNavBar,
    double? bottomMargin,
    required bool deferUntilKeyboardClosed,
  }) {
    if (!mounted) return;
    _timer?.cancel();
    _keyboardWaitTimer?.cancel();
    _isDismissing = false;
    _displayDuration = duration;

    final liveKeyboard = MediaQuery.viewInsetsOf(context).bottom;
    final waitNow = deferUntilKeyboardClosed && liveKeyboard > 8.0;

    setState(() {
      _message = message;
      _type = type;
      _hasNavBar = hasNavBar;
      _explicitBottomMargin = bottomMargin;
      _waitingForKeyboard = waitNow;
    });

    if (waitNow) {
      _controller.value = 0;
      _keyboardWaitTimer = Timer(AppMotion.themeReveal, _revealToast);
    } else {
      _controller.forward();
      _timer = Timer(_displayDuration, dismiss);
    }
  }

  void dismissImmediate() {
    _timer?.cancel();
    _keyboardWaitTimer?.cancel();
    _isDismissing = true;
    _waitingForKeyboard = false;
    _controller.stop();
  }

  void dismiss() {
    if (_isDismissing) return;
    _isDismissing = true;
    _timer?.cancel();
    _keyboardWaitTimer?.cancel();

    if (_waitingForKeyboard) {
      _waitingForKeyboard = false;
      if (mounted) widget.onDismissed();
      return;
    }

    _controller.reverse().then((_) {
      if (mounted) {
        widget.onDismissed();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _keyboardWaitTimer?.cancel();
    widget.onStateDisposed(this);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = context.text;
    final liveKeyboard = MediaQuery.viewInsetsOf(context).bottom;
    final liveBottomSafe = MediaQuery.paddingOf(context).bottom;

    final effectiveBottomMargin = AppSnackbar._computeBottomMargin(
      explicitBottomMargin: _explicitBottomMargin,
      keyboardInset: _waitingForKeyboard ? 0.0 : liveKeyboard,
      bottomSafeInset: liveBottomSafe,
      hasNavBar: _hasNavBar,
    );

    final style = _resolveToastStyle(_type, palette);

    return SafeArea(
      top: false,
      bottom: false,
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: Align(
          alignment: Alignment.bottomCenter,
          child: AnimatedPadding(
            duration: AppMotion.fast,
            curve: AppMotion.easeOut,
            padding: EdgeInsetsDirectional.only(bottom: effectiveBottomMargin),
            child: IgnorePointer(
              ignoring: _waitingForKeyboard,
              child: Visibility(
                visible: !_waitingForKeyboard,
                maintainState: true,
                child: SlideTransition(
                  position: _slideAnimation,
                  child: FadeTransition(
                    opacity: _fadeAnimation,
                    child: Dismissible(
                      key: const ValueKey('app_toast_dismissible'),
                      direction: DismissDirection.down,
                      onDismissed: (_) {
                        _swipedOut = true;
                        _isDismissing = true;
                        _timer?.cancel();
                        _keyboardWaitTimer?.cancel();
                        widget.onDismissed();
                      },
                      child: Material(
                        color: Colors.transparent,
                        elevation: 0,
                        child: Container(
                          margin: const EdgeInsetsDirectional.symmetric(
                            horizontal: AppSpace.lg,
                          ),
                          constraints: const BoxConstraints(maxWidth: 440),
                          decoration: BoxDecoration(
                            borderRadius: AppRadius.lgRadius,
                            boxShadow: palette.shadow,
                          ),
                          child: ClipRRect(
                            borderRadius: AppRadius.lgRadius,
                            child: BackdropFilter(
                              filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                              child: Material(
                                color: palette.surfaceRaised.withValues(
                                  alpha: 0.94,
                                ),
                                child: InkWell(
                                  onTap: dismiss,
                                  child: Container(
                                    padding:
                                        const EdgeInsetsDirectional.fromSTEB(
                                          AppSpace.md,
                                          AppSpace.sm,
                                          AppSpace.md,
                                          AppSpace.sm,
                                        ),
                                    decoration: BoxDecoration(
                                      borderRadius: AppRadius.lgRadius,
                                      border: Border.all(
                                        color: style.borderColor,
                                        width: 1.2,
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Container(
                                          width: 28,
                                          height: 28,
                                          decoration: BoxDecoration(
                                            color: style.badgeColor,
                                            shape: BoxShape.circle,
                                          ),
                                          child: Center(
                                            child: Icon(
                                              style.icon,
                                              size: AppIcon.sm,
                                              color: style.iconColor,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: AppSpace.sm),
                                        Flexible(
                                          child: AnimatedSwitcher(
                                            duration: AppMotion.fast,
                                            child: Text(
                                              _message,
                                              key: ValueKey<String>(_message),
                                              style: textTheme.label.copyWith(
                                                color: palette.text,
                                              ),
                                              softWrap: true,
                                              maxLines: 4,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: AppSpace.xs),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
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
