import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Modern floating notification / toast utility that adheres to the Material 3
/// dark theme and [AppStyles] of Universal Ledger.
class AppNotification {
  /// Shows a modern floating success toast.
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
    _show(
      context,
      message: message,
      messenger: messenger,
      subtitle: subtitle,
      iconWidget: iconWidget,
      icon: icon ?? Icons.check_circle_rounded,
      accentColor: accentColor,
      duration: duration,
      isError: false,
    );
  }

  /// Shows a modern floating error toast.
  static void showError(
    BuildContext context,
    String message, {
    ScaffoldMessengerState? messenger,
    String? subtitle,
    Duration duration = const Duration(seconds: 3),
  }) {
    _show(
      context,
      message: message,
      messenger: messenger,
      subtitle: subtitle,
      icon: Icons.error_outline_rounded,
      duration: duration,
      isError: true,
    );
  }

  /// Shows a modern floating informational toast.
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
    _show(
      context,
      message: message,
      messenger: messenger,
      subtitle: subtitle,
      iconWidget: iconWidget,
      icon: icon ?? Icons.info_outline_rounded,
      accentColor: accentColor,
      duration: duration,
      isError: false,
    );
  }

  static void _show(
    BuildContext context, {
    required String message,
    ScaffoldMessengerState? messenger,
    String? subtitle,
    Widget? iconWidget,
    IconData? icon,
    Color? accentColor,
    required Duration duration,
    required bool isError,
  }) {
    final effectiveMessenger = messenger ?? ScaffoldMessenger.maybeOf(context);
    if (effectiveMessenger == null) return;

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final styles = theme.extension<AppStyles>();

    final effectiveAccent = isError
        ? colorScheme.error
        : (accentColor ?? colorScheme.primary);

    effectiveMessenger.hideCurrentSnackBar();
    effectiveMessenger.showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: Colors.transparent,
        elevation: 0,
        margin: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
        padding: EdgeInsets.zero,
        duration: duration,
        content: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
          decoration: BoxDecoration(
            color: colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(styles?.radiusSmall ?? 16.0),
            border: Border.all(
              color: isError
                  ? colorScheme.error.withValues(alpha: 0.7)
                  : effectiveAccent.withValues(alpha: 0.35),
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.35),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: isError
                      ? colorScheme.error.withValues(alpha: 0.16)
                      : effectiveAccent.withValues(alpha: 0.16),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: iconWidget ??
                      Icon(
                        icon ?? Icons.check_rounded,
                        color: isError ? colorScheme.error : effectiveAccent,
                        size: 20,
                      ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      message,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: isError ? colorScheme.error : colorScheme.onSurface,
                      ),
                    ),
                    if (subtitle != null && subtitle.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
