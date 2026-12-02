import 'package:flutter/services.dart';

/// Centralized, zero-latency tactile feedback vocabulary for Vidha.
///
/// All calls are fire-and-forget and throttled so rapid gestures, scrolling,
/// or back-to-back triggers never queue platform vibrator calls or cause lag.
class AppHaptics {
  AppHaptics._();

  /// Global toggle synced with the "Haptic Feedback" setting in Customize.
  static bool enabled = true;

  static const Duration _throttleWindow = Duration(milliseconds: 45);
  static DateTime? _lastFiredAt;

  static bool _shouldFire() {
    if (!enabled) return false;
    final now = DateTime.now();
    final last = _lastFiredAt;
    if (last != null && now.difference(last) < _throttleWindow) {
      return false;
    }
    _lastFiredAt = now;
    return true;
  }

  /// Crisp micro-tick for tab switches, toggles, filter chips, and pickers.
  static void selection() {
    if (!_shouldFire()) return;
    HapticFeedback.selectionClick().catchError((_) {});
  }

  /// Soft tap for cards, buttons, opening modals, search, and pull-to-refresh.
  static void tap() {
    if (!_shouldFire()) return;
    HapticFeedback.lightImpact().catchError((_) {});
  }

  /// Satisfying confirmation thud for log creation, saving, import/export, and completions.
  static void confirm() {
    if (!_shouldFire()) return;
    HapticFeedback.mediumImpact().catchError((_) {});
  }

  /// Distinct heavy pulse for deletions, destructive actions, errors, and long-press selection.
  static void heavy() {
    if (!_shouldFire()) return;
    HapticFeedback.heavyImpact().catchError((_) {});
  }
}
