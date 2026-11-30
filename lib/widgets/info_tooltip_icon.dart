import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// An info circle icon that displays a hovering explanation card when tapped.
class InfoTooltipIcon extends StatefulWidget {
  /// The explanatory text shown inside the hovering card.
  final String message;

  /// Optional bold title shown above [message].
  final String? title;

  /// Icon size in logical pixels.
  final double size;

  /// Optional icon color; defaults to [ColorScheme.onSurfaceVariant].
  final Color? color;

  const InfoTooltipIcon({
    super.key,
    required this.message,
    this.title,
    this.size = 18,
    this.color,
  });

  @override
  State<InfoTooltipIcon> createState() => _InfoTooltipIconState();
}

class _InfoTooltipIconState extends State<InfoTooltipIcon> implements PopEntry {
  OverlayEntry? _overlayEntry;
  ModalRoute<dynamic>? _modalRoute;
  final ValueNotifier<bool> _canPopNotifier = ValueNotifier<bool>(true);

  @override
  ValueListenable<bool> get canPopNotifier => _canPopNotifier;

  @override
  void onPopInvoked(bool didPop) {
    if (!didPop && _overlayEntry != null) {
      _removeOverlay();
    }
  }

  @override
  void onPopInvokedWithResult(bool didPop, Object? result) {
    if (!didPop && _overlayEntry != null) {
      _removeOverlay();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (_modalRoute != route) {
      _modalRoute?.unregisterPopEntry(this);
      _modalRoute = route;
      _modalRoute?.registerPopEntry(this);
    }
  }

  @override
  void dispose() {
    _removeOverlay();
    _modalRoute?.unregisterPopEntry(this);
    _canPopNotifier.dispose();
    super.dispose();
  }

  void _removeOverlay() {
    _overlayEntry?.remove();
    _overlayEntry = null;
    if (!_canPopNotifier.value) {
      _canPopNotifier.value = true;
    }
  }

  void _toggleOverlay() {
    if (_overlayEntry != null) {
      _removeOverlay();
      return;
    }

    final renderBox = context.findRenderObject() as RenderBox?;
    if (renderBox == null || !renderBox.hasSize) return;

    final overlay = Overlay.of(context);
    final mediaQuery = MediaQuery.of(context);
    final screenSize = mediaQuery.size;
    final padding = mediaQuery.padding;

    final targetOffset = renderBox.localToGlobal(Offset.zero);
    final targetSize = renderBox.size;

    const double maxCardWidth = 280;
    const double horizontalMargin = 16;
    final double availableWidth = screenSize.width - (horizontalMargin * 2);
    final double cardWidth =
        availableWidth < maxCardWidth ? availableWidth : maxCardWidth;

    // Center horizontally around the icon, clamped to screen margins.
    double left =
        targetOffset.dx + (targetSize.width / 2) - (cardWidth / 2);
    left = left.clamp(
      horizontalMargin,
      (screenSize.width - cardWidth - horizontalMargin)
          .clamp(horizontalMargin, double.infinity),
    );

    // Prefer placing below the icon; flip above if near the bottom edge.
    final double spaceBelow =
        screenSize.height -
        padding.bottom -
        (targetOffset.dy + targetSize.height);
    final bool showAbove = spaceBelow < 160 && targetOffset.dy > 160;

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;

    _canPopNotifier.value = false;

    _overlayEntry = OverlayEntry(
      builder: (overlayContext) {
        return Stack(
          children: [
            Positioned.fill(
              child: Listener(
                behavior: HitTestBehavior.translucent,
                onPointerDown: (_) => _removeOverlay(),
                onPointerMove: (_) => _removeOverlay(),
                onPointerSignal: (_) => _removeOverlay(),
                child: const SizedBox.expand(),
              ),
            ),
            Positioned(
              left: left,
              top: showAbove
                  ? null
                  : targetOffset.dy + targetSize.height + 6,
              bottom: showAbove
                  ? screenSize.height - targetOffset.dy + 6
                  : null,
              width: cardWidth,
              child: Material(
                color: Colors.transparent,
                child: GestureDetector(
                  onTap: _removeOverlay,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: colorScheme.surfaceContainerHigh,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: colorScheme.outlineVariant,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: colorScheme.shadow.withValues(alpha: 0.18),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (widget.title != null) ...[
                          Text(
                            widget.title!,
                            style: textTheme.labelLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: colorScheme.onSurface,
                            ),
                          ),
                          const SizedBox(height: 4),
                        ],
                        Text(
                          widget.message,
                          style: textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );

    overlay.insert(_overlayEntry!);
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Semantics(
      label: widget.title ?? 'More info',
      button: true,
      child: InkWell(
        onTap: _toggleOverlay,
        borderRadius: BorderRadius.circular(999),
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: Icon(
            Icons.info_outline_rounded,
            size: widget.size,
            color: widget.color ?? colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}
