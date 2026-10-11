import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'receive_screen.dart';
import 'send_screen.dart';

void main() => runApp(const NearbyShareApp());

class NearbyShareApp extends StatelessWidget {
  const NearbyShareApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: AppColors.bg,
        colorScheme: const ColorScheme.dark(primary: AppColors.accent),
      ),
      home: const HomeShell(),
    );
  }
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  static const _items = <_NavItem>[
    _NavItem('Receive', Icons.arrow_downward_rounded),
    _NavItem('Send', Icons.arrow_upward_rounded),
    _NavItem('History', Icons.history_rounded),
    _NavItem('Settings', Icons.settings_outlined),
  ];

  // Same order as _items above.
  static const _screens = <Widget>[
    ReceiveScreen(),
    SendScreen(),
    Center(
      child: Text('History',
          style: TextStyle(color: AppColors.textSecondary)),
    ),
    Center(
      child: Text('Settings',
          style: TextStyle(color: AppColors.textSecondary)),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: IndexedStack(index: _index, children: _screens),
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: AppColors.card,
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 72,
            child: Row(
              children: [
                for (var i = 0; i < _items.length; i++)
                  Expanded(
                    child: InkWell(
                      onTap: () => setState(() => _index = i),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            _items[i].icon,
                            size: 24,
                            color: i == _index
                                ? AppColors.accent
                                : AppColors.textSecondary,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _items[i].label,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: i == _index
                                  ? FontWeight.w600
                                  : FontWeight.w400,
                              color: i == _index
                                  ? AppColors.accent
                                  : AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem {
  final String label;
  final IconData icon;
  const _NavItem(this.label, this.icon);
}