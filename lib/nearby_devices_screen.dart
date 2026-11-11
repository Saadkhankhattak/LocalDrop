import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_colors.dart';
import 'app_state.dart';

enum DeviceKind { phone, computer }

class NearbyDevice {
  final String name;
  final String platform;
  final String ip;
  final DeviceKind kind;
  const NearbyDevice({
    required this.name,
    required this.platform,
    required this.ip,
    required this.kind,
  });
}

/// Shown after you pick what to send: lists devices on the network.
class NearbyDevicesScreen extends StatefulWidget {
  final int itemCount;
  final double totalMb;
  final VoidCallback onBack;

  const NearbyDevicesScreen({
    super.key,
    required this.itemCount,
    required this.totalMb,
    required this.onBack,
  });

  @override
  State<NearbyDevicesScreen> createState() => _NearbyDevicesScreenState();
}

class _NearbyDevicesScreenState extends State<NearbyDevicesScreen> {
  // Mock scan results. Replace with real network discovery.
  static const _found = <NearbyDevice>[
    NearbyDevice(
      name: 'Calm Olive',
      platform: 'Android',
      ip: '192.168.1.31',
      kind: DeviceKind.phone,
    ),
    NearbyDevice(
      name: 'Brave Plum',
      platform: 'Windows',
      ip: '192.168.1.12',
      kind: DeviceKind.computer,
    ),
    NearbyDevice(
      name: 'Quiet Fig',
      platform: 'iPhone',
      ip: '192.168.1.44',
      kind: DeviceKind.phone,
    ),
  ];

  final List<NearbyDevice> _manual = [];
  late List<NearbyDevice> _devices = [..._found];
  bool _scanning = false;
  Timer? _scanTimer;

  @override
  void dispose() {
    _scanTimer?.cancel();
    super.dispose();
  }

  void _scan() {
    if (_scanning) return;
    setState(() {
      _scanning = true;
      _devices = [];
    });
    // Fake a 1.5s scan. Replace with real discovery.
    _scanTimer = Timer(const Duration(milliseconds: 1500), () {
      if (!mounted) return;
      setState(() {
        _scanning = false;
        _devices = [..._manual, ..._found];
      });
    });
  }

  Future<void> _enterIp() async {
    final ip = await showDialog<String>(
      context: context,
      builder: (_) => const _IpDialog(),
    );
    if (ip == null || !mounted) return;

    final device = NearbyDevice(
      name: 'Manual device',
      platform: 'Manual',
      ip: ip,
      kind: DeviceKind.computer,
    );
    setState(() {
      _manual.insert(0, device);
      _devices = [..._manual, ..._found];
    });
  }

  void _send(NearbyDevice device) {
    final n = widget.itemCount;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.card,
          content: Text(
            'Sending $n ${n == 1 ? 'item' : 'items'} '
                '(${widget.totalMb.toStringAsFixed(1)} MB) to ${device.name}…',
            style: TextStyle(color: AppColors.textPrimary),
          ),
        ),
      );
    // TODO: start the real transfer to device.ip.
  }

  String get _subtitle {
    if (_scanning) return 'Scanning for devices…';
    final n = _devices.length;
    return '$n ${n == 1 ? 'device' : 'devices'} found · tap to send';
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header with back arrow.
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 20, 20, 0),
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: widget.onBack,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Icon(Icons.chevron_left_rounded,
                          size: 40, color: AppColors.textPrimary),
                      Expanded(
                        child: Text(
                          'Nearby devices',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 30,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
              child: Text(
                _subtitle,
                style: TextStyle(
                  fontSize: 18,
                  color: AppColors.textSecondary,
                ),
              ),
            ),

            // Device list.
            Expanded(
              child: _scanning
                  ? Center(
                child: CircularProgressIndicator(
                  color: AppColors.accent,
                  strokeWidth: 3,
                ),
              )
                  : ListView.separated(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                itemCount: _devices.length,
                separatorBuilder: (_, __) => const SizedBox(height: 16),
                itemBuilder: (context, i) => _DeviceCard(
                  device: _devices[i],
                  onTap: () => _send(_devices[i]),
                ),
              ),
            ),

            // Actions.
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _OutlineButton(
                    label: 'Scan again',
                    enabled: !_scanning,
                    onTap: _scan,
                  ),
                  const SizedBox(height: 16),
                  _OutlineButton(
                    label: 'Enter IP address',
                    enabled: !_scanning,
                    onTap: _enterIp,
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _DeviceCard extends StatelessWidget {
  final NearbyDevice device;
  final VoidCallback onTap;

  const _DeviceCard({required this.device, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final icon = device.kind == DeviceKind.phone
        ? Icons.crop_portrait_outlined
        : Icons.crop_16_9_outlined;

    return Material(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 16, 20, 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: AppColors.ringInner,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Icon(icon, color: AppColors.accent, size: 26),
              ),
              const SizedBox(width: 20),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      device.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${device.platform} · ${device.ip}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 17,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded,
                  color: AppColors.textSecondary),
            ],
          ),
        ),
      ),
    );
  }
}

class _OutlineButton extends StatelessWidget {
  final String label;
  final bool enabled;
  final VoidCallback onTap;

  const _OutlineButton({
    required this.label,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: enabled ? 1 : 0.4,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(24),
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: enabled ? onTap : null,
          child: Container(
            height: 72,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: AppColors.border),
            ),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Enter IP dialog
// -----------------------------------------------------------------------------
final RegExp _ipv4 = RegExp(
  r'^(25[0-5]|2[0-4]\d|1\d\d|[1-9]?\d)'
  r'(\.(25[0-5]|2[0-4]\d|1\d\d|[1-9]?\d)){3}$',
);

class _IpDialog extends StatefulWidget {
  const _IpDialog();

  @override
  State<_IpDialog> createState() => _IpDialogState();
}

class _IpDialogState extends State<_IpDialog> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool get _valid => _ipv4.hasMatch(_controller.text.trim());

  void _submit() {
    if (!_valid) return;
    Navigator.pop(context, _controller.text.trim());
  }

  OutlineInputBorder _border(Color color) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(16),
    borderSide: BorderSide(color: color, width: 1.5),
  );

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(color: AppColors.border),
      ),
      title: Text(
        'Enter IP address',
        style: TextStyle(
          color: AppColors.textPrimary,
          fontWeight: FontWeight.w700,
        ),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Type the address of the device you want to send to.',
            style: TextStyle(fontSize: 15, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
              LengthLimitingTextInputFormatter(15),
            ],
            cursorColor: AppColors.accent,
            style: TextStyle(fontSize: 18, color: AppColors.textPrimary),
            onSubmitted: (_) => _submit(),
            decoration: InputDecoration(
              hintText: '192.168.1.50',
              hintStyle: TextStyle(color: AppColors.textSecondary),
              enabledBorder: _border(AppColors.border),
              focusedBorder: _border(AppColors.accent),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text('Cancel',
              style: TextStyle(color: AppColors.textSecondary)),
        ),
        ValueListenableBuilder<TextEditingValue>(
          valueListenable: _controller,
          builder: (context, _, __) {
            final enabled = _valid;
            return TextButton(
              onPressed: enabled ? _submit : null,
              child: Text(
                'Add',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: enabled ? AppColors.accent : AppColors.textSecondary,
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}