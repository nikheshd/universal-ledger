import 'package:flutter/material.dart';

/// Clean, generic Pixel Android-style floating toast.
class AppNotification {
  /// Displays a generic Pixel Android-style toast pill.
  static void show(
    BuildContext context,
    String message, {
    ScaffoldMessengerState? messenger,
    Duration duration = const Duration(seconds: 2),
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
        margin: const EdgeInsets.symmetric(horizontal: 32.0, vertical: 18.0),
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
  }) {
    show(context, message, messenger: messenger, duration: duration);
  }

  /// Alias for error confirmations matching generic Pixel toast.
  static void showError(
    BuildContext context,
    String message, {
    ScaffoldMessengerState? messenger,
    String? subtitle,
    Duration duration = const Duration(seconds: 3),
  }) {
    show(context, message, messenger: messenger, duration: duration);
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
  }) {
    show(context, message, messenger: messenger, duration: duration);
  }
}
