import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/auth/auth_bloc.dart';
import '../../blocs/auth/auth_event.dart';
import '../../blocs/auth/auth_state.dart';
import '../../blocs/cloud_backup/cloud_backup_bloc.dart';
import '../../models/auth_user.dart';
import '../../models/drive_backup_file.dart';
import '../../services/backup/auto_backup_scheduler.dart';
import '../../theme/app_theme.dart';
import '../../utils/app_haptics.dart';
import '../../widgets/app_notification.dart';

/// Full page dedicated to Google Sign-In and Google Drive cloud backup.
class CloudSyncSettingsScreen extends StatefulWidget {
  const CloudSyncSettingsScreen({super.key});

  @override
  State<CloudSyncSettingsScreen> createState() => _CloudSyncSettingsScreenState();
}

class _CloudSyncSettingsScreenState extends State<CloudSyncSettingsScreen> {
  @override
  void initState() {
    super.initState();
    _triggerCloudBackupsRefresh();
  }

  void _triggerCloudBackupsRefresh() {
    try {
      final authBloc = context.read<AuthBloc>();
      final cloudBloc = context.read<CloudBackupBloc>();
      if (authBloc.state is Authenticated) {
        cloudBloc.add(const LoadCloudBackupsRequested());
      }
    } catch (_) {}
  }

  Future<void> _refreshCloudBackupsIfAuthenticated() async {
    try {
      final authBloc = context.read<AuthBloc>();
      final cloudBloc = context.read<CloudBackupBloc>();
      if (authBloc.state is Authenticated) {
        cloudBloc.add(const LoadCloudBackupsRequested());
        try {
          await cloudBloc.stream
              .firstWhere((s) => s is! CloudBackupLoading)
              .timeout(const Duration(seconds: 5));
        } catch (_) {}
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    AuthBloc? authBloc;
    CloudBackupBloc? cloudBloc;

    try {
      authBloc = context.read<AuthBloc>();
    } catch (_) {}

    try {
      cloudBloc = context.read<CloudBackupBloc>();
    } catch (_) {}

    final styles = Theme.of(context).extension<AppStyles>() ?? const AppStyles();
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return MultiBlocListener(
      listeners: [
        if (authBloc != null && cloudBloc != null)
          BlocListener<AuthBloc, AuthState>(
            bloc: authBloc,
            listener: (context, authState) {
              if (authState is Authenticated) {
                cloudBloc?.add(const CheckAutoRestoreAfterLoginRequested());
              }
            },
          ),
        if (cloudBloc != null)
          BlocListener<CloudBackupBloc, CloudBackupState>(
            bloc: cloudBloc,
            listener: (context, cloudState) {
              if (cloudState is CloudBackupLoaded && cloudState.successMessage != null) {
                AppNotification.show(context, cloudState.successMessage!);
              } else if (cloudState is CloudBackupError) {
                AppNotification.showError(context, cloudState.message);
              }
            },
          ),
      ],
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Cloud & Account'),
          centerTitle: false,
          backgroundColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
        ),
        body: RefreshIndicator(
          onRefresh: () async {
            AppHaptics.tap();
            await _refreshCloudBackupsIfAuthenticated();
          },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.symmetric(
              horizontal: styles.spacingMedium,
              vertical: styles.spacingSmall,
            ),
            children: [
              // Auth Section
              if (authBloc == null)
                _buildStaticFallbackNotice(context, styles, colorScheme, textTheme)
              else
                BlocBuilder<AuthBloc, AuthState>(
                  bloc: authBloc,
                  builder: (context, authState) {
                    if (authState is AuthLoading) {
                      return _buildAuthLoadingCard(context, styles, colorScheme, textTheme, authState.message);
                    } else if (authState is Authenticated) {
                      return _buildAuthenticatedProfileCard(context, styles, colorScheme, textTheme, authState.user, authBloc);
                    } else {
                      final errorMsg = authState is Unauthenticated ? authState.errorMessage : null;
                      return _buildSignedOutCard(context, styles, colorScheme, textTheme, authBloc, errorMsg);
                    }
                  },
                ),

              const SizedBox(height: 16),

              // Cloud Backup Section (Visible when authenticated, or shows locked banner when signed out)
              if (cloudBloc != null && authBloc != null)
                BlocBuilder<AuthBloc, AuthState>(
                  bloc: authBloc,
                  builder: (context, authState) {
                    if (authState is Authenticated) {
                      return _buildCloudBackupSection(context, styles, colorScheme, textTheme, cloudBloc!);
                    } else {
                      return _buildLockedCloudSection(context, styles, colorScheme, textTheme);
                    }
                  },
                )
              else
                _buildLockedCloudSection(context, styles, colorScheme, textTheme),

              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStaticFallbackNotice(
    BuildContext context,
    AppStyles styles,
    ColorScheme colorScheme,
    TextTheme textTheme,
  ) {
    return Card(
      child: Padding(
        padding: EdgeInsets.all(styles.spacingMedium),
        child: Row(
          children: [
            Icon(Icons.info_outline, color: colorScheme.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Cloud authentication is initializing...',
                style: textTheme.bodyMedium,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAuthLoadingCard(
    BuildContext context,
    AppStyles styles,
    ColorScheme colorScheme,
    TextTheme textTheme,
    String? message,
  ) {
    return Card(
      child: Padding(
        padding: EdgeInsets.all(styles.spacingLarge),
        child: Center(
          child: Column(
            children: [
              const SizedBox(
                width: 28,
                height: 28,
                child: CircularProgressIndicator(strokeWidth: 2.5),
              ),
              const SizedBox(height: 14),
              Text(
                message ?? 'Signing in...',
                style: textTheme.bodyMedium?.copyWith(color: colorScheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSignedOutCard(
    BuildContext context,
    AppStyles styles,
    ColorScheme colorScheme,
    TextTheme textTheme,
    AuthBloc? authBloc,
    String? errorMessage,
  ) {
    return Card(
      child: Padding(
        padding: EdgeInsets.all(styles.spacingMedium),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: colorScheme.primaryContainer.withValues(alpha: 0.4),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.cloud_outlined, color: colorScheme.primary),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Google Drive Sync',
                        style: textTheme.titleMedium?.copyWith(
                          color: colorScheme.onSurface,
                          fontWeight: FontWeight.bold,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Private AppData cloud backups',
                        style: textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(styles.radiusSmall),
                  ),
                  child: Text(
                    'Not Connected',
                    style: textTheme.labelSmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              'Sign in with Google to automatically back up a full snapshot of your ledger to your private Google Drive appDataFolder.',
              style: textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 14),
            _buildFeatureBullet(
              icon: Icons.shield_outlined,
              title: 'Private & Isolated',
              description: 'Backups stay hidden in appDataFolder — never cluttering your regular Drive files.',
              colorScheme: colorScheme,
              textTheme: textTheme,
            ),
            const SizedBox(height: 8),
            _buildFeatureBullet(
              icon: Icons.devices_rounded,
              title: 'Zero Third-Party Storage',
              description: 'Your data travels directly between your device and your personal Google account — never through the developer.',
              colorScheme: colorScheme,
              textTheme: textTheme,
            ),
            if (errorMessage != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: colorScheme.errorContainer.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(styles.radiusSmall),
                ),
                child: Row(
                  children: [
                    Icon(Icons.error_outline_rounded, size: 18, color: colorScheme.error),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        errorMessage,
                        style: textTheme.bodySmall?.copyWith(color: colorScheme.onErrorContainer),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                key: const Key('google_signin_button'),
                icon: const Icon(Icons.login_rounded),
                label: const Text('Sign in with Google'),
                onPressed: () {
                  authBloc?.add(const AuthSignInRequested());
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAuthenticatedProfileCard(
    BuildContext context,
    AppStyles styles,
    ColorScheme colorScheme,
    TextTheme textTheme,
    AuthUser user,
    AuthBloc? authBloc,
  ) {
    return Card(
      child: Padding(
        padding: EdgeInsets.all(styles.spacingMedium),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: colorScheme.primaryContainer,
                  backgroundImage: user.photoUrl != null ? NetworkImage(user.photoUrl!) : null,
                  child: user.photoUrl == null
                      ? Text(
                          user.initials,
                          style: textTheme.titleMedium?.copyWith(
                            color: colorScheme.onPrimaryContainer,
                            fontWeight: FontWeight.bold,
                          ),
                        )
                      : null,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user.displayName ?? 'Google User',
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: colorScheme.onSurface,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        user.email,
                        style: textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 6),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.check_circle_rounded, size: 14, color: Colors.green.shade600),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              'Connected to Google Drive',
                              style: textTheme.labelSmall?.copyWith(
                                color: Colors.green.shade600,
                                fontWeight: FontWeight.w600,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.logout_rounded),
                  tooltip: 'Sign Out',
                  onPressed: () {
                    _showSignOutDialog(context, authBloc);
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLockedCloudSection(
    BuildContext context,
    AppStyles styles,
    ColorScheme colorScheme,
    TextTheme textTheme,
  ) {
    return Card(
      child: Padding(
        padding: EdgeInsets.all(styles.spacingMedium),
        child: Column(
          children: [
            Icon(Icons.lock_outline_rounded, size: 36, color: colorScheme.onSurfaceVariant.withValues(alpha: 0.6)),
            const SizedBox(height: 10),
            Text(
              'Cloud Backups Locked',
              style: textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Sign in with your Google account above to view and create cloud backups.',
              textAlign: TextAlign.center,
              style: textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCloudBackupSection(
    BuildContext context,
    AppStyles styles,
    ColorScheme colorScheme,
    TextTheme textTheme,
    CloudBackupBloc cloudBloc,
  ) {
    return BlocBuilder<CloudBackupBloc, CloudBackupState>(
      bloc: cloudBloc,
      builder: (context, state) {
        final isLoading = state is CloudBackupLoading;
        final loadingOp = state is CloudBackupLoading ? state.operation : null;
        final backups = state is CloudBackupLoaded
            ? state.backups
            : (state is CloudBackupError ? state.cachedBackups : <DriveBackupFile>[]);
        final lastBackupTime = state is CloudBackupLoaded ? state.lastBackupTime : null;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (state.needsDriveReauth) ...[
              Card(
                color: colorScheme.secondaryContainer,
                child: Padding(
                  padding: EdgeInsets.all(styles.spacingMedium),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.sync_problem_rounded,
                        color: colorScheme.onSecondaryContainer,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Background Drive Sync Needs Reconnection',
                              style: textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: colorScheme.onSecondaryContainer,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Sign in once more or tap "Backup to Google Drive Now" to store a background sync token.',
                              style: textTheme.bodySmall?.copyWith(
                                color: colorScheme.onSecondaryContainer,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],
            // Backup Now Card
            Card(
              child: Padding(
                padding: EdgeInsets.all(styles.spacingMedium),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.cloud_upload_rounded, color: colorScheme.primary),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Drive AppData Backup',
                            style: textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: colorScheme.onSurface,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Snapshot your current ledger and upload it to your private Google Drive AppData folder.',
                      style: textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    if (lastBackupTime != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        'Last cloud backup: ${_formatLastBackup(lastBackupTime)}',
                        style: textTheme.labelSmall?.copyWith(
                          color: colorScheme.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        key: const Key('backup_now_button'),
                        icon: isLoading
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                              )
                            : const Icon(Icons.cloud_upload_rounded),
                        label: Text(isLoading ? (loadingOp ?? 'Processing...') : 'Backup to Google Drive Now'),
                        onPressed: isLoading
                            ? null
                            : () {
                                cloudBloc.add(const UploadCloudBackupRequested());
                              },
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Auto Backup & Retention Policy Card
            _buildAutoBackupPolicyCard(context, styles, colorScheme, textTheme, cloudBloc, state),

            const SizedBox(height: 16),

            // Backups List Card
            Card(
              child: Padding(
                padding: EdgeInsets.all(styles.spacingMedium),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            'Available Cloud Backups',
                            style: textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: colorScheme.onSurface,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: colorScheme.primaryContainer,
                            borderRadius: BorderRadius.circular(styles.radiusSmall),
                          ),
                          child: Text(
                            '${backups.length}',
                            style: textTheme.labelSmall?.copyWith(
                              color: colorScheme.onPrimaryContainer,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (isLoading && backups.isEmpty)
                      Padding(
                        padding: EdgeInsets.symmetric(vertical: styles.spacingLarge),
                        child: Center(
                          child: Column(
                            children: [
                              const CircularProgressIndicator(strokeWidth: 2),
                              const SizedBox(height: 12),
                              Text(
                                loadingOp ?? 'Loading backups...',
                                style: textTheme.bodySmall?.copyWith(color: colorScheme.onSurfaceVariant),
                              ),
                            ],
                          ),
                        ),
                      )
                    else if (backups.isEmpty)
                      Padding(
                        padding: EdgeInsets.symmetric(vertical: styles.spacingMedium),
                        child: Center(
                          child: Column(
                            children: [
                              Icon(
                                Icons.cloud_off_rounded,
                                size: 36,
                                color: colorScheme.onSurfaceVariant.withValues(alpha: 0.5),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                'No cloud backups found on Google Drive.',
                                style: textTheme.bodyMedium?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Tap "Backup to Google Drive Now" to create your first cloud snapshot.',
                                textAlign: TextAlign.center,
                                style: textTheme.bodySmall?.copyWith(
                                  color: colorScheme.onSurfaceVariant.withValues(alpha: 0.8),
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    else
                      ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: backups.length,
                        separatorBuilder: (_, _) => const Divider(height: 16),
                        itemBuilder: (context, index) {
                          final backup = backups[index];
                          return _buildCloudBackupItem(
                            context,
                            styles,
                            colorScheme,
                            textTheme,
                            backup,
                            cloudBloc,
                            isLoading,
                          );
                        },
                      ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildCloudBackupItem(
    BuildContext context,
    AppStyles styles,
    ColorScheme colorScheme,
    TextTheme textTheme,
    DriveBackupFile backup,
    CloudBackupBloc cloudBloc,
    bool isOperating,
  ) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: colorScheme.surfaceContainerHighest,
            shape: BoxShape.circle,
          ),
          child: Icon(Icons.storage_rounded, size: 20, color: colorScheme.primary),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                backup.formattedDate,
                style: textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: colorScheme.onSurface,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Text(
                '${backup.formattedSize} • ${backup.entitySummary}',
                style: textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        IconButton(
          icon: const Icon(Icons.restore_rounded),
          tooltip: 'Restore from this backup',
          onPressed: isOperating
              ? null
              : () {
                  _showRestoreConfirmationDialog(context, backup, cloudBloc);
                },
        ),
        IconButton(
          icon: Icon(Icons.delete_outline_rounded, color: colorScheme.error.withValues(alpha: 0.8)),
          tooltip: 'Delete from Drive',
          onPressed: isOperating
              ? null
              : () {
                  _showDeleteConfirmationDialog(context, backup, cloudBloc);
                },
        ),
      ],
    );
  }

  Widget _buildFeatureBullet({
    required IconData icon,
    required String title,
    required String description,
    required ColorScheme colorScheme,
    required TextTheme textTheme,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: colorScheme.primary),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: colorScheme.onSurface,
                ),
              ),
              Text(
                description,
                style: textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _formatLastBackup(DateTime dateTime) {
    final now = DateTime.now();
    final local = dateTime.toLocal();
    final isToday = local.year == now.year && local.month == now.month && local.day == now.day;
    final hour = local.hour > 12 ? local.hour - 12 : (local.hour == 0 ? 12 : local.hour);
    final ampm = local.hour >= 12 ? 'PM' : 'AM';
    final minute = local.minute.toString().padLeft(2, '0');
    final timeStr = '$hour:$minute $ampm';

    if (isToday) return 'Today at $timeStr';
    final y = local.year;
    final m = local.month.toString().padLeft(2, '0');
    final d = local.day.toString().padLeft(2, '0');
    return '$y-$m-$d $timeStr';
  }

  void _showSignOutDialog(BuildContext context, AuthBloc? authBloc) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Sign out?'),
        content: const Text(
          'Signing out will pause automatic cloud backups to your Google Drive. Your local ledger data will remain safe and intact on your device.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              authBloc?.add(const AuthSignOutRequested());
            },
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );
  }

  void _showRestoreConfirmationDialog(
    BuildContext context,
    DriveBackupFile backup,
    CloudBackupBloc cloudBloc,
  ) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Restore Cloud Backup?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'This will download and replace your active ledger with the cloud snapshot from ${backup.formattedDate}.',
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Snapshot Contents:',
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '• Size: ${backup.formattedSize}\n• ${backup.entitySummary}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(Icons.shield_outlined, size: 16, color: Theme.of(context).colorScheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'A safety rollback backup of your current database will be saved before restoring.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.primary,
                        ),
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              cloudBloc.add(RestoreCloudBackupRequested(backup: backup));
            },
            child: const Text('Restore Now'),
          ),
        ],
      ),
    );
  }

  void _showDeleteConfirmationDialog(
    BuildContext context,
    DriveBackupFile backup,
    CloudBackupBloc cloudBloc,
  ) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Cloud Backup?'),
        content: Text(
          'Are you sure you want to permanently delete the backup from ${backup.formattedDate} from your Google Drive AppData folder?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            onPressed: () {
              Navigator.of(dialogContext).pop();
              cloudBloc.add(DeleteCloudBackupRequested(fileId: backup.id));
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  Widget _buildAutoBackupPolicyCard(
    BuildContext context,
    AppStyles styles,
    ColorScheme colorScheme,
    TextTheme textTheme,
    CloudBackupBloc cloudBloc,
    CloudBackupState state,
  ) {
    final enabled = state.autoBackupEnabled;
    final frequencyDays = state.autoBackupFrequencyDays;
    final maxBackups = state.maxCloudBackups;

    return Card(
      child: Padding(
        padding: EdgeInsets.all(styles.spacingMedium),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.sync_rounded, color: colorScheme.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Auto Backup & Retention',
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: colorScheme.onSurface,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Toggle auto backup
            Material(
              color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(styles.radiusSmall),
                side: BorderSide(
                  color: enabled
                      ? colorScheme.primary.withValues(alpha: 0.4)
                      : colorScheme.outlineVariant.withValues(alpha: 0.3),
                ),
              ),
              child: SwitchListTile(
                key: const Key('auto_backup_switch_tile'),
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
                title: Text(
                  'Automatic Cloud Backup',
                  style: textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: colorScheme.onSurface,
                  ),
                ),
                subtitle: Text(
                  enabled
                      ? (frequencyDays == 1
                          ? 'Backs up everyday, retaining max $maxBackups'
                          : 'Backs up ${AutoBackupScheduler.formatFrequencyLabel(frequencyDays).toLowerCase()}, retaining max $maxBackups')
                      : 'Disabled — manual backups only',
                  style: textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                    fontSize: 12,
                  ),
                ),
                value: enabled,
                onChanged: (bool val) {
                  cloudBloc.add(UpdateAutoBackupSettingsRequested(enabled: val));
                },
              ),
            ),

            if (enabled) ...[
              const SizedBox(height: 14),

              // Frequency
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Backup Frequency',
                      style: textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: colorScheme.onSurface,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 148),
                    child: DropdownButton<int>(
                      key: const Key('auto_backup_frequency_dropdown'),
                      isExpanded: true,
                      alignment: AlignmentDirectional.centerEnd,
                      value: [-3, -6, -12, 1, 3, 7, 14, 30].contains(frequencyDays)
                          ? frequencyDays
                          : null,
                      hint: Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: Text(
                          AutoBackupScheduler.formatFrequencyLabel(frequencyDays),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      underline: const SizedBox.shrink(),
                      borderRadius: BorderRadius.circular(styles.radiusSmall),
                      items: const [
                        DropdownMenuItem(value: -3, alignment: AlignmentDirectional.centerEnd, child: Text('Every 3 hours', overflow: TextOverflow.ellipsis)),
                        DropdownMenuItem(value: -6, alignment: AlignmentDirectional.centerEnd, child: Text('Every 6 hours', overflow: TextOverflow.ellipsis)),
                        DropdownMenuItem(value: -12, alignment: AlignmentDirectional.centerEnd, child: Text('Every 12 hours', overflow: TextOverflow.ellipsis)),
                        DropdownMenuItem(value: 1, alignment: AlignmentDirectional.centerEnd, child: Text('Every day', overflow: TextOverflow.ellipsis)),
                        DropdownMenuItem(value: 3, alignment: AlignmentDirectional.centerEnd, child: Text('Every 3 days', overflow: TextOverflow.ellipsis)),
                        DropdownMenuItem(value: 7, alignment: AlignmentDirectional.centerEnd, child: Text('Every 7 days', overflow: TextOverflow.ellipsis)),
                        DropdownMenuItem(value: 14, alignment: AlignmentDirectional.centerEnd, child: Text('Every 14 days', overflow: TextOverflow.ellipsis)),
                        DropdownMenuItem(value: 30, alignment: AlignmentDirectional.centerEnd, child: Text('Every 30 days', overflow: TextOverflow.ellipsis)),
                        DropdownMenuItem(value: -100, alignment: AlignmentDirectional.centerEnd, child: Text('Custom...', overflow: TextOverflow.ellipsis)),
                      ],
                      onChanged: (int? val) async {
                        if (val == null) return;
                        if (val == -100) {
                          _showCustomDaysDialog(
                            context,
                            cloudBloc,
                            frequencyDays > 0 ? frequencyDays : 7,
                          );
                        } else {
                          cloudBloc.add(UpdateAutoBackupSettingsRequested(frequencyDays: val));
                        }
                      },
                    ),
                  ),
                ],
              ),
              Divider(color: colorScheme.outlineVariant.withValues(alpha: 0.3), height: 18),

              // Retention Limit
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Max Backups to Retain',
                      style: textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: colorScheme.onSurface,
                      ),
                    ),
                  ),
                  DropdownButton<int>(
                    key: const Key('auto_backup_max_dropdown'),
                    value: [3, 5, 10, 15, 20].contains(maxBackups) ? maxBackups : null,
                    hint: Text('Keep $maxBackups'),
                    underline: const SizedBox.shrink(),
                    borderRadius: BorderRadius.circular(styles.radiusSmall),
                    items: [
                      const DropdownMenuItem(value: 3, child: Text('Keep 3')),
                      const DropdownMenuItem(value: 5, child: Text('Keep 5')),
                      const DropdownMenuItem(value: 10, child: Text('Keep 10')),
                      const DropdownMenuItem(value: 15, child: Text('Keep 15')),
                      const DropdownMenuItem(value: 20, child: Text('Keep 20')),
                      const DropdownMenuItem(value: -1, child: Text('Custom...')),
                    ],
                    onChanged: (int? val) async {
                      if (val == null) return;
                      if (val == -1) {
                        _showCustomMaxBackupsDialog(context, cloudBloc, maxBackups);
                      } else {
                        cloudBloc.add(UpdateAutoBackupSettingsRequested(maxBackups: val));
                      }
                    },
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _showCustomDaysDialog(
    BuildContext context,
    CloudBackupBloc cloudBloc,
    int currentDays,
  ) async {
    final controller = TextEditingController(text: '$currentDays');
    final result = await showDialog<int>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Custom Backup Frequency'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Backup every',
            suffixText: 'days',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final val = int.tryParse(controller.text.trim());
              if (val != null && val > 0) {
                Navigator.of(dialogCtx).pop(val);
              }
            },
            child: const Text('Set'),
          ),
        ],
      ),
    );
    if (result != null) {
      cloudBloc.add(UpdateAutoBackupSettingsRequested(frequencyDays: result));
    }
  }

  Future<void> _showCustomMaxBackupsDialog(
    BuildContext context,
    CloudBackupBloc cloudBloc,
    int currentMax,
  ) async {
    final controller = TextEditingController(text: '$currentMax');
    final result = await showDialog<int>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Custom Retention Limit'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Keep maximum',
            suffixText: 'backups',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final val = int.tryParse(controller.text.trim());
              if (val != null && val > 0) {
                Navigator.of(dialogCtx).pop(val);
              }
            },
            child: const Text('Set'),
          ),
        ],
      ),
    );
    if (result != null) {
      cloudBloc.add(UpdateAutoBackupSettingsRequested(maxBackups: result));
    }
  }
}
