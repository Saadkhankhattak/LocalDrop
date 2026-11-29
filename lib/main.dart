import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_colors.dart';
import 'app_state.dart';
import 'discovery_service.dart';
import 'history_screen.dart';
import 'incoming_transfer_sheet.dart';
import 'receive_screen.dart';
import 'send_screen.dart';
import 'settings_screen.dart';
import 'transfer_service.dart';

void main() => runApp(const NearbyShareApp());

class NearbyShareApp extends StatefulWidget {
  const NearbyShareApp({super.key});

  @override
  State<NearbyShareApp> createState() => _NearbyShareAppState();
}

class _NearbyShareAppState extends State<NearbyShareApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangePlatformBrightness() {
    appState.updateSystemBrightness(
      WidgetsBinding.instance.platformDispatcher.platformBrightness,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final p = appState.palette;
        final base =
        p.isDark ? const ColorScheme.dark() : const ColorScheme.light();

        return MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            brightness: p.isDark ? Brightness.dark : Brightness.light,
            scaffoldBackgroundColor: p.bg,
            colorScheme: base.copyWith(primary: p.accent, surface: p.card),
          ),
          home: const HomeShell(),
        );
      },
    );
  }
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> with WidgetsBindingObserver {
  int _index = 0;
  bool _sheetOpen = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    appState.addListener(_handleIncomingApproval);
    _updateReceiveVisibility(true);
  }

  @override
  void dispose() {
    appState.removeListener(_handleIncomingApproval);
    WidgetsBinding.instance.removeObserver(this);
    _updateReceiveVisibility(false);
    super.dispose();
  }

  Future<void> _handleIncomingApproval() async {
    final transfer = appState.pendingTransfer;
    if (transfer == null || _sheetOpen || !mounted) return;
    _sheetOpen = true;

    // Ensure Receive tab is visible so progress displays cleanly after Accept
    if (_index != 0) {
      setState(() => _index = 0);
    }

    final accepted = await showIncomingTransferSheet(context, transfer);
    _sheetOpen = false;
    appState.resolvePendingTransfer(accepted);

    if (!mounted || accepted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.card,
          content: Text(
            'Declined files from ${transfer.senderName}',
            style: TextStyle(color: AppColors.textPrimary),
          ),
        ),
      );
  }

  void _updateReceiveVisibility(bool visible) {
    discovery.setAdvertising(visible);
    if (visible) {
      transferService.startServer();
    } else {
      transferService.stopServer();
    }
  }

  void _selectTab(int i) {
    setState(() => _index = i);
    _updateReceiveVisibility(i == 0);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _updateReceiveVisibility(_index == 0);
    } else if (state == AppLifecycleState.paused) {
      _updateReceiveVisibility(false);
    }
  }

  static const _items = <_NavItem>[
    _NavItem('Receive', Icons.arrow_downward_rounded),
    _NavItem('Send', Icons.arrow_upward_rounded),
    _NavItem('History', Icons.history_rounded),
    _NavItem('Settings', Icons.settings_outlined),
  ];

  static const _screens = <Widget>[
    ReceiveScreen(),
    SendScreen(),
    HistoryScreen(),
    SettingsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: appState.palette.isDark
              ? SystemUiOverlayStyle.light
              : SystemUiOverlayStyle.dark,
          child: Scaffold(
            backgroundColor: AppColors.bg,
            body: SafeArea(
              child: IndexedStack(index: _index, children: _screens),
            ),
            bottomNavigationBar: Container(
              decoration: BoxDecoration(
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
                            onTap: () => _selectTab(i),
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
          ),
        );
      },
    );
  }
}

class _NavItem {
  final String label;
  final IconData icon;
  const _NavItem(this.label, this.icon);
}