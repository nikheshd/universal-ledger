import 'package:flutter/material.dart';
import 'templates/templates_screen.dart';

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _selectedIndex = 1; // Default to Templates tab in Phase 2

  final List<Widget> _pages = [
    const Center(child: Text('Home (Dashboards) - Phase 3')),
    const TemplatesScreen(),
    const Center(child: Text('Logs History - WIP')),
    const Center(child: Text('Settings - WIP')),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _pages[_selectedIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.folder_copy_outlined), label: 'Templates'),
          NavigationDestination(icon: Icon(Icons.view_list_outlined), label: 'Logs'),
          NavigationDestination(icon: Icon(Icons.settings_outlined), label: 'Settings'),
        ],
      ),
    );
  }
}
