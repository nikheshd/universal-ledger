import 'dart:async';
import 'dart:io';
import 'dart:ui';
import 'package:dynamic_color/dynamic_color.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:home_widget/home_widget.dart';
import 'package:window_manager/window_manager.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

import 'database/database.dart';
import 'models/app_preferences.dart';
import 'models/default_templates.dart';
import 'blocs/preferences/preferences_bloc.dart';
import 'blocs/templates/templates_bloc.dart';
import 'blocs/logs/logs_bloc.dart';
import 'blocs/templates/templates_event.dart';
import 'blocs/templates/templates_state.dart';
import 'blocs/logs/logs_event.dart';
import 'blocs/logs/logs_state.dart';
import 'blocs/tags/tags_bloc.dart';
import 'blocs/repetitive_logs/repetitive_logs_bloc.dart';
import 'blocs/repetitive_logs/repetitive_logs_event.dart';
import 'blocs/goals/goals_bloc.dart';
import 'blocs/goals/goals_event.dart';
import 'blocs/goals/goals_state.dart';
import 'blocs/settings/settings_bloc.dart';
import 'blocs/auth/auth_bloc.dart';
import 'blocs/auth/auth_event.dart';
import 'blocs/cloud_backup/cloud_backup_bloc.dart';
import 'blocs/donation/donation_bloc.dart';
import 'blocs/notifications/notifications_bloc.dart';
import 'blocs/notifications/notifications_event.dart';
import 'services/auth/auth_service.dart';
import 'services/backup/auto_backup_scheduler.dart';
import 'services/backup/google_drive_backup_service.dart';
import 'services/category_order_service.dart';
import 'services/custom_dashboard_service.dart';
import 'services/donation/donation_service.dart';
import 'services/goal_dashboard_service.dart';
import 'services/home_widget_service.dart';
import 'services/logging/app_bloc_observer.dart';
import 'services/logging/app_logger.dart';
import 'services/preferences/preferences_service.dart';
import 'services/notifications/fcm_service.dart';
import 'services/notifications/notification_service.dart';
import 'screens/home/day_inspection_sheet.dart';
import 'screens/main_navigation_screen.dart';
import 'widgets/app_notification.dart';
import 'screens/templates/create_template_screen.dart';
import 'screens/templates/template_detail_screen.dart';
import 'screens/templates/create_goal_screen.dart';
import 'screens/templates/goal_detail_screen.dart';
import 'screens/logs/logs_screen.dart';
import 'theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final debugLoggingEnabled = await PreferencesService.getDebugLoggingEnabled();
  await AppLogger.instance.init(enabled: debugLoggingEnabled);
  Bloc.observer = AppBlocObserver();

  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    AppLogger.error(
      'FlutterError',
      details.exceptionAsString(),
      details.exception,
      details.stack,
    );
  };

  PlatformDispatcher.instance.onError = (error, stack) {
    AppLogger.error('PlatformDispatcher', 'Uncaught async error', error, stack);
    return false;
  };
  
  // If running on desktop, force a mobile-sized window
  if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
    await windowManager.ensureInitialized();
    WindowOptions windowOptions = const WindowOptions(
      size: Size(360, 780), // Standard mobile logical size (prevents overflow)
      minimumSize: Size(150, 300), // Extremely loose minimum so you can resize it freely
      maximumSize: Size(1200, 2400),
      center: true,
      backgroundColor: Colors.transparent,
      skipTaskbar: false,
      titleBarStyle: TitleBarStyle.normal,
    );
    await windowManager.waitUntilReadyToShow(windowOptions, () async {
      await windowManager.show();
      await windowManager.focus();
    });
  }

  // Initialize Firebase (runs on Android/iOS where google-services.json is configured)
  if (!Platform.isWindows && !Platform.isLinux) {
    try {
      await Firebase.initializeApp();
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
      AppLogger.info('Main', 'Firebase initialized');
    } catch (e, st) {
      AppLogger.error('Main', 'Firebase initialization failed', e, st);
    }
    await AutoBackupScheduler.initialize();
    if (Platform.isAndroid) {
      await HomeWidgetService.initialize();
    }
  }

  // Initialize the database singleton
  final database = AppDatabase();

  // Load custom category order cache
  await CategoryOrderService.loadOrder();

  runApp(MyApp(database: database));
}

class MyApp extends StatelessWidget {
  final AppDatabase database;
  final AuthService? authService;
  final GoogleDriveBackupService? driveBackupService;
  final DonationService? donationService;
  final NotificationService? notificationService;
  
  MyApp({
    super.key,
    required this.database,
    this.authService,
    this.driveBackupService,
    this.donationService,
    this.notificationService,
  });

  late final GoRouter _router = GoRouter(
    observers: [
      ToastDismissNavigatorObserver(),
    ],
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => const MainNavigationScreen(),
      ),
      GoRoute(
        path: '/create-template',
        builder: (context, state) {
          final extra = state.extra;
          if (extra is Template) {
            return CreateTemplateScreen(existingTemplate: extra);
          } else if (extra is DefaultTemplatePreset) {
            return CreateTemplateScreen(initialPreset: extra);
          }
          return const CreateTemplateScreen();
        },
      ),
      GoRoute(
        path: '/template-detail',
        pageBuilder: (context, state) {
          Widget child;
          if (state.extra is TemplateDetailArgs) {
            final args = state.extra as TemplateDetailArgs;
            child = TemplateDetailScreen(
              template: args.template,
              isPreview: args.isPreview,
              previewTags: args.previewTags,
            );
          } else if (state.extra is Template) {
            child = TemplateDetailScreen(template: state.extra as Template);
          } else {
            throw ArgumentError('Invalid extra for /template-detail: ${state.extra}');
          }

          return CustomTransitionPage(
            key: state.pageKey,
            child: child,
            transitionDuration: const Duration(milliseconds: 380),
            reverseTransitionDuration: const Duration(milliseconds: 320),
            transitionsBuilder: (context, animation, secondaryAnimation, child) {
              final curved = CurvedAnimation(
                parent: animation,
                curve: Curves.easeOutCubic,
                reverseCurve: Curves.easeInCubic,
              );
              return FadeTransition(
                opacity: curved,
                child: ScaleTransition(
                  scale: Tween<double>(begin: 0.92, end: 1.0).animate(curved),
                  child: child,
                ),
              );
            },
          );
        },
      ),
      GoRoute(
        path: '/create-goal',
        builder: (context, state) {
          if (state.extra is CreateGoalArgs) {
            final args = state.extra as CreateGoalArgs;
            return CreateGoalScreen(
              template: args.template,
              existingGoal: args.existingGoal,
              activeVersion: args.activeVersion,
              initialPreset: args.initialPreset,
            );
          } else if (state.extra is Template) {
            return CreateGoalScreen(template: state.extra as Template);
          }
          throw ArgumentError('Invalid extra for /create-goal: ${state.extra}');
        },
      ),
      GoRoute(
        path: '/goal-detail',
        builder: (context, state) {
          if (state.extra is GoalDetailArgs) {
            final args = state.extra as GoalDetailArgs;
            return GoalDetailScreen(
              initialGoal: args.goal,
              template: args.template,
              openCurrentPeriodHistory: args.openCurrentPeriodHistory,
            );
          }
          throw ArgumentError('Invalid extra for /goal-detail: ${state.extra}');
        },
      ),
      GoRoute(
        path: '/logs',
        builder: (context, state) {
          if (state.extra is Map<String, dynamic>) {
            final extra = state.extra as Map<String, dynamic>;
            return LogsScreen(
              initialTemplateId: extra['templateId'] as String?,
              initialMultiSelect: extra['initialMultiSelect'] as bool? ?? false,
            );
          }
          final templateId = state.extra as String?;
          return LogsScreen(initialTemplateId: templateId);
        },
      ),
      GoRoute(
        path: '/log-detail',
        builder: (context, state) {
          if (state.extra is Map<String, dynamic>) {
            final extra = state.extra as Map<String, dynamic>;
            return LogDetailScreen(
              log: extra['log'] as Log,
              template: extra['template'] as Template?,
            );
          } else if (state.extra is Log) {
            return LogDetailScreen(log: state.extra as Log);
          }
          throw ArgumentError('Invalid extra for /log-detail: ${state.extra}');
        },
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final resolvedAuthService = authService ?? GoogleAuthService();
    final resolvedDriveService = driveBackupService ?? GoogleDriveBackupService(authService: resolvedAuthService);

    return RepositoryProvider<AppDatabase>.value(
      value: database,
      child: MultiBlocProvider(
        providers: [
          BlocProvider<PreferencesBloc>(
            create: (context) => PreferencesBloc()..add(const LoadPreferencesRequested()),
          ),
          BlocProvider<TemplatesBloc>(
            create: (context) => TemplatesBloc(database: database)..add(LoadTemplatesRequested()),
          ),
          BlocProvider<LogsBloc>(
            create: (context) => LogsBloc(database: database)..add(const LoadLogsRequested()),
          ),
          BlocProvider<RepetitiveLogsBloc>(
            create: (context) => RepetitiveLogsBloc(database: database)..add(const LoadRepetitiveLogsRequested()),
          ),
          BlocProvider<GoalsBloc>(
            create: (context) => GoalsBloc(database: database)..add(const LoadGoalsRequested()),
          ),
          BlocProvider<TagsBloc>(
            create: (context) => TagsBloc(
              database: database,
              logsBloc: context.read<LogsBloc>(),
              repetitiveLogsBloc: context.read<RepetitiveLogsBloc>(),
            )..add(const LoadTagsRequested()),
          ),
          BlocProvider<SettingsBloc>(
            create: (context) => SettingsBloc(
              database: database,
              templatesBloc: context.read<TemplatesBloc>(),
              logsBloc: context.read<LogsBloc>(),
              tagsBloc: context.read<TagsBloc>(),
              repetitiveLogsBloc: context.read<RepetitiveLogsBloc>(),
              goalsBloc: context.read<GoalsBloc>(),
              preferencesBloc: context.read<PreferencesBloc>(),
            )..add(const LoadSettingsRequested()),
          ),
          BlocProvider<AuthBloc>(
            create: (context) => AuthBloc(
              authService: resolvedAuthService,
            )..add(const AuthCheckRequested()),
          ),
          BlocProvider<CloudBackupBloc>(
            create: (context) {
              return CloudBackupBloc(
                driveBackupService: resolvedDriveService,
                database: database,
                templatesBloc: context.read<TemplatesBloc>(),
                logsBloc: context.read<LogsBloc>(),
                tagsBloc: context.read<TagsBloc>(),
                repetitiveLogsBloc: context.read<RepetitiveLogsBloc>(),
                goalsBloc: context.read<GoalsBloc>(),
                preferencesBloc: context.read<PreferencesBloc>(),
                settingsBloc: context.read<SettingsBloc>(),
                authBloc: context.read<AuthBloc>(),
              );
            },
          ),
          BlocProvider<DonationBloc>(
            create: (context) => DonationBloc(
              donationService: donationService ?? PlayDonationService(),
            ),
          ),
          BlocProvider<NotificationsBloc>(
            create: (context) => NotificationsBloc(
              notificationService: notificationService ?? NotificationService(),
            )..add(const LoadNotificationsRequested()),
          ),
        ],
        child: _NotificationLifecycleObserver(
          router: _router,
          child: BlocBuilder<PreferencesBloc, PreferencesState>(
          builder: (context, prefState) {
            return DynamicColorBuilder(
              builder: (ColorScheme? lightDynamic, ColorScheme? darkDynamic) {
                final effectiveLight = prefState.useMaterialYou ? lightDynamic : null;
                final effectiveDark = prefState.useMaterialYou ? darkDynamic : null;
                final seed = prefState.accentPreset.primarySeed;
                final isMonochrome =
                    prefState.accentPreset == AccentPreset.monochrome;

                final lightTheme = AppTheme.buildTheme(
                  brightness: Brightness.light,
                  dynamicColorScheme: effectiveLight,
                  seedColor: seed,
                  isMonochrome: isMonochrome,
                );
                final darkTheme = AppTheme.buildTheme(
                  brightness: Brightness.dark,
                  dynamicColorScheme: effectiveDark,
                  seedColor: seed,
                  isMonochrome: isMonochrome,
                );

                return MaterialApp.router(
                  title: 'Vidha',
                  themeMode: prefState.themeMode,
                  theme: lightTheme,
                  darkTheme: darkTheme,
                  scaffoldMessengerKey: AppNotification.messengerKey,
                  routerConfig: _router,
                  builder: (context, child) {
                    HomeWidgetService.updateThemePalettesIfChanged(
                      lightScheme: lightTheme.colorScheme,
                      darkScheme: darkTheme.colorScheme,
                      onChanged: () {
                        if (!Platform.isAndroid) return;
                        final templatesState = context.read<TemplatesBloc>().state;
                        final logsState = context.read<LogsBloc>().state;
                        final goalsState = context.read<GoalsBloc>().state;
                        final pState = context.read<PreferencesBloc>().state;
                        if (templatesState.status == TemplatesStatus.success &&
                            logsState.status == LogsStatus.success) {
                          HomeWidgetService.syncHeatmap(
                            templates: templatesState.templates,
                            logs: logsState.logs,
                            scheduledLogs: logsState.scheduledLogs,
                            firstDayOfWeek: pState.firstDayOfWeek,
                          );
                          if (goalsState.status == GoalsStatus.success) {
                            HomeWidgetService.syncSummaries(
                              templates: templatesState.templates,
                              logs: logsState.logs,
                              scheduledLogs: logsState.scheduledLogs,
                              goals: goalsState.goals,
                              activeVersions: goalsState.activeVersions,
                              firstDayOfWeek: pState.firstDayOfWeek,
                              prefs: pState,
                            );
                          }
                        }
                      },
                    );
                    return GlobalToastDismissWrapper(
                      child: child ?? const SizedBox.shrink(),
                    );
                  },
                );
              },
            );
          },
        ),
        ),
      ),
    );
  }
}

/// Refreshes OS notification permission & channel state whenever the app returns to foreground,
/// and keeps Android home screen widgets synced with logs, goals, and deep-links.
class _NotificationLifecycleObserver extends StatefulWidget {
  final GoRouter router;
  final Widget child;

  const _NotificationLifecycleObserver({
    required this.router,
    required this.child,
  });

  @override
  State<_NotificationLifecycleObserver> createState() =>
      _NotificationLifecycleObserverState();
}

class _NotificationLifecycleObserverState
    extends State<_NotificationLifecycleObserver> with WidgetsBindingObserver {
  StreamSubscription<Uri?>? _widgetClickSub;
  Uri? _pendingWidgetUri;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (Platform.isAndroid) {
      HomeWidget.initiallyLaunchedFromHomeWidget().then(_handleWidgetUri);
      _widgetClickSub = HomeWidget.widgetClicked.listen(_handleWidgetUri);
      GoalDashboardService.dashboardsNotifier.addListener(_syncHomeWidgets);
      CustomDashboardService.dashboardsNotifier.addListener(_syncHomeWidgets);
    }
  }

  @override
  void dispose() {
    _widgetClickSub?.cancel();
    if (Platform.isAndroid) {
      GoalDashboardService.dashboardsNotifier.removeListener(_syncHomeWidgets);
      CustomDashboardService.dashboardsNotifier.removeListener(_syncHomeWidgets);
    }
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      context
          .read<NotificationsBloc>()
          .add(const RefreshOsNotificationStateRequested());
      _syncHomeWidgets();
    }
  }

  void _handleWidgetUri(Uri? uri) {
    if (uri == null || !mounted) return;
    _pendingWidgetUri = uri;
    _tryResolvePendingWidgetUri();
  }

  void _tryResolvePendingWidgetUri() {
    final uri = _pendingWidgetUri;
    if (uri == null || !mounted) return;

    final templatesState = context.read<TemplatesBloc>().state;
    final logsState = context.read<LogsBloc>().state;
    final goalsState = context.read<GoalsBloc>().state;
    if (templatesState.status != TemplatesStatus.success ||
        logsState.status != LogsStatus.success ||
        goalsState.status != GoalsStatus.success) {
      return;
    }

    _pendingWidgetUri = null;

    if (uri.host == 'goal') {
      final goalId = uri.queryParameters['goalId'];
      final dashboardId = uri.queryParameters['dashboardId'];
      if (goalId != null && goalId.isNotEmpty) {
        widget.router.go('/');
        MainNavigationScreen.focusHomeDashboard(
          goalId: goalId,
          dashboardId: dashboardId,
        );
        return;
      }
    } else if (uri.host == 'custom') {
      final customId = uri.queryParameters['customId'];
      if (customId != null && customId.isNotEmpty) {
        widget.router.go('/');
        MainNavigationScreen.focusHomeDashboard(customId: customId);
        return;
      }
    } else if (uri.host == 'quick_log') {
      widget.router.go('/');
      MainNavigationScreen.openQuickLogFromWidget();
      return;
    } else if (uri.host == 'import') {
      widget.router.go('/');
      MainNavigationScreen.openImportFromWidget();
      return;
    } else if (uri.host == 'home') {
      widget.router.go('/');
      return;
    } else if (uri.host == 'day') {
      final dateStr = uri.queryParameters['date'];
      final hourStr = uri.queryParameters['hour'];
      final templateId = uri.queryParameters['templateId'];
      final parsedDate = dateStr != null ? DateTime.tryParse(dateStr) : null;
      final selectedHour = hourStr != null ? int.tryParse(hourStr) : null;
      final navContext = widget.router.routerDelegate.navigatorKey.currentContext;

      if (parsedDate != null && navContext != null && navContext.mounted) {
        final effectiveTemplateId =
            (templateId != null && templateId.isNotEmpty && templateId != 'all')
                ? templateId
                : null;
        widget.router.go('/');
        MainNavigationScreen.focusHomeCalendar(templateId: effectiveTemplateId);

        final templateMap = {for (final t in templatesState.templates) t.id: t};
        final filteredLogs = effectiveTemplateId != null
            ? logsState.logs.where((l) => l.templateId == effectiveTemplateId).toList()
            : logsState.logs;

        DayInspectionSheet.show(
          navContext,
          date: parsedDate,
          selectedHour: selectedHour,
          allLogs: filteredLogs,
          scheduledLogs: logsState.scheduledLogs,
          templateMap: templateMap,
          templates: templatesState.templates,
          initialSelectedCategoryId: effectiveTemplateId,
        );
      }
    } else if (uri.host == 'heatmap') {
      final templateId = uri.queryParameters['templateId'];
      if (templateId != null && templateId.isNotEmpty && templateId != 'all') {
        widget.router.push('/logs', extra: templateId);
      }
    }
  }

  void _syncHomeWidgets() {
    if (!Platform.isAndroid || !mounted) return;
    final templatesState = context.read<TemplatesBloc>().state;
    final logsState = context.read<LogsBloc>().state;
    final goalsState = context.read<GoalsBloc>().state;
    final prefState = context.read<PreferencesBloc>().state;

    if (templatesState.status != TemplatesStatus.success ||
        logsState.status != LogsStatus.success) {
      return;
    }

    HomeWidgetService.syncHeatmap(
      templates: templatesState.templates,
      logs: logsState.logs,
      scheduledLogs: logsState.scheduledLogs,
      firstDayOfWeek: prefState.firstDayOfWeek,
    );

    if (goalsState.status == GoalsStatus.success) {
      HomeWidgetService.syncSummaries(
        templates: templatesState.templates,
        logs: logsState.logs,
        scheduledLogs: logsState.scheduledLogs,
        goals: goalsState.goals,
        activeVersions: goalsState.activeVersions,
        firstDayOfWeek: prefState.firstDayOfWeek,
        prefs: prefState,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: [
        BlocListener<TemplatesBloc, TemplatesState>(
          listener: (context, state) {
            _syncHomeWidgets();
            _tryResolvePendingWidgetUri();
          },
        ),
        BlocListener<LogsBloc, LogsState>(
          listener: (context, state) {
            _syncHomeWidgets();
            _tryResolvePendingWidgetUri();
          },
        ),
        BlocListener<GoalsBloc, GoalsState>(
          listener: (context, state) {
            _syncHomeWidgets();
            _tryResolvePendingWidgetUri();
          },
        ),
        BlocListener<PreferencesBloc, PreferencesState>(
          listener: (context, state) => _syncHomeWidgets(),
        ),
      ],
      child: widget.child,
    );
  }
}
