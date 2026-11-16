import 'package:flutter/material.dart';

/// A custom page route that creates a smooth, fast zoom/expansion transition.
///
/// Simulates a card expanding out from the screen center to fill the whole screen,
/// with fluid scaling (0.88 -> 1.0) and rapid fade-in using [Curves.fastOutSlowIn].
class CardExpansionPageRoute<T> extends PageRouteBuilder<T> {
  final Widget child;

  CardExpansionPageRoute({
    required this.child,
    super.settings,
  }) : super(
          pageBuilder: (context, animation, secondaryAnimation) => child,
          transitionDuration: const Duration(milliseconds: 350),
          reverseTransitionDuration: const Duration(milliseconds: 300),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            final curvedAnimation = CurvedAnimation(
              parent: animation,
              curve: Curves.fastOutSlowIn,
              reverseCurve: Curves.easeInCubic,
            );

            final scaleAnimation = Tween<double>(
              begin: 0.88,
              end: 1.0,
            ).animate(curvedAnimation);

            final fadeAnimation = Tween<double>(
              begin: 0.0,
              end: 1.0,
            ).animate(
              CurvedAnimation(
                parent: animation,
                curve: const Interval(0.0, 0.75, curve: Curves.easeOut),
                reverseCurve: const Interval(0.25, 1.0, curve: Curves.easeIn),
              ),
            );

            return ScaleTransition(
              scale: scaleAnimation,
              child: FadeTransition(
                opacity: fadeAnimation,
                child: child,
              ),
            );
          },
        );
}
