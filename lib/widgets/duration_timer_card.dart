import 'dart:async';

import 'package:flutter/material.dart';

import '../utils/app_haptics.dart';
import '../utils/duration_utils.dart';

/// Controller allowing a parent screen to inspect or pause [DurationTimerCard].
class DurationTimerController {
  _DurationTimerCardState? _state;

  /// Whether the timer is currently ticking.
  bool get isRunning => _state?._isRunning ?? false;

  /// Total elapsed seconds including any active running segment.
  int get elapsedSeconds => _state?._currentElapsedSeconds() ?? 0;

  /// Whether the timer has ever been started, resumed, or reset during this session.
  bool get hasInteracted => _state?._hasInteracted ?? false;

  /// Whether the user has started or resumed the timer during this session.
  bool get hasStartedOrResumed => _state?._hasStartedOrResumed ?? false;

  /// Pauses the timer if it is currently running.
  void pause() => _state?._pause();
}

/// Full-width hero timer card for timing a Duration numeric field in `hh:mm:ss`
/// using wall-clock timestamps so elapsed time stays accurate if backgrounded.
class DurationTimerCard extends StatefulWidget {
  /// Name of the duration numeric field being timed (e.g. `"Duration"`).
  final String fieldLabel;

  /// Category accent color used for active highlights and primary button.
  final Color accentColor;

  /// Existing duration in minutes when editing a previous log (loads paused).
  final double? initialMinutes;

  /// Optional controller to inspect or pause the timer from the parent.
  final DurationTimerController? controller;

  /// Called whenever the floored whole-minute value changes (e.g. on tick, pause, reset).
  final ValueChanged<int> onFlooredMinutesChanged;

  /// Creates a [DurationTimerCard].
  const DurationTimerCard({
    super.key,
    required this.fieldLabel,
    required this.accentColor,
    this.initialMinutes,
    this.controller,
    required this.onFlooredMinutesChanged,
  });

  @override
  State<DurationTimerCard> createState() => _DurationTimerCardState();
}

class _DurationTimerCardState extends State<DurationTimerCard> {
  Timer? _uiTimer;
  DateTime? _startedAt;
  int _accumulatedSeconds = 0;
  bool _isRunning = false;
  bool _hasInteracted = false;
  bool _hasStartedOrResumed = false;
  int _lastReportedFlooredMinutes = -1;

  @override
  void initState() {
    super.initState();
    widget.controller?._state = this;
    final initial = widget.initialMinutes;
    if (initial != null && initial > 0) {
      _accumulatedSeconds = (initial * 60).round();
    }
    _lastReportedFlooredMinutes = _accumulatedSeconds ~/ 60;
  }

  @override
  void didUpdateWidget(covariant DurationTimerCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller?._state = null;
      widget.controller?._state = this;
    }
  }

  @override
  void dispose() {
    _uiTimer?.cancel();
    if (widget.controller?._state == this) {
      widget.controller?._state = null;
    }
    super.dispose();
  }

  int _currentElapsedSeconds() {
    if (!_isRunning || _startedAt == null) {
      return _accumulatedSeconds;
    }
    final delta = DateTime.now().difference(_startedAt!).inSeconds;
    return _accumulatedSeconds + (delta > 0 ? delta : 0);
  }

  void _notifyMinutesIfChanged() {
    final floored = _currentElapsedSeconds() ~/ 60;
    if (floored != _lastReportedFlooredMinutes) {
      _lastReportedFlooredMinutes = floored;
      widget.onFlooredMinutesChanged(floored);
    }
  }

  void _startOrResume() {
    if (_isRunning) return;
    AppHaptics.confirm();
    setState(() {
      _hasInteracted = true;
      _hasStartedOrResumed = true;
      _isRunning = true;
      _startedAt = DateTime.now();
    });
    _uiTimer?.cancel();
    _uiTimer = Timer.periodic(const Duration(milliseconds: 250), (_) {
      if (!mounted) return;
      setState(() {});
      _notifyMinutesIfChanged();
    });
  }

  void _pause() {
    if (!_isRunning) return;
    AppHaptics.tap();
    _accumulatedSeconds = _currentElapsedSeconds();
    _startedAt = null;
    _uiTimer?.cancel();
    _uiTimer = null;
    setState(() {
      _isRunning = false;
    });
    _notifyMinutesIfChanged();
  }

  void _reset() {
    AppHaptics.heavy();
    _uiTimer?.cancel();
    _uiTimer = null;
    setState(() {
      _hasInteracted = true;
      _isRunning = false;
      _startedAt = null;
      _accumulatedSeconds = 0;
    });
    _notifyMinutesIfChanged();
  }

  String _formatHms(int totalSeconds) {
    final hours = totalSeconds ~/ 3600;
    final minutes = (totalSeconds % 3600) ~/ 60;
    final seconds = totalSeconds % 60;
    return '${hours.toString().padLeft(2, '0')}:'
        '${minutes.toString().padLeft(2, '0')}:'
        '${seconds.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final elapsedSeconds = _currentElapsedSeconds();
    final flooredMinutes = elapsedSeconds ~/ 60;
    final hasExistingOrElapsed = elapsedSeconds > 0;

    final statusLabel = _isRunning
        ? 'Running'
        : (hasExistingOrElapsed ? 'Paused' : 'Ready');

    final foregroundOnAccent =
        ThemeData.estimateBrightnessForColor(widget.accentColor) == Brightness.dark
            ? colorScheme.surface
            : colorScheme.onPrimary;

    return Card(
      elevation: 0,
      color: colorScheme.surfaceContainerHigh,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: _isRunning
              ? widget.accentColor.withValues(alpha: 0.7)
              : colorScheme.outlineVariant.withValues(alpha: 0.45),
          width: _isRunning ? 1.5 : 1.0,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
        child: Column(
          children: [
            Row(
              children: [
                Icon(Icons.timer_outlined, size: 18, color: widget.accentColor),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    widget.fieldLabel,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: colorScheme.onSurface,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: _isRunning
                        ? widget.accentColor.withValues(alpha: 0.18)
                        : colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    statusLabel,
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: _isRunning
                          ? widget.accentColor
                          : colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              _formatHms(elapsedSeconds),
              key: const Key('duration_timer_readout'),
              style: theme.textTheme.displayMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: colorScheme.onSurface,
                letterSpacing: 1.5,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Logged duration: ${DurationUtils.formatMinutes(flooredMinutes.toDouble())}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: _isRunning
                      ? FilledButton.tonalIcon(
                          key: const Key('duration_timer_pause_button'),
                          onPressed: _pause,
                          icon: const Icon(Icons.pause_rounded),
                          label: const Text('Pause'),
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                        )
                      : FilledButton.icon(
                          key: const Key('duration_timer_start_button'),
                          onPressed: _startOrResume,
                          icon: const Icon(Icons.play_arrow_rounded),
                          label: Text(hasExistingOrElapsed ? 'Resume' : 'Start'),
                          style: FilledButton.styleFrom(
                            backgroundColor: widget.accentColor,
                            foregroundColor: foregroundOnAccent,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                        ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    key: const Key('duration_timer_reset_button'),
                    onPressed: elapsedSeconds > 0 || _isRunning ? _reset : null,
                    icon: const Icon(Icons.restart_alt_rounded, size: 18),
                    label: const Text('Reset'),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
