import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:window_manager/window_manager.dart';

import 'database/database.dart';
import 'blocs/templates/templates_bloc.dart';
import 'blocs/logs/logs_bloc.dart';
import 'blocs/templates/templates_event.dart';
import 'blocs/logs/logs_event.dart';
import 'screens/main_navigation_screen.dart';
import 'screens/templates/create_template_screen.dart';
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
          final template = state.extra as Template?;
          return CreateTemplateScreen(existingTemplate: template);
        },
      ),
      GoRoute(
        path: '/logs',
        builder: (context, state) {
          final templateId = state.extra as String?;
          return LogsScreen(initialTemplateId: templateId);
        },
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<TemplatesBloc>(
          create: (context) => TemplatesBloc(database: database)..add(LoadTemplatesRequested()),
        ),
        BlocProvider<LogsBloc>(
          create: (context) => LogsBloc(database: database)..add(const LoadLogsRequested()),
        ),
      ],
      child: MaterialApp.router(
        title: 'Vidhā',
        theme: AppTheme.darkTheme,
        routerConfig: _router,
      ),
    );
  }
}
