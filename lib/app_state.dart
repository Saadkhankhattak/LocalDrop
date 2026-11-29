import 'dart:async';
import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'history_screen.dart';
import 'incoming_transfer.dart';

const String kSystemThemeId = 'system';
const String kDefaultSaveDir = '/storage/emulated/0/Download/LocalDrop';

class ReceivingProgress {
  final String senderName;
  final List<IncomingFile> files;
  final double receivedMb;
  final double totalMb;
  final double speedMbps;
  final int activeIndex;
  final double activeFraction;
  final bool completed;
  final String? error;

  const ReceivingProgress({
    required this.senderName,
    required this.files,
    required this.receivedMb,
    required this.totalMb,
    required this.speedMbps,
    required this.activeIndex,
    required this.activeFraction,
    this.completed = false,
    this.error,
  });
}

class AppState extends ChangeNotifier {
  AppState() {
    _systemBrightness = PlatformDispatcher.instance.platformBrightness;
    AppColors.current = palette;
  }

  String _deviceName = 'Swift Mango';
  String _themeId = kSystemThemeId;
  bool _quickSave = false;
  String _saveDirectoryPath = kDefaultSaveDir;
  late Brightness _systemBrightness;

  IncomingTransfer? _pendingTransfer;
  Completer<bool>? _approvalCompleter;
  ReceivingProgress? _receivingProgress;
  bool _receiveCancelled = false;

  final List<HistoryEntry> _history = [];

  String get deviceName => _deviceName;
  String get themeId => _themeId;
  bool get quickSave => _quickSave;
  String get saveDirectoryPath => _saveDirectoryPath;
  List<HistoryEntry> get history => List.unmodifiable(_history);

  String get saveLocation {
    const prefix = '/storage/emulated/0/';
    if (_saveDirectoryPath.startsWith(prefix)) {
      return _saveDirectoryPath.substring(prefix.length);
    }
    return _saveDirectoryPath;
  }

  IncomingTransfer? get pendingTransfer => _pendingTransfer;
  ReceivingProgress? get receivingProgress => _receivingProgress;
  bool get isReceiveCancelled => _receiveCancelled;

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

  void setSaveLocation(String path) {
    final cleaned = path.trim();
    if (cleaned.isEmpty || cleaned == _saveDirectoryPath) return;
    _saveDirectoryPath = cleaned;
    notifyListeners();
  }

  void resetSaveLocation() {
    setSaveLocation(kDefaultSaveDir);
  }

  void addHistoryEntry(HistoryEntry entry) {
    _history.insert(0, entry);
    notifyListeners();
  }

  void clearHistory() {
    if (_history.isEmpty) return;
    _history.clear();
    notifyListeners();
  }

  Future<bool> requestIncomingApproval(IncomingTransfer transfer) {
    if (_pendingTransfer != null || _receivingProgress != null) {
      return Future.value(false);
    }
    _pendingTransfer = transfer;
    _approvalCompleter = Completer<bool>();
    notifyListeners();
    return _approvalCompleter!.future;
  }

  void resolvePendingTransfer(bool accepted) {
    _pendingTransfer = null;
    if (_approvalCompleter != null && !_approvalCompleter!.isCompleted) {
      _approvalCompleter!.complete(accepted);
    }
    _approvalCompleter = null;
    notifyListeners();
  }

  void updateReceivingProgress(ReceivingProgress? progress) {
    if (progress != null && !progress.completed && progress.receivedMb == 0) {
      _receiveCancelled = false;
    }
    _receivingProgress = progress;
    notifyListeners();
  }

  void cancelReceiving() {
    _receiveCancelled = true;
    _receivingProgress = null;
    notifyListeners();
  }

  void dismissReceivingProgress() {
    _receivingProgress = null;
    _receiveCancelled = false;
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