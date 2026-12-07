import 'package:flutter/material.dart';

import '../../models/goal_models.dart';
import '../../theme/app_theme.dart';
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

  String _relativeDueLabel(UpcomingLogItem item) {
    final now = nowOverride ?? DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final d = item.scheduledLog.scheduledDate;
    final targetDay = DateTime(d.year, d.month, d.day);
    final diffDays = targetDay.difference(today).inDays;
    if (diffDays < 0) return '${diffDays.abs()}d overdue';
    if (diffDays == 0) return 'Today';
    if (diffDays == 1) return 'Tomorrow';
    return 'In ${diffDays}d';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final styles = theme.extension<AppStyles>() ?? const AppStyles();

    final visibleItems =
        isHalfWidth ? const <UpcomingLogItem>[] : data.items.take(2).toList();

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
        if (!isHalfWidth && visibleItems.isNotEmpty) ...[
          const SizedBox(height: 6),
          for (int i = 0; i < visibleItems.length; i++) ...[
            if (i > 0) const SizedBox(height: 2),
            _buildRow(context, visibleItems[i], cs, theme, styles),
          ],
          if (data.items.length > visibleItems.length)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                '+${data.items.length - visibleItems.length} more',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: cs.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                  fontSize: 10.5,
                ),
              ),
            ),
        ],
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

  Widget _buildRow(
    BuildContext context,
    UpcomingLogItem item,
    ColorScheme cs,
    ThemeData theme,
    AppStyles styles,
  ) {
    final dueLabel = _relativeDueLabel(item);
    final dueColor = switch (item.status) {
      UpcomingLogStatus.overdue => cs.error,
      UpcomingLogStatus.dueToday => cs.primary,
      UpcomingLogStatus.scheduled => cs.onSurfaceVariant,
    };
    final title = item.scheduledLog.name?.trim().isNotEmpty == true
        ? item.scheduledLog.name!.trim()
        : (item.template?.name ?? 'Scheduled');
    final emoji = item.template?.icon;

    return InkWell(
      borderRadius: BorderRadius.circular(styles.radiusSmall),
      onTap: onItemTap != null ? () => onItemTap!(item) : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 2),
        child: Row(
          children: [
            if (emoji != null && emoji.isNotEmpty) ...[
              Text(emoji, style: const TextStyle(fontSize: 12)),
              const SizedBox(width: 5),
            ],
            Expanded(
              child: Text(
                title,
                style: theme.textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: cs.onSurface,
                  fontSize: 12,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 6),
            if (!isCountFormula && item.value > 0) ...[
              Text(
                GoalMetricDefinition.formatNumber(item.value),
                style: theme.textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: cs.onSurface,
                ),
              ),
              const SizedBox(width: 8),
            ],
            Text(
              dueLabel,
              style: theme.textTheme.labelSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: dueColor,
                fontSize: 10.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
