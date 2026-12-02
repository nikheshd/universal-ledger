import 'dart:async';

import 'package:flutter/material.dart';
import 'package:universal_ledger/services/logging/app_logger.dart';
import 'package:universal_ledger/utils/app_haptics.dart';

/// Semantic category of an in-app toast notification.
enum ToastType {
  /// Confirmation for created logs, saved edits, or completed actions.
  success,

  /// Confirmation for deleted or removed items.
  delete,

  /// Validation warning or operation failure.
  error,

  /// Neutral informational or clipboard feedback.
  info,
}

/// Central Vidha floating toast displayed just below screen center with custom
/// transition animation, semantic leading icon, and instant dismiss on interaction.
class AppNotification {
  static const String _tag = 'AppNotification';

  /// Asset path for the Vidha checkmark icon used in completion/success toasts.
  static const String vidhaTickAsset = 'assets/logo/vidha_tick.png';

  /// Default bottom margin kept for API compatibility with existing callers.
  static const double defaultBottomMargin = 96.0;

  /// Global toggle whether toast messages should be shown across the app.
  static bool showToasts = true;

  /// Global ScaffoldMessengerKey kept for backwards compatibility and fallback overlay lookup.
  static final GlobalKey<ScaffoldMessengerState> messengerKey =
      GlobalKey<ScaffoldMessengerState>();

  static OverlayEntry? _activeEntry;

  /// Immediately dismisses any active toast.
  static void dismiss() {
    _removeActiveEntry();
    messengerKey.currentState?.clearSnackBars();
  }

  static void _removeActiveEntry() {
    final entry = _activeEntry;
    _activeEntry = null;
    if (entry != null) {
      try {
        entry.remove();
      } catch (_) {}
    }
  }

  /// Displays a floating toast card just below the vertical center of the screen.
  static void show(
    BuildContext context,
    String message, {
    ScaffoldMessengerState? messenger,
    ToastType? type,
    IconData? icon,
    Widget? iconWidget,
    Duration duration = const Duration(milliseconds: 2200),
    double bottomMargin = defaultBottomMargin,
  }) {
    final resolvedType = type ?? _inferToastType(message);
    _triggerHapticForType(resolvedType);

    if (!showToasts) return;

    final overlay = _resolveOverlay(context, messenger: messenger);
    if (overlay == null) {
      AppLogger.warn(_tag, 'No Overlay available to display toast');
      return;
    }

    // Instantly clear any previously showing toast before inserting the new one.
    _removeActiveEntry();

    final resolvedIcon = iconWidget ?? _buildLeadingIcon(resolvedType, icon);

    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (overlayContext) => _VidhaToastOverlay(
        message: message,
        type: resolvedType,
        leadingIcon: resolvedIcon,
        duration: duration,
        onFinished: () {
          if (_activeEntry == entry) {
            _activeEntry = null;
          }
          if (entry.mounted) {
            entry.remove();
          }
        },
      ),
    );

    _activeEntry = entry;
    overlay.insert(entry);
  }

  /// Displays a success toast using the Vidha checkmark by default.
  static void showSuccess(
    BuildContext context,
    String message, {
    ScaffoldMessengerState? messenger,
    String? subtitle,
    Widget? iconWidget,
    IconData? icon,
    Color? accentColor,
    Duration duration = const Duration(milliseconds: 2200),
    double bottomMargin = defaultBottomMargin,
  }) {
    show(
      context,
      message,
      messenger: messenger,
      type: ToastType.success,
      icon: icon,
      iconWidget: iconWidget,
      duration: duration,
      bottomMargin: bottomMargin,
    );
  }

  /// Displays an error toast with an error icon.
  static void showError(
    BuildContext context,
    String message, {
    ScaffoldMessengerState? messenger,
    String? subtitle,
    Duration duration = const Duration(milliseconds: 2600),
    double bottomMargin = defaultBottomMargin,
  }) {
    show(
      context,
      message,
      messenger: messenger,
      type: ToastType.error,
      duration: duration,
      bottomMargin: bottomMargin,
    );
  }

  /// Displays an informational toast.
  static void showInfo(
    BuildContext context,
    String message, {
    ScaffoldMessengerState? messenger,
    String? subtitle,
    Widget? iconWidget,
    IconData? icon,
    Color? accentColor,
    Duration duration = const Duration(milliseconds: 2200),
    double bottomMargin = defaultBottomMargin,
  }) {
    show(
      context,
      message,
      messenger: messenger,
      type: ToastType.info,
      icon: icon,
      iconWidget: iconWidget,
      duration: duration,
      bottomMargin: bottomMargin,
    );
  }

  static OverlayState? _resolveOverlay(
    BuildContext context, {
    ScaffoldMessengerState? messenger,
  }) {
    if (context.mounted) {
      final overlay = Overlay.maybeOf(context, rootOverlay: true);
      if (overlay != null) return overlay;
    }

    if (messenger != null && messenger.mounted) {
      final overlay = Overlay.maybeOf(messenger.context, rootOverlay: true);
      if (overlay != null) return overlay;
    }

    final messengerContext = messengerKey.currentContext;
    if (messengerContext != null && messengerContext.mounted) {
      return Overlay.maybeOf(messengerContext, rootOverlay: true);
    }

    return null;
  }

  static void _triggerHapticForType(ToastType type) {
    switch (type) {
      case ToastType.success:
        AppHaptics.confirm();
      case ToastType.delete:
      case ToastType.error:
        AppHaptics.heavy();
      case ToastType.info:
        AppHaptics.selection();
    }
  }

  static ToastType _inferToastType(String message) {
    final lower = message.toLowerCase();
    if (lower.contains('deleted') ||
        lower.contains('delete ') ||
        lower.contains('removed')) {
      return ToastType.delete;
    }
    if (lower.contains('error') ||
        lower.contains('failed') ||
        lower.contains('required') ||
        lower.contains('please ') ||
        lower.contains('invalid') ||
        lower.contains('cannot') ||
        lower.contains('unable') ||
        lower.contains('empty') ||
        lower.contains('no allowed') ||
        lower.contains('no period')) {
      return ToastType.error;
    }
    if (lower.contains('copied') ||
        lower.contains('pasted') ||
        lower.contains('paused') ||
        lower.contains('cancelled') ||
        lower.contains('canceled')) {
      return ToastType.info;
    }
    return ToastType.success;
  }

  static Widget? _buildLeadingIcon(ToastType type, IconData? explicitIcon) {
    if (explicitIcon != null) {
      return _ThemedToastIcon(icon: explicitIcon, type: type);
    }
    switch (type) {
      case ToastType.success:
        return const _VidhaTickIcon();
      case ToastType.delete:
        return const _ThemedToastIcon(
          icon: Icons.delete_outline_rounded,
          type: ToastType.delete,
        );
      case ToastType.error:
        return const _ThemedToastIcon(
          icon: Icons.error_outline_rounded,
          type: ToastType.error,
        );
      case ToastType.info:
        return null; // Resolved dynamically from message or defaults to info icon.
    }
  }
}

class _VidhaTickIcon extends StatelessWidget {
  const _VidhaTickIcon();

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      AppNotification.vidhaTickAsset,
      width: 22,
      height: 22,
      fit: BoxFit.contain,
    );
  }
}

class _ThemedToastIcon extends StatelessWidget {
  final IconData icon;
  final ToastType type;

  const _ThemedToastIcon({
    required this.icon,
    required this.type,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final color = switch (type) {
      ToastType.delete || ToastType.error => colorScheme.error,
      ToastType.success || ToastType.info => colorScheme.primary,
    };

    return Icon(icon, size: 22, color: color);
  }
}

class _VidhaToastOverlay extends StatefulWidget {
  final String message;
  final ToastType type;
  final Widget? leadingIcon;
  final Duration duration;
  final VoidCallback onFinished;

  const _VidhaToastOverlay({
    required this.message,
    required this.type,
    required this.leadingIcon,
    required this.duration,
    required this.onFinished,
  });

  @override
  State<_VidhaToastOverlay> createState() => _VidhaToastOverlayState();
}

class _VidhaToastOverlayState extends State<_VidhaToastOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fadeAnimation;
  late final Animation<double> _scaleAnimation;
  late final Animation<Offset> _slideAnimation;
  Timer? _autoDismissTimer;
  bool _isClosing = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 260),
      reverseDuration: const Duration(milliseconds: 180),
    );

    _fadeAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOut,
      reverseCurve: Curves.easeIn,
    );

    _scaleAnimation = Tween<double>(begin: 0.88, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeOutBack,
        reverseCurve: Curves.easeIn,
      ),
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.16),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeIn,
      ),
    );

    _controller.forward();
    _autoDismissTimer = Timer(widget.duration, _startExitAnimation);
  }

  Future<void> _startExitAnimation() async {
    if (!mounted || _isClosing) return;
    _isClosing = true;
    await _controller.reverse();
    if (mounted) {
      widget.onFinished();
    }
  }

  @override
  void dispose() {
    _autoDismissTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  IconData _resolveInfoIcon(String message) {
    final lower = message.toLowerCase();
    if (lower.contains('copied') || lower.contains('pasted')) {
      return Icons.content_copy_rounded;
    }
    if (lower.contains('paused')) {
      return Icons.pause_circle_outline_rounded;
    }
    if (lower.contains('cancelled') || lower.contains('canceled')) {
      return Icons.cancel_outlined;
    }
    return Icons.info_outline_rounded;
  }

  Color _badgeBackground(ColorScheme colorScheme) {
    return switch (widget.type) {
      ToastType.delete || ToastType.error =>
        colorScheme.error.withValues(alpha: 0.14),
      ToastType.success || ToastType.info =>
        colorScheme.primary.withValues(alpha: 0.12),
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final effectiveLeading = widget.leadingIcon ??
        _ThemedToastIcon(
          icon: _resolveInfoIcon(widget.message),
          type: widget.type,
        );

    return Positioned.fill(
      child: IgnorePointer(
        child: SafeArea(
          child: Align(
            // Positioned at 75% from top (25% from bottom) so it sits comfortably
            // below center while staying clear of bottom bars and FABs.
            alignment: const Alignment(0, 0.5),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0),
              child: FadeTransition(
                opacity: _fadeAnimation,
                child: SlideTransition(
                  position: _slideAnimation,
                  child: ScaleTransition(
                    scale: _scaleAnimation,
                    child: Material(
                      type: MaterialType.transparency,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          minHeight: 52.0,
                          maxWidth: 420.0,
                        ),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18.0,
                            vertical: 13.0,
                          ),
                          decoration: BoxDecoration(
                            color: colorScheme.surfaceContainerHigh,
                            borderRadius: BorderRadius.circular(18.0),
                            border: Border.all(
                              color: colorScheme.outlineVariant
                                  .withValues(alpha: 0.55),
                              width: 1.0,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: colorScheme.shadow.withValues(alpha: 0.22),
                                blurRadius: 20.0,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 34.0,
                                height: 34.0,
                                decoration: BoxDecoration(
                                  color: _badgeBackground(colorScheme),
                                  borderRadius: BorderRadius.circular(10.0),
                                ),
                                alignment: Alignment.center,
                                child: effectiveLeading,
                              ),
                              const SizedBox(width: 12.0),
                              Flexible(
                                child: Text(
                                  widget.message,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: colorScheme.onSurface,
                                    fontSize: 15.0,
                                    fontWeight: FontWeight.w600,
                                    height: 1.25,
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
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
            ),
          ),
        ),
      ),
    );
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
  State<GlobalToastDismissWrapper> createState() =>
      _GlobalToastDismissWrapperState();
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
