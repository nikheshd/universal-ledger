import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/notifications/notifications_bloc.dart';
import '../../blocs/notifications/notifications_event.dart';
import '../../blocs/notifications/notifications_state.dart';
import '../../models/notification_models.dart';
import '../../theme/app_theme.dart';
import '../../utils/app_haptics.dart';
import '../../widgets/info_tooltip_icon.dart';

/// Settings screen for configuring Vidha notifications and syncing with Android channels.
class NotificationSettingsScreen extends StatelessWidget {
  const NotificationSettingsScreen({super.key});

  Future<void> _pickEodTime(
    BuildContext context,
    TimeOfDay initialTime,
  ) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: initialTime,
    );
    if (picked != null && context.mounted) {
      context.read<NotificationsBloc>().add(UpdateEodTimeRequested(picked));
    }
  }

  Future<void> _pickDueLogsTime(
    BuildContext context,
    TimeOfDay initialTime,
  ) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: initialTime,
    );
    if (picked != null && context.mounted) {
      context
          .read<NotificationsBloc>()
          .add(UpdateDueLogsTimeRequested(picked));
    }
  }

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).extension<AppStyles>() ?? const AppStyles();
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return BlocBuilder<NotificationsBloc, NotificationsState>(
      builder: (context, state) {
        final bloc = context.read<NotificationsBloc>();
        final formattedTime =
            MaterialLocalizations.of(context).formatTimeOfDay(state.eodTime);
        final formattedDueLogsTime =
            MaterialLocalizations.of(context).formatTimeOfDay(state.dueLogsTime);

        return Scaffold(
          appBar: AppBar(
            title: const Text('Notifications'),
            centerTitle: false,
            backgroundColor: colorScheme.surface.withValues(alpha: 0),
            elevation: 0,
            scrolledUnderElevation: 0,
          ),
          body: ListView(
            padding: EdgeInsets.symmetric(
              horizontal: styles.spacingMedium,
              vertical: styles.spacingSmall,
            ),
            children: [
              if (!state.osPermissionGranted) ...[
                Card(
                  margin: EdgeInsets.zero,
                  color: colorScheme.errorContainer,
                  shape: RoundedRectangleBorder(
                    borderRadius:
                        BorderRadius.circular(styles.radiusMedium),
                  ),
                  child: Padding(
                    padding: EdgeInsets.all(styles.spacingMedium),
                    child: Row(
                      children: [
                        Icon(
                          Icons.notifications_off_outlined,
                          color: colorScheme.onErrorContainer,
                        ),
                        SizedBox(width: styles.spacingSmall),
                        Expanded(
                          child: Text(
                            'Notifications are blocked in Android Settings.',
                            style: textTheme.bodyMedium?.copyWith(
                              color: colorScheme.onErrorContainer,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: () {
                            bloc.add(
                              const OpenAppNotificationSettingsRequested(),
                            );
                          },
                          child: Text(
                            'Settings',
                            style: TextStyle(
                              color: colorScheme.onErrorContainer,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SizedBox(height: styles.spacingMedium),
              ],
              Card(
                margin: EdgeInsets.zero,
                color: colorScheme.surfaceContainerLow,
                shape: RoundedRectangleBorder(
                  borderRadius:
                      BorderRadius.circular(styles.radiusMedium),
                  side: BorderSide(
                    color: colorScheme.outlineVariant.withValues(alpha: 0.4),
                  ),
                ),
                child: Column(
                  children: [
                    SwitchListTile(
                      key: const Key('notif_eod_toggle'),
                      title: Row(
                        children: [
                          Flexible(
                            child: Text(
                              NotificationChannels.eodReminder.channelName,
                              style: textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          const InfoTooltipIcon(
                            title: 'End of Day Reminder',
                            message:
                                'Sends a daily reminder to log your day. Syncs with Android System Settings—if disabled there, toggling on opens Android channel settings.',
                          ),
                        ],
                      ),
                      subtitle: !state.eodOsChannelEnabled
                          ? Text(
                              'Disabled in Android Settings',
                              style: textTheme.bodySmall?.copyWith(
                                color: colorScheme.error,
                              ),
                            )
                          : null,
                      value: state.isEodEffectivelyEnabled,
                      onChanged: (enabled) {
                        AppHaptics.selection();
                        bloc.add(ToggleEodReminderRequested(enabled));
                      },
                    ),
                    Divider(
                      height: 1,
                      color: colorScheme.outlineVariant.withValues(alpha: 0.4),
                    ),
                    ListTile(
                      key: const Key('notif_eod_time_tile'),
                      enabled: state.isEodEffectivelyEnabled,
                      leading: const Icon(Icons.schedule_rounded),
                      title: const Row(
                        children: [
                          Flexible(child: Text('Reminder Time')),
                          SizedBox(width: 6),
                          InfoTooltipIcon(
                            title: 'Reminder Time',
                            message:
                                'Daily time when the End of Day reminder is scheduled.',
                          ),
                        ],
                      ),
                      trailing: Text(
                        formattedTime,
                        style: textTheme.titleSmall?.copyWith(
                          color: state.isEodEffectivelyEnabled
                              ? colorScheme.primary
                              : colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      onTap: state.isEodEffectivelyEnabled
                          ? () => _pickEodTime(context, state.eodTime)
                          : null,
                    ),
                  ],
                ),
              ),
              SizedBox(height: styles.spacingMedium),
              Card(
                margin: EdgeInsets.zero,
                color: colorScheme.surfaceContainerLow,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(styles.radiusMedium),
                  side: BorderSide(
                    color: colorScheme.outlineVariant.withValues(alpha: 0.4),
                  ),
                ),
                child: Column(
                  children: [
                    SwitchListTile(
                      key: const Key('notif_due_logs_toggle'),
                      title: Row(
                        children: [
                          Flexible(
                            child: Text(
                              NotificationChannels.dueLogs.channelName,
                              style: textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          const InfoTooltipIcon(
                            title: 'Due Logs',
                            message:
                                'Checks in the background at the start of your day and notifies you if planned or scheduled logs are due. Syncs with Android System Settings.',
                          ),
                        ],
                      ),
                      subtitle: !state.dueLogsOsChannelEnabled
                          ? Text(
                              'Disabled in Android Settings',
                              style: textTheme.bodySmall?.copyWith(
                                color: colorScheme.error,
                              ),
                            )
                          : null,
                      value: state.isDueLogsEffectivelyEnabled,
                      onChanged: (enabled) {
                        AppHaptics.selection();
                        bloc.add(ToggleDueLogsRequested(enabled));
                      },
                    ),
                    Divider(
                      height: 1,
                      color: colorScheme.outlineVariant.withValues(alpha: 0.4),
                    ),
                    ListTile(
                      key: const Key('notif_due_logs_time_tile'),
                      enabled: state.isDueLogsEffectivelyEnabled,
                      leading: const Icon(Icons.wb_sunny_outlined),
                      title: const Row(
                        children: [
                          Flexible(child: Text('Start of Day Check')),
                          SizedBox(width: 6),
                          InfoTooltipIcon(
                            title: 'Start of Day Check',
                            message:
                                'Approximate time after which Vidha checks for due logs in the background.',
                          ),
                        ],
                      ),
                      trailing: Text(
                        formattedDueLogsTime,
                        style: textTheme.titleSmall?.copyWith(
                          color: state.isDueLogsEffectivelyEnabled
                              ? colorScheme.primary
                              : colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      onTap: state.isDueLogsEffectivelyEnabled
                          ? () => _pickDueLogsTime(context, state.dueLogsTime)
                          : null,
                    ),
                  ],
                ),
              ),
              SizedBox(height: styles.spacingMedium),
              Card(
                margin: EdgeInsets.zero,
                color: colorScheme.surfaceContainerLow,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(styles.radiusMedium),
                  side: BorderSide(
                    color: colorScheme.outlineVariant.withValues(alpha: 0.4),
                  ),
                ),
                child: SwitchListTile(
                  key: const Key('notif_announcements_toggle'),
                  title: Row(
                    children: [
                      Flexible(
                        child: Text(
                          NotificationChannels.announcements.channelName,
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      const InfoTooltipIcon(
                        title: 'Updates & Tips',
                        message:
                            'Receive app updates, feature highlights, greetings, and tips. Syncs with Android System Settings—if disabled there, toggling on opens Android channel settings.',
                      ),
                    ],
                  ),
                  subtitle: !state.announcementsOsChannelEnabled
                      ? Text(
                          'Disabled in Android Settings',
                          style: textTheme.bodySmall?.copyWith(
                            color: colorScheme.error,
                          ),
                        )
                      : null,
                  value: state.isAnnouncementsEffectivelyEnabled,
                  onChanged: (enabled) {
                    AppHaptics.selection();
                    bloc.add(ToggleAnnouncementsRequested(enabled));
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
