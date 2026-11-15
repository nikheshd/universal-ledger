import 'package:flutter/material.dart';

/// Clean, generic Pixel Android-style floating toast.
class AppNotification {
  /// Default bottom margin ensuring the toast floats safely above sticky bottom buttons (e.g. Confirm, Save).
  static const double defaultBottomMargin = 96.0;

  /// Displays a generic Pixel Android-style toast pill.
  static void show(
    BuildContext context,
    String message, {
    ScaffoldMessengerState? messenger,
    Duration duration = const Duration(seconds: 2),
    double bottomMargin = defaultBottomMargin,
  }) {
    final effectiveMessenger = messenger ?? ScaffoldMessenger.maybeOf(context);
    if (effectiveMessenger == null) return;

    effectiveMessenger.hideCurrentSnackBar();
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
        ),
        duration: duration,
        behavior: SnackBarBehavior.floating,
        shape: const StadiumBorder(),
        backgroundColor: const Color(0xFF322F35),
        elevation: 3,
        margin: EdgeInsets.only(left: 32.0, right: 32.0, bottom: bottomMargin),
        padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 12.0),
      ),
    );
  }

  /// Alias for success confirmations matching generic Pixel toast.
  static void showSuccess(
    BuildContext context,
    String message, {
    ScaffoldMessengerState? messenger,
    String? subtitle,
    Widget? iconWidget,
    IconData? icon,
    Color? accentColor,
    Duration duration = const Duration(seconds: 2),
    double bottomMargin = defaultBottomMargin,
  }) {
    show(context, message, messenger: messenger, duration: duration, bottomMargin: bottomMargin);
  }

  /// Alias for error confirmations matching generic Pixel toast.
  static void showError(
    BuildContext context,
    String message, {
    ScaffoldMessengerState? messenger,
    String? subtitle,
    Duration duration = const Duration(seconds: 3),
    double bottomMargin = defaultBottomMargin,
  }) {
    show(context, message, messenger: messenger, duration: duration, bottomMargin: bottomMargin);
  }

  /// Alias for info confirmations matching generic Pixel toast.
  static void showInfo(
    BuildContext context,
    String message, {
    ScaffoldMessengerState? messenger,
    String? subtitle,
    Widget? iconWidget,
    IconData? icon,
    Color? accentColor,
    Duration duration = const Duration(seconds: 2),
    double bottomMargin = defaultBottomMargin,
  }) {
    show(context, message, messenger: messenger, duration: duration, bottomMargin: bottomMargin);
  }
}
