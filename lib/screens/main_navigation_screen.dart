import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../blocs/notifications/notifications_bloc.dart';
import '../blocs/notifications/notifications_event.dart';
import '../blocs/notifications/notifications_state.dart';
import 'home/home_screen.dart';
import 'templates/templates_screen.dart';
import 'logs/logs_screen.dart';
import 'settings/settings_screen.dart';

class MainNavigationScreen extends StatefulWidget {
  final int initialIndex;

  const MainNavigationScreen({
    super.key,
    this.initialIndex = 0,
  });

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  late int _selectedIndex;
  final List<int> _tabHistory = [];

  @override
  void initState() {
    super.initState();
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
        }
      } catch (_) {}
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

  void _onBottomNavDestinationSelected(int index) {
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

    if (notificationsBloc == null) {
      return scaffold;
    }

    return BlocListener<NotificationsBloc, NotificationsState>(
      listenWhen: (prev, curr) =>
          !prev.pendingQuickLogNavigation && curr.pendingQuickLogNavigation,
      listener: (context, state) {
        _handleNotificationQuickLogNavigation(
          context.read<NotificationsBloc>(),
        );
      },
      child: scaffold,
    );
  }
}
