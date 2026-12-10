import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/preferences/preferences_bloc.dart';
import '../../services/logging/app_logger.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_notification.dart';
import '../../widgets/auto_scroll_text.dart';
import '../../widgets/donation_sheet.dart';
import '../../widgets/info_tooltip_icon.dart';
import 'privacy_settings_screen.dart';

/// Full page dedicated to app information, version details, and privacy notes.
class AboutSettingsScreen extends StatelessWidget {
  const AboutSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).extension<AppStyles>() ?? const AppStyles();
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('About Vidha'),
        centerTitle: false,
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        actionsPadding: EdgeInsets.only(right: styles.spacingMedium),
        actions: const [
          DonateIconButton(),
        ],
      ),
      body: ListView(
        padding: EdgeInsets.symmetric(
          horizontal: styles.spacingMedium,
          vertical: styles.spacingSmall,
        ),
        children: [
          // App Identity Card
          Card(
            child: Padding(
              padding: EdgeInsets.all(styles.spacingLarge),
              child: Column(
                children: [
                  Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(styles.radiusSmall),
                      color: colorScheme.surfaceContainerLowest,
                      boxShadow: [
                        BoxShadow(
                          color: colorScheme.shadow.withValues(alpha: 0.2),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Image.asset(
                      'assets/logo/about_icon.png',
                      fit: BoxFit.contain,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Vidha',
                    style: textTheme.headlineSmall?.copyWith(
                      color: colorScheme.onSurface,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Versatile Intuitive Data Hub & Archive',
                    textAlign: TextAlign.center,
                    style: textTheme.labelMedium?.copyWith(
                      color: colorScheme.primary,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.2,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Version ${AppLogger.appVersion}',
                    style: textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'A highly customizable universal ledger and personal tracking OS. Designed for speed, privacy, and full control over your data.',
                    textAlign: TextAlign.center,
                    style: textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: styles.spacingMedium),

          // Support Development Card
          Card(
            clipBehavior: Clip.antiAlias,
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
                          Icons.volunteer_activism_outlined,
                          color: colorScheme.primary,
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        'Support Vidha',
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: colorScheme.onSurface,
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
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Vidha is built and maintained independently with zero ads and zero data tracking. Optional support helps keep the app running and develop new features.',
                          style: textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 14),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.tonalIcon(
                            key: const Key('about_support_card_button'),
                            onPressed: () => showDonationSheet(context),
                            icon: const Icon(Icons.volunteer_activism_outlined, size: 18),
                            label: const Text('Support Development'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: styles.spacingMedium),

          // Key Capabilities Card (Brief Overview)
          Card(
            clipBehavior: Clip.antiAlias,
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
                          Icons.apps_rounded,
                          color: colorScheme.primary,
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Key Capabilities',
                              style: textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: colorScheme.onSurface,
                              ),
                            ),
                            Text(
                              'What you can do with Vidha',
                              style: textTheme.bodySmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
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
                        _buildBriefFeatureRow(
                          context,
                          icon: Icons.lock_outline_rounded,
                          color: colorScheme.primary,
                          title: '100% Offline-First',
                          description: 'Local SQLite storage, optional Google Drive backups, and full privacy.',
                        ),
                        const SizedBox(height: 10),
                        _buildBriefFeatureRow(
                          context,
                          icon: Icons.folder_copy_outlined,
                          color: colorScheme.primary,
                          title: 'Universal Categories',
                          description: 'Custom numerics, duration timers, formulas, tags, and display patterns.',
                        ),
                        const SizedBox(height: 10),
                        _buildBriefFeatureRow(
                          context,
                          icon: Icons.edit_note_rounded,
                          color: colorScheme.secondary,
                          title: 'Fast & Flexible Logging',
                          description: 'Quick Log, stopwatch timer, repetitive schedules, and batch actions.',
                        ),
                        const SizedBox(height: 10),
                        _buildBriefFeatureRow(
                          context,
                          icon: Icons.track_changes_rounded,
                          color: colorScheme.tertiary,
                          title: 'Goals & Custom Dashboards',
                          description: 'Multi-metric goals, custom charts, and pinnable Home dashboards.',
                        ),
                        const SizedBox(height: 10),
                        _buildBriefFeatureRow(
                          context,
                          icon: Icons.bolt_rounded,
                          color: colorScheme.primary,
                          title: 'Smart Automations',
                          description: 'Parent-to-child log triggers that calculate and spawn linked logs.',
                        ),
                        const SizedBox(height: 10),
                        _buildBriefFeatureRow(
                          context,
                          icon: Icons.dashboard_outlined,
                          color: colorScheme.secondary,
                          title: 'Home Hub & Reminders',
                          description: 'Auto-hiding bars on scroll, heatmaps, modular cards, and local alerts.',
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: styles.spacingMedium),

          // Diagnostics & Bug Reports Card
          const _DebugDiagnosticsCard(),
          SizedBox(height: styles.spacingMedium),

          // Contact Email Card
          Builder(
            builder: (tileContext) {
              return Card(
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: styles.spacingMedium,
                    vertical: styles.spacingSmall,
                  ),
                  child: ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(Icons.email_outlined, color: colorScheme.primary, size: 20),
                    title: Text(
                      'nikheshtheguy@gmail.com',
                      style: textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurface,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    onTap: () async {
                      if (!WidgetsBinding.instance.runtimeType.toString().contains('Test')) {
                        try {
                          await Clipboard.setData(const ClipboardData(text: 'nikheshtheguy@gmail.com'));
                        } catch (_) {}
                      }
                      if (tileContext.mounted) {
                        AppNotification.show(tileContext, 'Email copied to clipboard');
                      }
                    },
                  ),
                ),
              );
            },
          ),
          SizedBox(height: styles.spacingMedium),

          // Privacy Policy Card
          Card(
            key: const Key('about_privacy_policy_card'),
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
                onTap: () => PrivacySettingsScreen.openPrivacyPolicy(context),
              ),
            ),
          ),
          SizedBox(height: styles.spacingLarge),

          // Footer
          Center(
            child: Text(
              'Made in India 🇮🇳',
              style: textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.5,
              ),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildBriefFeatureRow(
    BuildContext context, {
    required IconData icon,
    required Color color,
    required String title,
    required String description,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 20, color: color),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 1),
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
}

/// Card for toggling local debug logging, exporting logs, and drafting a bug report email.
class _DebugDiagnosticsCard extends StatefulWidget {
  const _DebugDiagnosticsCard();

  @override
  State<_DebugDiagnosticsCard> createState() => _DebugDiagnosticsCardState();
}

class _DebugDiagnosticsCardState extends State<_DebugDiagnosticsCard> {
  int _logSizeBytes = 0;
  bool _fallbackEnabled = AppLogger.instance.isEnabled;

  @override
  void initState() {
    super.initState();
    _refreshLogSize();
  }

  Future<void> _refreshLogSize() async {
    final size = await AppLogger.instance.getLogSizeBytes();
    if (mounted) {
      setState(() => _logSizeBytes = size);
    }
  }

  PreferencesBloc? _findPreferencesBloc(BuildContext context) {
    try {
      return BlocProvider.of<PreferencesBloc>(context, listen: false);
    } catch (_) {
      return null;
    }
  }

  String _formatBytes(int bytes) {
    if (bytes <= 0) return '0 B';
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).extension<AppStyles>() ?? const AppStyles();
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final prefsBloc = _findPreferencesBloc(context);

    Widget buildContent(bool isEnabled) {
      return Card(
        clipBehavior: Clip.antiAlias,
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
                      Icons.bug_report_outlined,
                      color: colorScheme.primary,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Diagnostics & Bug Reports',
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: colorScheme.onSurface,
                      ),
                    ),
                  ),
                  const InfoTooltipIcon(
                    title: 'Diagnostics & Bug Reports',
                    message:
                        'Records app events and errors locally on your device without any personal log data. Save the log file and attach it when emailing support.',
                  ),
                ],
              ),
              Divider(
                height: 22,
                color: colorScheme.outlineVariant.withValues(alpha: 0.6),
              ),
              SwitchListTile(
                key: const Key('about_debug_logging_switch'),
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Debug Logging',
                      style: textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(width: 6),
                    const InfoTooltipIcon(
                      title: 'Debug Logging',
                      message:
                          'Disabled by default. Enable this before reproducing a bug so recent events and error stack traces are captured locally.',
                      size: 16,
                    ),
                  ],
                ),
                value: isEnabled,
                onChanged: (value) async {
                  if (prefsBloc != null) {
                    prefsBloc.add(UpdateDebugLoggingEnabledRequested(value));
                  } else {
                    setState(() => _fallbackEnabled = value);
                    await AppLogger.instance.setEnabled(value);
                  }
                  await _refreshLogSize();
                  if (context.mounted) {
                    AppNotification.show(
                      context,
                      value ? 'Debug logging enabled' : 'Debug logging disabled',
                    );
                  }
                },
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      key: const Key('about_clear_logs_button'),
                      onPressed: _logSizeBytes > 0
                          ? () async {
                              await AppLogger.instance.clearLogs();
                              await _refreshLogSize();
                              if (context.mounted) {
                                AppNotification.show(context, 'Debug logs cleared');
                              }
                            }
                          : null,
                      icon: const Icon(Icons.delete_outline_rounded, size: 18),
                      label: AutoScrollText(
                        text: _logSizeBytes > 0
                            ? 'Clear Logs (${_formatBytes(_logSizeBytes)})'
                            : 'Clear Logs',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton.tonalIcon(
                      key: const Key('about_report_button'),
                      onPressed: () async {
                        final launched = await AppLogger.instance.launchSupportEmail();
                        if (!launched && context.mounted) {
                          try {
                            await Clipboard.setData(
                              const ClipboardData(text: AppLogger.supportEmail),
                            );
                          } catch (_) {}
                          if (context.mounted) {
                            AppNotification.show(
                              context,
                              'No email app found. Support email copied to clipboard.',
                            );
                          }
                        }
                      },
                      icon: const Icon(Icons.mail_outline_rounded, size: 18),
                      label: const Text('Report'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    }

    if (prefsBloc != null) {
      return BlocBuilder<PreferencesBloc, PreferencesState>(
        bloc: prefsBloc,
        buildWhen: (prev, curr) => prev.debugLoggingEnabled != curr.debugLoggingEnabled,
        builder: (context, state) => buildContent(state.debugLoggingEnabled),
      );
    }
    return buildContent(_fallbackEnabled);
  }
}
