import 'package:flutter/material.dart';

import '../../database/database.dart';
import '../../models/goal_models.dart';
import '../../theme/app_theme.dart';
import '../../utils/goal_evaluator.dart';

/// Segmented block progress bar for small `COUNT` goals (`target <= 7`),
/// paired with a compact single-row `M Tu W Th F Sa Su` day indicator strip
/// for weekly goals.
class SegmentedCountProgress extends StatelessWidget {
  final Goal goal;
  final int currentCount;
  final int targetCount;
  final GoalPeriodWindow? currentWindow;
  final List<Log> logsInWindow;
  final int firstDayOfWeek;
  final Color accentColor;
  final double animationProgress;
  final DateTime? nowOverride;

  const SegmentedCountProgress({
    super.key,
    required this.goal,
    required this.currentCount,
    required this.targetCount,
    required this.currentWindow,
    required this.logsInWindow,
    this.firstDayOfWeek = DateTime.monday,
    required this.accentColor,
    this.animationProgress = 1.0,
    this.nowOverride,
  });

  static const List<String> _weekdayLetters = [
    'M',
    'Tu',
    'W',
    'Th',
    'F',
    'Sa',
    'Su',
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final styles = theme.extension<AppStyles>() ?? const AppStyles();
    final safeTarget = targetCount.clamp(1, 7);
    final filledCount = currentCount.clamp(0, safeTarget);
    final freq = GoalFrequency.fromString(goal.frequency);
    final showWeeklyStrip =
        freq == GoalFrequency.weekly && currentWindow != null;
    final now = nowOverride ?? DateTime.now();

    // Determine which weekdays (1..7) have at least one matching log.
    final activeWeekdays = <int>{};
    if (showWeeklyStrip) {
      final filtered = GoalEvaluator.filterLogsForGoal(
        allLogs: logsInWindow,
        goal: goal,
        windowStart: currentWindow!.start,
        windowEnd: currentWindow!.end,
      ).filteredLogs;
      for (final log in filtered) {
        activeWeekdays.add(log.logTime.weekday);
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            for (var i = 0; i < safeTarget; i++) ...[
              if (i > 0) const SizedBox(width: 5),
              Expanded(
                child: _buildSegmentBlock(
                  context,
                  index: i,
                  total: safeTarget,
                  isFilled: i < filledCount,
                  trackColor: cs.surfaceContainerHighest.withValues(alpha: 0.45),
                  fillColor: accentColor,
                ),
              ),
            ],
          ],
        ),
        if (showWeeklyStrip) ...[
          SizedBox(height: styles.spacingSmall),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (var offset = 0; offset < 7; offset++)
                _buildCompactDayCircle(
                  context,
                  weekday: ((firstDayOfWeek - 1 + offset) % 7) + 1,
                  isToday:
                      (((firstDayOfWeek - 1 + offset) % 7) + 1) == now.weekday &&
                          currentWindow!.isCurrent,
                  activeWeekdays: activeWeekdays,
                  accentColor: accentColor,
                ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildSegmentBlock(
    BuildContext context, {
    required int index,
    required int total,
    required bool isFilled,
    required Color trackColor,
    required Color fillColor,
  }) {
    // Stagger each block's fill across the bootup animation [0..1].
    final stepStart = (index / total) * 0.65;
    const stepSpan = 0.35;
    final localT =
        ((animationProgress - stepStart) / stepSpan).clamp(0.0, 1.0);
    final effectiveFill = isFilled ? localT : 0.0;

    return Container(
      height: 10,
      decoration: BoxDecoration(
        color: trackColor,
        borderRadius: BorderRadius.circular(5),
      ),
      clipBehavior: Clip.antiAlias,
      child: FractionallySizedBox(
        alignment: Alignment.centerLeft,
        widthFactor: effectiveFill,
        child: Container(
          decoration: BoxDecoration(
            color: fillColor,
            borderRadius: BorderRadius.circular(5),
          ),
        ),
      ),
    );
  }

  Widget _buildCompactDayCircle(
    BuildContext context, {
    required int weekday,
    required bool isToday,
    required Set<int> activeWeekdays,
    required Color accentColor,
  }) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final hasLog = activeWeekdays.contains(weekday);
    final label = _weekdayLetters[weekday - 1];
    final todayRingColor = cs.tertiary;

    return Container(
      width: 26,
      height: 26,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: hasLog
            ? accentColor
            : cs.surfaceContainerHighest.withValues(alpha: 0.25),
        border: isToday
            ? Border.all(
                color: todayRingColor,
                width: 2.0,
              )
            : null,
      ),
      child: Text(
        label,
        style: theme.textTheme.labelSmall?.copyWith(
          fontSize: 10,
          height: 1.0,
          color: hasLog
              ? cs.onPrimary
              : (isToday ? todayRingColor : cs.onSurfaceVariant),
          fontWeight: (hasLog || isToday) ? FontWeight.w700 : FontWeight.w500,
        ),
      ),
    );
  }
}
