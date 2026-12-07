import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/auth/auth_bloc.dart';
import '../../blocs/auth/auth_event.dart';
import '../../blocs/auth/auth_state.dart';
import '../../blocs/cloud_backup/cloud_backup_bloc.dart';
import '../../blocs/goals/goals_bloc.dart';
import '../../blocs/goals/goals_state.dart';
import '../../blocs/logs/logs_bloc.dart';
import '../../blocs/logs/logs_event.dart';
import '../../blocs/logs/logs_state.dart';
import '../../blocs/notifications/notifications_bloc.dart';
import '../../blocs/notifications/notifications_event.dart';
import '../../blocs/preferences/preferences_bloc.dart';
import '../../blocs/templates/templates_bloc.dart';
import '../../blocs/templates/templates_event.dart';
import '../../blocs/templates/templates_state.dart';
import '../../database/database.dart';
import '../../models/app_preferences.dart';
import '../../services/category_order_service.dart';
import '../../services/home_layout_service.dart';
import '../../services/logging/app_logger.dart';
import '../../services/overview_config_service.dart';
import '../../utils/app_haptics.dart';
import '../../services/preferences/preferences_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/greeting_helper.dart';
import '../../utils/slide_page_route.dart';
import '../../widgets/app_notification.dart';
import '../../widgets/bootup_animations.dart';
import '../../widgets/category_picker_modal.dart';
import '../../widgets/dotted_add_card.dart';
import '../logs/quick_log_bottom_sheet.dart';
import '../notifications/notification_history_screen.dart';
import '../settings/about_settings_screen.dart';
import '../templates/import_logs_modal.dart';
import 'activity_hub_widget.dart';
import 'calendar_card.dart';
import 'day_inspection_sheet.dart';
import '../../models/custom_dashboard_models.dart';
import '../../models/goal_dashboard_models.dart';
import '../../models/goal_models.dart';
import '../../services/custom_dashboard_service.dart';
import '../../services/goal_dashboard_service.dart';
import '../../widgets/custom_charts/custom_dashboard_card.dart';
import '../../widgets/goal_charts/goal_dashboard_card.dart';
import '../settings/create_custom_dashboard_sheet.dart';
import 'overview_card.dart';

/// The Home Screen serves as Vidha's daily hub and front door.
///
/// Features:
/// - 2-row greeting and date with auto and manual marquee scrolling for greetings.
/// - Category filter chips displaying each category's distinct accent color.
/// - Inline Edit Mode (entered via Edit button or long-pressing any section) with
///   drag-to-reorder, remove (✕) badge, and bottom (+ Add) button.
/// - Separated Overview dashboard (Daily default, custom numeric aggregations, no top tags).
/// - Separated Activity Calendar with subtle today border, separate Today button, and week view.
class HomeScreen extends StatefulWidget {
  final DateTime? testTime;
  final int? greetingSeed;
  final ValueChanged<int>? onNavigateToTab;
  final bool? enableSignInPromptOverride;

  static _HomeScreenState? _activeInstance;

  /// Resets the Home tab to default state: 'All' category filter, not in edit mode,
  /// and scrolled to the top.
  static void resetToHomeDefaults() {
    _activeInstance?.resetToDefaults();
  }

  /// Exits edit mode on the Home tab while preserving category selection and scroll offset.
  static void exitEditModeIfNeeded() {
    _activeInstance?._exitEditModeIfNeeded();
  }

  /// Enters edit mode on the Home tab so the user can customize the layout.
  static void enterEditMode() {
    _activeInstance?._enterEditMode();
  }

  /// Opens the Quick Log category picker if the Quick Actions dashboard is visible on Home.
  static void openQuickLogFromNotification() {
    _activeInstance?._openQuickLogFromNotification();
  }

  const HomeScreen({
    super.key,
    this.testTime,
    this.greetingSeed,
    this.onNavigateToTab,
    this.enableSignInPromptOverride,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String? _selectedTemplateId; // null represents "All Categories"
  bool _isEditMode = false;
  bool _interactiveSignInInitiated = false;
  bool _pendingNotificationPromptAfterAuth = false;
  bool _signInPromptCheckedThisSession = false;
  bool _notificationPromptCheckedThisSession = false;
  late int _greetingSeed;
  final ScrollController _scrollController = ScrollController();
  final BootupAnimationCoordinator _bootupCoordinator = BootupAnimationCoordinator();
  bool _bootupFallbackReady = false;
  bool _homeServicesReady = false;
  Timer? _bootupFallbackTimer;
  String? _lastSwapTargetId;

  @override
  void initState() {
    super.initState();
    HomeScreen._activeInstance = this;
    _greetingSeed = widget.greetingSeed ?? (DateTime.now().millisecondsSinceEpoch % 100000);
    if (!WidgetsBinding.instance.runtimeType.toString().contains('Test')) {
      _bootupFallbackTimer = Timer(const Duration(milliseconds: 450), () {
        if (mounted && !_bootupFallbackReady) {
          setState(() {
            _bootupFallbackReady = true;
          });
        }
      });
    } else {
      _bootupFallbackReady = true;
      _homeServicesReady = true;
    }
    Future.wait([
      CategoryOrderService.loadOrder(),
      HomeLayoutService.loadLayout(),
      GoalDashboardService.loadDashboards(),
      CustomDashboardService.loadDashboards(),
      OverviewConfigService.loadConfig(),
    ]).then((_) {
      if (mounted) {
        setState(() {
          _homeServicesReady = true;
        });
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      try {
        final authState = context.read<AuthBloc>().state;
        if (authState is Unauthenticated && authState.errorMessage == null) {
          _maybeShowSignInPrompt();
        } else if (authState is Authenticated && _shouldEvaluateSignInPrompt) {
          _maybeRequestNotificationPermission();
        }
      } catch (_) {}
    });
  }

  bool get _shouldEvaluateSignInPrompt {
    if (widget.enableSignInPromptOverride != null) {
      return widget.enableSignInPromptOverride!;
    }
    return !WidgetsBinding.instance.runtimeType.toString().contains('Test');
  }

  Future<void> _maybeShowSignInPrompt() async {
    if (_signInPromptCheckedThisSession || !_shouldEvaluateSignInPrompt) return;
    _signInPromptCheckedThisSession = true;

    if (!mounted) return;
    final isCurrentRoute = ModalRoute.of(context)?.isCurrent ?? true;
    if (!isCurrentRoute) return;

    final shouldShow = await PreferencesService.shouldShowSignInPrompt(
      now: widget.testTime,
    );
    if (!shouldShow || !mounted) {
      await _maybeRequestNotificationPermission();
      return;
    }

    final authBloc = context.read<AuthBloc>();
    if (authBloc.state is! Unauthenticated) {
      await _maybeRequestNotificationPermission();
      return;
    }

    // Record timestamp before showing so dismissing or closing the app respects the cooldown.
    await PreferencesService.setLastSignInPromptTime(widget.testTime ?? DateTime.now());
    if (!mounted) return;

    bool startedSignInFromSheet = false;

    final styles = Theme.of(context).extension<AppStyles>() ?? const AppStyles();
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(styles.radiusLarge)),
      ),
      builder: (sheetCtx) {
        return SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              styles.spacingLarge,
              styles.spacingSmall,
              styles.spacingLarge,
              styles.spacingLarge,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: colorScheme.primaryContainer,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.cloud_sync_outlined,
                        color: colorScheme.onPrimaryContainer,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        'Back up your ledger to Google Drive',
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: colorScheme.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  'Sign in once with Google to automatically back up your categories, logs, and goals to your private Google Drive AppData folder.',
                  style: textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    key: const Key('signin_prompt_continue_button'),
                    icon: const Icon(Icons.login_rounded),
                    label: const Text('Continue with Google'),
                    onPressed: () {
                      startedSignInFromSheet = true;
                      Navigator.of(sheetCtx).pop();
                      _interactiveSignInInitiated = true;
                      authBloc.add(const AuthSignInRequested());
                    },
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: TextButton(
                    key: const Key('signin_prompt_later_button'),
                    onPressed: () => Navigator.of(sheetCtx).pop(),
                    child: const Text('Not now'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (!mounted) return;
    if (startedSignInFromSheet) {
      // Wait for the Google Sign-In popup to finish before triggering OS notification dialog.
      _pendingNotificationPromptAfterAuth = true;
    } else {
      await _maybeRequestNotificationPermission();
    }
  }

  /// Directly triggers the OS notification permission dialog when not yet granted
  /// and the 7-day prompt cooldown has elapsed.
  Future<void> _maybeRequestNotificationPermission() async {
    if (_notificationPromptCheckedThisSession || !_shouldEvaluateSignInPrompt) {
      return;
    }
    _notificationPromptCheckedThisSession = true;

    if (!mounted) return;
    final isCurrentRoute = ModalRoute.of(context)?.isCurrent ?? true;
    if (!isCurrentRoute) return;

    NotificationsBloc? notifBloc;
    try {
      notifBloc = context.read<NotificationsBloc>();
    } catch (_) {}
    if (notifBloc == null || notifBloc.state.osPermissionGranted) return;

    final shouldPrompt = await PreferencesService.shouldShowNotificationPrompt(
      now: widget.testTime,
    );
    if (!shouldPrompt || !mounted) return;

    await PreferencesService.setLastNotificationPromptTime(
      widget.testTime ?? DateTime.now(),
    );
    if (!mounted) return;

    AppLogger.info('HomeScreen', 'Requesting post-install OS notification permission');
    notifBloc.add(const RequestNotificationPermissionRequested());
  }

  @override
  void dispose() {
    _bootupFallbackTimer?.cancel();
    if (HomeScreen._activeInstance == this) {
      HomeScreen._activeInstance = null;
    }
    _scrollController.dispose();
    super.dispose();
  }

  void resetToDefaults() {
    _isEditMode = false;
    _selectedTemplateId = null;
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        0.0,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
    if (mounted) {
      setState(() {});
    }
  }

  void _exitEditModeIfNeeded() {
    if (_isEditMode && mounted) {
      setState(() {
        _isEditMode = false;
      });
    }
  }

  void _refreshHome() {
    AppHaptics.tap();
    setState(() {
      _greetingSeed = DateTime.now().millisecondsSinceEpoch % 100000;
      _bootupCoordinator.bumpEpoch();
    });
    CategoryOrderService.loadOrder().then((_) {
      if (mounted) setState(() {});
    });
    HomeLayoutService.loadLayout().then((_) {
      if (mounted) setState(() {});
    });
    GoalDashboardService.loadDashboards().then((_) {
      if (mounted) setState(() {});
    });
    CustomDashboardService.loadDashboards().then((_) {
      if (mounted) setState(() {});
    });
    OverviewConfigService.loadConfig().then((_) {
      if (mounted) setState(() {});
    });
    try {
      context.read<LogsBloc>().add(const LoadLogsRequested());
    } catch (_) {}
    try {
      context.read<TemplatesBloc>().add(LoadTemplatesRequested());
    } catch (_) {}
  }

  void _handleQuickLog({
    required BuildContext context,
    required List<Template> templates,
    Template? selectedTemplate,
  }) {
    if (selectedTemplate != null) {
      QuickLogBottomSheet.show(context, template: selectedTemplate);
      return;
    }
    if (templates.isEmpty) {
      widget.onNavigateToTab?.call(1);
      return;
    }
    if (templates.length == 1) {
      QuickLogBottomSheet.show(context, template: templates.first);
      return;
    }
    _showCategoryPickerForQuickLog(context, templates);
  }

  void _showCategoryPickerForQuickLog(BuildContext context, List<Template> templates) async {
    final sorted = CategoryOrderService.sortTemplates(
      templates: templates,
      getId: (t) => t.id,
    );
    if (!mounted) return;
    final selected = await CategoryPickerModal.show(
      context,
      templates: sorted,
      title: 'Select Category for Quick Log',
    );
    if (!mounted || selected == null) return;
    QuickLogBottomSheet.show(this.context, template: selected);
  }

  Future<void> _openQuickLogFromNotification() async {
    if (!mounted) return;
    await HomeLayoutService.loadLayout();
    if (!mounted) return;

    final hasQuickActions = HomeLayoutService.layoutNotifier.value.any(
      (section) =>
          section.id == HomeSectionIds.quickActions && section.isVisible,
    );
    if (!hasQuickActions) {
      // User removed/hid Quick Actions from Home: just show Home tab.
      return;
    }

    try {
      final templatesBloc = context.read<TemplatesBloc>();
      var templatesState = templatesBloc.state;
      if (templatesState.status != TemplatesStatus.success) {
        templatesState = await templatesBloc.stream
            .firstWhere((s) => s.status == TemplatesStatus.success)
            .timeout(const Duration(seconds: 3));
      }
      if (!mounted) return;
      if (templatesState.templates.isEmpty) {
        widget.onNavigateToTab?.call(1);
      } else {
        _showCategoryPickerForQuickLog(context, templatesState.templates);
      }
    } catch (_) {}
  }

  void _enterEditMode() {
    AppHaptics.heavy();
    setState(() {
      _isEditMode = true;
    });
  }

  void _exitEditMode() {
    setState(() {
      _isEditMode = false;
    });
  }

  void _removeSection(String sectionId) {
    final current = List<HomeSectionConfig>.from(HomeLayoutService.layoutNotifier.value);
    final idx = current.indexWhere((s) => s.id == sectionId);
    if (idx != -1) {
      if (sectionId.startsWith('spacing') || sectionId.startsWith('goal_')) {
        current.removeAt(idx);
      } else {
        current[idx] = current[idx].copyWith(isVisible: false);
      }
      HomeLayoutService.saveLayout(current);
    }
  }

  void _reorderSections(int oldIndex, int newIndex) {
    final allSections = List<HomeSectionConfig>.from(HomeLayoutService.layoutNotifier.value);
    final visible = allSections.where((s) => s.isVisible).toList();
    final moved = visible.removeAt(oldIndex);
    visible.insert(newIndex, moved);

    // Reconstruct list keeping hidden sections intact
    final hidden = allSections.where((s) => !s.isVisible).toList();
    final updated = [...visible, ...hidden];
    HomeLayoutService.saveLayout(updated);
  }

  void _showAddSectionSheet(BuildContext context) {
    final allSections = HomeLayoutService.layoutNotifier.value;

    GoalsState? goalsState;
    try {
      goalsState = context.read<GoalsBloc>().state;
    } catch (_) {}
    final templates = context.read<TemplatesBloc>().state.templates;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      enableDrag: false,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final theme = Theme.of(ctx);
        final colorScheme = theme.colorScheme;
        final textTheme = theme.textTheme;

        return Material(
          color: colorScheme.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Add Cards',
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 8),
                    // Goal Card option
                    ListTile(
                      key: const Key('add_card_goal'),
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(
                        radius: 16,
                        backgroundColor: colorScheme.tertiaryContainer,
                        child: Icon(Icons.track_changes_rounded, color: colorScheme.onTertiaryContainer, size: 18),
                      ),
                      title: const Text('Goal Card', style: TextStyle(fontWeight: FontWeight.w600)),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () {
                        Navigator.of(ctx).pop();
                        _showSelectGoalToAddSheet(context, goalsState, templates);
                      },
                    ),
                    const Divider(height: 10),
                    // Custom Dashboard option
                    ListTile(
                      key: const Key('add_card_custom_dashboard'),
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(
                        radius: 16,
                        backgroundColor: colorScheme.primaryContainer,
                        child: Icon(Icons.dashboard_customize_outlined, color: colorScheme.onPrimaryContainer, size: 18),
                      ),
                      title: const Text('Custom Dashboard', style: TextStyle(fontWeight: FontWeight.w600)),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () {
                        Navigator.of(ctx).pop();
                        _showSelectCustomDashboardToAddSheet(context, templates);
                      },
                    ),
                    const Divider(height: 10),
                    // Spacing Card option (can add any number of spacing cards)
                    ListTile(
                      key: const Key('add_card_spacing'),
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(
                        radius: 16,
                        backgroundColor: colorScheme.secondaryContainer,
                        child: Icon(Icons.space_bar_rounded, color: colorScheme.onSecondaryContainer, size: 18),
                      ),
                      title: const Text('Spacing Card', style: TextStyle(fontWeight: FontWeight.w600)),
                      trailing: FilledButton.tonalIcon(
                        style: FilledButton.styleFrom(visualDensity: VisualDensity.compact),
                        icon: const Icon(Icons.add_rounded, size: 16),
                        label: const Text('Add'),
                        onPressed: () async {
                          AppHaptics.confirm();
                          Navigator.of(ctx).pop();
                          await HomeLayoutService.addSpacingSection();
                          if (mounted) {
                            setState(() {});
                            WidgetsBinding.instance.addPostFrameCallback((_) {
                              if (_scrollController.hasClients) {
                                _scrollController.animateTo(
                                  _scrollController.position.maxScrollExtent,
                                  duration: const Duration(milliseconds: 300),
                                  curve: Curves.easeOut,
                                );
                              }
                            });
                          }
                        },
                      ),
                    ),
                    const Divider(height: 12),
                    for (final def in HomeLayoutService.definitions) ...[
                      Builder(builder: (context) {
                        final isAdded = allSections.any((s) => s.id == def.id && s.isVisible);

                        return ListTile(
                          key: Key('add_card_${def.id}'),
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          leading: CircleAvatar(
                            radius: 16,
                            backgroundColor: isAdded
                                ? colorScheme.surfaceContainerHighest
                                : colorScheme.primaryContainer,
                            child: Icon(
                              def.icon,
                              color: isAdded
                                  ? colorScheme.onSurfaceVariant
                                  : colorScheme.onPrimaryContainer,
                              size: 18,
                            ),
                          ),
                          title: Text(
                            def.title,
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: isAdded ? colorScheme.onSurfaceVariant : colorScheme.onSurface,
                            ),
                          ),
                          trailing: isAdded
                              ? Container(
                                  key: Key('added_badge_${def.id}'),
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: colorScheme.surfaceContainerHighest,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    'Added',
                                    style: textTheme.labelSmall?.copyWith(color: colorScheme.onSurfaceVariant),
                                  ),
                                )
                              : FilledButton.tonalIcon(
                                  key: Key('add_button_${def.id}'),
                                  style: FilledButton.styleFrom(visualDensity: VisualDensity.compact),
                                  icon: const Icon(Icons.add_rounded, size: 16),
                                  label: const Text('Add'),
                                  onPressed: () {
                                    AppHaptics.confirm();
                                    final current = List<HomeSectionConfig>.from(HomeLayoutService.layoutNotifier.value);
                                    final idx = current.indexWhere((s) => s.id == def.id);
                                    if (idx != -1) {
                                      final restored = current.removeAt(idx).copyWith(
                                        isVisible: true,
                                        resetHeight: true,
                                      );
                                      current.add(restored);
                                      HomeLayoutService.saveLayout(current);
                                    } else {
                                      current.add(HomeSectionConfig(id: def.id, isVisible: true));
                                      HomeLayoutService.saveLayout(current);
                                    }
                                    Navigator.of(ctx).pop();
                                    WidgetsBinding.instance.addPostFrameCallback((_) {
                                      if (_scrollController.hasClients) {
                                        _scrollController.animateTo(
                                          _scrollController.position.maxScrollExtent,
                                          duration: const Duration(milliseconds: 300),
                                          curve: Curves.easeOut,
                                        );
                                      }
                                    });
                                  },
                                ),
                        );
                      }),
                    ],
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  void _showSelectCustomDashboardToAddSheet(
    BuildContext context,
    List<Template> templates,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final templateMap = {for (final t in templates) t.id: t};

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      enableDrag: false,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final dashboards = CustomDashboardService.dashboardsNotifier.value;
        return Material(
          color: colorScheme.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Custom Dashboards',
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: colorScheme.onSurface,
                        ),
                      ),
                      FilledButton.tonalIcon(
                        style: FilledButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                        ),
                        icon: const Icon(Icons.add_rounded, size: 16),
                        label: const Text('New'),
                        onPressed: () async {
                          Navigator.of(ctx).pop();
                          final picked =
                              await CategoryPickerModal.showForDashboard(
                            context,
                            templates: templates,
                          );
                          if (picked.cancelled || !context.mounted) return;
                          await CreateCustomDashboardSheet.show(
                            context,
                            initialTemplateIds:
                                picked.templates.map((t) => t.id).toList(),
                          );
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (dashboards.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: Center(
                        child: Text(
                          'No custom dashboards yet. Tap New to create one.',
                          style: textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    )
                  else
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxHeight: MediaQuery.of(ctx).size.height * 0.45,
                      ),
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: dashboards.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (_, index) {
                          final d = dashboards[index];
                          final t = d.templateId != null
                              ? templateMap[d.templateId!]
                              : null;
                          final added =
                              HomeLayoutService.isCustomDashboardAdded(d.id);
                          return ListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            leading: CircleAvatar(
                              radius: 16,
                              backgroundColor: colorScheme.primaryContainer,
                              child: t?.icon != null
                                  ? Text(t!.icon!)
                                  : Icon(
                                      Icons.dashboard_customize_outlined,
                                      size: 16,
                                      color: colorScheme.onPrimaryContainer,
                                    ),
                            ),
                            title: Text(
                              d.title,
                              style: const TextStyle(fontWeight: FontWeight.w600),
                            ),
                            subtitle: Text(
                              '${d.variant.label} • ${t?.name ?? 'All Categories'}',
                              style: textTheme.labelSmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                            trailing: added
                                ? Icon(Icons.check_rounded, color: colorScheme.primary)
                                : IconButton(
                                    icon: const Icon(Icons.add_circle_outline_rounded),
                                    onPressed: () async {
                                      await HomeLayoutService
                                          .addCustomDashboardSection(
                                        d.id,
                                        title: d.title,
                                      );
                                      if (ctx.mounted) Navigator.of(ctx).pop();
                                    },
                                  ),
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _showSelectGoalToAddSheet(
    BuildContext context,
    GoalsState? goalsState,
    List<Template> templates,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;

    final allGoals = goalsState?.goals.where((g) => g.status != 'archived').toList() ?? [];
    final templateMap = {for (final t in templates) t.id: t};

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      enableDrag: false,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Material(
          color: colorScheme.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Select Goal to Add',
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (allGoals.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 20),
                      child: Center(
                        child: Text(
                          'No active goals available. Create a goal first in a category.',
                          style: textTheme.bodySmall?.copyWith(color: colorScheme.onSurfaceVariant),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    )
                  else
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxHeight: MediaQuery.of(ctx).size.height * 0.5,
                      ),
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: allGoals.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (_, index) {
                          final goal = allGoals[index];
                          final template = templateMap[goal.templateId];
                          final catColor = template?.colorSeed != null
                              ? Color(template!.colorSeed!)
                              : colorScheme.primary;
                          final isAlreadyAdded = HomeLayoutService.isGoalAdded(goal.id);

                          return ListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            leading: CircleAvatar(
                              radius: 16,
                              backgroundColor: catColor.withValues(alpha: 0.15),
                              child: template?.icon != null
                                  ? Text(template!.icon!, style: const TextStyle(fontSize: 14))
                                  : Icon(Icons.track_changes_rounded, color: catColor, size: 16),
                            ),
                            title: Text(
                              goal.title,
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: isAlreadyAdded ? colorScheme.onSurfaceVariant : colorScheme.onSurface,
                              ),
                            ),
                            subtitle: Text(
                              template?.name ?? 'Category',
                              style: textTheme.bodySmall?.copyWith(color: colorScheme.onSurfaceVariant),
                            ),
                            trailing: isAlreadyAdded
                                ? Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: colorScheme.surfaceContainerHighest,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      'Added',
                                      style: textTheme.labelSmall?.copyWith(color: colorScheme.onSurfaceVariant),
                                    ),
                                  )
                                : FilledButton.tonalIcon(
                                    style: FilledButton.styleFrom(visualDensity: VisualDensity.compact),
                                    icon: const Icon(Icons.add_rounded, size: 16),
                                    label: const Text('Add'),
                                    onPressed: () async {
                                      AppHaptics.confirm();
                                      Navigator.of(ctx).pop();
                                      await HomeLayoutService.addGoalSection(goal.id, goalTitle: goal.title);
                                      if (mounted) {
                                        setState(() {});
                                        WidgetsBinding.instance.addPostFrameCallback((_) {
                                          if (_scrollController.hasClients) {
                                            _scrollController.animateTo(
                                              _scrollController.position.maxScrollExtent,
                                              duration: const Duration(milliseconds: 300),
                                              curve: Curves.easeOut,
                                            );
                                          }
                                        });
                                      }
                                    },
                                  ),
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  /// Returns true when [section] is a pinned single-metric Summary dashboard
  /// or a custom Summary/Upcoming dashboard eligible for 2-per-row layout.
  bool _canUseHalfWidth(HomeSectionConfig section, GoalsState? goalsState) {
    final customId = HomeLayoutService.parseCustomSection(section.id);
    if (customId != null) {
      final cfg = CustomDashboardService.findById(customId);
      if (cfg == null) return false;
      if (cfg.variant == CustomDashboardVariant.upcoming) return true;
      if (cfg.variant == CustomDashboardVariant.summary) {
        return cfg.effectiveMetrics.length <= 1;
      }
      return false;
    }

    final parsed = HomeLayoutService.parseGoalSection(section.id);
    if (parsed == null || goalsState == null) return false;
    Goal? goal;
    for (final g in goalsState.goals) {
      if (g.id == parsed.goalId) {
        goal = g;
        break;
      }
    }
    if (goal == null) return false;
    final dashConfig = GoalDashboardService.findDashboard(
      goal,
      parsed.dashboardId,
    );
    if (dashConfig?.variant != GoalDashboardVariant.ultraCompact &&
        !(dashConfig?.isDefaultCurrent ?? true)) {
      return false;
    }
    final metrics = GoalMetricDefinition.parseList(
      goal.metricsJson,
      fallbackTitle: goal.title,
      fallbackFormula: goal.formula,
      fallbackUnit: goal.unitLabel,
      fallbackCondition: goal.targetCondition,
    );
    return metrics.length == 1;
  }

  Widget _wrapSectionWithDimensions({
    required Widget child,
    required HomeSectionConfig section,
    required double maxWidth,
  }) {
    if (section.customHeight != null && section.isResizable) {
      return SizedBox(
        width: maxWidth,
        height: section.customHeight,
        child: child,
      );
    }
    return SizedBox(width: maxWidth, child: child);
  }

  Widget _buildNotificationBellButton(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    NotificationsBloc? notificationsBloc;
    try {
      notificationsBloc = context.watch<NotificationsBloc>();
    } catch (_) {
      notificationsBloc = null;
    }

    final unreadCount = notificationsBloc?.state.unreadCount ?? 0;

    return IconButton(
      key: const Key('home_notifications_button'),
      tooltip: 'Notifications',
      icon: unreadCount > 0
          ? Badge(
              label: Text(
                unreadCount > 99 ? '99+' : '$unreadCount',
                style: textTheme.labelSmall?.copyWith(
                  color: colorScheme.onPrimary,
                  fontSize: 10,
                ),
              ),
              backgroundColor: colorScheme.primary,
              child: const Icon(Icons.notifications_outlined),
            )
          : const Icon(Icons.notifications_outlined),
      onPressed: () {
        AppHaptics.tap();
        Navigator.of(context).push(
          SlidePageRoute(
            child: const NotificationHistoryScreen(),
          ),
        );
      },
    );
  }

  Widget _buildQuickActionsRow({
    required BuildContext context,
    required ColorScheme colorScheme,
    required List<Template> templates,
    required Template? selectedTemplate,
  }) {
    final categoryAccent = selectedTemplate?.colorSeed != null
        ? Color(selectedTemplate!.colorSeed!)
        : null;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2.0),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              key: const Key('home_import_button'),
              icon: Icon(
                Icons.file_download_outlined,
                size: 18,
                color: categoryAccent,
              ),
              label: Text(
                'Import',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: categoryAccent,
                ),
              ),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 12),
                side: BorderSide(
                  color: categoryAccent != null
                      ? categoryAccent.withValues(alpha: 0.8)
                      : colorScheme.outlineVariant.withValues(alpha: 0.6),
                  width: categoryAccent != null ? 1.5 : 1.0,
                ),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                backgroundColor: categoryAccent != null
                    ? categoryAccent.withValues(alpha: 0.08)
                    : Colors.transparent,
              ),
              onPressed: () {
                ImportLogsModal.show(
                  context,
                  template: selectedTemplate,
                );
              },
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: FilledButton.icon(
              key: const Key('home_quick_log_button'),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text(
                'Quick Log',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 12),
                backgroundColor: categoryAccent,
                foregroundColor: categoryAccent != null
                    ? (ThemeData.estimateBrightnessForColor(categoryAccent) == Brightness.dark
                        ? Colors.white
                        : Colors.black)
                    : null,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () {
                AppHaptics.tap();
                _handleQuickLog(
                  context: context,
                  templates: templates,
                  selectedTemplate: selectedTemplate,
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final styles = theme.extension<AppStyles>() ?? const AppStyles();

    final now = widget.testTime ?? DateTime.now();
    final greeting = GreetingHelper.getGreeting(time: now, seed: widget.greetingSeed ?? _greetingSeed);
    final dateStr = GreetingHelper.formatDateHeader(now);

    PreferencesState? preferencesState;
    try {
      preferencesState = context.watch<PreferencesBloc>().state;
    } catch (_) {}
    final firstDayOfWeek = preferencesState?.firstDayOfWeek ?? FirstDayOfWeek.monday;
    final autoScrollHorizontalLists = preferencesState?.autoScrollHorizontalLists ?? true;
    final bootupAnimationsEnabled = preferencesState?.bootupAnimations ?? true;

    AuthBloc? authBloc;
    try {
      authBloc = context.watch<AuthBloc>();
    } catch (_) {}
    final isSignedIn = authBloc?.state is Authenticated;
    final isSigningIn = authBloc?.state is AuthLoading;

    CloudBackupBloc? cloudBloc;
    try {
      cloudBloc = context.watch<CloudBackupBloc>();
    } catch (_) {}
    final isBackingUp = cloudBloc?.state is CloudBackupLoading;
    final isLoading = isBackingUp || isSigningIn;

    GoalsState? goalsState;
    try {
      goalsState = context.watch<GoalsBloc>().state;
    } catch (_) {}
    if (goalsState != null) {
      for (final g in goalsState.goals) {
        HomeLayoutService.goalTitles[g.id] = g.title;
      }
    }

    Widget body = Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            ValueListenableBuilder<List<HomeSectionConfig>>(
              valueListenable: HomeLayoutService.layoutNotifier,
              builder: (context, sections, _) {
                final visibleSections = sections.where((s) => s.isVisible).toList();
                final isCategoryBarVisible = visibleSections.any((s) => s.id == HomeSectionIds.categoryFilter);
                final effectiveSelectedTemplateId = isCategoryBarVisible ? _selectedTemplateId : null;

                return BlocBuilder<TemplatesBloc, TemplatesState>(
                  builder: (context, templatesState) {
                    final templates = CategoryOrderService.sortTemplates(
                      templates: templatesState.templates,
                      getId: (t) => t.id,
                    );
                    final templateMap = {for (final t in templates) t.id: t};
                    final selectedTemplate = effectiveSelectedTemplateId != null
                        ? templateMap[effectiveSelectedTemplateId]
                        : null;

                    // Apply category accent color to dashboard cards when a category is selected
                    ThemeData dashboardTheme = theme;
                    if (selectedTemplate != null && selectedTemplate.colorSeed != null) {
                      final categoryColor = Color(selectedTemplate.colorSeed!);
                      dashboardTheme = theme.copyWith(
                        colorScheme: ColorScheme.fromSeed(
                          seedColor: categoryColor,
                          brightness: theme.brightness,
                        ),
                      );
                    }

                    return BlocBuilder<LogsBloc, LogsState>(
                      builder: (context, logsState) {
                        final allLogs = logsState.logs;
                        final bool isBootupReady = _bootupFallbackReady ||
                            (_homeServicesReady &&
                                (preferencesState?.isLoaded ?? true) &&
                                logsState.status != LogsStatus.initial &&
                                logsState.status != LogsStatus.loading &&
                                (goalsState == null ||
                                    (goalsState.status != GoalsStatus.initial &&
                                        goalsState.status != GoalsStatus.loading)));

                        // Activity Calendar reads directly from persisted logs and materialized scheduledLogs
                        final List<ScheduledLog> allCalendarScheduled = logsState.scheduledLogs;

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // 1. Pinned App Header Row (stays fixed at top while scrolling)
                            Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: styles.spacingMedium,
                                vertical: styles.spacingSmall,
                              ),
                              child: SizedBox(
                                height: 48.0,
                                child: Row(
                                  children: [
                                    InkWell(
                                      key: const Key('home_vidha_about_button'),
                                      borderRadius: BorderRadius.circular(styles.radiusSmall),
                                      onTap: () {
                                        Navigator.of(context).push(
                                          SlidePageRoute(
                                            child: const AboutSettingsScreen(),
                                          ),
                                        );
                                      },
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            SizedBox(
                                              width: 38,
                                              height: 38,
                                              child: Image.asset(
                                                'assets/logo/logo_transparent.png',
                                                fit: BoxFit.contain,
                                                errorBuilder: (context, error, stackTrace) => Icon(
                                                  Icons.auto_stories_rounded,
                                                  size: 30,
                                                  color: colorScheme.primary,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 10),
                                            Text(
                                              'Vidha',
                                              style: textTheme.headlineSmall?.copyWith(
                                                fontWeight: FontWeight.w800,
                                                letterSpacing: -0.5,
                                                color: colorScheme.onSurface,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    const Spacer(),
                                    // In edit mode: Reset and Done buttons
                                    if (_isEditMode) ...[
                                      OutlinedButton.icon(
                                        key: const Key('home_edit_reset_button'),
                                        icon: const Icon(Icons.restore_rounded, size: 16),
                                        label: const Text('Reset'),
                                        style: OutlinedButton.styleFrom(
                                          visualDensity: VisualDensity.compact,
                                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                        ),
                                        onPressed: () async {
                                          AppHaptics.tap();
                                          await HomeLayoutService.resetToDefault();
                                          if (!mounted) return;
                                          setState(() {});
                                          if (!context.mounted) return;
                                          AppNotification.show(context, 'Layout reset to default');
                                        },
                                      ),
                                      const SizedBox(width: 8),
                                      FilledButton.icon(
                                        key: const Key('home_edit_done_button'),
                                        icon: const Icon(Icons.check_rounded, size: 16),
                                        label: const Text('Done'),
                                        style: FilledButton.styleFrom(
                                          visualDensity: VisualDensity.compact,
                                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                        ),
                                        onPressed: _exitEditMode,
                                      ),
                                    ] else ...[
                                      IconButton(
                                        key: const Key('home_cloud_sync_button'),
                                        icon: isLoading
                                            ? SizedBox(
                                                width: 18,
                                                height: 18,
                                                child: CircularProgressIndicator(
                                                  strokeWidth: 2,
                                                  color: colorScheme.primary,
                                                ),
                                              )
                                            : Icon(
                                                Icons.cloud_sync_outlined,
                                                color: isSignedIn
                                                    ? colorScheme.primary
                                                    : colorScheme.onSurfaceVariant,
                                              ),
                                        tooltip: isSignedIn
                                            ? (isBackingUp ? 'Backing up...' : 'Backup to Cloud')
                                            : (isSigningIn ? 'Signing in with Google...' : 'Sign in with Google to sync'),
                                        onPressed: !isLoading
                                            ? () {
                                                AppHaptics.tap();
                                                final currentAuthBloc = context.read<AuthBloc>();
                                                if (currentAuthBloc.state is! Authenticated) {
                                                  _interactiveSignInInitiated = true;
                                                  currentAuthBloc.add(const AuthSignInRequested());
                                                } else {
                                                  try {
                                                    final currentCloudBloc = context.read<CloudBackupBloc>();
                                                    currentCloudBloc.add(
                                                      const UploadCloudBackupRequested(),
                                                    );
                                                  } catch (_) {}
                                                }
                                              }
                                            : null,
                                      ),
                                      _buildNotificationBellButton(context),
                                    ],
                                  ],
                                ),
                              ),
                            ),

                            // Spacing between header bar and scrollable content
                            const SizedBox(height: 8),

                            // 2. Scrollable Body
                            Expanded(
                              child: RefreshIndicator(
                                onRefresh: () async {
                                  AppHaptics.tap();
                                  _refreshHome();
                                },
                                child: ListView(
                                  controller: _scrollController,
                                  padding: EdgeInsets.fromLTRB(
                                    styles.spacingMedium,
                                    0,
                                    styles.spacingMedium,
                                    _isEditMode ? 96.0 : styles.spacingLarge,
                                  ),
                                  children: [
                                    // Sections based on HomeLayoutService
                                    LayoutBuilder(
                                      builder: (context, constraints) {
                                  if (_isEditMode) {
                                    final fullWidth = constraints.maxWidth;
                                    final halfWidth = ((fullWidth - 12.0) / 2.0).floorToDouble();
                                    return Wrap(
                                      spacing: 12,
                                      runSpacing: 16,
                                      children: [
                                        for (int index = 0; index < visibleSections.length; index++)
                                          Builder(
                                            key: ValueKey(visibleSections[index].id),
                                            builder: (context) {
                                              final section = visibleSections[index];
                                              final canHalfWidth = _canUseHalfWidth(section, goalsState);
                                              final isHalfWidth = canHalfWidth && section.colSpan < 3;
                                              final cardWidth = isHalfWidth ? halfWidth : fullWidth;

                                              return DragTarget<String>(
                                                onWillAcceptWithDetails: (details) {
                                                  final draggedId = details.data;
                                                  if (draggedId == section.id) {
                                                    _lastSwapTargetId = null;
                                                    return false;
                                                  }
                                                  if (_lastSwapTargetId != section.id) {
                                                    _lastSwapTargetId = section.id;
                                                    final fromIdx = visibleSections
                                                        .indexWhere((s) => s.id == draggedId);
                                                    final toIdx = visibleSections
                                                        .indexWhere((s) => s.id == section.id);
                                                    if (fromIdx != -1 &&
                                                        toIdx != -1 &&
                                                        fromIdx != toIdx) {
                                                      WidgetsBinding.instance
                                                          .addPostFrameCallback((_) {
                                                        if (mounted) {
                                                          AppHaptics.selection();
                                                          _reorderSections(fromIdx, toIdx);
                                                        }
                                                      });
                                                    }
                                                  }
                                                  return true;
                                                },
                                                onLeave: (_) {
                                                  if (_lastSwapTargetId == section.id) {
                                                    _lastSwapTargetId = null;
                                                  }
                                                },
                                                onAcceptWithDetails: (_) {
                                                  _lastSwapTargetId = null;
                                                },
                                                builder: (context, candidateData, _) {
                                                  final isDropTarget = candidateData.isNotEmpty;
                                                  return SizedBox(
                                                    width: cardWidth,
                                                    child: _ResizableEditCard(
                                                      key: Key('resizable_card_${section.id}'),
                                                      index: index,
                                                      section: section,
                                                      cardWidth: cardWidth,
                                                      isDropTarget: isDropTarget,
                                                      isHalfWidth: isHalfWidth,
                                                      onToggleHalfWidth: canHalfWidth
                                                          ? () {
                                                              HomeLayoutService.updateSectionDimensions(
                                                                section.id,
                                                                colSpan: isHalfWidth ? 3 : 1,
                                                              );
                                                            }
                                                          : null,
                                                      onRemove: () => _removeSection(section.id),
                                                      onUpdateHeight: (newHeight) {
                                                        HomeLayoutService.updateSectionHeight(section.id, newHeight);
                                                      },
                                                      child: _buildSectionWidget(
                                                        section: section,
                                                        context: context,
                                                        styles: styles,
                                                        colorScheme: colorScheme,
                                                        textTheme: textTheme,
                                                        dashboardTheme: dashboardTheme,
                                                        greeting: greeting,
                                                        dateStr: dateStr,
                                                        templates: templates,
                                                        templateMap: templateMap,
                                                        selectedTemplate: selectedTemplate,
                                                        effectiveSelectedTemplateId: effectiveSelectedTemplateId,
                                                        allLogs: allLogs,
                                                        scheduledLogs: allCalendarScheduled,
                                                        now: now,
                                                        firstDayOfWeek: firstDayOfWeek,
                                                        autoScrollHorizontalLists: autoScrollHorizontalLists,
                                                        bootupAnimationsEnabled: bootupAnimationsEnabled,
                                                        bootupDataReady: isBootupReady,
                                                        goalsState: goalsState,
                                                        isHalfWidth: isHalfWidth,
                                                      ),
                                                    ),
                                                  );
                                                },
                                              );
                                            },
                                          ),
                                      ],
                                    );
                                  }

                                  // Normal Mode: Pair consecutive half-width Summary cards (2 per row);
                                  // all other cards span the full row.
                                  final renderedSections = <({
                                    HomeSectionConfig section,
                                    Widget widget,
                                    bool isHalfWidth,
                                  })>[];
                                  for (final section in visibleSections) {
                                    final isHalfWidth =
                                        _canUseHalfWidth(section, goalsState) && section.colSpan < 3;
                                    final sectionWidget = _buildSectionWidget(
                                      section: section,
                                      context: context,
                                      styles: styles,
                                      colorScheme: colorScheme,
                                      textTheme: textTheme,
                                      dashboardTheme: dashboardTheme,
                                      greeting: greeting,
                                      dateStr: dateStr,
                                      templates: templates,
                                      templateMap: templateMap,
                                      selectedTemplate: selectedTemplate,
                                      effectiveSelectedTemplateId: effectiveSelectedTemplateId,
                                      allLogs: allLogs,
                                      scheduledLogs: allCalendarScheduled,
                                      now: now,
                                      firstDayOfWeek: firstDayOfWeek,
                                      autoScrollHorizontalLists: autoScrollHorizontalLists,
                                      bootupAnimationsEnabled: bootupAnimationsEnabled,
                                      bootupDataReady: isBootupReady,
                                      goalsState: goalsState,
                                      isHalfWidth: isHalfWidth,
                                    );
                                    if (sectionWidget is SizedBox &&
                                        sectionWidget.width == 0.0 &&
                                        sectionWidget.height == 0.0) {
                                      continue;
                                    }
                                    renderedSections.add((
                                      section: section,
                                      widget: sectionWidget,
                                      isHalfWidth: isHalfWidth,
                                    ));
                                  }

                                  final rowWidgets = <Widget>[];
                                  for (int i = 0; i < renderedSections.length; i++) {
                                    final current = renderedSections[i];
                                    if (current.isHalfWidth) {
                                      final hasPartner = i + 1 < renderedSections.length &&
                                          renderedSections[i + 1].isHalfWidth;
                                      final partner = hasPartner ? renderedSections[i + 1] : null;
                                      if (hasPartner) {
                                        i++;
                                      }
                                      rowWidgets.add(
                                        Padding(
                                          key: ValueKey('row_${current.section.id}_${partner?.section.id ?? 'solo'}'),
                                          padding: const EdgeInsets.only(bottom: 16),
                                          child: Row(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Expanded(
                                                child: GestureDetector(
                                                  onLongPress: _enterEditMode,
                                                  child: current.widget,
                                                ),
                                              ),
                                              const SizedBox(width: 12),
                                              Expanded(
                                                child: partner != null
                                                    ? GestureDetector(
                                                        onLongPress: _enterEditMode,
                                                        child: partner.widget,
                                                      )
                                                    : const SizedBox.shrink(),
                                              ),
                                            ],
                                          ),
                                        ),
                                      );
                                    } else {
                                      rowWidgets.add(
                                        Padding(
                                          key: ValueKey(current.section.id),
                                          padding: const EdgeInsets.only(bottom: 16),
                                          child: GestureDetector(
                                            onLongPress: _enterEditMode,
                                            child: _wrapSectionWithDimensions(
                                              section: current.section,
                                              maxWidth: constraints.maxWidth,
                                              child: current.widget,
                                            ),
                                          ),
                                        ),
                                      );
                                    }
                                  }

                                  return Column(
                                    crossAxisAlignment: CrossAxisAlignment.stretch,
                                    children: rowWidgets,
                                  );
                                },
                              ),

                                    if (!_isEditMode) ...[
                                      DottedAddCard(
                                        key: const Key('home_bottom_add_card_button'),
                                        label: 'Add Card',
                                        onTap: () => _showAddSectionSheet(context),
                                      ),
                                      const SizedBox(height: 16),
                                    ],

                                    const SizedBox(height: 24),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    );
                  },
                );
              },
            ),

            // Top layer persistent "Add Card" button in edit mode, unaffected by scrolling
            if (_isEditMode)
              Positioned(
                bottom: 24,
                left: 0,
                right: 0,
                child: Center(
                  child: FloatingActionButton.extended(
                    key: const Key('home_add_section_button'),
                    heroTag: 'home_add_card_fab',
                    elevation: 4,
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('Add Card', key: Key('home_add_card_button')),
                    onPressed: () {
                      AppHaptics.tap();
                      _showAddSectionSheet(context);
                    },
                  ),
                ),
              ),
          ],
        ),
      ),
    );

    if (cloudBloc != null) {
      body = BlocListener<CloudBackupBloc, CloudBackupState>(
        listener: (context, backupState) {
          if (backupState is CloudBackupLoaded && backupState.successMessage != null) {
            AppNotification.show(context, backupState.successMessage!);
          } else if (backupState is CloudBackupError) {
            AppNotification.show(context, backupState.message);
          }
        },
        child: body,
      );
    }

    if (authBloc != null) {
      body = BlocListener<AuthBloc, AuthState>(
        listener: (context, authState) {
          if (authState is Authenticated) {
            if (_interactiveSignInInitiated) {
              _interactiveSignInInitiated = false;
              AppNotification.show(context, 'Signed in as ${authState.user.email}');
            }
            if (_pendingNotificationPromptAfterAuth) {
              _pendingNotificationPromptAfterAuth = false;
              _maybeRequestNotificationPermission();
            }
          } else if (authState is Unauthenticated) {
            if (authState.errorMessage != null) {
              _interactiveSignInInitiated = false;
              AppNotification.show(context, authState.errorMessage!);
            } else {
              _maybeShowSignInPrompt();
            }
            if (_pendingNotificationPromptAfterAuth) {
              _pendingNotificationPromptAfterAuth = false;
              _maybeRequestNotificationPermission();
            }
          }
        },
        child: body,
      );
    }

    return PopScope(
      canPop: !_isEditMode,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && _isEditMode) {
          setState(() {
            _isEditMode = false;
          });
        }
      },
      child: body,
    );
  }

  Widget _buildSectionWidget({
    required HomeSectionConfig section,
    required BuildContext context,
    required AppStyles styles,
    required ColorScheme colorScheme,
    required TextTheme textTheme,
    required ThemeData dashboardTheme,
    required String greeting,
    required String dateStr,
    required List<Template> templates,
    required Map<String, Template> templateMap,
    required Template? selectedTemplate,
    required String? effectiveSelectedTemplateId,
    required List<Log> allLogs,
    required List<ScheduledLog> scheduledLogs,
    required DateTime now,
    required FirstDayOfWeek firstDayOfWeek,
    required bool autoScrollHorizontalLists,
    required bool bootupAnimationsEnabled,
    required bool bootupDataReady,
    GoalsState? goalsState,
    bool isHalfWidth = false,
  }) {
    final sectionId = section.id;

    final parsedGoal = HomeLayoutService.parseGoalSection(sectionId);
    if (parsedGoal != null) {
      final goalId = parsedGoal.goalId;
      Goal? goal;
      if (goalsState != null) {
        for (final g in goalsState.goals) {
          if (g.id == goalId) {
            goal = g;
            break;
          }
        }
      }
      if (goal == null) {
        return const SizedBox.shrink();
      }
      if (!_isEditMode &&
          effectiveSelectedTemplateId != null &&
          goal.templateId != effectiveSelectedTemplateId) {
        return const SizedBox.shrink();
      }
      final template = templateMap[goal.templateId];
      if (template == null) {
        return const SizedBox.shrink();
      }
      final currentGoal = goal;
      return ValueListenableBuilder<Map<String, List<GoalDashboardConfig>>>(
        valueListenable: GoalDashboardService.dashboardsNotifier,
        builder: (context, _, _) {
          final dashConfig = GoalDashboardService.findDashboard(
            currentGoal,
            parsedGoal.dashboardId,
          );
          return HomeGoalDashboardSwitcher(
            goal: currentGoal,
            template: template,
            goalsState: goalsState!,
            logs: allLogs,
            initialConfig: dashConfig,
            now: now,
            bootupEpoch: _bootupCoordinator.epoch,
            bootupCoordinator: _bootupCoordinator,
            scrollController: _scrollController,
            bootupAnimationsEnabled: bootupAnimationsEnabled && !_isEditMode,
            bootupDataReady: bootupDataReady,
            isHalfWidth: isHalfWidth,
          );
        },
      );
    }

    final customId = HomeLayoutService.parseCustomSection(sectionId);
    if (customId != null) {
      return ValueListenableBuilder<List<CustomDashboardConfig>>(
        valueListenable: CustomDashboardService.dashboardsNotifier,
        builder: (context, _, _) {
          final cfg = CustomDashboardService.findById(customId);
          if (cfg == null) return const SizedBox.shrink();
          if (!_isEditMode &&
              effectiveSelectedTemplateId != null &&
              !cfg.matchesTemplate(effectiveSelectedTemplateId)) {
            return const SizedBox.shrink();
          }
          return CustomDashboardSwitcher(
            config: cfg,
            templateMap: templateMap,
            logs: allLogs,
            scheduledLogs: scheduledLogs,
            isHalfWidth: isHalfWidth,
            nowOverride: now,
            bootupEpoch: _bootupCoordinator.epoch,
            bootupCoordinator: _bootupCoordinator,
            scrollController: _scrollController,
            bootupAnimationsEnabled: bootupAnimationsEnabled && !_isEditMode,
            bootupDataReady: bootupDataReady,
            onUpcomingItemTap: (item) {
              DayInspectionSheet.show(
                context,
                date: item.scheduledLog.scheduledDate,
                allLogs: allLogs,
                scheduledLogs: scheduledLogs,
                templateMap: templateMap,
                templates: templates,
                initialSelectedCategoryId: item.scheduledLog.templateId,
              );
            },
          );
        },
      );
    }

    if (sectionId.startsWith('spacing')) {
      final height = section.customHeight ?? 40.0;
      if (!_isEditMode) {
        return SizedBox(height: height);
      }
      return Container(
        height: height,
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.25),
          borderRadius: BorderRadius.circular(styles.radiusMedium),
          border: Border.all(
            color: colorScheme.outlineVariant.withValues(alpha: 0.35),
          ),
        ),
        child: Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.space_bar_rounded, size: 16, color: colorScheme.onSurfaceVariant),
              const SizedBox(width: 6),
              Text(
                'Spacing (${height.toInt()} dp)',
                style: textTheme.labelSmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      );
    }

    switch (sectionId) {
      case HomeSectionIds.greeting:
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Row 1: Greetings with auto and manual horizontal marquee scroll
              _SingleRowGreetingWidget(
                greeting: greeting,
                colorScheme: colorScheme,
                textTheme: textTheme,
                autoScroll: autoScrollHorizontalLists,
              ),
              const SizedBox(height: 4),
              // Row 2: Date text with standard bodyMedium size
              Text(
                dateStr,
                key: const Key('home_date_text'),
                style: textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        );

      case HomeSectionIds.categoryFilter:
        return _CategoryFilterBar(
          templates: templates,
          selectedTemplateId: _selectedTemplateId,
          onSelectCategory: (catId) {
            setState(() {
              _selectedTemplateId = catId;
            });
          },
          styles: styles,
          colorScheme: colorScheme,
          autoScroll: autoScrollHorizontalLists && _selectedTemplateId == null,
        );

      case HomeSectionIds.quickActions:
        return _buildQuickActionsRow(
          context: context,
          colorScheme: colorScheme,
          templates: templates,
          selectedTemplate: selectedTemplate,
        );

      case HomeSectionIds.overview:
        return Theme(
          data: dashboardTheme,
          child: BootupAnimatedCard(
            sectionId: sectionId,
            bootupEpoch: _bootupCoordinator.epoch,
            coordinator: _bootupCoordinator,
            scrollController: _scrollController,
            enabled: bootupAnimationsEnabled && !_isEditMode,
            dataReady: bootupDataReady,
            builder: (context, animProgress) => HomeOverviewCard(
              logs: allLogs,
              templates: templates,
              templateMap: templateMap,
              selectedTemplateId: effectiveSelectedTemplateId,
              firstDayOfWeek: firstDayOfWeek,
              todayOverride: now,
              isEditMode: _isEditMode,
              animationProgress: animProgress,
              bootupAnimationsEnabled: bootupAnimationsEnabled,
              onOpenInLogs: () {
                widget.onNavigateToTab?.call(2);
              },
            ),
          ),
        );

      case HomeSectionIds.calendar:
        return Theme(
          data: dashboardTheme,
          child: BootupAnimatedCard(
            sectionId: sectionId,
            bootupEpoch: _bootupCoordinator.epoch,
            coordinator: _bootupCoordinator,
            scrollController: _scrollController,
            enabled: bootupAnimationsEnabled && !_isEditMode,
            dataReady: bootupDataReady,
            builder: (context, animProgress) => HomeCalendarCard(
              logs: allLogs,
              scheduledLogs: scheduledLogs,
              templates: templates,
              templateMap: templateMap,
              selectedTemplateId: effectiveSelectedTemplateId,
              firstDayOfWeek: firstDayOfWeek,
              todayOverride: now,
              isEditMode: _isEditMode,
              animationProgress: animProgress,
              onDayOrHourTapped: (date, hour) {
                DayInspectionSheet.show(
                  context,
                  date: date,
                  selectedHour: hour,
                  allLogs: effectiveSelectedTemplateId != null
                      ? allLogs.where((l) => l.templateId == effectiveSelectedTemplateId).toList()
                      : allLogs,
                  scheduledLogs: scheduledLogs,
                  templateMap: templateMap,
                  templates: templates,
                  initialSelectedCategoryId: effectiveSelectedTemplateId,
                );
              },
            ),
          ),
        );

      case HomeSectionIds.activityHub:
      default:
        return Theme(
          data: dashboardTheme,
          child: BootupAnimatedCard(
            sectionId: sectionId,
            bootupEpoch: _bootupCoordinator.epoch,
            coordinator: _bootupCoordinator,
            scrollController: _scrollController,
            enabled: bootupAnimationsEnabled && !_isEditMode,
            dataReady: bootupDataReady,
            builder: (context, animProgress) => ActivityHubWidget(
              logs: allLogs,
              scheduledLogs: scheduledLogs,
              templates: templates,
              templateMap: templateMap,
              selectedTemplateId: effectiveSelectedTemplateId,
              firstDayOfWeek: firstDayOfWeek,
              todayOverride: now,
              animationProgress: animProgress,
              onQuickLog: () {
                _handleQuickLog(
                  context: context,
                  templates: templates,
                  selectedTemplate: selectedTemplate,
                );
              },
              onImport: () {
                ImportLogsModal.show(
                  context,
                  template: selectedTemplate,
                );
              },
              onOpenInLogs: () {
                widget.onNavigateToTab?.call(2);
              },
              onDayOrHourTapped: (date, hour) {
                DayInspectionSheet.show(
                  context,
                  date: date,
                  selectedHour: hour,
                  allLogs: effectiveSelectedTemplateId != null
                      ? allLogs.where((l) => l.templateId == effectiveSelectedTemplateId).toList()
                      : allLogs,
                  scheduledLogs: scheduledLogs,
                  templateMap: templateMap,
                  templates: templates,
                  initialSelectedCategoryId: effectiveSelectedTemplateId,
                );
              },
            ),
          ),
        );
    }
  }
}

/// Frosted glass circular bubble button with light blur for home widget editing.
class _FrostedBubbleButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  const _FrostedBubbleButton({
    super.key,
    required this.icon,
    required this.tooltip,
    this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return ClipOval(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
        child: Material(
          color: colorScheme.surface.withValues(alpha: 0.75),
          shape: CircleBorder(
            side: BorderSide(
              color: colorScheme.outlineVariant.withValues(alpha: 0.35),
              width: 1,
            ),
          ),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onPressed,
            child: Tooltip(
              message: tooltip,
              child: SizedBox(
                width: 36,
                height: 36,
                child: Center(
                  child: Icon(
                    icon,
                    size: 18,
                    color: colorScheme.onSurface,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}



/// Widget container for home screen edit mode:
/// - Light blur underneath (sigmaX: 3.5, sigmaY: 3.5) so real card content can still be guessed
/// - Non-interactable (IgnorePointer)
/// - Inside border without layout padding shift
/// - Top-left frosted bubble button for reorder drag
/// - Top-right frosted bubble button for remove (✕)
/// - Bottom-right corner thicker handle for vertical height drag resizing (if card isResizable)
/// - No card jiggle animation
class _ResizableEditCard extends StatefulWidget {
  final Widget child;
  final int index;
  final HomeSectionConfig section;
  final double cardWidth;
  final bool isDropTarget;
  final VoidCallback onRemove;
  final ValueChanged<double> onUpdateHeight;
  final bool isHalfWidth;
  final VoidCallback? onToggleHalfWidth;

  const _ResizableEditCard({
    super.key,
    required this.child,
    required this.index,
    required this.section,
    required this.cardWidth,
    this.isDropTarget = false,
    required this.onRemove,
    required this.onUpdateHeight,
    this.isHalfWidth = false,
    this.onToggleHalfWidth,
  });

  @override
  State<_ResizableEditCard> createState() => _ResizableEditCardState();
}

class _ResizableEditCardState extends State<_ResizableEditCard> {
  double? _dragHeight;

  Widget _buildDragFeedback(
    ColorScheme colorScheme,
    TextTheme textTheme,
    AppStyles styles,
  ) {
    return Material(
      elevation: 8,
      borderRadius: BorderRadius.circular(styles.radiusMedium),
      color: colorScheme.surface.withValues(alpha: 0.94),
      child: Container(
        width: widget.cardWidth,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(styles.radiusMedium),
          border: Border.all(color: colorScheme.primary, width: 2),
        ),
        child: Row(
          children: [
            Icon(Icons.drag_indicator_rounded, color: colorScheme.primary, size: 18),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                widget.section.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: colorScheme.onSurface,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final styles = theme.extension<AppStyles>() ?? const AppStyles();

    final isResizable = widget.section.isResizable;
    final minH = widget.section.minHeight ?? 24.0;
    final maxH = widget.section.maxHeight ?? 650.0;
    final currentHeight = _dragHeight ?? widget.section.customHeight;
    final isSmallCard = (currentHeight != null && currentHeight < 56.0) ||
        widget.section.id == HomeSectionIds.categoryFilter;

    Widget content = widget.child;
    if (currentHeight != null && isResizable) {
      content = SizedBox(
        height: currentHeight,
        width: double.infinity,
        child: content,
      );
    } else if (widget.section.id == HomeSectionIds.categoryFilter) {
      content = SizedBox(
        height: 52.0,
        width: double.infinity,
        child: Center(child: content),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(styles.radiusMedium),
      clipBehavior: Clip.hardEdge,
      child: Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          // 1. Blurred Card Content underneath (just enough blur to guess real content, non-interactable)
          IgnorePointer(
            ignoring: true,
            child: ImageFiltered(
              imageFilter: ImageFilter.blur(sigmaX: 3.5, sigmaY: 3.5),
              child: content,
            ),
          ),

          // 2. Visible border placed towards inside (no exterior margin/padding shift)
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(styles.radiusMedium),
                  border: Border.all(
                    color: colorScheme.primary,
                    width: widget.isDropTarget ? 3.5 : 2.0,
                  ),
                ),
              ),
            ),
          ),

          // 3. Compact overlay for small cards (e.g. spacing card or compact category list)
          // to prevent any overflow outside the card boundaries
          if (isSmallCard)
            Positioned.fill(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Draggable<String>(
                      data: widget.section.id,
                      feedback: _buildDragFeedback(colorScheme, textTheme, styles),
                      childWhenDragging: const SizedBox(width: 30, height: 30),
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: colorScheme.surface.withValues(alpha: 0.9),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: colorScheme.outlineVariant.withValues(alpha: 0.4),
                          ),
                        ),
                        child: Icon(
                          Icons.drag_indicator_rounded,
                          size: 16,
                          color: colorScheme.onSurface,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Center(
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          physics: const BouncingScrollPhysics(),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: colorScheme.surface.withValues(alpha: 0.9),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: colorScheme.outlineVariant.withValues(alpha: 0.4),
                              ),
                            ),
                            child: Text(
                              widget.section.title,
                              style: textTheme.labelSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: colorScheme.onSurface,
                                fontSize: 11,
                              ),
                              maxLines: 1,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    InkWell(
                      key: Key('remove_section_${widget.section.id}'),
                      customBorder: const CircleBorder(),
                      onTap: widget.onRemove,
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: colorScheme.surface.withValues(alpha: 0.9),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: colorScheme.outlineVariant.withValues(alpha: 0.4),
                          ),
                        ),
                        child: Icon(
                          Icons.close_rounded,
                          size: 16,
                          color: colorScheme.error,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            )
          else ...[
            // Normal card overlay:
            // Top-left Bubble Button: Hold to Drag
            Positioned(
              top: 8,
              left: 8,
              child: Draggable<String>(
                data: widget.section.id,
                feedback: _buildDragFeedback(colorScheme, textTheme, styles),
                childWhenDragging: const SizedBox(width: 36, height: 36),
                child: const _FrostedBubbleButton(
                  icon: Icons.drag_indicator_rounded,
                  tooltip: 'Hold to drag',
                ),
              ),
            ),

            // Top-center (or below controls when half-width): Scrollable card title badge
            Positioned(
              top: widget.isHalfWidth ? 48 : 8,
              left: widget.isHalfWidth ? 8 : 52,
              right: widget.isHalfWidth
                  ? 8
                  : (widget.onToggleHalfWidth != null ? 92 : 52),
              child: Center(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: colorScheme.surface.withValues(alpha: 0.85),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: colorScheme.outlineVariant.withValues(alpha: 0.4),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.15),
                          blurRadius: 4,
                          offset: const Offset(0, 1),
                        ),
                      ],
                    ),
                    child: Text(
                      widget.section.title,
                      style: textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: colorScheme.onSurface,
                      ),
                      maxLines: 1,
                    ),
                  ),
                ),
              ),
            ),

            // Top-right Bubble Buttons: Half/Full Width Toggle (if eligible) + Remove (✕)
            if (widget.onToggleHalfWidth != null)
              Positioned(
                top: 8,
                right: 48,
                child: _FrostedBubbleButton(
                  key: Key('toggle_half_width_${widget.section.id}'),
                  icon: widget.isHalfWidth
                      ? Icons.view_agenda_outlined
                      : Icons.view_column_outlined,
                  tooltip: widget.isHalfWidth ? 'Full width' : 'Half width',
                  onPressed: widget.onToggleHalfWidth,
                ),
              ),
            Positioned(
              top: 8,
              right: 8,
              child: _FrostedBubbleButton(
                key: Key('remove_section_${widget.section.id}'),
                icon: Icons.close_rounded,
                tooltip: 'Remove',
                onPressed: widget.onRemove,
              ),
            ),
          ],

          // Middle Top and Bottom Resize Handles (thick rounded bars, no arrows)
          if (isResizable) ...[
            // Middle-Top Resize Handle
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: Center(
                child: GestureDetector(
                  key: Key('resize_handle_top_${widget.section.id}'),
                  behavior: HitTestBehavior.opaque,
                  onVerticalDragUpdate: (details) {
                    final baseHeight = _dragHeight ?? widget.section.customHeight ?? minH;
                    final updatedHeight = (baseHeight - details.delta.dy).clamp(minH, maxH);
                    setState(() {
                      _dragHeight = updatedHeight;
                    });
                    widget.onUpdateHeight(updatedHeight);
                  },
                  onVerticalDragEnd: (_) {
                    if (_dragHeight != null) {
                      HomeLayoutService.updateSectionHeight(widget.section.id, _dragHeight!);
                    }
                  },
                  child: Container(
                    width: 56,
                    height: 14,
                    alignment: Alignment.center,
                    child: Container(
                      width: 44,
                      height: 5,
                      decoration: BoxDecoration(
                        color: colorScheme.primary,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ),
                ),
              ),
            ),

            // Middle-Bottom Resize Handle
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Center(
                child: GestureDetector(
                  key: Key('resize_handle_${widget.section.id}'),
                  behavior: HitTestBehavior.opaque,
                  onVerticalDragUpdate: (details) {
                    final baseHeight = _dragHeight ?? widget.section.customHeight ?? minH;
                    final updatedHeight = (baseHeight + details.delta.dy).clamp(minH, maxH);
                    setState(() {
                      _dragHeight = updatedHeight;
                    });
                    widget.onUpdateHeight(updatedHeight);
                  },
                  onVerticalDragEnd: (_) {
                    if (_dragHeight != null) {
                      HomeLayoutService.updateSectionHeight(widget.section.id, _dragHeight!);
                    }
                  },
                  child: Container(
                    width: 56,
                    height: 14,
                    alignment: Alignment.center,
                    child: Container(
                      width: 44,
                      height: 5,
                      decoration: BoxDecoration(
                        color: colorScheme.primary,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Dynamic greeting widget with marquee auto-scrolling and manual touch scrolling.
class _SingleRowGreetingWidget extends StatefulWidget {
  final String greeting;
  final ColorScheme colorScheme;
  final TextTheme textTheme;
  final bool autoScroll;

  const _SingleRowGreetingWidget({
    required this.greeting,
    required this.colorScheme,
    required this.textTheme,
    required this.autoScroll,
  });

  @override
  State<_SingleRowGreetingWidget> createState() => _SingleRowGreetingWidgetState();
}

class _SingleRowGreetingWidgetState extends State<_SingleRowGreetingWidget> {
  final ScrollController _scrollController = ScrollController();
  Timer? _scrollTimer;
  Timer? _pauseTimer;

  @override
  void initState() {
    super.initState();
    if (widget.autoScroll) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _startAutoScroll();
      });
    }
  }

  @override
  void didUpdateWidget(covariant _SingleRowGreetingWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.autoScroll != oldWidget.autoScroll) {
      if (widget.autoScroll) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _startAutoScroll();
        });
      } else {
        _scrollTimer?.cancel();
        _pauseTimer?.cancel();
        if (_scrollController.hasClients) {
          _scrollController.jumpTo(0);
        }
      }
    } else if (widget.greeting != oldWidget.greeting && widget.autoScroll) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _startAutoScroll();
      });
    }
  }

  @override
  void dispose() {
    _scrollTimer?.cancel();
    _pauseTimer?.cancel();
    _scrollController.dispose();
    super.dispose();
  }

  void _startAutoScroll() {
    if (!widget.autoScroll) return;
    _scrollTimer?.cancel();
    if (!mounted || !_scrollController.hasClients) return;
    final maxScroll = _scrollController.position.maxScrollExtent;
    if (maxScroll <= 0) return;

    _scrollTimer = Timer(const Duration(milliseconds: 1500), () {
      if (!mounted || !_scrollController.hasClients || !widget.autoScroll) return;
      final max = _scrollController.position.maxScrollExtent;
      if (max <= 0) return;

      _scrollController.animateTo(
        max,
        duration: Duration(milliseconds: (max * 35).toInt().clamp(1000, 10000)),
        curve: Curves.linear,
      ).then((_) {
        if (!mounted || !_scrollController.hasClients || !widget.autoScroll) return;
        _scrollTimer = Timer(const Duration(milliseconds: 1500), () {
          if (!mounted || !_scrollController.hasClients || !widget.autoScroll) return;
          _scrollController.animateTo(
            0,
            duration: Duration(milliseconds: (max * 35).toInt().clamp(1000, 10000)),
            curve: Curves.linear,
          ).then((_) {
            if (mounted && widget.autoScroll) {
              _startAutoScroll();
            }
          });
        });
      });
    });
  }

  void _onUserInteraction() {
    if (!widget.autoScroll) return;
    _scrollTimer?.cancel();
    _pauseTimer?.cancel();
    _pauseTimer = Timer(const Duration(seconds: 4), () {
      if (mounted && widget.autoScroll) {
        _startAutoScroll();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        if (notification is ScrollStartNotification && notification.dragDetails != null) {
          _onUserInteraction();
        }
        return false;
      },
      child: SingleChildScrollView(
        key: const Key('home_greeting_scroll_view'),
        controller: _scrollController,
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        child: Text(
          widget.greeting,
          key: const Key('home_greeting_text'),
          style: widget.textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.bold,
            color: widget.colorScheme.onSurface,
            height: 1.2,
          ),
        ),
      ),
    );
  }
}

/// Category filter bar where each category displays its own category accent color.
class _CategoryFilterBar extends StatefulWidget {
  final List<Template> templates;
  final String? selectedTemplateId;
  final ValueChanged<String?> onSelectCategory;
  final AppStyles styles;
  final ColorScheme colorScheme;
  final bool autoScroll;

  const _CategoryFilterBar({
    required this.templates,
    required this.selectedTemplateId,
    required this.onSelectCategory,
    required this.styles,
    required this.colorScheme,
    required this.autoScroll,
  });

  @override
  State<_CategoryFilterBar> createState() => _CategoryFilterBarState();
}

class _CategoryFilterBarState extends State<_CategoryFilterBar> {
  final ScrollController _scrollController = ScrollController();
  Timer? _scrollTimer;
  Timer? _pauseTimer;

  @override
  void initState() {
    super.initState();
    if (widget.autoScroll) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _startAutoScroll();
      });
    }
  }

  @override
  void didUpdateWidget(covariant _CategoryFilterBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.autoScroll != oldWidget.autoScroll) {
      if (widget.autoScroll) {
        _startAutoScroll();
      } else {
        _scrollTimer?.cancel();
        _pauseTimer?.cancel();
        if (_scrollController.hasClients) {
          // Stop auto-scroll right where it is without jumping back to start
          _scrollController.jumpTo(_scrollController.offset);
        }
      }
    }
  }

  @override
  void dispose() {
    _scrollTimer?.cancel();
    _pauseTimer?.cancel();
    _scrollController.dispose();
    super.dispose();
  }

  void _startAutoScroll() {
    if (!widget.autoScroll) return;
    _scrollTimer?.cancel();
    if (!mounted || !_scrollController.hasClients) return;
    final maxScroll = _scrollController.position.maxScrollExtent;
    if (maxScroll <= 0) return;

    _scrollTimer = Timer(const Duration(milliseconds: 2000), () {
      if (!mounted || !_scrollController.hasClients || !widget.autoScroll) return;
      final max = _scrollController.position.maxScrollExtent;
      if (max <= 0) return;

      _scrollController.animateTo(
        max,
        duration: Duration(milliseconds: (max * 30).toInt().clamp(1000, 8000)),
        curve: Curves.linear,
      ).then((_) {
        if (!mounted || !_scrollController.hasClients || !widget.autoScroll) return;
        _scrollTimer = Timer(const Duration(milliseconds: 2000), () {
          if (!mounted || !_scrollController.hasClients || !widget.autoScroll) return;
          _scrollController.animateTo(
            0,
            duration: Duration(milliseconds: (max * 30).toInt().clamp(1000, 8000)),
            curve: Curves.linear,
          ).then((_) {
            if (mounted && widget.autoScroll) {
              _startAutoScroll();
            }
          });
        });
      });
    });
  }

  void _onUserInteraction() {
    if (!widget.autoScroll) return;
    _scrollTimer?.cancel();
    _pauseTimer?.cancel();
    _pauseTimer = Timer(const Duration(seconds: 4), () {
      if (mounted && widget.autoScroll) {
        _startAutoScroll();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        if (notification is ScrollStartNotification && notification.dragDetails != null) {
          _onUserInteraction();
        }
        return false;
      },
      child: SizedBox(
        height: 38,
        child: ListView(
          controller: _scrollController,
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          children: [
            // "All" chip
            Padding(
              padding: const EdgeInsets.only(right: 8.0),
              child: FilterChip(
                key: const Key('home_category_chip_all'),
                selected: widget.selectedTemplateId == null,
                avatar: Icon(
                  Icons.apps_rounded,
                  size: 16,
                  color: widget.selectedTemplateId == null ? widget.colorScheme.onPrimary : widget.colorScheme.onSurfaceVariant,
                ),
                label: const Text('All'),
                labelStyle: TextStyle(
                  fontWeight: widget.selectedTemplateId == null ? FontWeight.bold : FontWeight.w500,
                  color: widget.selectedTemplateId == null ? widget.colorScheme.onPrimary : widget.colorScheme.onSurface,
                  fontSize: 13,
                ),
                selectedColor: widget.colorScheme.primary,
                backgroundColor: widget.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                showCheckmark: false,
                side: BorderSide(
                  color: widget.selectedTemplateId == null
                      ? Colors.transparent
                      : widget.colorScheme.outlineVariant.withValues(alpha: 0.4),
                ),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(widget.styles.radiusSmall)),
                onSelected: (_) => widget.onSelectCategory(null),
              ),
            ),

            // Category chips with each category's distinct accent colour
            for (final template in widget.templates) ...[
              Builder(builder: (context) {
                final chipColor = template.colorSeed != null
                    ? Color(template.colorSeed!)
                    : widget.colorScheme.primary;
                final isSelected = widget.selectedTemplateId == template.id;

                return Padding(
                  padding: const EdgeInsets.only(right: 8.0),
                  child: FilterChip(
                    key: Key('home_category_chip_${template.id}'),
                    selected: isSelected,
                    avatar: template.icon != null
                        ? Text(template.icon!, style: const TextStyle(fontSize: 14))
                        : null,
                    label: Text(template.name),
                    labelStyle: TextStyle(
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                      color: isSelected ? Colors.white : widget.colorScheme.onSurface,
                      fontSize: 13,
                    ),
                    selectedColor: chipColor,
                    backgroundColor: chipColor.withValues(alpha: 0.12),
                    showCheckmark: false,
                    side: BorderSide(
                      color: isSelected ? chipColor : chipColor.withValues(alpha: 0.4),
                      width: isSelected ? 1.5 : 1.0,
                    ),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(widget.styles.radiusSmall)),
                    onSelected: (_) {
                      if (widget.selectedTemplateId == template.id) {
                        widget.onSelectCategory(null);
                      } else {
                        widget.onSelectCategory(template.id);
                      }
                    },
                  ),
                );
              }),
            ],
          ],
        ),
      ),
    );
  }
}
