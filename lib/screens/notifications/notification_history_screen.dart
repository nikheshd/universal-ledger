import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/notifications/notifications_bloc.dart';
import '../../blocs/notifications/notifications_event.dart';
import '../../blocs/notifications/notifications_state.dart';
import '../../models/notification_models.dart';
import '../../theme/app_theme.dart';
import '../../utils/app_haptics.dart';
import '../../utils/slide_page_route.dart';
import '../settings/notification_settings_screen.dart';

/// Full-screen notification history with All / Unread / Read filters,
/// quick access to Notification Settings, and Clear All action.
class NotificationHistoryScreen extends StatelessWidget {
  const NotificationHistoryScreen({super.key});

  Future<void> _confirmClearAll(BuildContext context) async {
    final colorScheme = Theme.of(context).colorScheme;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Clear all notifications?'),
          content: const Text(
            'This will remove all notification history entries from Vidha.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: colorScheme.error,
                foregroundColor: colorScheme.onError,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Clear All'),
            ),
          ],
        );
      },
    );

    if (confirmed == true && context.mounted) {
      context
          .read<NotificationsBloc>()
          .add(const ClearAllNotificationsRequested());
    }
  }

  String _formatTimestamp(BuildContext context, DateTime timestamp) {
    final localizations = MaterialLocalizations.of(context);
    final dateStr = localizations.formatMediumDate(timestamp);
    final timeStr = localizations.formatTimeOfDay(
      TimeOfDay.fromDateTime(timestamp),
    );
    return '$dateStr • $timeStr';
  }

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).extension<AppStyles>() ?? const AppStyles();
    final colorScheme = Theme.of(context).colorScheme;

    return BlocBuilder<NotificationsBloc, NotificationsState>(
      builder: (context, state) {
        final items = state.filteredHistory;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Notifications'),
            centerTitle: false,
            backgroundColor: colorScheme.surface.withValues(alpha: 0),
            elevation: 0,
            scrolledUnderElevation: 0,
            actionsPadding: EdgeInsets.only(right: styles.spacingMedium),
            actions: [
              IconButton(
                key: const Key('notifications_clear_all_button'),
                icon: const Icon(Icons.delete_sweep_outlined),
                tooltip: 'Clear all notifications',
                onPressed: state.history.isEmpty
                    ? null
                    : () {
                        AppHaptics.tap();
                        _confirmClearAll(context);
                      },
              ),
              IconButton(
                key: const Key('notifications_settings_button'),
                icon: const Icon(Icons.settings_outlined),
                tooltip: 'Notification settings',
                onPressed: () {
                  AppHaptics.tap();
                  Navigator.of(context).push(
                    SlidePageRoute(
                      child: const NotificationSettingsScreen(),
                    ),
                  );
                },
              ),
            ],
          ),
          body: Column(
            children: [
              Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: styles.spacingMedium,
                  vertical: styles.spacingSmall,
                ),
                child: Row(
                  children: [
                    _FilterChipItem(
                      key: const Key('notifications_filter_all'),
                      label: 'All',
                      selected: state.activeFilter == NotificationHistoryFilter.all,
                      onSelected: () {
                        context.read<NotificationsBloc>().add(
                              const SetNotificationHistoryFilterRequested(
                                NotificationHistoryFilter.all,
                              ),
                            );
                      },
                    ),
                    SizedBox(width: styles.spacingSmall),
                    _FilterChipItem(
                      key: const Key('notifications_filter_unread'),
                      label: state.unreadCount > 0
                          ? 'Unread (${state.unreadCount})'
                          : 'Unread',
                      selected:
                          state.activeFilter == NotificationHistoryFilter.unread,
                      onSelected: () {
                        context.read<NotificationsBloc>().add(
                              const SetNotificationHistoryFilterRequested(
                                NotificationHistoryFilter.unread,
                              ),
                            );
                      },
                    ),
                    SizedBox(width: styles.spacingSmall),
                    _FilterChipItem(
                      key: const Key('notifications_filter_read'),
                      label: 'Read',
                      selected:
                          state.activeFilter == NotificationHistoryFilter.read,
                      onSelected: () {
                        context.read<NotificationsBloc>().add(
                              const SetNotificationHistoryFilterRequested(
                                NotificationHistoryFilter.read,
                              ),
                            );
                      },
                    ),
                  ],
                ),
              ),
              Expanded(
                child: items.isEmpty
                    ? _buildEmptyState(context, state.activeFilter)
                    : ListView.separated(
                        padding: EdgeInsets.symmetric(
                          horizontal: styles.spacingMedium,
                          vertical: styles.spacingSmall,
                        ),
                        itemCount: items.length,
                        separatorBuilder: (_, _) =>
                            SizedBox(height: styles.spacingSmall),
                        itemBuilder: (context, index) {
                          final item = items[index];
                          return _NotificationHistoryCard(
                            item: item,
                            formattedTime:
                                _formatTimestamp(context, item.timestamp),
                            onTap: () {
                              final bloc = context.read<NotificationsBloc>();
                              if (!item.isRead) {
                                bloc.add(MarkNotificationReadRequested(item.id));
                              }
                              if (item.payload ==
                                      NotificationChannels.eodPayload ||
                                  item.payload ==
                                      NotificationChannels.dueLogsPayload) {
                                bloc.add(NotificationTappedEvent(item.payload));
                                Navigator.of(context).pop();
                              }
                            },
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildEmptyState(
    BuildContext context,
    NotificationHistoryFilter filter,
  ) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final styles = Theme.of(context).extension<AppStyles>() ?? const AppStyles();

    final String message;
    switch (filter) {
      case NotificationHistoryFilter.all:
        message = 'No notifications yet';
      case NotificationHistoryFilter.unread:
        message = 'No unread notifications';
      case NotificationHistoryFilter.read:
        message = 'No read notifications';
    }

    return Center(
      child: Padding(
        padding: EdgeInsets.all(styles.spacingLarge),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.notifications_none_rounded,
              size: 48,
              color: colorScheme.onSurfaceVariant,
            ),
            SizedBox(height: styles.spacingSmall),
            Text(
              message,
              style: textTheme.titleMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterChipItem extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onSelected;

  const _FilterChipItem({
    super.key,
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onSelected(),
    );
  }
}

class _NotificationHistoryCard extends StatelessWidget {
  final NotificationHistoryItem item;
  final String formattedTime;
  final VoidCallback onTap;

  const _NotificationHistoryCard({
    required this.item,
    required this.formattedTime,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).extension<AppStyles>() ?? const AppStyles();
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Card(
      margin: EdgeInsets.zero,
      color: item.isRead
          ? colorScheme.surfaceContainerLow
          : colorScheme.surfaceContainerHigh,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(styles.radiusMedium),
        side: BorderSide(
          color: item.isRead
              ? colorScheme.outlineVariant.withValues(alpha: 0.4)
              : colorScheme.primary.withValues(alpha: 0.35),
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(styles.radiusMedium),
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.all(styles.spacingMedium),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Icon(
                  item.isRead
                      ? Icons.notifications_none_rounded
                      : Icons.notifications_active_rounded,
                  size: 20,
                  color: item.isRead
                      ? colorScheme.onSurfaceVariant
                      : colorScheme.primary,
                ),
              ),
              SizedBox(width: styles.spacingSmall),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            item.title,
                            style: textTheme.titleSmall?.copyWith(
                              fontWeight: item.isRead
                                  ? FontWeight.w500
                                  : FontWeight.w700,
                              color: colorScheme.onSurface,
                            ),
                          ),
                        ),
                        if (!item.isRead)
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: colorScheme.primary,
                              shape: BoxShape.circle,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      item.body,
                      style: textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      formattedTime,
                      style: textTheme.labelSmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
