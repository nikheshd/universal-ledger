import 'package:flutter/material.dart';

/// Central Pixel Android-style floating toast with instant auto-dismissal on interaction.
class AppNotification {
  /// Default bottom margin ensuring the toast floats safely above bottom bars/sheets.
  static const double defaultBottomMargin = 96.0;

  /// Global toggle whether toast messages should be shown across the app.
  static bool showToasts = true;

  /// Global ScaffoldMessengerKey used to display and dismiss toasts from anywhere.
  static final GlobalKey<ScaffoldMessengerState> messengerKey =
      GlobalKey<ScaffoldMessengerState>();

  /// Immediately dismisses all active and queued toasts.
  static void dismiss() {
    messengerKey.currentState?.clearSnackBars();
  }

  /// Displays a concise floating toast pill.
  static void show(
    BuildContext context,
    String message, {
    ScaffoldMessengerState? messenger,
    Duration duration = const Duration(milliseconds: 1800),
    double bottomMargin = defaultBottomMargin,
  }) {
    if (!showToasts) return;
    final effectiveMessenger =
        messenger ?? messengerKey.currentState ?? ScaffoldMessenger.maybeOf(context);
    if (effectiveMessenger == null) return;

    // Instantly clear any previously showing toast
    effectiveMessenger.clearSnackBars();

    effectiveMessenger.showSnackBar(
      SnackBar(
        content: Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Color(0xFFF5EFF7),
            fontSize: 14,
            fontWeight: FontWeight.w400,
          ),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        duration: duration,
        behavior: SnackBarBehavior.floating,
        shape: const StadiumBorder(),
        backgroundColor: const Color(0xFF322F35),
        elevation: 3,
        margin: EdgeInsets.only(left: 32.0, right: 32.0, bottom: bottomMargin),
        padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 11.0),
      ),
    );
  }

  /// Displays a success toast.
  static void showSuccess(
    BuildContext context,
    String message, {
    ScaffoldMessengerState? messenger,
    String? subtitle,
    Widget? iconWidget,
    IconData? icon,
    Color? accentColor,
    Duration duration = const Duration(milliseconds: 1800),
    double bottomMargin = defaultBottomMargin,
  }) {
    show(context, message, messenger: messenger, duration: duration, bottomMargin: bottomMargin);
  }

  /// Displays an error toast.
  static void showError(
    BuildContext context,
    String message, {
    ScaffoldMessengerState? messenger,
    String? subtitle,
    Duration duration = const Duration(milliseconds: 2200),
    double bottomMargin = defaultBottomMargin,
  }) {
    show(context, message, messenger: messenger, duration: duration, bottomMargin: bottomMargin);
  }

  /// Displays an info toast.
  static void showInfo(
    BuildContext context,
    String message, {
    ScaffoldMessengerState? messenger,
    String? subtitle,
    Widget? iconWidget,
    IconData? icon,
    Color? accentColor,
    Duration duration = const Duration(milliseconds: 1800),
    double bottomMargin = defaultBottomMargin,
  }) {
    show(context, message, messenger: messenger, duration: duration, bottomMargin: bottomMargin);
  }
}

/// NavigatorObserver that dismisses toasts instantly whenever a route changes (push, pop, replace).
class ToastDismissNavigatorObserver extends NavigatorObserver {
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPush(route, previousRoute);
    AppNotification.dismiss();
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPop(route, previousRoute);
    AppNotification.dismiss();
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    super.didReplace(newRoute: newRoute, oldRoute: oldRoute);
    AppNotification.dismiss();
  }
}

/// Global wrapper that dismisses any active toast immediately when:
/// 1. The user taps/interacts with any UI element on screen (`onPointerDown`).
/// 2. The virtual keyboard pops up (`WidgetsBindingObserver` metrics change).
class GlobalToastDismissWrapper extends StatefulWidget {
  final Widget child;

  const GlobalToastDismissWrapper({super.key, required this.child});

  @override
  State<GlobalToastDismissWrapper> createState() => _GlobalToastDismissWrapperState();
}

class _GlobalToastDismissWrapperState extends State<GlobalToastDismissWrapper>
    with WidgetsBindingObserver {
  double _prevBottomInset = 0.0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeMetrics() {
    super.didChangeMetrics();
    try {
      final views = WidgetsBinding.instance.platformDispatcher.views;
      if (views.isNotEmpty) {
        final bottomInset = views.first.viewInsets.bottom;
        if (bottomInset > _prevBottomInset && bottomInset > 0) {
          // Keyboard appeared -> dismiss toast immediately
          AppNotification.dismiss();
        }
        _prevBottomInset = bottomInset;
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) {
        // Any user touch/click on any UI element -> dismiss toast immediately
        AppNotification.dismiss();
      },
      child: widget.child,
    );
  }
}
