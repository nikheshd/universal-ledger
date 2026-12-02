import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../blocs/logs/logs_bloc.dart';
import '../blocs/logs/logs_event.dart';
import '../blocs/notifications/notifications_bloc.dart';
import '../blocs/notifications/notifications_event.dart';
import '../blocs/notifications/notifications_state.dart';
import '../blocs/repetitive_logs/repetitive_logs_bloc.dart';
import '../blocs/repetitive_logs/repetitive_logs_state.dart';
import '../utils/app_haptics.dart';
import '../utils/slide_page_route.dart';
import 'home/home_screen.dart';
import 'notifications/notification_history_screen.dart';
import 'templates/templates_screen.dart';
import 'logs/logs_screen.dart';
import 'settings/settings_screen.dart';

class MainNavigationScreen extends StatefulWidget {
  final int initialIndex;

  const MainNavigationScreen({
    super.key,
    this.initialIndex = 0,
  });

  static _MainNavigationScreenState? _activeInstance;

  /// Switches to the Home tab and enters Home layout edit mode.
  static void openHomeEditMode() {
    _activeInstance?._openHomeEditMode();
  }

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  late int _selectedIndex;
  final List<int> _tabHistory = [];

  @override
  void initState() {
    super.initState();
    MainNavigationScreen._activeInstance = this;
    _selectedIndex = widget.initialIndex;
    if (_selectedIndex == 2 && widget.initialIndex == 2) {
      // Direct launch on logs tab
      LogsScreen.resetToDefaultFilters();
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      try {
        final notifBloc = context.read<NotificationsBloc>();
        if (notifBloc.state.pendingQuickLogNavigation) {
          _handleNotificationQuickLogNavigation(notifBloc);
        } else if (notifBloc.state.pendingHistoryNavigation) {
          _handleNotificationHistoryNavigation(notifBloc);
        } else if (notifBloc.state.pendingLogsNavigation) {
          _handleNotificationLogsNavigation(notifBloc);
        }
      } catch (_) {}
    });
  }

  @override
  void dispose() {
    if (MainNavigationScreen._activeInstance == this) {
      MainNavigationScreen._activeInstance = null;
    }
    super.dispose();
  }

  void _openHomeEditMode() {
    _tabHistory.clear();
    if (_selectedIndex != 0) {
      setState(() {
        _selectedIndex = 0;
      });
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        HomeScreen.enterEditMode();
      }
    });
  }

  void _handleNotificationQuickLogNavigation(NotificationsBloc notifBloc) {
    notifBloc.add(const ConsumeQuickLogNavigationRequested());
    HomeScreen.exitEditModeIfNeeded();
    _tabHistory.clear();
    if (_selectedIndex != 0) {
      setState(() {
        _selectedIndex = 0;
      });
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        HomeScreen.openQuickLogFromNotification();
      }
    });
  }

  void _handleNotificationHistoryNavigation(NotificationsBloc notifBloc) {
    notifBloc.add(const ConsumeHistoryNavigationRequested());
    HomeScreen.exitEditModeIfNeeded();
    _tabHistory.clear();
    if (_selectedIndex != 0) {
      setState(() {
        _selectedIndex = 0;
      });
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        Navigator.of(context).push(
          SlidePageRoute(child: const NotificationHistoryScreen()),
        );
      }
    });
  }

  void _handleNotificationLogsNavigation(NotificationsBloc notifBloc) {
    notifBloc.add(const ConsumeLogsNavigationRequested());
    HomeScreen.exitEditModeIfNeeded();
    LogsScreen.resetToDefaultFilters();
    _tabHistory.clear();
    if (_selectedIndex != 2) {
      setState(() {
        _selectedIndex = 2;
      });
    }
  }

  void _onBottomNavDestinationSelected(int index) {
    AppHaptics.selection();
    if (index == 0) {
      if (_selectedIndex == 0) {
        HomeScreen.resetToHomeDefaults();
      } else {
        HomeScreen.exitEditModeIfNeeded();
      }
    }
    if (index == 2) {
      // User tapped the bottom nav logs icon -> show default filters
      LogsScreen.resetToDefaultFilters();
    }
    _tabHistory.clear();
    setState(() {
      _selectedIndex = index;
    });
  }

  void _onProgrammaticTabSelected(int index) {
    // Redirection from activity map, category, etc. -> preserve active filters
    if (_selectedIndex != index) {
      _tabHistory.add(_selectedIndex);
    }
    setState(() {
      _selectedIndex = index;
    });
  }

  bool _handleBack() {
    if (_tabHistory.isNotEmpty) {
      final previousIndex = _tabHistory.removeLast();
      setState(() {
        _selectedIndex = previousIndex;
      });
      return true;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    NotificationsBloc? notificationsBloc;
    try {
      notificationsBloc = context.read<NotificationsBloc>();
    } catch (_) {
      notificationsBloc = null;
    }

    final scaffold = PopScope(
      canPop: _tabHistory.isEmpty,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          _handleBack();
        }
      },
      child: Scaffold(
        body: IndexedStack(
          index: _selectedIndex,
          children: [
            HomeScreen(
              onNavigateToTab: _onProgrammaticTabSelected,
            ),
            const TemplatesScreen(),
            LogsScreen(
              onBackPressed: _tabHistory.isNotEmpty ? _handleBack : null,
            ),
            const SettingsScreen(),
          ],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _selectedIndex,
          labelBehavior: NavigationDestinationLabelBehavior.alwaysHide,
          onDestinationSelected: _onBottomNavDestinationSelected,
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home_rounded),
              label: '',
            ),
            NavigationDestination(
              icon: Icon(Icons.folder_copy_outlined),
              selectedIcon: Icon(Icons.folder_copy_rounded),
              label: '',
            ),
            NavigationDestination(
              icon: Icon(Icons.history_outlined),
              selectedIcon: Icon(Icons.history_rounded),
              label: '',
            ),
            NavigationDestination(
              icon: Icon(Icons.settings_outlined),
              selectedIcon: Icon(Icons.settings_rounded),
              label: '',
            ),
          ],
        ),
      ),
    );

    RepetitiveLogsBloc? repetitiveLogsBloc;
    try {
      repetitiveLogsBloc = context.read<RepetitiveLogsBloc>();
    } catch (_) {
      repetitiveLogsBloc = null;
    }

    final Widget wrapped = notificationsBloc == null
        ? scaffold
        : BlocListener<NotificationsBloc, NotificationsState>(
            listenWhen: (prev, curr) =>
                (!prev.pendingQuickLogNavigation && curr.pendingQuickLogNavigation) ||
                (!prev.pendingHistoryNavigation && curr.pendingHistoryNavigation) ||
                (!prev.pendingLogsNavigation && curr.pendingLogsNavigation),
            listener: (context, state) {
              final notifBloc = context.read<NotificationsBloc>();
              if (state.pendingQuickLogNavigation) {
                _handleNotificationQuickLogNavigation(notifBloc);
              } else if (state.pendingHistoryNavigation) {
                _handleNotificationHistoryNavigation(notifBloc);
              } else if (state.pendingLogsNavigation) {
                _handleNotificationLogsNavigation(notifBloc);
              }
            },
            child: scaffold,
          );

    if (repetitiveLogsBloc == null) {
      return wrapped;
    }

    return BlocListener<RepetitiveLogsBloc, RepetitiveLogsState>(
      listenWhen: (prev, curr) =>
          curr.status == RepetitiveLogsStatus.success &&
          prev.repetitiveLogs != curr.repetitiveLogs,
      listener: (context, state) {
        try {
          context.read<LogsBloc>().add(const LoadLogsRequested());
        } catch (_) {}
      },
      child: wrapped,
    );
  }
}
