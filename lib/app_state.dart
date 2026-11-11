import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'incoming_transfer.dart';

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
  IncomingTransfer? _pendingTransfer;

  /// Hard-coded for now.
  final String saveLocation = 'Downloads/NearbyShare';

  String get deviceName => _deviceName;
  String get themeId => _themeId;
  bool get quickSave => _quickSave;

  /// A transfer request waiting for the user to accept or decline.
  /// ReceiveScreen shows the accept sheet whenever this is non-null.
  IncomingTransfer? get pendingTransfer => _pendingTransfer;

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

  /// Call this when another device asks to send files.
  /// TODO: call from the real networking code once it exists.
  void offerTransfer(IncomingTransfer transfer) {
    if (_pendingTransfer != null) return; // one request at a time
    _pendingTransfer = transfer;
    notifyListeners();
  }

  void clearPendingTransfer() {
    if (_pendingTransfer == null) return;
    _pendingTransfer = null;
    notifyListeners();
  }

  /// Fake request used to preview the accept sheet (no backend yet).
  void simulateIncomingTransfer() {
    offerTransfer(const IncomingTransfer(
      senderName: 'Brave Plum',
      files: [
        IncomingFile('report.pdf', 2.1, IncomingFileKind.document),
        IncomingFile('IMG_2041.jpg', 7.3, IncomingFileKind.image),
        IncomingFile('IMG_2042.jpg', 4.8, IncomingFileKind.image),
      ],
    ));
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