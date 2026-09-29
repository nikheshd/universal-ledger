import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'database/database.dart';
import 'blocs/templates/templates_bloc.dart';
import 'blocs/logs/logs_bloc.dart';
import 'blocs/templates/templates_event.dart';
import 'blocs/logs/logs_event.dart';
import 'screens/main_navigation_screen.dart';
import 'screens/templates/create_template_screen.dart';
import 'theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  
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
        builder: (context, state) => const CreateTemplateScreen(),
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
        title: 'Universal Ledger',
        theme: AppTheme.darkTheme,
        routerConfig: _router,
      ),
    );
  }
}
