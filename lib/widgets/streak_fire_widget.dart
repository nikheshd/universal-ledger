import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lottie/lottie.dart';

import '../blocs/preferences/preferences_bloc.dart';
import '../services/preferences/preferences_service.dart';

/// Enum representing the tier of streak intensity.
enum StreakHeatLevel {
  none,
  low,
  medium,
  high,
}

/// Animated Lottie fire flame widget representing the user's active streak.
///
/// Features:
/// - Three customizable streak tiers: Low, Medium, and High heat.
/// - Dynamic Lottie vector animations (Calm Flame, Fire, Soguk Seri Atesi) at 2x size.
/// - The base of the animation is anchored to the baseline/bottom of the count next to it.
/// - Sizing of surrounding UI elements is preserved without distortion or resizing.
/// - Static fallback to the original flame icon when animation is disabled or streak is 0.
/// - Gracefully stops animations in automated tests to prevent pumpAndSettle timeouts.
class StreakFireWidget extends StatelessWidget {
  final int streak;
  final bool? animate;
  final double? bootupProgress;
  final double size;
  final int? mediumThreshold;
  final int? highThreshold;
  final String? lowAnimation;
  final String? mediumAnimation;
  final String? highAnimation;

  const StreakFireWidget({
    super.key,
    required this.streak,
    this.animate,
    this.bootupProgress,
    this.size = 44.0,
    this.mediumThreshold,
    this.highThreshold,
    this.lowAnimation,
    this.mediumAnimation,
    this.highAnimation,
  });

  bool get _isTest =>
      WidgetsBinding.instance.runtimeType.toString().contains('Test');

  @override
  Widget build(BuildContext context) {
    if (streak <= 0) {
      return const SizedBox(
        key: Key('streak_fire_zero'),
        width: 24.0,
        height: 24.0,
      );
    }

    // Resolve user preferences from PreferencesBloc if available
    PreferencesState? prefsState;
    try {
      prefsState = context.watch<PreferencesBloc>().state;
    } catch (_) {}

    final effectiveAnimate = animate ?? prefsState?.animateStreakFire ?? true;
    final isAnimating = effectiveAnimate && !_isTest;

    // When streak animation is disabled (or in automated test environments),
    // return the exact static flame icon, shifted slightly higher as requested.
    if (!isAnimating) {
      return Container(
        key: const Key('streak_fire_static'),
        alignment: Alignment.bottomCenter,
        child: Transform.translate(
          offset: const Offset(0, -3.5),
          child: const Text(
            '🔥',
            style: TextStyle(
              fontSize: 22.0,
              height: 1.1,
            ),
          ),
        ),
      );
    }

    final effectiveMedium = mediumThreshold ??
        prefsState?.streakMediumThreshold ??
        PreferencesService.defaultStreakMediumThreshold;
    final effectiveHigh = highThreshold ??
        prefsState?.streakHighThreshold ??
        PreferencesService.defaultStreakHighThreshold;

    final effectiveLowAnim = lowAnimation ??
        prefsState?.streakLowAnimation ??
        PreferencesService.defaultStreakLowAnimation;
    final effectiveMediumAnim = mediumAnimation ??
        prefsState?.streakMediumAnimation ??
        PreferencesService.defaultStreakMediumAnimation;
    final effectiveHighAnim = highAnimation ??
        prefsState?.streakHighAnimation ??
        PreferencesService.defaultStreakHighAnimation;

    final StreakHeatLevel heatLevel;
    final String chosenAnimation;

    // Customization knobs for size and positioning:
    // - [tierBaseSize]: Base width & height of the Lottie flame.
    // - [tierRightMargin]: Horizontal gap between the flame animation and the streak number text.
    // - [tierOffset]: Fine-tuned alignment (Offset(x, y)).
    //     Positive y moves flame DOWN, negative y moves flame UP.
    //     Positive x moves flame RIGHT, negative x moves flame LEFT.
    final double tierBaseSize;
    final double tierRightMargin;
    final Offset tierOffset;

    if (streak < effectiveMedium) {
      heatLevel = StreakHeatLevel.low;
      chosenAnimation = effectiveLowAnim;
      // Low flame (Calm Flame): slightly larger for optical balance, moved slightly down
      tierBaseSize = 50.0;
      tierRightMargin = 0.0;
      tierOffset = const Offset(0, 2.5);
    } else if (streak < effectiveHigh) {
      heatLevel = StreakHeatLevel.medium;
      chosenAnimation = effectiveMediumAnim;
      // Medium flame (Fire): dedicated right gap so it doesn't crowd the count text
      tierBaseSize = 48.0;
      tierRightMargin = 6.0;
      tierOffset = Offset.zero;
    } else {
      heatLevel = StreakHeatLevel.high;
      chosenAnimation = effectiveHighAnim;
      // High flame (Soguk Seri Atesi): bigger size, extra gap to count, moved slightly down
      tierBaseSize = 60.0;
      tierRightMargin = 6.0;
      tierOffset = const Offset(0, 2.5);
    }

    final assetPath = PreferencesService.getStreakAnimationAssetPath(chosenAnimation);
    // Scale proportionally if a non-default custom size is passed
    final effectiveSize = size == 44.0 ? tierBaseSize : tierBaseSize * (size / 44.0);

    // Render per-tier sized Lottie flame anchored to the bottom/base of the count next to it,
    // scaling smoothly during bootup so the fire grows larger as streak counts up.
    final growthScale = bootupProgress != null && bootupProgress! < 1.0
        ? (0.45 + 0.55 * bootupProgress!.clamp(0.0, 1.0))
        : 1.0;

    return Container(
      key: Key('streak_fire_${heatLevel.name}'),
      width: 24.0,
      height: 24.0,
      margin: EdgeInsets.only(right: tierRightMargin),
      alignment: Alignment.bottomCenter,
      child: Transform.scale(
        scale: growthScale,
        alignment: Alignment.bottomCenter,
        child: OverflowBox(
          alignment: Alignment.bottomCenter,
          minWidth: 0,
          minHeight: 0,
          maxWidth: effectiveSize,
          maxHeight: effectiveSize,
          child: Transform.translate(
            offset: tierOffset,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 240),
              switchInCurve: Curves.easeOutBack,
              transitionBuilder: (child, anim) => FadeTransition(
                opacity: anim,
                child: ScaleTransition(
                  scale: Tween<double>(begin: 0.78, end: 1.0).animate(anim),
                  alignment: Alignment.bottomCenter,
                  child: child,
                ),
              ),
              child: Lottie.asset(
                assetPath,
                key: ValueKey(assetPath),
                width: effectiveSize,
                height: effectiveSize,
                fit: BoxFit.contain,
                animate: true,
                repeat: true,
                errorBuilder: (context, error, stackTrace) {
                  return Transform.translate(
                    offset: const Offset(0, -3.5),
                    child: const Text(
                      '🔥',
                      style: TextStyle(
                        fontSize: 22.0,
                        height: 1.1,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
