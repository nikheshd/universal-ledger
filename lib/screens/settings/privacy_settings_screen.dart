import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../services/logging/app_logger.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_notification.dart';

/// Full page dedicated to explaining how Google Drive backups work and how user data is protected.
class PrivacySettingsScreen extends StatelessWidget {
  const PrivacySettingsScreen({super.key});

  /// Public HTTPS URL for Vidha's Privacy Policy (hosted via GitHub Pages).
  static const String privacyPolicyUrl =
      'https://nikheshd.github.io/universal-ledger/privacy-policy.html';

  /// Launches the external Privacy Policy web page in the device browser.
  static Future<void> openPrivacyPolicy(BuildContext context) async {
    try {
      final launched = await launchUrl(
        Uri.parse(privacyPolicyUrl),
        mode: LaunchMode.externalApplication,
      );
      if (!launched && context.mounted) {
        AppNotification.show(context, 'Could not open Privacy Policy');
      }
    } catch (e, st) {
      AppLogger.error('PrivacySettingsScreen', 'Failed to open privacy policy URL', e, st);
      if (context.mounted) {
        AppNotification.show(context, 'Could not open Privacy Policy');
      }
    }
  }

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
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: colorScheme.primary.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(
                          Icons.cloud_done_outlined,
                          color: colorScheme.primary,
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'How Google Drive Backup Works',
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: colorScheme.onSurface,
                          ),
                        ),
                      ),
                    ],
                  ),
                  Divider(
                    height: 22,
                    color: colorScheme.outlineVariant.withValues(alpha: 0.6),
                  ),
                  Container(
                    margin: const EdgeInsets.only(left: 10),
                    padding: const EdgeInsets.only(left: 14),
                    decoration: BoxDecoration(
                      border: Border(
                        left: BorderSide(
                          color: colorScheme.primary.withValues(alpha: 0.25),
                          width: 2,
                        ),
                      ),
                    ),
                    child: Column(
                      children: [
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
                              'Your ledger data and backup files travel directly between your device and your personal Google Drive over HTTPS. Your ledger entries and backup snapshots never pass through, touch, or get stored on any developer server.',
                          colorScheme: colorScheme,
                          textTheme: textTheme,
                        ),
                        const SizedBox(height: 12),
                        _buildInfoRow(
                          icon: Icons.vpn_key_outlined,
                          title: 'Stateless OAuth Token Exchange',
                          description:
                              'When you sign in or when scheduled auto-backup refreshes an expired Drive access token, Vidha uses a stateless Firebase Cloud Function solely to exchange OAuth permission codes without embedding client secrets in the app. No user data or tokens are logged or stored on any server.',
                          colorScheme: colorScheme,
                          textTheme: textTheme,
                        ),
                        const SizedBox(height: 12),
                        _buildInfoRow(
                          icon: Icons.schedule_rounded,
                          title: 'Background Auto-Backup & Keystore Encryption',
                          description:
                              'When automatic cloud backup is enabled, Android WorkManager runs on your chosen schedule (every 3, 6, or 12 hours, daily, or weekly) while connected to the internet so backups stay up to date. Your refresh token is encrypted on-device in Android Keystore and deleted immediately if you sign out.',
                          colorScheme: colorScheme,
                          textTheme: textTheme,
                        ),
                      ],
                    ),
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
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: colorScheme.primary.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(
                          Icons.shield_outlined,
                          color: colorScheme.primary,
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'On-Device Storage & Safety',
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: colorScheme.onSurface,
                          ),
                        ),
                      ),
                    ],
                  ),
                  Divider(
                    height: 22,
                    color: colorScheme.outlineVariant.withValues(alpha: 0.6),
                  ),
                  Container(
                    margin: const EdgeInsets.only(left: 10),
                    padding: const EdgeInsets.only(left: 14),
                    decoration: BoxDecoration(
                      border: Border(
                        left: BorderSide(
                          color: colorScheme.primary.withValues(alpha: 0.25),
                          width: 2,
                        ),
                      ),
                    ),
                    child: Column(
                      children: [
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
                        const SizedBox(height: 12),
                        _buildInfoRow(
                          icon: Icons.notifications_none_rounded,
                          title: 'On-Device Reminders & Notification History',
                          description:
                              'End-of-Day and Due Logs reminders are scheduled locally on your device, and notification history stays stored offline without external tracking.',
                          colorScheme: colorScheme,
                          textTheme: textTheme,
                        ),
                        const SizedBox(height: 12),
                        _buildInfoRow(
                          icon: Icons.bug_report_outlined,
                          title: 'Opt-In Privacy-Safe Debug Logs',
                          description:
                              'Persistent debug logging in About Vidha is off by default. Even when enabled, Vidha only logs component events and error traces—never personal titles, amounts, notes, or tags.',
                          colorScheme: colorScheme,
                          textTheme: textTheme,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: styles.spacingMedium),
          Card(
            key: const Key('privacy_policy_link_card'),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: styles.spacingMedium,
                vertical: styles.spacingSmall,
              ),
              child: ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.privacy_tip_outlined, color: colorScheme.primary, size: 20),
                title: Text(
                  'Privacy Policy',
                  style: textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurface,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                trailing: Icon(
                  Icons.open_in_new_rounded,
                  size: 18,
                  color: colorScheme.onSurfaceVariant,
                ),
                onTap: () => openPrivacyPolicy(context),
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
