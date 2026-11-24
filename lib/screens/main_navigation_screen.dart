import 'package:flutter/material.dart';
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

  late final List<Widget> _pages = [
    HomeScreen(
      onNavigateToTab: _onProgrammaticTabSelected,
    ),
    const TemplatesScreen(),
    const LogsScreen(),
    const SettingsScreen(),
  ];

  @override
  void initState() {
    super.initState();
    _selectedIndex = widget.initialIndex;
    if (_selectedIndex == 2 && widget.initialIndex == 2) {
      // Direct launch on logs tab
      LogsScreen.resetToDefaultFilters();
    }
  }

  void _onBottomNavDestinationSelected(int index) {
    if (index == 0) {
      HomeScreen.resetToHomeDefaults();
    }
    if (index == 2) {
      // User tapped the bottom nav logs icon -> show default filters
      LogsScreen.resetToDefaultFilters();
    }
    setState(() {
      _selectedIndex = index;
    });
  }

  void _onProgrammaticTabSelected(int index) {
    // Redirection from activity map, category, etc. -> preserve active filters
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: _pages,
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
    );
  }
}
