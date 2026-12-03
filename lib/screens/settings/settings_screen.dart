import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/auth/auth_bloc.dart';
import '../../blocs/cloud_backup/cloud_backup_bloc.dart';
import '../../blocs/goals/goals_bloc.dart';
import '../../blocs/notifications/notifications_bloc.dart';
import '../../blocs/preferences/preferences_bloc.dart';
import '../../blocs/settings/settings_bloc.dart';
import '../../blocs/templates/templates_bloc.dart';
import '../../services/logging/app_logger.dart';
import '../../services/preferences/preferences_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/app_haptics.dart';
import '../../utils/formula_evaluator.dart';
import '../../utils/slide_page_route.dart';
import '../../widgets/donation_sheet.dart';
import '../../services/goal_dashboard_service.dart';
import 'about_settings_screen.dart';
import 'appearance_settings_screen.dart';
import 'automations_settings_screen.dart';
import 'cloud_sync_settings_screen.dart';
import 'dashboards_settings_screen.dart';
import 'data_storage_settings_screen.dart';
import 'goals_settings_screen.dart';
import 'help_settings_screen.dart';
import 'log_history_settings_screen.dart';
import 'notification_settings_screen.dart';
import 'privacy_settings_screen.dart';

/// Compact main Settings hub.
///
/// Presents clean, boxed sections. Tapping any section opens its full dedicated page.
class SettingsScreen extends StatefulWidget {
  final Future<String?> Function()? pickFileOverride;
  final Future<String?> Function({required String defaultFileName})? savePickerOverride;

  const SettingsScreen({
    super.key,
    this.pickFileOverride,
    this.savePickerOverride,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  List<String> _cardOrder = PreferencesService.kDefaultSettingsCardOrder;
  bool _isReorderMode = false;

  @override
  void initState() {
    super.initState();
    try {
      context.read<SettingsBloc>().add(const LoadSettingsRequested());
    } catch (_) {}
    try {
      final prefState = context.read<PreferencesBloc>().state;
      if (prefState.isLoaded) {
        _cardOrder = prefState.settingsCardOrder;
      } else {
        PreferencesService.getSettingsCardOrder().then((order) {
          if (mounted) {
            setState(() {
              _cardOrder = order;
            });
          }
        });
      }
    } catch (_) {
      PreferencesService.getSettingsCardOrder().then((order) {
        if (mounted) {
          setState(() {
            _cardOrder = order;
          });
        }
      });
    }
  }

  void _onReorder(int oldIndex, int newIndex) {
    setState(() {
      final moved = _cardOrder.removeAt(oldIndex);
      _cardOrder.insert(newIndex, moved);
    });
    try {
      context.read<PreferencesBloc>().add(UpdateSettingsCardOrderRequested(_cardOrder));
    } catch (_) {
      PreferencesService.setSettingsCardOrder(_cardOrder);
    }
  }

  @override
  Widget build(BuildContext context) {
    SettingsBloc? settingsBloc;
    try {
      settingsBloc = BlocProvider.of<SettingsBloc>(context);
    } catch (_) {
      settingsBloc = null;
    }

    if (settingsBloc == null) {
      return const Scaffold(
        body: Center(child: Text('Settings')),
      );
    }

    PreferencesBloc? prefBloc;
    try {
      prefBloc = context.read<PreferencesBloc>();
    } catch (_) {}

    final styles = Theme.of(context).extension<AppStyles>() ?? const AppStyles();
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    Widget content = Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: styles.spacingMedium,
                vertical: styles.spacingSmall,
              ),
              child: SizedBox(
                height: 48.0,
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Settings',
                        style: textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: colorScheme.onSurface,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (!_isReorderMode) ...[
                      const DonateIconButton(),
                      IconButton(
                        key: const Key('settings_reorder_toggle_button'),
                        icon: const Icon(Icons.swap_vert_rounded),
                        tooltip: 'Rearrange Cards',
                        onPressed: () {
                          setState(() {
                            _isReorderMode = true;
                          });
                        },
                      ),
                    ] else
                      FilledButton.icon(
                        key: const Key('settings_reorder_done_button'),
                        icon: const Icon(Icons.check_rounded, size: 16),
                        label: const Text('Done'),
                        style: FilledButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        ),
                        onPressed: () {
                          setState(() {
                            _isReorderMode = false;
                          });
                        },
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8.0),
            Expanded(
              child: _isReorderMode
                  ? ReorderableListView.builder(
                      padding: EdgeInsets.fromLTRB(
                        styles.spacingMedium,
                        styles.spacingSmall,
                        styles.spacingMedium,
                        styles.spacingLarge,
                      ),
                      buildDefaultDragHandles: false,
                      itemCount: _cardOrder.length,
                      onReorderItem: _onReorder,
                      itemBuilder: (context, index) {
                        final cardId = _cardOrder[index];
                        return Container(
                          key: ValueKey('settings_card_$cardId'),
                          margin: EdgeInsets.only(bottom: styles.spacingSmall),
                          child: _buildCardById(context, cardId, isReorderMode: true, reorderIndex: index),
                        );
                      },
                    )
                  : ListView(
                      padding: EdgeInsets.fromLTRB(
                        styles.spacingMedium,
                        styles.spacingSmall,
                        styles.spacingMedium,
                        styles.spacingLarge,
                      ),
                      children: [
                        for (final cardId in _cardOrder) ...[
                          GestureDetector(
                            onLongPress: () {
                              AppHaptics.heavy();
                              setState(() {
                                _isReorderMode = true;
                              });
                            },
                            child: _buildCardById(context, cardId, isReorderMode: false),
                          ),
                          SizedBox(height: styles.spacingSmall),
                        ],
                        SizedBox(height: styles.spacingLarge),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );

    if (prefBloc != null) {
      content = BlocListener<PreferencesBloc, PreferencesState>(
        bloc: prefBloc,
        listener: (context, prefState) {
          if (!_isReorderMode && mounted) {
            setState(() {
              _cardOrder = prefState.settingsCardOrder;
            });
          }
        },
        child: content,
      );
    }

    return content;
  }

  Widget _buildCardById(BuildContext context, String cardId, {required bool isReorderMode, int? reorderIndex}) {
    switch (cardId) {
      case 'goals':
        return Builder(
          builder: (context) {
            GoalsBloc? goalsBloc;
            try {
              goalsBloc = context.watch<GoalsBloc>();
            } catch (_) {}

            final activeGoalsCount = goalsBloc?.state.activeGoals.length ?? 0;
            const subtitle = 'Targets, habits & milestone tracking';

            return _buildCompactSectionBox(
              context,
              icon: Icons.track_changes_rounded,
              title: 'Goals',
              subtitle: subtitle,
              badge: activeGoalsCount > 0 ? '$activeGoalsCount' : null,
              isReorderMode: isReorderMode,
              reorderIndex: reorderIndex,
              onTap: () {
                if (isReorderMode) return;
                Navigator.of(context).push(
                  SlidePageRoute(
                    child: const GoalsSettingsScreen(),
                  ),
                );
              },
            );
          },
        );

      case 'dashboards':
        return Builder(
          builder: (context) {
            final totalDashboards = GoalDashboardService
                .dashboardsNotifier.value.values
                .fold<int>(0, (sum, list) => sum + list.length);
            return _buildCompactSectionBox(
              context,
              icon: Icons.bar_chart_rounded,
              title: 'Dashboards',
              subtitle: 'Goal charts, trends & Home pins',
              badge: totalDashboards > 0 ? '$totalDashboards' : null,
              isReorderMode: isReorderMode,
              reorderIndex: reorderIndex,
              onTap: () {
                if (isReorderMode) return;
                Navigator.of(context).push(
                  SlidePageRoute(
                    child: const DashboardsSettingsScreen(),
                  ),
                );
              },
            );
          },
        );

      case 'automations':
        return Builder(
          builder: (context) {
            TemplatesBloc? templatesBloc;
            try {
              templatesBloc = context.watch<TemplatesBloc>();
            } catch (_) {}

            int totalAutomations = 0;
            if (templatesBloc != null) {
              for (final t in templatesBloc.state.templates) {
                final rules = FormulaEvaluator.parseAutomationsFromConfig(t.fieldsConfigJson);
                totalAutomations += rules.length;
              }
            }
            final subtitle = 'Auto-link child logs across categories';

            return _buildCompactSectionBox(
              context,
              icon: Icons.bolt_rounded,
              title: 'Automations',
              subtitle: subtitle,
              badge: totalAutomations > 0 ? '$totalAutomations' : null,
              isReorderMode: isReorderMode,
              reorderIndex: reorderIndex,
              onTap: () {
                if (isReorderMode) return;
                Navigator.of(context).push(
                  SlidePageRoute(
                    child: const AutomationsSettingsScreen(),
                  ),
                );
              },
            );
          },
        );

      case 'log_history':
        return _buildCompactSectionBox(
          context,
          icon: Icons.history_rounded,
          title: 'Log History',
          subtitle: 'Active & deleted logs, created & modified audit trail',
          isReorderMode: isReorderMode,
          reorderIndex: reorderIndex,
          onTap: () {
            if (isReorderMode) return;
            Navigator.of(context).push(
              SlidePageRoute(
                child: const LogHistorySettingsScreen(),
              ),
            );
          },
        );

      case 'data_storage':
        return _buildCompactSectionBox(
          context,
          icon: Icons.storage_rounded,
          title: 'Data & Storage',
          subtitle: 'Local backup, restore & database footprint',
          isReorderMode: isReorderMode,
          reorderIndex: reorderIndex,
          onTap: () {
            if (isReorderMode) return;
            final bloc = context.read<SettingsBloc>();
            Navigator.of(context).push(
              SlidePageRoute(
                child: BlocProvider<SettingsBloc>.value(
                  value: bloc,
                  child: DataStorageSettingsScreen(
                    pickFileOverride: widget.pickFileOverride,
                    savePickerOverride: widget.savePickerOverride,
                  ),
                ),
              ),
            );
          },
        );

      case 'cloud_sync':
      case 'cloud_account':
        return _buildCompactSectionBox(
          context,
          icon: Icons.cloud_outlined,
          title: 'Cloud & Account',
          subtitle: 'Google Sign-In & Drive backup',
          isReorderMode: isReorderMode,
          reorderIndex: reorderIndex,
          onTap: () {
            if (isReorderMode) return;
            AuthBloc? authBloc;
            CloudBackupBloc? cloudBloc;
            try {
              authBloc = context.read<AuthBloc>();
            } catch (_) {}
            try {
              cloudBloc = context.read<CloudBackupBloc>();
            } catch (_) {}

            Widget screen = const CloudSyncSettingsScreen();
            if (cloudBloc != null) {
              screen = BlocProvider<CloudBackupBloc>.value(
                value: cloudBloc,
                child: screen,
              );
            }
            if (authBloc != null) {
              screen = BlocProvider<AuthBloc>.value(
                value: authBloc,
                child: screen,
              );
            }

            Navigator.of(context).push(
              SlidePageRoute(
                child: screen,
              ),
            );
          },
        );

      case 'appearance':
      case 'customization':
        return Builder(
          builder: (context) {
            PreferencesBloc? preferencesBloc;
            try {
              preferencesBloc = context.watch<PreferencesBloc>();
            } catch (_) {}

            final prefState = preferencesBloc?.state;
            final String appearanceSubtitle;
            if (prefState != null) {
              final modeName = prefState.themeMode.name[0].toUpperCase() +
                  prefState.themeMode.name.substring(1);
              final themeName = prefState.useMaterialYou
                  ? 'Material You'
                  : prefState.accentPreset.name;
              appearanceSubtitle = '$modeName • $themeName';
            } else {
              appearanceSubtitle = 'Theme, Material You & color presets';
            }

            return _buildCompactSectionBox(
              context,
              icon: Icons.palette_outlined,
              title: 'Customization',
              subtitle: appearanceSubtitle,
              isReorderMode: isReorderMode,
              reorderIndex: reorderIndex,
              onTap: () {
                if (isReorderMode) return;
                Widget screen = const AppearanceSettingsScreen();
                if (preferencesBloc != null) {
                  screen = BlocProvider<PreferencesBloc>.value(
                    value: preferencesBloc,
                    child: screen,
                  );
                }
                Navigator.of(context).push(
                  SlidePageRoute(
                    child: screen,
                  ),
                );
              },
            );
          },
        );

      case 'privacy':
        return _buildCompactSectionBox(
          context,
          icon: Icons.privacy_tip_outlined,
          title: 'Privacy',
          subtitle: 'Data protection, security & privacy details',
          isReorderMode: isReorderMode,
          reorderIndex: reorderIndex,
          onTap: () {
            if (isReorderMode) return;
            Navigator.of(context).push(
              SlidePageRoute(
                child: const PrivacySettingsScreen(),
              ),
            );
          },
        );

      case 'help':
        return _buildCompactSectionBox(
          context,
          icon: Icons.help_outline_rounded,
          title: 'Help & Guides',
          subtitle: 'Step-by-step guides, pointers, tips & clarifications',
          isReorderMode: isReorderMode,
          reorderIndex: reorderIndex,
          onTap: () {
            if (isReorderMode) return;
            Navigator.of(context).push(
              SlidePageRoute(
                child: const HelpSettingsScreen(),
              ),
            );
          },
        );

      case 'notifications':
        return Builder(
          builder: (context) {
            NotificationsBloc? notificationsBloc;
            try {
              notificationsBloc = context.watch<NotificationsBloc>();
            } catch (_) {}

            final notifState = notificationsBloc?.state;
            final String subtitle;
            if (notifState == null || !notifState.isLoaded) {
              subtitle = 'Reminders, alerts & notification preferences';
            } else {
              final parts = <String>[];
              if (notifState.isEodEffectivelyEnabled) {
                final formattedTime = MaterialLocalizations.of(context)
                    .formatTimeOfDay(notifState.eodTime);
                parts.add('Daily at $formattedTime');
              }
              if (notifState.isDueLogsEffectivelyEnabled) {
                parts.add('Due Logs');
              }
              if (notifState.isAnnouncementsEffectivelyEnabled) {
                parts.add('Updates & Tips');
              }
              subtitle =
                  parts.isEmpty ? 'All notifications off' : parts.join(' • ');
            }

            return _buildCompactSectionBox(
              context,
              icon: Icons.notifications_outlined,
              title: 'Notifications',
              subtitle: subtitle,
              isReorderMode: isReorderMode,
              reorderIndex: reorderIndex,
              onTap: () {
                if (isReorderMode) return;
                Navigator.of(context).push(
                  SlidePageRoute(child: const NotificationSettingsScreen()),
                );
              },
            );
          },
        );
      case 'about':
      default:
        return _buildCompactSectionBox(
          context,
          icon: Icons.info_outline_rounded,
          title: 'About Vidha',
          subtitle: 'Version ${AppLogger.appVersion} • Offline-first personal OS',
          isReorderMode: isReorderMode,
          reorderIndex: reorderIndex,
          onTap: () {
            if (isReorderMode) return;
            Navigator.of(context).push(
              SlidePageRoute(
                child: const AboutSettingsScreen(),
              ),
            );
          },
        );
    }
  }

  Widget _buildCompactSectionBox(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    String? badge,
    bool isReorderMode = false,
    int? reorderIndex,
    required VoidCallback onTap,
  }) {
    final styles = Theme.of(context).extension<AppStyles>() ?? const AppStyles();
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(styles.radiusMedium),
        side: BorderSide(
          color: colorScheme.outlineVariant.withValues(alpha: 0.5),
          width: 1,
        ),
      ),
      color: colorScheme.surfaceContainerHighest,
      child: InkWell(
        borderRadius: BorderRadius.circular(styles.radiusMedium),
        onTap: () {
          AppHaptics.tap();
          onTap();
        },
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: styles.spacingMedium,
            vertical: styles.spacingMedium,
          ),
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
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            title,
                            style: textTheme.titleMedium?.copyWith(
                              color: colorScheme.onSurface,
                              fontWeight: FontWeight.w600,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (badge != null) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: colorScheme.primaryContainer.withValues(alpha: 0.3),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              badge,
                              style: textTheme.labelSmall?.copyWith(
                                color: colorScheme.primary,
                                fontSize: 10,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (isReorderMode && reorderIndex != null)
                ReorderableDragStartListener(
                  index: reorderIndex,
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: colorScheme.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(styles.radiusSmall),
                    ),
                    child: Icon(
                      Icons.drag_handle_rounded,
                      color: colorScheme.primary,
                      size: 22,
                    ),
                  ),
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
}
