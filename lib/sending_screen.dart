import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_state.dart';
import 'nearby_devices_screen.dart';
import 'send_screen.dart';

/// Shown after you tap a device: live progress for each file being sent.
///
/// The transfer is simulated for now (see [_tick]). Replace it with real
/// progress from your networking code.
class SendingScreen extends StatefulWidget {
  final NearbyDevice device;
  final List<SendItem> items;

  /// User tapped "Cancel transfer" (or went back) before it finished.
  final VoidCallback onCancel;

  /// Every file has been sent. Gets how many seconds the transfer took.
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
  static const _tickMs = 100;

  Timer? _timer;
  Timer? _completeTimer;
  double _sentMb = 0;
  double _speedMbps = 18.4;
  int _elapsedMs = 0;

  late final double _totalMb =
  widget.items.fold(0.0, (sum, i) => sum + i.sizeMb);

  bool get _finished => _sentMb >= _totalMb;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(milliseconds: _tickMs), (_) => _tick());
  }

  @override
  void dispose() {
    _timer?.cancel();
    _completeTimer?.cancel();
    super.dispose();
  }

  // Fake progress. TODO: replace with real bytes-sent from the transfer.
  void _tick() {
    if (!mounted) return;
    setState(() {
      _elapsedMs += _tickMs;
      _speedMbps = 18.4 + math.sin(_elapsedMs / 700) * 2.5;
      _sentMb = math.min(_totalMb, _sentMb + _speedMbps * _tickMs / 1000);
      if (_finished) {
        _timer?.cancel();
        // Let the bar sit at 100% for a moment, then show the complete page.
        _completeTimer = Timer(const Duration(milliseconds: 700), () {
          if (mounted) widget.onComplete(math.max(1, (_elapsedMs / 1000).round()));
        });
      }
    });
  }

  String get _timeLeft {
    final secs = ((_totalMb - _sentMb) / _speedMbps).ceil();
    if (secs >= 60) return '${secs ~/ 60} min ${secs % 60} s left';
    return '$secs s left';
  }

  @override
  Widget build(BuildContext context) {
    final percent = _totalMb == 0 ? 100 : (_sentMb / _totalMb * 100).floor();

    // Files are sent one after another, so each file's progress comes from
    // how far the overall total has got past that file's start.
    final rows = <_FileRowData>[];
    var start = 0.0;
    var activeFound = false;
    for (final item in widget.items) {
      final fraction = ((_sentMb - start) / item.sizeMb).clamp(0.0, 1.0);
      _FileState state;
      if (fraction >= 1) {
        state = _FileState.done;
      } else if (!activeFound) {
        state = _FileState.active;
        activeFound = true;
      } else {
        state = _FileState.waiting;
      }
      rows.add(_FileRowData(item, state, fraction));
      start += item.sizeMb;
    }

    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) => PopScope(
        // System back counts as cancelling.
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) widget.onCancel();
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
                    subtitle:
                    '${_speedMbps.toStringAsFixed(1)} MB/s · $_timeLeft',
                    progress: _totalMb == 0 ? 1 : _sentMb / _totalMb,
                    detail: '${_sentMb.toStringAsFixed(1)} of '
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
                  onPressed: widget.onCancel,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.textPrimary,
                    side: BorderSide(color: AppColors.border),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(22),
                    ),
                  ),
                  child: Text(
                    'Cancel transfer',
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