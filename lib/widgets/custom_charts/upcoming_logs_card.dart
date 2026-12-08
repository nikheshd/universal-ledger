import 'package:flutter/material.dart';

import '../../models/goal_models.dart';
import '../../utils/custom_dashboard_calculator.dart';

/// Compact Upcoming, Due Today, and Overdue scheduled logs view (no units).
class UpcomingLogsCardBody extends StatelessWidget {
  final UpcomingLogsData data;
  final Color accentColor;
  final bool isCountFormula;
  final bool isHalfWidth;
  final DateTime? nowOverride;
  final ValueChanged<UpcomingLogItem>? onItemTap;
  final VoidCallback? onStepBack;
  final VoidCallback? onStepForward;

  const UpcomingLogsCardBody({
    super.key,
    required this.data,
    required this.accentColor,
    this.isCountFormula = false,
    this.isHalfWidth = false,
    this.nowOverride,
    this.onItemTap,
    this.onStepBack,
    this.onStepForward,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (data.period != null &&
            (onStepBack != null || onStepForward != null)) ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                key: const Key('upcoming_prev_period'),
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 26, minHeight: 26),
                icon: Icon(
                  Icons.chevron_left_rounded,
                  size: 18,
                  color: data.canGoBack
                      ? cs.onSurfaceVariant
                      : cs.outlineVariant.withValues(alpha: 0.4),
                ),
                onPressed: data.canGoBack ? onStepBack : null,
              ),
              Text(
                data.periodLabel,
                style: theme.textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: cs.onSurface,
                ),
              ),
              IconButton(
                key: const Key('upcoming_next_period'),
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 26, minHeight: 26),
                icon: Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: cs.onSurfaceVariant,
                ),
                onPressed: onStepForward,
              ),
            ],
          ),
          const SizedBox(height: 2),
        ],
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  GoalMetricDefinition.formatNumber(data.totalValue),
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: cs.onSurface,
                    fontSize: isHalfWidth ? 22 : 20,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                '${data.totalCount} ${data.totalCount == 1 ? 'item' : 'items'}',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: cs.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Wrap(
          spacing: 5,
          runSpacing: 4,
          children: [
            if (data.overdueCount > 0)
              _statusPill(
                context,
                label: isHalfWidth
                    ? '${data.overdueCount} overdue'
                    : 'Overdue: ${GoalMetricDefinition.formatNumber(data.overdueTotal)} (${data.overdueCount})',
                color: cs.error,
              ),
            if (data.dueTodayCount > 0)
              _statusPill(
                context,
                label: isHalfWidth
                    ? '${data.dueTodayCount} today'
                    : 'Today: ${GoalMetricDefinition.formatNumber(data.dueTodayTotal)} (${data.dueTodayCount})',
                color: cs.primary,
              ),
            if (data.scheduledCount > 0)
              _statusPill(
                context,
                label: isHalfWidth
                    ? '${data.scheduledCount} soon'
                    : 'Scheduled: ${GoalMetricDefinition.formatNumber(data.scheduledTotal)} (${data.scheduledCount})',
                color: accentColor,
              ),
          ],
        ),
      ],
    );
  }

  Widget _statusPill(
    BuildContext context, {
    required String label,
    required Color color,
  }) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(
        label,
        style: theme.textTheme.labelSmall?.copyWith(
          color: color,
          fontWeight: FontWeight.w700,
          fontSize: 10,
        ),
      ),
    );
  }
}
