import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_state.dart';
import 'nearby_devices_screen.dart';
import 'send_screen.dart';
import 'transfer_service.dart';

class SendingScreen extends StatefulWidget {
  final NearbyDevice device;
  final List<SendItem> items;
  final VoidCallback onCancel;
  final ValueChanged<int> onComplete;

  const SendingScreen({
    super.key,
    required this.device,
    required this.items,
    required this.onCancel,
    required this.onComplete,
  });

  @override
  State<SendingScreen> createState() => _SendingScreenState();
}

class _SendingScreenState extends State<SendingScreen> {
  final Stopwatch _stopwatch = Stopwatch();

  bool _cancelled = false;
  bool _waitingApproval = true;
  String? _errorMessage;

  double _sentMb = 0;
  double _speedMbps = 0;
  int _activeIndex = 0;
  double _activeFraction = 0;

  late final double _totalMb =
  widget.items.fold(0.0, (sum, i) => sum + i.sizeMb);

  @override
  void initState() {
    super.initState();
    _startTransfer();
  }

  Future<void> _startTransfer() async {
    _stopwatch.start();
    try {
      await transferService.sendItems(
        targetIp: widget.device.ip,
        items: widget.items,
        isCancelled: () => _cancelled,
        onProgress: ({
          required double sentMb,
          required double speedMbps,
          required int currentFileIndex,
          required double currentFileFraction,
        }) {
          if (!mounted || _cancelled) return;
          setState(() {
            _waitingApproval = false;
            _sentMb = sentMb;
            _speedMbps = speedMbps;
            _activeIndex = currentFileIndex;
            _activeFraction = currentFileFraction;
          });
        },
      );

      if (!mounted || _cancelled) return;
      setState(() {
        _waitingApproval = false;
        _sentMb = _totalMb;
        _activeIndex = widget.items.length;
        _activeFraction = 1.0;
      });

      await Future.delayed(const Duration(milliseconds: 400));
      if (mounted && !_cancelled) {
        widget.onComplete(
          math.max(1, (_stopwatch.elapsedMilliseconds / 1000).round()),
        );
      }
    } catch (e) {
      if (!mounted || _cancelled) return;
      setState(() {
        _waitingApproval = false;
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  void _handleCancel() {
    _cancelled = true;
    widget.onCancel();
  }

  String get _subtitle {
    if (_errorMessage != null) return _errorMessage!;
    if (_waitingApproval) {
      return 'Waiting for ${widget.device.name} (${widget.device.ip}) to accept…';
    }
    if (_speedMbps <= 0) return 'Transferring…';
    final secs = ((_totalMb - _sentMb) / _speedMbps).ceil().clamp(0, 99999);
    final left =
    secs >= 60 ? '${secs ~/ 60} min ${secs % 60} s left' : '$secs s left';
    return '${_speedMbps.toStringAsFixed(1)} MB/s · $left';
  }

  @override
  Widget build(BuildContext context) {
    final percent = _totalMb == 0
        ? (_activeIndex >= widget.items.length ? 100 : 0)
        : (_sentMb / _totalMb * 100).clamp(0, 100).floor();

    final rows = <_FileRowData>[];
    for (var i = 0; i < widget.items.length; i++) {
      final item = widget.items[i];
      if (i < _activeIndex) {
        rows.add(_FileRowData(item, _FileState.done, 1.0));
      } else if (i == _activeIndex &&
          !_waitingApproval &&
          _errorMessage == null) {
        rows.add(_FileRowData(item, _FileState.active, _activeFraction));
      } else {
        rows.add(_FileRowData(item, _FileState.waiting, 0.0));
      }
    }

    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) => PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _handleCancel();
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
              child: Text(
                'Sending',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                children: [
                  _SummaryCard(
                    device: widget.device,
                    subtitle: _subtitle,
                    progress: _totalMb == 0
                        ? (_activeIndex >= widget.items.length ? 1.0 : 0.0)
                        : (_sentMb / _totalMb).clamp(0.0, 1.0),
                    detail: _errorMessage != null
                        ? 'Transfer failed'
                        : _waitingApproval
                        ? 'Connecting to ${widget.device.ip}:45455…'
                        : '${_sentMb.toStringAsFixed(1)} of '
                        '${_totalMb.toStringAsFixed(1)} MB · $percent%',
                  ),
                  for (final row in rows)
                    Padding(
                      padding: const EdgeInsets.only(top: 16),
                      child: _FileCard(data: row),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
              child: SizedBox(
                height: 64,
                child: OutlinedButton(
                  onPressed: _handleCancel,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.textPrimary,
                    side: BorderSide(color: AppColors.border),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(22),
                    ),
                  ),
                  child: Text(
                    _errorMessage != null ? 'Close' : 'Cancel transfer',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

enum _FileState { done, active, waiting }

class _FileRowData {
  final SendItem item;
  final _FileState state;
  final double fraction;
  const _FileRowData(this.item, this.state, this.fraction);
}

BoxDecoration _cardDecoration() => BoxDecoration(
  color: AppColors.card,
  borderRadius: BorderRadius.circular(24),
  border: Border.all(color: AppColors.border),
);

class _IconTile extends StatelessWidget {
  final IconData icon;
  final double size;
  const _IconTile({required this.icon, this.size = 56});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.pill,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Icon(icon, color: AppColors.accent, size: 26),
    );
  }
}

class _ProgressBar extends StatelessWidget {
  final double value;
  const _ProgressBar({required this.value});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: LinearProgressIndicator(
        value: value.clamp(0.0, 1.0),
        minHeight: 8,
        color: AppColors.accent,
        backgroundColor: AppColors.pillMuted,
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final NearbyDevice device;
  final String subtitle;
  final double progress;
  final String detail;

  const _SummaryCard({
    required this.device,
    required this.subtitle,
    required this.progress,
    required this.detail,
  });

  @override
  Widget build(BuildContext context) {
    final icon = device.kind == DeviceKind.phone
        ? Icons.crop_portrait_outlined
        : Icons.crop_16_9_outlined;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              _IconTile(icon: icon, size: 68),
              const SizedBox(width: 20),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'To ${device.name}',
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
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 17,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          _ProgressBar(value: progress),
          const SizedBox(height: 14),
          Text(
            detail,
            style: TextStyle(fontSize: 17, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _FileCard extends StatelessWidget {
  final _FileRowData data;
  const _FileCard({required this.data});

  IconData get _kindIcon => switch (data.item.kind) {
    SendItemKind.file => Icons.article_outlined,
    SendItemKind.photo => Icons.image_outlined,
    SendItemKind.video => Icons.videocam_outlined,
    SendItemKind.text => Icons.title_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final done = data.state == _FileState.done;
    final active = data.state == _FileState.active;

    final String badge;
    final Color badgeBg;
    final Color badgeFg;
    if (done) {
      badge = 'Done';
      badgeBg = AppColors.pill;
      badgeFg = AppColors.accent;
    } else if (active) {
      badge = '${(data.fraction * 100).floor()}%';
      badgeBg = AppColors.pillMuted;
      badgeFg = AppColors.textSecondary;
    } else {
      badge = 'Waiting';
      badgeBg = AppColors.pillMuted;
      badgeFg = AppColors.textSecondary;
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              _IconTile(icon: done ? Icons.check_rounded : _kindIcon),
              const SizedBox(width: 18),
              Expanded(
                child: Text(
                  data.item.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Container(
                padding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  badge,
                  style: TextStyle(fontSize: 16, color: badgeFg),
                ),
              ),
            ],
          ),
          if (active) ...[
            const SizedBox(height: 14),
            _ProgressBar(value: data.fraction),
          ],
        ],
      ),
    );
  }
}