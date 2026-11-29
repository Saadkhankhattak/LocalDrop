import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';

import 'app_state.dart';

enum DeviceKind { phone, computer }

class NearbyDevice {
  final String id;
  final String name;
  final String platform;
  final String ip;
  final DeviceKind kind;
  final DateTime lastSeen;

  const NearbyDevice({
    required this.id,
    required this.name,
    required this.platform,
    required this.ip,
    required this.kind,
    required this.lastSeen,
  });
}

class DiscoveryService extends ChangeNotifier {
  DiscoveryService() {
    appState.addListener(_onAppStateChanged);
  }

  static const int port = 45454;
  static const String _multicastGroup = '239.255.77.77';
  static const String _tag = 'nearbyshare';

  static const Duration _announceEvery = Duration(milliseconds: 1500);
  static const Duration _deviceTtl = Duration(seconds: 15);

  final String deviceId = _randomId();

  RawDatagramSocket? _socket;
  Future<bool>? _binding;

  bool _advertising = false;
  bool _browsing = false;
  bool _scanning = false;
  String? _localIp;
  String? _error;
  String _lastAdvertisedName = appState.deviceName;

  Timer? _announceTimer;
  Timer? _pruneTimer;
  Timer? _scanTimer;

  final Map<String, NearbyDevice> _found = {};

  String? get localIp => _localIp;
  String? get error => _error;
  bool get scanning => _scanning;
  bool get advertising => _advertising;

  List<NearbyDevice> get devices {
    final list = _found.values.toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return list;
  }

  // ---------------------------------------------------------------------------
  // Advertising (Receive tab)
  // ---------------------------------------------------------------------------
  Future<void> setAdvertising(bool on) async {
    if (on == _advertising && (!on || _socket != null)) return;
    _advertising = on;

    if (on) {
      await _refreshLocalIp();
      if (!await _ensureSocket()) {
        _advertising = false;
        notifyListeners();
        return;
      }
      if (!_advertising) {
        _closeIfIdle();
        return;
      }

      _lastAdvertisedName = appState.deviceName;
      _sendBurst('announce');

      _announceTimer?.cancel();
      _announceTimer = Timer.periodic(_announceEvery, (_) async {
        if (!_advertising) return;
        if (_socket == null) {
          await _ensureSocket();
        }
        await _refreshLocalIp();
        _send('announce');
      });
    } else {
      _announceTimer?.cancel();
      _announceTimer = null;
      _sendBurst('bye');
      _closeIfIdle();
    }
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Browsing (Nearby devices screen)
  // ---------------------------------------------------------------------------
  Future<void> startBrowsing() async {
    if (_browsing && _socket != null) {
      rescan();
      return;
    }
    _browsing = true;
    _found.clear();

    await _refreshLocalIp();
    if (!await _ensureSocket()) {
      _browsing = false;
      notifyListeners();
      return;
    }
    if (!_browsing) {
      _closeIfIdle();
      return;
    }

    _pruneTimer?.cancel();
    _pruneTimer = Timer.periodic(const Duration(seconds: 2), (_) => _prune());
    _beginScan();
  }

  void stopBrowsing() {
    if (!_browsing) return;
    _browsing = false;
    _scanTimer?.cancel();
    _scanTimer = null;
    _scanning = false;
    _pruneTimer?.cancel();
    _pruneTimer = null;
    _found.clear();
    _closeIfIdle();
  }

  void rescan() {
    if (!_browsing) {
      startBrowsing();
      return;
    }
    _found.clear();
    _beginScan();
  }

  void _beginScan() {
    _scanning = true;
    notifyListeners();

    _scanTimer?.cancel();
    _sendBurst('query');
    var sent = 1;
    _scanTimer = Timer.periodic(const Duration(milliseconds: 600), (t) {
      if (!_browsing) {
        t.cancel();
        return;
      }
      if (sent >= 5) {
        t.cancel();
        _scanning = false;
        notifyListeners();
        return;
      }
      sent++;
      _send('query');
    });
  }

  void _prune() {
    final cutoff = DateTime.now().subtract(_deviceTtl);
    final before = _found.length;
    _found.removeWhere((_, d) => d.lastSeen.isBefore(cutoff));
    if (_found.length != before) notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Socket (UDP Broadcast + Multicast)
  // ---------------------------------------------------------------------------
  Future<bool> _ensureSocket() {
    if (_socket != null) return Future.value(true);
    return _binding ??= _bindSocket().whenComplete(() => _binding = null);
  }

  Future<bool> _bindSocket() async {
    try {
      final socket = await RawDatagramSocket.bind(
        InternetAddress.anyIPv4,
        port,
        reuseAddress: true,
        reusePort: true,
      );
      socket.broadcastEnabled = true;
      socket.multicastLoopback = false;
      socket.multicastHops = 2;

      try {
        socket.joinMulticast(InternetAddress(_multicastGroup));
      } catch (_) {
        // Fallback to broadcast-only if interface doesn't support multicast join.
      }

      socket.listen(
        _onSocketEvent,
        onError: (Object _) {},
        onDone: () {
          if (identical(_socket, socket)) {
            _socket = null;
            if (_advertising || _browsing) {
              _ensureSocket();
            }
          }
        },
      );

      _socket = socket;
      if (_error != null) {
        _error = null;
        notifyListeners();
      }
      return true;
    } on SocketException catch (e) {
      _error = 'Could not start discovery (${e.message})';
      notifyListeners();
      return false;
    }
  }

  void _closeIfIdle() {
    if (_advertising || _browsing) return;
    try {
      _socket?.leaveMulticast(InternetAddress(_multicastGroup));
    } catch (_) {}
    _socket?.close();
    _socket = null;
  }

  void _onSocketEvent(RawSocketEvent event) {
    if (event != RawSocketEvent.read) return;
    final socket = _socket;
    if (socket == null) return;

    Datagram? datagram;
    while ((datagram = socket.receive()) != null) {
      _handle(datagram!);
    }
  }

  // ---------------------------------------------------------------------------
  // Incoming packets
  // ---------------------------------------------------------------------------
  void _handle(Datagram datagram) {
    final Map<String, dynamic> msg;
    try {
      final decoded = jsonDecode(utf8.decode(datagram.data));
      if (decoded is! Map<String, dynamic>) return;
      msg = decoded;
    } catch (_) {
      return;
    }

    if (msg['app'] != _tag || msg['v'] != 1) return;
    final id = msg['id'];
    if (id is! String || id == deviceId) return;

    final type = msg['type'];
    if (type == 'query') {
      if (_advertising) {
        // Reply both directly (unicast) and via broadcast/multicast
        _sendTo('announce', datagram.address);
        _send('announce');
      }
    } else if (type == 'announce') {
      if (!_browsing) return;
      _addDevice(id, msg, datagram.address.address);
    } else if (type == 'bye') {
      if (_found.remove(id) != null) notifyListeners();
    }
  }

  void _addDevice(String id, Map<String, dynamic> msg, String ip) {
    final rawName = msg['name'];
    if (rawName is! String || rawName.trim().isEmpty) return;
    var name = rawName.trim();
    if (name.length > 40) name = name.substring(0, 40);

    final rawPlatform = msg['platform'];
    final platform = rawPlatform is String ? rawPlatform : 'Unknown';

    final old = _found[id];
    _found[id] = NearbyDevice(
      id: id,
      name: name,
      platform: platform,
      ip: ip,
      kind: _kindFor(platform),
      lastSeen: DateTime.now(),
    );

    final changed = old == null || old.name != name || old.ip != ip;
    if (changed) notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Outgoing packets
  // ---------------------------------------------------------------------------
  Map<String, dynamic> _packet(String type) => {
    'app': _tag,
    'v': 1,
    'type': type,
    'id': deviceId,
    'name': appState.deviceName,
    'platform': _platformName,
  };

  void _sendBurst(String type) {
    _send(type);
    Future.delayed(const Duration(milliseconds: 120), () {
      if ((type == 'announce' && _advertising) ||
          (type == 'query' && _browsing) ||
          type == 'bye') {
        _send(type);
      }
    });
  }

  void _send(String type) {
    final socket = _socket;
    if (socket == null) return;
    final data = utf8.encode(jsonEncode(_packet(type)));
    for (final address in _broadcastTargets()) {
      _trySend(socket, data, address);
    }
  }

  void _sendTo(String type, InternetAddress address) {
    final socket = _socket;
    if (socket == null) return;
    _trySend(socket, utf8.encode(jsonEncode(_packet(type))), address);
  }

  void _trySend(RawDatagramSocket socket, List<int> data, InternetAddress to) {
    try {
      socket.send(data, to, port);
    } catch (_) {}
  }

  List<InternetAddress> _broadcastTargets() {
    final targets = <InternetAddress>[
      InternetAddress(_multicastGroup),
      InternetAddress('255.255.255.255'),
    ];
    final ip = _localIp;
    if (ip != null) {
      final p = ip.split('.');
      if (p.length == 4) {
        targets.add(InternetAddress('${p[0]}.${p[1]}.${p[2]}.255'));
      }
    }
    return targets;
  }

  void _onAppStateChanged() {
    final currentName = appState.deviceName;
    if (currentName != _lastAdvertisedName) {
      _lastAdvertisedName = currentName;
      if (_advertising) {
        _sendBurst('announce');
      }
    }
  }

  // ---------------------------------------------------------------------------
  // Helpers
  // ---------------------------------------------------------------------------
  Future<void> _refreshLocalIp() async {
    String? best;
    var bestScore = -1;
    try {
      final interfaces = await NetworkInterface.list(
        type: InternetAddressType.IPv4,
        includeLoopback: false,
        includeLinkLocal: false,
      );
      final skip = RegExp(r'rmnet|ccmni|pdp|tun|ppp|utun|dummy|docker',
          caseSensitive: false);
      final wifi =
      RegExp(r'wlan|wifi|wi-fi|en0|ap\d|eth', caseSensitive: false);

      for (final iface in interfaces) {
        if (skip.hasMatch(iface.name)) continue;
        for (final addr in iface.addresses) {
          final ip = addr.address;
          var score = 1;
          if (ip.startsWith('192.168.')) {
            score += 3;
          } else if (ip.startsWith('10.') || _isPrivate172(ip)) {
            score += 2;
          }
          if (wifi.hasMatch(iface.name)) score += 4;
          if (score > bestScore) {
            bestScore = score;
            best = ip;
          }
        }
      }
    } catch (_) {
      best = null;
    }

    if (best != _localIp) {
      _localIp = best;
      notifyListeners();
    }
  }

  static bool _isPrivate172(String ip) {
    final p = ip.split('.');
    if (p.length != 4 || p[0] != '172') return false;
    final second = int.tryParse(p[1]) ?? 0;
    return second >= 16 && second <= 31;
  }

  static String get _platformName {
    if (Platform.isAndroid) return 'Android';
    if (Platform.isIOS) return 'iPhone';
    if (Platform.isWindows) return 'Windows';
    if (Platform.isMacOS) return 'macOS';
    if (Platform.isLinux) return 'Linux';
    return 'Unknown';
  }

  static DeviceKind _kindFor(String platform) =>
      (platform == 'Android' || platform == 'iPhone')
          ? DeviceKind.phone
          : DeviceKind.computer;

  static String _randomId() {
    final r = Random.secure();
    return List.generate(16, (_) => r.nextInt(16).toRadixString(16)).join();
  }
}

final DiscoveryService discovery = DiscoveryService();