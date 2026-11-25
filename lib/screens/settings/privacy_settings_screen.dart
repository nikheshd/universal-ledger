import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

/// Full page dedicated to explaining how Google Drive backups work and how user data is protected.
class PrivacySettingsScreen extends StatelessWidget {
  const PrivacySettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).extension<AppStyles>() ?? const AppStyles();
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Privacy'),
        centerTitle: false,
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      body: ListView(
        padding: EdgeInsets.symmetric(
          horizontal: styles.spacingMedium,
          vertical: styles.spacingSmall,
        ),
        children: [
          Card(
            key: const Key('drive_backup_privacy_card'),
            child: Padding(
              padding: EdgeInsets.all(styles.spacingMedium),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.cloud_done_outlined, color: colorScheme.primary, size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'How Google Drive Backup Works',
                          style: textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: colorScheme.onSurface,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _buildInfoRow(
                    icon: Icons.backup_outlined,
                    title: 'Isolated AppData Snapshots',
                    description:
                        'When you enable cloud backup, Vidha creates a snapshot of your local SQLite ledger (categories, logs, tags, schedules, goals, and preferences) and stores it in your personal Google Drive\'s hidden appDataFolder. It remains completely separate from your regular Drive files and folders.',
                    colorScheme: colorScheme,
                    textTheme: textTheme,
                  ),
                  const SizedBox(height: 12),
                  _buildInfoRow(
                    icon: Icons.sync_lock_rounded,
                    title: 'Direct Device-to-Google Transfer',
                    description:
                        'Your device signs in with Google OAuth and exchanges backups directly with Google Drive over HTTPS using your account\'s private permission token. Your data and backups never pass through, touch, or become accessible to the developer.',
                    colorScheme: colorScheme,
                    textTheme: textTheme,
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: styles.spacingMedium),
          Card(
            child: Padding(
              padding: EdgeInsets.all(styles.spacingMedium),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.shield_outlined, color: colorScheme.primary, size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'On-Device Storage & Safety',
                          style: textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: colorScheme.onSurface,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _buildInfoRow(
                    icon: Icons.storage_rounded,
                    title: 'Local-First Ledger',
                    description:
                        'All entries, templates, goals, and schedules are stored locally on your device in SQLite so the app works reliably offline.',
                    colorScheme: colorScheme,
                    textTheme: textTheme,
                  ),
                  const SizedBox(height: 12),
                  _buildInfoRow(
                    icon: Icons.restore_rounded,
                    title: 'Pre-Restore Rollback Snapshots',
                    description:
                        'Before restoring any local or cloud backup, Vidha automatically saves a local rollback snapshot so your current data stays protected.',
                    colorScheme: colorScheme,
                    textTheme: textTheme,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildInfoRow({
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
              const SizedBox(height: 2),
              Text(
                description,
                style: textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
