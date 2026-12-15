import 'package:flutter/material.dart';

import 'calendar/calendar_screen.dart';
import 'home/home_screen.dart';
import 'reflection/reflection_screen.dart';
import 'reports/reports_screen.dart';
import 'settings/settings_screen.dart';

class RootShell extends StatefulWidget {
  final int initialTab;
  const RootShell({super.key, this.initialTab = 0});

  @override
  State<RootShell> createState() => _RootShellState();
}

class _RootShellState extends State<RootShell> {
  late int _index = widget.initialTab;

  static const _screens = [
    HomeScreen(),
    CalendarScreen(),
    ReportsScreen(),
    ReflectionScreen(),
    SettingsScreen(),
  ];

  @override
  void didUpdateWidget(RootShell old) {
    super.didUpdateWidget(old);
    if (old.initialTab != widget.initialTab) {
      setState(() => _index = widget.initialTab);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _index, children: _screens),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home),
              label: 'Home'),
          NavigationDestination(
              icon: Icon(Icons.calendar_month_outlined),
              selectedIcon: Icon(Icons.calendar_month),
              label: 'Calendar'),
          NavigationDestination(
              icon: Icon(Icons.bar_chart_outlined),
              selectedIcon: Icon(Icons.bar_chart),
              label: 'Reports'),
          NavigationDestination(
              icon: Icon(Icons.self_improvement_outlined),
              selectedIcon: Icon(Icons.self_improvement),
              label: 'Reflection'),
          NavigationDestination(
              icon: Icon(Icons.settings_outlined),
              selectedIcon: Icon(Icons.settings),
              label: 'Settings'),
        ],
      ),
    );
  }
}
