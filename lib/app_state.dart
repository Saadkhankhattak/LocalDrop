import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/material.dart';

import 'app_colors.dart';

const String kSystemThemeId = 'system';

/// App-wide settings shared by every screen. Screens listen to this with a
/// ListenableBuilder and rebuild when anything changes.
class AppState extends ChangeNotifier {
  AppState() {
    _systemBrightness = PlatformDispatcher.instance.platformBrightness;
    AppColors.current = palette;
  }

  String _deviceName = 'Swift Mango';
  String _themeId = kSystemThemeId;
  bool _quickSave = false;
  late Brightness _systemBrightness;

  /// Hard-coded for now.
  final String saveLocation = 'Downloads/NearbyShare';

  String get deviceName => _deviceName;
  String get themeId => _themeId;
  bool get quickSave => _quickSave;

  /// The palette currently in use. "System" picks Mint (dark) or Daylight
  /// (light) depending on the device setting.
  AppPalette get palette {
    if (_themeId == kSystemThemeId) {
      return _systemBrightness == Brightness.dark
          ? AppPalettes.mint
          : AppPalettes.daylight;
    }
    return AppPalettes.byId(_themeId);
  }

  String get themeLabel =>
      _themeId == kSystemThemeId ? 'System' : AppPalettes.byId(_themeId).name;

  void setDeviceName(String value) {
    final name = value.trim();
    if (name.isEmpty || name == _deviceName) return;
    _deviceName = name;
    notifyListeners();
  }

  void setTheme(String id) {
    if (id == _themeId) return;
    _themeId = id;
    _syncColors();
  }

  void setQuickSave(bool value) {
    if (value == _quickSave) return;
    _quickSave = value;
    notifyListeners();
  }

  void updateSystemBrightness(Brightness brightness) {
    if (brightness == _systemBrightness) return;
    _systemBrightness = brightness;
    if (_themeId == kSystemThemeId) _syncColors();
  }

  void _syncColors() {
    AppColors.current = palette;
    notifyListeners();
  }
}

final AppState appState = AppState();