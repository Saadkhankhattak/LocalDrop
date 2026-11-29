import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_colors.dart';
import 'app_state.dart';
import 'discovery_service.dart';

// Other files import NearbyDevice / DeviceKind from here, so keep them available.
export 'discovery_service.dart' show NearbyDevice, DeviceKind;


class NearbyDevicesScreen extends StatefulWidget {
  final int itemCount;
  final double totalMb;
  final VoidCallback onBack;

  final ValueChanged<NearbyDevice> onDeviceSelected;

  const NearbyDevicesScreen({
    super.key,
    required this.itemCount,
    required this.totalMb,
    required this.onBack,
    required this.onDeviceSelected,
  });

  @override
  State<NearbyDevicesScreen> createState() => _NearbyDevicesScreenState();
}

class _NearbyDevicesScreenState extends State<NearbyDevicesScreen> {
  // Devices added by typing an IP address (not found by discovery).
  final List<NearbyDevice> _manual = [];

  @override
  void initState() {
    super.initState();
    discovery.startBrowsing();
  }

  @override
  void dispose() {
    discovery.stopBrowsing();
    super.dispose();
  }

  List<NearbyDevice> get _devices => [..._manual, ...discovery.devices];

  Future<void> _enterIp() async {
    final ip = await showDialog<String>(
      context: context,
      builder: (_) => const _IpDialog(),
    );
    if (ip == null || !mounted) return;

    final device = NearbyDevice(
      id: 'manual-$ip',
      name: 'Manual device',
      platform: 'Manual',
      ip: ip,
      kind: DeviceKind.computer,
      lastSeen: DateTime.now(),
    );
    setState(() {
      _manual.removeWhere((d) => d.ip == ip);
      _manual.insert(0, device);
    });
  }

  void _send(NearbyDevice device) => widget.onDeviceSelected(device);

  String get _subtitle {
    final error = discovery.error;
    if (error != null) return error;
    final n = _devices.length;
    if (n == 0) {
      return discovery.scanning ? 'Scanning for devices…' : 'No devices found';
    }
    return '$n ${n == 1 ? 'device' : 'devices'} found · tap to send';
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([appState, discovery]),
      builder: (context, _) {
        final devices = _devices;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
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
              child: devices.isEmpty
                  ? _EmptyState(
                scanning: discovery.scanning,
                hasError: discovery.error != null,
              )
                  : ListView.separated(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                itemCount: devices.length,
                separatorBuilder: (_, __) => const SizedBox(height: 16),
                itemBuilder: (context, i) => _DeviceCard(
                  device: devices[i],
                  onTap: () => _send(devices[i]),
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
                    enabled: !discovery.scanning,
                    onTap: discovery.rescan,
                  ),
                  const SizedBox(height: 16),
                  _OutlineButton(
                    label: 'Enter IP address',
                    enabled: true,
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


class _EmptyState extends StatelessWidget {
  final bool scanning;
  final bool hasError;

  const _EmptyState({required this.scanning, required this.hasError});

  @override
  Widget build(BuildContext context) {
    if (scanning) {
      return Center(
        child: CircularProgressIndicator(
          color: AppColors.accent,
          strokeWidth: 3,
        ),
      );
    }

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.search_rounded, size: 48, color: AppColors.border),
            const SizedBox(height: 16),
            Text(
              hasError ? 'Discovery could not start' : 'No devices found',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              hasError
                  ? 'Check that Wi-Fi is on and the app has network permission.'
                  : 'Open the app on the other device, go to its Receive tab, '
                  'and make sure both are on the same Wi-Fi.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                height: 1.35,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
