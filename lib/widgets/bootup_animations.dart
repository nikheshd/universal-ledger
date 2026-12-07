import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

/// Shared duration for all Home bootup animations so every eligible card
/// finishes in the exact same time window once triggered.
const Duration kBootupAnimationDuration = Duration(seconds: 1);

/// Coordinates one-shot bootup animation triggers across Home sections per refresh epoch.
///
/// Tracks which `(epoch, sectionId)` pairs have already started so switching tabs
/// or scrolling back up does not replay animations, while pull-to-refresh bumps
/// [epoch] to re-enable animations cleanly.
class BootupAnimationCoordinator {
  int epoch;
  final Set<String> _triggeredKeys = {};

  BootupAnimationCoordinator({this.epoch = 0});

  bool hasTriggered(String sectionId) => _triggeredKeys.contains('$epoch:$sectionId');

  void markTriggered(String sectionId) {
    _triggeredKeys.add('$epoch:$sectionId');
  }

  void bumpEpoch() {
    epoch++;
    _triggeredKeys.clear();
  }
}

/// Wraps an eligible Home card to trigger its 900ms bootup animation once per
/// [bootupEpoch] when the card becomes visible in the viewport.
class BootupAnimatedCard extends StatefulWidget {
  /// In widget tests, bootup animations settle immediately by default so existing
  /// tests stay deterministic unless explicitly opted in.
  static bool debugForceEnableInTests = false;

  final String sectionId;
  final int bootupEpoch;
  final BootupAnimationCoordinator? coordinator;
  final ScrollController? scrollController;
  final bool enabled;
  final bool dataReady;
  final Widget Function(BuildContext context, double progress) builder;

  const BootupAnimatedCard({
    super.key,
    required this.sectionId,
    required this.bootupEpoch,
    this.coordinator,
    this.scrollController,
    required this.enabled,
    required this.dataReady,
    required this.builder,
  });

  @override
  State<BootupAnimatedCard> createState() => _BootupAnimatedCardState();
}

class _BootupAnimatedCardState extends State<BootupAnimatedCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _curved;
  bool _hasCompletedLocally = false;
  int _activeEpoch = -1;

  bool get _isAutomatedTest =>
      WidgetsBinding.instance.runtimeType.toString().contains('Test') &&
      !BootupAnimatedCard.debugForceEnableInTests;

  @override
  void initState() {
    super.initState();
    _activeEpoch = widget.bootupEpoch;
    _controller = AnimationController(
      vsync: this,
      duration: kBootupAnimationDuration,
    );
    _curved = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        setState(() {
          _hasCompletedLocally = true;
        });
      }
    });

    widget.scrollController?.addListener(_onScroll);

    final alreadyTriggered =
        widget.coordinator?.hasTriggered(widget.sectionId) ?? false;
    if (!widget.enabled || _isAutomatedTest || alreadyTriggered) {
      _controller.value = 1.0;
      _hasCompletedLocally = true;
    } else {
      _scheduleVisibilityCheck();
    }
  }

  @override
  void didUpdateWidget(covariant BootupAnimatedCard oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.scrollController != widget.scrollController) {
      oldWidget.scrollController?.removeListener(_onScroll);
      widget.scrollController?.addListener(_onScroll);
    }

    if (!widget.enabled || _isAutomatedTest) {
      _controller.stop();
      _controller.value = 1.0;
      _hasCompletedLocally = true;
      return;
    }

    if (widget.bootupEpoch != _activeEpoch) {
      _activeEpoch = widget.bootupEpoch;
      _hasCompletedLocally = false;
      _controller.reset();
      _scheduleVisibilityCheck();
      return;
    }

    if ((!oldWidget.dataReady && widget.dataReady) ||
        (!oldWidget.enabled && widget.enabled) ||
        (!_hasCompletedLocally &&
            !_controller.isAnimating &&
            widget.dataReady &&
            widget.enabled)) {
      _scheduleVisibilityCheck();
    }
  }

  @override
  void dispose() {
    widget.scrollController?.removeListener(_onScroll);
    _controller.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!mounted || _hasCompletedLocally || _controller.isAnimating) return;
    _checkVisibilityAndStart();
  }

  void _scheduleVisibilityCheck() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _checkVisibilityAndStart();
      }
    });
  }

  void _checkVisibilityAndStart() {
    if (!mounted || !widget.enabled || _isAutomatedTest) return;
    if (!widget.dataReady || _hasCompletedLocally || _controller.isAnimating) {
      return;
    }
    if (widget.coordinator?.hasTriggered(widget.sectionId) ?? false) {
      _controller.value = 1.0;
      _hasCompletedLocally = true;
      return;
    }

    if (_isVisibleInViewport()) {
      widget.coordinator?.markTriggered(widget.sectionId);
      _controller.forward(from: 0.0);
    }
  }

  bool _isVisibleInViewport() {
    final renderObject = context.findRenderObject();
    if (renderObject is! RenderBox || !renderObject.hasSize || !renderObject.attached) {
      return false;
    }

    final size = renderObject.size;
    if (size.height <= 0 || size.width <= 0) return false;

    final topLeft = renderObject.localToGlobal(Offset.zero);
    final bottomRight = renderObject.localToGlobal(Offset(size.width, size.height));
    final cardRect = Rect.fromPoints(topLeft, bottomRight);

    final mq = MediaQuery.maybeOf(context);
    final screenSize = mq?.size ?? const Size(800, 1200);
    final screenRect = Rect.fromLTWH(0, 0, screenSize.width, screenSize.height);

    Rect viewportRect = screenRect;
    final RenderObject? viewport = RenderAbstractViewport.maybeOf(renderObject);
    if (viewport is RenderBox && viewport.hasSize && viewport.attached) {
      final vTopLeft = viewport.localToGlobal(Offset.zero);
      final vBottomRight = viewport.localToGlobal(
        Offset(viewport.size.width, viewport.size.height),
      );
      viewportRect = Rect.fromPoints(vTopLeft, vBottomRight).intersect(screenRect);
    }

    final intersection = cardRect.intersect(viewportRect);
    return !intersection.isEmpty && intersection.height > 12.0;
  }

  @override
  Widget build(BuildContext context) {
    final bool settled =
        !widget.enabled || _isAutomatedTest || _hasCompletedLocally;

    return AnimatedBuilder(
      animation: _curved,
      builder: (context, _) {
        final progress = settled ? 1.0 : _curved.value.clamp(0.0, 1.0);
        return widget.builder(context, progress);
      },
    );
  }
}

/// Smooth odometer/count-up integer counter driven by an external animation [progress] (`0.0..1.0`).
class OdometerCountText extends StatelessWidget {
  final int target;
  final double progress;
  final TextStyle? style;
  final Key? textKey;

  const OdometerCountText({
    super.key,
    required this.target,
    required this.progress,
    this.style,
    this.textKey,
  });

  @override
  Widget build(BuildContext context) {
    if (progress >= 1.0 || target <= 0) {
      return Text(
        '$target',
        key: textKey,
        style: style,
      );
    }

    final stepCount = math.min(target, 9);
    final rawStep = (progress * stepCount).clamp(0.0, stepCount.toDouble());
    final lowerIdx = rawStep.floor().clamp(0, stepCount);
    final upperIdx = (lowerIdx + 1).clamp(0, stepCount);
    final frac = (rawStep - lowerIdx).clamp(0.0, 1.0);
    final lower = (target * (lowerIdx / stepCount)).round().clamp(0, target);
    final upper = (target * (upperIdx / stepCount)).round().clamp(0, target);
    final fontSize = style?.fontSize ?? 24.0;
    final lineHeight = fontSize * 1.25;

    return ClipRect(
      child: SizedBox(
        height: lineHeight,
        child: Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.hardEdge,
          children: [
            // Invisible sizer so width smoothly fits final digits without jitter
            Opacity(
              opacity: 0.0,
              child: Text('$target', style: style),
            ),
            if (lower == upper || frac <= 0.001)
              Text(
                '$lower',
                key: textKey,
                style: style,
              )
            else ...[
              Transform.translate(
                offset: Offset(0, -frac * lineHeight),
                child: Opacity(
                  opacity: (1.0 - frac).clamp(0.0, 1.0),
                  child: Text('$lower', style: style),
                ),
              ),
              Transform.translate(
                offset: Offset(0, (1.0 - frac) * lineHeight),
                child: Opacity(
                  opacity: frac.clamp(0.0, 1.0),
                  child: Text(
                    '$upper',
                    key: textKey,
                    style: style,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Computes a subtle, deterministic shuffled heatmap intensity level during bootup
/// animation, settling gently across cells onto each cell's true [actualLevel] by `1.0`.
int resolveShuffledHeatmapLevel({
  required int cellIndex,
  required int actualLevel,
  required int totalCells,
  required double progress,
  int seed = 1,
}) {
  if (progress >= 1.0) return actualLevel;
  final safeTotal = math.max(1, totalCells);
  // Gently stagger cell settlement across [0.40, 0.85]
  final cellHash = (cellIndex * 37 + seed * 13) % safeTotal;
  final settleAt = 0.40 + 0.45 * (cellHash / safeTotal);
  if (progress >= settleAt) return actualLevel;

  // Slow, subtle 3-step low-intensity shimmer (0..2) instead of rapid full-range flashing
  final step = (progress * 3).floor();
  return (cellIndex * 7 + step + seed) % 3;
}
