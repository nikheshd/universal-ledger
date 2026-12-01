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
                      color: Colors.white,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.2),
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
                          description: 'Local SQLite storage, zero external servers, and complete data privacy.',
                        ),
                        const SizedBox(height: 10),
                        _buildBriefFeatureRow(
                          context,
                          icon: Icons.folder_copy_outlined,
                          color: colorScheme.primary,
                          title: 'Universal Categories',
                          description: 'Custom numeric fields, formulas, icons, and dynamic display cards.',
                        ),
                        const SizedBox(height: 10),
                        _buildBriefFeatureRow(
                          context,
                          icon: Icons.edit_note_rounded,
                          color: colorScheme.secondary,
                          title: 'Fast & Flexible Logging',
                          description: 'Quick Log, recurring schedules, tag tagging, and multi-select batch actions.',
                        ),
                        const SizedBox(height: 10),
                        _buildBriefFeatureRow(
                          context,
                          icon: Icons.track_changes_rounded,
                          color: colorScheme.tertiary,
                          title: 'Goals & Multi-Metric Targets',
                          description: 'Recurring & milestone targets, range conditions, and audit history.',
                        ),
                        const SizedBox(height: 10),
                        _buildBriefFeatureRow(
                          context,
                          icon: Icons.bolt_rounded,
                          color: colorScheme.primary,
                          title: 'Smart Automations',
                          description: 'Parent-to-child log triggers that calculate and spawn linked logs automatically.',
                        ),
                        const SizedBox(height: 10),
                        _buildBriefFeatureRow(
                          context,
                          icon: Icons.dashboard_outlined,
                          color: colorScheme.secondary,
                          title: 'Home Hub & Dashboard',
                          description: 'Contextual greetings, flame streak tiers, heatmaps, and modular cards.',
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: styles.spacingMedium),

          // Release Notes Card
          Card(
            clipBehavior: Clip.antiAlias,
            child: ExpansionTile(
              initiallyExpanded: false,
              shape: const Border(),
              collapsedShape: const Border(),
              title: Text(
                "What's New in v1.0.0",
                style: textTheme.titleSmall?.copyWith(
                  color: colorScheme.onSurface,
                  fontWeight: FontWeight.bold,
                ),
              ),
              subtitle: Text(
                'Release notes & latest features',
                style: textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              childrenPadding: EdgeInsets.fromLTRB(
                styles.spacingMedium,
                styles.spacingSmall,
                styles.spacingMedium,
                styles.spacingSmall,
              ),
              children: const [
                _ReleaseNotesSection(
                  title: 'Daily Home Hub',
                  icon: Icons.dashboard_outlined,
                  items: [
                    'Dynamic contextual greetings adapting to time of day and holidays.',
                    'Home Goal Cards: Pin active goals directly to your Home tab with live progress tracking, status badges, and one-tap history.',
                    'Interactive monthly activity heatmap & week view with real-time heat intensity.',
                    'Visual streak tracking powered by customizable flame animations (Calm, Fire, Soguk Seri Atesi) across Low, Medium, and High burn tiers.',
                    'Overview metrics card with switchable Daily, Weekly, Monthly, and Yearly aggregation horizons.',
                    'Interactive Day Inspection sheet to drill down into past dates or log directly.',
                    'Customizable dashboard: rearrange cards, drag-to-resize card heights, and add spacing cards.',
                  ],
                ),
                _ReleaseNotesSection(
                  title: 'Goals & Target Tracking',
                  icon: Icons.track_changes_rounded,
                  items: [
                    'Pinned Home Goal Cards: Track goals alongside daily overview and calendar with full progress indicators and period history drill-down.',
                    'Predefined Metric Card Tokens: Seamless interactive token cards ([Metric], [ / ≥ ], [Target Low]) across creation, edit modals, and goal views.',
                    'Recurring goals (Daily, Weekly, Monthly, Yearly) and Milestone goals with deadline target tracking.',
                    'Seamless flow: automatically navigates straight to Goal View immediately upon goal creation.',
                    'Intuitive condition toggles: easily configure "≥ At Least" and "≤ At Most" conditions independently or combine both for target ranges.',
                    'Card-based Metric Display Pattern Builder: customizable cards for Metric, Target Low, and Target High with clean chip previews on metric cards and status history.',
                    'Redesigned Metric Card layout: row 1 displays title and formula; row 2 displays visual pattern cards and target boundary range.',
                    'Target versioning ("Update Goal" & "Edit Goal Target"): preserve past targets and evaluate historical periods accurately with unified editing UI.',
                    'Progressive status history: loads initial 5 periods with on-demand "+5 remaining" pagination.',
                    'Accurate range evaluation: progress percentages for range/between goals are now computed against the target floor.',
                    'Category-tinted goal cards with prominent accent borders and soft background hues.',
                    'Enhanced Goal Tag Filters: uniform tag cards with All, Include, and Exclude modes (distinct x badge for exclusions).',
                    'Direct redirection from Goal Period drill-down ("Show All Logs") to the Logs tab with exact matching tag filters pre-applied.',
                    'Smart anti-double-counting engine automatically excludes same-category child logs with clear circular info badge.',
                    'Dedicated Goals hub in Settings with category filter bar, active/paused/archived filtering, and instant progress status.',
                  ],
                ),
                _ReleaseNotesSection(
                  title: 'Category Automations & Formulas',
                  icon: Icons.alt_route_rounded,
                  items: [
                    'Dedicated Automations screen in Settings to inspect and manage all active rules across categories.',
                    'Parent-to-child log automations: automatically spawn linked entries upon parent log confirmation.',
                    'Formula editor with real-time evaluation, math tokens, and parent numeric variable binding.',
                    'Editable category numerics directly from template settings with schema preservation.',
                  ],
                ),
                _ReleaseNotesSection(
                  title: 'Tag Management & Visual Tag Box',
                  icon: Icons.local_offer_outlined,
                  items: [
                    'Interactive TagBox widget with instant icon and color badges.',
                    'Dedicated Edit Tag modal with real-time renaming, icon picker, and cascading updates across existing logs.',
                    'Support for tag creation with custom emoji/icon accents.',
                  ],
                ),
                _ReleaseNotesSection(
                  title: 'Cloud Sync & Data Governance',
                  icon: Icons.cloud_done_outlined,
                  items: [
                    'Google Sign-In integration with account details and profile picture in Settings.',
                    'Google Drive cloud snapshot backup & restore in secure, isolated app data storage.',
                    '100% offline-first local SQLite backup & restore with pre-restore safety validation.',
                    'Automatic rollback backup creation (SAFE_BACKUP) before any database restore.',
                    'Local database statistics tile showing storage size, category counts, and total log counts.',
                  ],
                ),
                _ReleaseNotesSection(
                  title: 'Appearance & Customization',
                  icon: Icons.palette_outlined,
                  items: [
                    'Material You dynamic system color palette support for Android 12+.',
                    '7 handcrafted accent color presets (Indigo, Emerald, Ocean, Amethyst, Sunset, Rose, Amber).',
                    'Light, Dark, and System theme mode switcher.',
                    'Configurable first day of week (Monday/Sunday) and 24-hour time format toggle.',
                    'Streak flame animation selector with live preview in Appearance Settings.',
                    'Reorderable Settings cards with custom layout persistence.',
                  ],
                ),
                _ReleaseNotesSection(
                  title: 'Ledger & Logging UX',
                  icon: Icons.edit_note_rounded,
                  items: [
                    'Dedicated Log History in Settings with audit timestamps, trash restore, and responsive "View More" pagination.',
                    'Automatic reset to default filters (Last 7 Days, concise mode) on tab clicks and filter resets.',
                    'Guaranteed top-right circular action button placement across all screen headers.',
                    'Safe log deletion engine with fail-safe trash retention and schema synchronization.',
                    'Unified category selection modal across Quick Log, Goals, and Automations.',
                    'Dynamic expanding paragraph fields for category descriptions, goal descriptions, and log notes with single-line initial alignment.',
                    'Auto-scrolling crawler text for category descriptions on category tab cards.',
                    'Activity Calendar inspection sheet: category summary cards on top and interactable log cards below.',
                    'Fluid top drag-to-dismiss gesture on Quick Log bottom sheet.',
                    'Auto-scrolling text for long category names and entry titles.',
                    'Concise logs feed toggle with compact stadium layout.',
                    'Multi-select logs mode with batch deletion and floating confirmation toast.',
                    'Repetitive and scheduled logs engine with due date tracking, upcoming count badges, and same-day future stacking.',
                    'Enhanced multi-category export, compact import/export formats with category descriptions, and direct Cashew SQLite migration support.',
                  ],
                ),
                _ReleaseNotesSection(
                  title: 'Branding & Quality of Life',
                  icon: Icons.verified_outlined,
                  items: [
                    'Rebranded to Vidha ("Versatile Intuitive Data Hub Archive") with refreshed launcher icons.',
                    'Floating, auto-dismissing toast notifications with swipe dismiss.',
                    'Smooth slide-and-scale page route transitions.',
                  ],
                ),
              ],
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

/// A collapsible or itemized section of bulleted release notes with an icon and category header.
class _ReleaseNotesSection extends StatelessWidget {
  /// Category title for this group of release highlights.
  final String title;

  /// Leading visual category icon.
  final IconData icon;

  /// List of descriptive change entries in this category.
  final List<String> items;

  const _ReleaseNotesSection({
    required this.title,
    required this.icon,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: colorScheme.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(7),
                ),
                child: Icon(icon, size: 16, color: colorScheme.primary),
              ),
              const SizedBox(width: 8),
              Text(
                title,
                style: textTheme.titleSmall?.copyWith(
                  color: colorScheme.onSurface,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            margin: const EdgeInsets.only(left: 10),
            padding: const EdgeInsets.only(left: 12),
            decoration: BoxDecoration(
              border: Border(
                left: BorderSide(
                  color: colorScheme.primary.withValues(alpha: 0.25),
                  width: 2,
                ),
              ),
            ),
            child: Column(
              children: items
                  .map(
                    (item) => Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(top: 6, right: 8),
                            child: Container(
                              width: 5,
                              height: 5,
                              decoration: BoxDecoration(
                                color: colorScheme.primary,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                          Expanded(
                            child: Text(
                              item,
                              style: textTheme.bodySmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                                height: 1.35,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
        ],
      ),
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
