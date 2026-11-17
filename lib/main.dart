import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:window_manager/window_manager.dart';

import 'database/database.dart';
import 'models/default_templates.dart';
import 'blocs/templates/templates_bloc.dart';
import 'blocs/logs/logs_bloc.dart';
import 'blocs/templates/templates_event.dart';
import 'blocs/logs/logs_event.dart';
import 'blocs/tags/tags_bloc.dart';
import 'blocs/repetitive_logs/repetitive_logs_bloc.dart';
import 'blocs/repetitive_logs/repetitive_logs_event.dart';
import 'screens/main_navigation_screen.dart';
import 'screens/templates/create_template_screen.dart';
import 'screens/templates/template_detail_screen.dart';
import 'screens/logs/logs_screen.dart';
import 'theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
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

  // Initialize the database singleton
  final database = AppDatabase();

  runApp(MyApp(database: database));
}

class MyApp extends StatelessWidget {
  final AppDatabase database;
  
  MyApp({super.key, required this.database});

  late final GoRouter _router = GoRouter(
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
    return RepositoryProvider<AppDatabase>.value(
      value: database,
      child: MultiBlocProvider(
        providers: [
          BlocProvider<TemplatesBloc>(
            create: (context) => TemplatesBloc(database: database)..add(LoadTemplatesRequested()),
          ),
          BlocProvider<LogsBloc>(
            create: (context) => LogsBloc(database: database)..add(const LoadLogsRequested()),
          ),
          BlocProvider<RepetitiveLogsBloc>(
            create: (context) => RepetitiveLogsBloc(database: database)..add(const LoadRepetitiveLogsRequested()),
          ),
          BlocProvider<TagsBloc>(
            create: (context) => TagsBloc(
              database: database,
              logsBloc: context.read<LogsBloc>(),
              repetitiveLogsBloc: context.read<RepetitiveLogsBloc>(),
            )..add(const LoadTagsRequested()),
          ),
        ],
        child: MaterialApp.router(
          title: 'Vidha',
          theme: AppTheme.darkTheme,
          routerConfig: _router,
        ),
      ),
    );
  }
}
