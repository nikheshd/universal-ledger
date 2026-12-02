import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/settings/settings_bloc.dart';
import '../../services/backup/local_backup_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/app_haptics.dart';
import '../../widgets/app_notification.dart';

/// Full page dedicated to local database storage footprint, backup export,
/// and safe restoration.
class DataStorageSettingsScreen extends StatefulWidget {
  final Future<String?> Function()? pickFileOverride;
  final Future<String?> Function({required String defaultFileName})? savePickerOverride;

  const DataStorageSettingsScreen({
    super.key,
    this.pickFileOverride,
    this.savePickerOverride,
  });

  @override
  State<DataStorageSettingsScreen> createState() => _DataStorageSettingsScreenState();
}

class _DataStorageSettingsScreenState extends State<DataStorageSettingsScreen> {
  @override
  void initState() {
    super.initState();
    _triggerStorageMetricsRefresh();
  }

  void _triggerStorageMetricsRefresh() {
    try {
      context.read<SettingsBloc>().add(const LoadSettingsRequested());
    } catch (_) {}
  }

  Future<void> _refreshStorageMetrics() async {
    try {
      final bloc = context.read<SettingsBloc>();
      bloc.add(const LoadSettingsRequested());
      try {
        await bloc.stream
            .firstWhere((s) => !s.isLoadingStats)
            .timeout(const Duration(seconds: 3));
      } catch (_) {}
    } catch (_) {}
  }

  void _showRestoreConfirmationModal(BuildContext context, LocalBackupMetadata metadata) {
    final styles = Theme.of(context).extension<AppStyles>() ?? const AppStyles();
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      enableDrag: false,
      useSafeArea: true,
      backgroundColor: colorScheme.surfaceContainerHigh,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(styles.radiusMedium),
        ),
      ),
      builder: (bottomSheetContext) {
        return SafeArea(
          child: Padding(
            padding: EdgeInsets.all(styles.spacingMedium),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.settings_backup_restore_rounded,
                      color: colorScheme.primary,
                      size: styles.iconSizeLarge,
                    ),
                    SizedBox(width: styles.spacingSmall),
                    Expanded(
                      child: Text(
                        'Restore Database?',
                        style: textTheme.titleLarge?.copyWith(
                          color: colorScheme.onSurface,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: styles.spacingSmall),
                Text(
                  'Restoring will replace the current local database with this backup file.',
                  style: textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                SizedBox(height: styles.spacingMedium),

                // Backup inspection statistics card
                Container(
                  padding: EdgeInsets.all(styles.spacingMedium),
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(styles.radiusSmall),
                  ),
                  child: Column(
                    children: [
                      _buildModalStatRow(
                        context,
                        icon: Icons.folder_copy_outlined,
                        label: 'Categories',
                        value: '${metadata.templateCount}',
                      ),
                      SizedBox(height: styles.spacingSmall),
                      _buildModalStatRow(
                        context,
                        icon: Icons.history,
                        label: 'Logs Recorded',
                        value: '${metadata.logCount}',
                      ),
                      SizedBox(height: styles.spacingSmall),
                      _buildModalStatRow(
                        context,
                        icon: Icons.label_outline,
                        label: 'Tags',
                        value: '${metadata.tagCount}',
                      ),
                      SizedBox(height: styles.spacingSmall),
                      _buildModalStatRow(
                        context,
                        icon: Icons.repeat,
                        label: 'Repetitive Schedules',
                        value: '${metadata.repetitiveLogCount}',
                      ),
                      Divider(color: colorScheme.outlineVariant, height: styles.spacingLarge),
                      _buildModalStatRow(
                        context,
                        icon: Icons.insert_drive_file_outlined,
                        label: 'File Size',
                        value: metadata.formattedSize,
                      ),
                      SizedBox(height: styles.spacingSmall),
                      _buildModalStatRow(
                        context,
                        icon: Icons.calendar_today_outlined,
                        label: 'Modified',
                        value: _formatDate(metadata.modifiedAt),
                      ),
                    ],
                  ),
                ),

                SizedBox(height: styles.spacingMedium),

                // Safety guarantee notice
                Container(
                  padding: EdgeInsets.all(styles.spacingSmall),
                  decoration: BoxDecoration(
                    color: colorScheme.primaryContainer.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(styles.radiusSmall),
                    border: Border.all(color: colorScheme.primary.withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.shield_outlined, color: colorScheme.primary, size: 20),
                      SizedBox(width: styles.spacingSmall),
                      Expanded(
                        child: Text(
                          'Safety net: A pre-restore rollback backup will be automatically saved before overwriting.',
                          style: textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurface,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                SizedBox(height: styles.spacingLarge),

                // Action buttons
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          context.read<SettingsBloc>().add(const ClearStagedRestoreRequested());
                          Navigator.of(bottomSheetContext).pop();
                        },
                        style: OutlinedButton.styleFrom(
                          padding: EdgeInsets.symmetric(vertical: styles.spacingSmall),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(styles.radiusSmall),
                          ),
                        ),
                        child: const Text('Cancel'),
                      ),
                    ),
                    SizedBox(width: styles.spacingMedium),
                    Expanded(
                      child: ElevatedButton.icon(
                        icon: const Icon(Icons.check_circle_outline),
                        label: const Text('Confirm & Restore'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: colorScheme.primary,
                          foregroundColor: colorScheme.onPrimary,
                          padding: EdgeInsets.symmetric(vertical: styles.spacingSmall),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(styles.radiusSmall),
                          ),
                        ),
                        onPressed: () {
                          Navigator.of(bottomSheetContext).pop();
                          context.read<SettingsBloc>().add(
                                ConfirmRestoreBackupRequested(
                                  sourceFilePath: metadata.filePath,
                                ),
                              );
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildModalStatRow(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String value,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Row(
      children: [
        Icon(icon, size: 18, color: colorScheme.onSurfaceVariant),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        Text(
          value,
          style: textTheme.titleSmall?.copyWith(
            color: colorScheme.onSurface,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  String _formatDate(DateTime dt) {
    final y = dt.year;
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    final h = dt.hour.toString().padLeft(2, '0');
    final min = dt.minute.toString().padLeft(2, '0');
    return '$y-$m-$d $h:$min';
  }

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).extension<AppStyles>() ?? const AppStyles();
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return BlocConsumer<SettingsBloc, SettingsState>(
      listenWhen: (previous, current) =>
          previous.feedbackMessage != current.feedbackMessage ||
          previous.stagedBackup != current.stagedBackup,
      listener: (context, state) {
        if (state.feedbackMessage != null) {
          if (state.isError) {
            AppNotification.showError(context, state.feedbackMessage!);
          } else {
            AppNotification.showSuccess(context, state.feedbackMessage!);
          }
          context.read<SettingsBloc>().add(const ClearSettingsFeedbackRequested());
        }

        if (state.stagedBackup != null) {
          _showRestoreConfirmationModal(context, state.stagedBackup!);
        }
      },
      builder: (context, state) {
        return Scaffold(
          appBar: AppBar(
            title: const Text('Data & Storage'),
            centerTitle: false,
            backgroundColor: Colors.transparent,
            elevation: 0,
            scrolledUnderElevation: 0,
          ),
          body: RefreshIndicator(
            onRefresh: () async {
              AppHaptics.tap();
              await _refreshStorageMetrics();
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.symmetric(
                horizontal: styles.spacingMedium,
                vertical: styles.spacingSmall,
              ),
              children: [
                // Database Metrics Card
                _buildDatabaseMetricsCard(context, state),
                SizedBox(height: styles.spacingMedium),

                // Export Tile
                _buildActionTile(
                  context,
                  icon: Icons.upload_file_rounded,
                  title: 'Export Local Backup',
                  subtitle: 'Save a timestamped SQLite snapshot to your device or share it.',
                  isLoading: state.isExporting,
                  onTap: () {
                    context.read<SettingsBloc>().add(
                          ExportBackupRequested(
                            savePickerOverride: widget.savePickerOverride,
                          ),
                        );
                  },
                ),
                SizedBox(height: styles.spacingSmall),

                // Restore Tile
                _buildActionTile(
                  context,
                  icon: Icons.settings_backup_restore_rounded,
                  title: 'Restore from Backup',
                  subtitle: 'Restore categories, logs, and tags from a previously saved .sqlite file.',
                  isLoading: state.isRestoring,
                  onTap: () {
                    context.read<SettingsBloc>().add(
                          SelectBackupFileForRestoreRequested(
                            pickFileOverride: widget.pickFileOverride,
                          ),
                        );
                  },
                ),
              SizedBox(height: styles.spacingMedium),

              // Clear All Data Tile (Danger Zone)
              _buildDangerActionTile(
                context,
                icon: Icons.delete_forever_rounded,
                title: 'Clear All Data',
                subtitle: 'Wipe all local categories, logs, and tags from this device.',
                isLoading: state.isClearing,
                onTap: () => _showClearAllDataConfirmationDialog(context),
              ),
              SizedBox(height: styles.spacingMedium),

              // Storage Info Callout
              Container(
                padding: EdgeInsets.all(styles.spacingMedium),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(styles.radiusSmall),
                  border: Border.all(
                    color: colorScheme.outlineVariant.withValues(alpha: 0.4),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.info_outline_rounded,
                      size: 20,
                      color: colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Your database is stored in standard SQLite format. Backups are completely portable and can be transferred across devices at any time.',
                        style: textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: styles.spacingLarge),
            ],
          ),
        ),
        );
      },
    );
  }

  Widget _buildDatabaseMetricsCard(BuildContext context, SettingsState state) {
    final styles = Theme.of(context).extension<AppStyles>() ?? const AppStyles();
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final stats = state.stats;

    return Card(
      child: Padding(
        padding: EdgeInsets.all(styles.spacingMedium),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.pie_chart_outline_rounded, color: colorScheme.primary, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Storage Footprint',
                    style: textTheme.titleSmall?.copyWith(
                      color: colorScheme.onSurface,
                      fontWeight: FontWeight.bold,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                if (state.isLoadingStats)
                  const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                else
                  Text(
                    stats?.formattedSize ?? '—',
                    style: textTheme.titleSmall?.copyWith(
                      color: colorScheme.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _buildMetricCol(context, 'Categories', '${stats?.templateCount ?? 0}'),
                ),
                Expanded(
                  child: _buildMetricCol(context, 'Logs', '${stats?.logCount ?? 0}'),
                ),
                Expanded(
                  child: _buildMetricCol(context, 'Tags', '${stats?.tagCount ?? 0}'),
                ),
                Expanded(
                  child: _buildMetricCol(context, 'Schedules', '${stats?.scheduledLogCount ?? 0}'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricCol(BuildContext context, String label, String value) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: textTheme.titleMedium?.copyWith(
            color: colorScheme.onSurface,
            fontWeight: FontWeight.bold,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: textTheme.bodySmall?.copyWith(
            color: colorScheme.onSurfaceVariant,
            fontSize: 11,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _buildActionTile(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required bool isLoading,
    required VoidCallback onTap,
  }) {
    final styles = Theme.of(context).extension<AppStyles>() ?? const AppStyles();
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(styles.radiusMedium),
        onTap: isLoading ? null : onTap,
        child: Padding(
          padding: EdgeInsets.all(styles.spacingMedium),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: colorScheme.primaryContainer.withValues(alpha: 0.4),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: colorScheme.primary, size: styles.iconSizeMedium),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: textTheme.titleSmall?.copyWith(
                        color: colorScheme.onSurface,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (isLoading)
                const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              else
                Icon(
                  Icons.chevron_right_rounded,
                  color: colorScheme.onSurfaceVariant,
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showClearAllDataConfirmationDialog(BuildContext context) async {
    final styles = Theme.of(context).extension<AppStyles>() ?? const AppStyles();
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) {
        return AlertDialog(
          icon: Icon(
            Icons.warning_amber_rounded,
            color: colorScheme.error,
            size: 32,
          ),
          title: Text(
            'Clear All Local Data?',
            textAlign: TextAlign.center,
            style: textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: colorScheme.onSurface,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Are you sure you want to permanently delete all local categories, logs, tags, and repetitive schedules from this device?',
                style: textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colorScheme.primaryContainer.withValues(alpha: 0.25),
                  borderRadius: BorderRadius.circular(styles.radiusSmall),
                  border: Border.all(
                    color: colorScheme.primary.withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.cloud_done_outlined,
                      color: colorScheme.primary,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Cloud backups on Google Drive and your exported backup files will remain safe and unaffected.',
                        style: textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurface,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              key: const Key('cancel_clear_all_data_button'),
              onPressed: () => Navigator.of(dialogCtx).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              key: const Key('confirm_clear_all_data_button'),
              style: FilledButton.styleFrom(
                backgroundColor: colorScheme.error,
                foregroundColor: colorScheme.onError,
              ),
              onPressed: () => Navigator.of(dialogCtx).pop(true),
              child: const Text('Clear All Data'),
            ),
          ],
        );
      },
    );

    if (confirmed == true && context.mounted) {
      context.read<SettingsBloc>().add(const ClearAllDataRequested());
    }
  }

  Widget _buildDangerActionTile(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required bool isLoading,
    required VoidCallback onTap,
  }) {
    final styles = Theme.of(context).extension<AppStyles>() ?? const AppStyles();
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Card(
      key: const Key('clear_all_data_tile'),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(styles.radiusMedium),
        side: BorderSide(
          color: colorScheme.error.withValues(alpha: 0.35),
          width: 1,
        ),
      ),
      color: colorScheme.errorContainer.withValues(alpha: 0.12),
      child: InkWell(
        borderRadius: BorderRadius.circular(styles.radiusMedium),
        onTap: isLoading ? null : onTap,
        child: Padding(
          padding: EdgeInsets.all(styles.spacingMedium),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: colorScheme.errorContainer.withValues(alpha: 0.4),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: colorScheme.error, size: styles.iconSizeMedium),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: textTheme.titleSmall?.copyWith(
                        color: colorScheme.error,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (isLoading)
                SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: colorScheme.error,
                  ),
                )
              else
                Icon(
                  Icons.chevron_right_rounded,
                  color: colorScheme.error.withValues(alpha: 0.7),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
