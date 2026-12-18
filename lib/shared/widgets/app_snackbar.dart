import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/theme/app_palette.dart';
import '../../app/theme/app_ui.dart';
import 'nav_bar.dart';

part 'app_toast_overlay.dart';

enum AppSnackbarType { success, info, error }

typedef _ToastVisualStyle = ({
  Color iconColor,
  Color badgeColor,
  Color borderColor,
  IconData icon,
});

_ToastVisualStyle _resolveToastStyle(AppSnackbarType type, AppPalette palette) {
  return switch (type) {
    AppSnackbarType.success => (
      iconColor: palette.success,
      badgeColor: palette.success.withValues(alpha: 0.15),
      borderColor: palette.success.withValues(alpha: 0.35),
      icon: Icons.check_circle_rounded,
    ),
    AppSnackbarType.info => (
      iconColor: palette.primary,
      badgeColor: palette.primary.withValues(alpha: 0.15),
      borderColor: palette.gold.withValues(alpha: 0.35),
      icon: Icons.info_rounded,
    ),
    AppSnackbarType.error => (
      iconColor: palette.error,
      badgeColor: palette.error.withValues(alpha: 0.15),
      borderColor: palette.error.withValues(alpha: 0.35),
      icon: Icons.error_rounded,
    ),
  };
}

/// Luxury, bottom-floating dynamic pill toast HUD.
///
/// Auto-detects [AppNavBarScope] so toasts clear the persistent nav bar on root
/// tabs while resting snugly at the bottom on pushed sub-pages/sheets, updates
/// live with keyboard [MediaQuery.viewInsetsOf] (waiting silently when a form
/// submits and closes the keyboard so it lands directly at the bottom rather than
/// mid-screen), and enforces a strict single-toast overlay lifecycle.
class AppSnackbar {
  static OverlayEntry? _currentEntry;
  static _ToastWidgetState? _currentState;
  static int _entryToken = 0;

  static bool _isKeyboardClosing() {
    final focus = FocusManager.instance.primaryFocus;
    if (focus == null || focus is FocusScopeNode) return true;
    final focusCtx = focus.context;
    if (focusCtx == null || !focusCtx.mounted) return true;
    // Only consider keyboard actively held open when an EditableText keeps focus.
    return focusCtx.widget is! EditableText &&
        focusCtx.findAncestorWidgetOfExactType<EditableText>() == null;
  }

  static void show(
    BuildContext context, {
    required String message,
    AppSnackbarType type = AppSnackbarType.info,
    Duration? duration,
    bool haptic = true,
    bool? hasNavBar,
    double? bottomMargin,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    if (haptic) {
      HapticFeedback.lightImpact();
    }

    // Clear any native Material SnackBar so two toasts can never overlap.
    ScaffoldMessenger.maybeOf(context)?.clearSnackBars();

    final hasAction = actionLabel != null && onAction != null;
    final displayDuration =
        duration ?? (hasAction ? AppMotion.toastLong : AppMotion.toastShort);
    final effectiveHasNavBar =
        hasNavBar ?? AppNavBarScope.hasNavBarOf(context);
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    final callerKeyboardInset = MediaQuery.viewInsetsOf(context).bottom;
    final overlayKeyboardInset =
        overlay != null ? MediaQuery.viewInsetsOf(overlay.context).bottom : 0.0;
    final initialKeyboardInset = callerKeyboardInset > overlayKeyboardInset
        ? callerKeyboardInset
        : overlayKeyboardInset;
    final deferForKeyboard =
        bottomMargin == null &&
        initialKeyboardInset > 8.0 &&
        _isKeyboardClosing();

    // Update the active toast in-place when mounted and not already swiped off.
    if (_currentEntry != null &&
        _currentState != null &&
        _currentState!.mounted &&
        !_currentState!._swipedOut) {
      _currentState!.update(
        message: message,
        type: type,
        duration: displayDuration,
        hasNavBar: effectiveHasNavBar,
        bottomMargin: bottomMargin,
        deferUntilKeyboardClosed: deferForKeyboard,
        actionLabel: actionLabel,
        onAction: onAction,
      );
      return;
    }

    // Dismiss any pending/stale overlay immediately before inserting a new one
    // so rapid same-frame triggers never create duplicate stacked entries.
    _dismissCurrent();

    if (overlay == null) {
      _showFallback(
        context,
        message,
        type,
        displayDuration,
        hasNavBar: effectiveHasNavBar,
        bottomMargin: bottomMargin,
        actionLabel: actionLabel,
        onAction: onAction,
      );
      return;
    }

    final token = ++_entryToken;
    late OverlayEntry entry;
    entry = OverlayEntry(
      builder: (ctx) => _ToastWidget(
        key: ValueKey<int>(token),
        message: message,
        type: type,
        hasNavBar: effectiveHasNavBar,
        explicitBottomMargin: bottomMargin,
        deferUntilKeyboardClosed: deferForKeyboard,
        displayDuration: displayDuration,
        actionLabel: actionLabel,
        onAction: onAction,
        onStateCreated: (state) {
          if (_entryToken == token && identical(_currentEntry, entry)) {
            _currentState = state;
          }
        },
        onStateDisposed: (state) {
          if (identical(_currentState, state)) {
            _currentState = null;
          }
        },
        onDismissed: () {
          if (_entryToken == token && identical(_currentEntry, entry)) {
            _dismissCurrent();
          }
        },
      ),
    );

    _currentEntry = entry;
    overlay.insert(entry);
  }

  static void _dismissCurrent() {
    _entryToken++;
    try {
      _currentState?.dismissImmediate();
    } catch (_) {}
    try {
      _currentEntry?.remove();
    } catch (_) {}
    _currentEntry = null;
    _currentState = null;
  }

  /// Immediately dismiss any currently active toast across the app.
  static void dismiss() {
    _dismissCurrent();
  }

  static void success(
    BuildContext context,
    String message, {
    Duration? duration,
    bool? hasNavBar,
    double? bottomMargin,
    String? actionLabel,
    VoidCallback? onAction,
  }) => show(
    context,
    message: message,
    type: AppSnackbarType.success,
    duration: duration,
    hasNavBar: hasNavBar,
    bottomMargin: bottomMargin,
    actionLabel: actionLabel,
    onAction: onAction,
  );

  static void info(
    BuildContext context,
    String message, {
    Duration? duration,
    bool? hasNavBar,
    double? bottomMargin,
    String? actionLabel,
    VoidCallback? onAction,
  }) => show(
    context,
    message: message,
    type: AppSnackbarType.info,
    duration: duration,
    hasNavBar: hasNavBar,
    bottomMargin: bottomMargin,
    actionLabel: actionLabel,
    onAction: onAction,
  );

  static void error(
    BuildContext context,
    String message, {
    Duration? duration,
    bool? hasNavBar,
    double? bottomMargin,
  }) => show(
    context,
    message: message,
    type: AppSnackbarType.error,
    duration: duration,
    hasNavBar: hasNavBar,
    bottomMargin: bottomMargin,
  );

  static void showSuccess(
    BuildContext context,
    String message, {
    Duration? duration,
    bool? hasNavBar,
    double? bottomMargin,
  }) => success(
    context,
    message,
    duration: duration,
    hasNavBar: hasNavBar,
    bottomMargin: bottomMargin,
  );

  static void showError(
    BuildContext context,
    String message, {
    Duration? duration,
    bool? hasNavBar,
    double? bottomMargin,
  }) => error(
    context,
    message,
    duration: duration,
    hasNavBar: hasNavBar,
    bottomMargin: bottomMargin,
  );

  static void showInfo(
    BuildContext context,
    String message, {
    Duration? duration,
    bool? hasNavBar,
    double? bottomMargin,
  }) => info(
    context,
    message,
    duration: duration,
    hasNavBar: hasNavBar,
    bottomMargin: bottomMargin,
  );

  static double _computeBottomMargin({
    required double? explicitBottomMargin,
    required double keyboardInset,
    required double bottomSafeInset,
    required bool hasNavBar,
  }) {
    if (explicitBottomMargin != null) return explicitBottomMargin;
    if (keyboardInset > 8.0) return keyboardInset + AppSpace.md;
    if (hasNavBar) {
      return (bottomSafeInset > 0 ? bottomSafeInset : AppSpace.xs) +
          AppSize.navH +
          AppSpace.xs;
    }
    return (bottomSafeInset > 0 ? bottomSafeInset : AppSpace.md) + AppSpace.sm;
  }

  static void _showFallback(
    BuildContext context,
    String message,
    AppSnackbarType type,
    Duration duration, {
    required bool hasNavBar,
    double? bottomMargin,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    final palette = context.palette;
    final textTheme = context.text;
    final style = _resolveToastStyle(type, palette);

    final effectiveBottomMargin = _computeBottomMargin(
      explicitBottomMargin: bottomMargin,
      keyboardInset: MediaQuery.viewInsetsOf(context).bottom,
      bottomSafeInset: MediaQuery.paddingOf(context).bottom,
      hasNavBar: hasNavBar,
    );

    ScaffoldMessenger.maybeOf(context)
      ?..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          duration: duration,
          backgroundColor: Colors.transparent,
          elevation: 0,
          margin: EdgeInsetsDirectional.only(
            bottom: effectiveBottomMargin,
            start: AppSpace.lg,
            end: AppSpace.lg,
          ),
          padding: EdgeInsets.zero,
          content: Container(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: AppSpace.lg,
              vertical: AppSpace.md,
            ),
            decoration: BoxDecoration(
              color: palette.surfaceRaised,
              borderRadius: AppRadius.pillRadius,
              border: Border.all(color: palette.border, width: 1),
              boxShadow: palette.shadow,
            ),
            child: Row(
              children: [
                Icon(style.icon, size: AppIcon.md, color: style.iconColor),
                const SizedBox(width: AppSpace.sm),
                Expanded(
                  child: Text(
                    message,
                    style: textTheme.bodySmallBold.copyWith(
                      color: palette.text,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (actionLabel != null && onAction != null) ...[
                  const SizedBox(width: AppSpace.sm),
                  TextButton(
                    onPressed: () {
                      ScaffoldMessenger.maybeOf(context)?.hideCurrentSnackBar();
                      onAction();
                    },
                    child: Text(
                      actionLabel,
                      style: textTheme.captionBold.copyWith(
                        color: palette.primary,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      );
  }
}
