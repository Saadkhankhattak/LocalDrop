import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_state.dart';
import 'discovery_service.dart';
import 'incoming_transfer.dart';

class ReceiveScreen extends StatefulWidget {
  const ReceiveScreen({super.key});

  @override
  State<ReceiveScreen> createState() => _ReceiveScreenState();
}

class _ReceiveScreenState extends State<ReceiveScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 3),
  )..repeat(reverse: true);

  String get _statusLine {
    final error = discovery.error;
    if (error != null) return error;
    final ip = discovery.localIp;
    return ip == null ? 'Not connected to Wi-Fi' : 'Visible on $ip';
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([appState, discovery]),
      builder: (context, _) {
        final receiving = appState.receivingProgress;
        if (receiving != null) {
          return _ReceivingProgressView(progress: receiving);
        }

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 24),
              Text(
                'Receive',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(
                      child: _RadarCircle(animation: _pulse),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      appState.deviceName,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _statusLine,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 17,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        );
      },
    );
  }
}

class _ReceivingProgressView extends StatelessWidget {
  final ReceivingProgress progress;
  const _ReceivingProgressView({required this.progress});

  String get _subtitle {
    if (progress.error != null) return progress.error!;
    if (progress.completed) {
      return 'Saved to ${appState.saveLocation}';
    }
    if (progress.speedMbps <= 0) return 'Receiving…';
    final secs = ((progress.totalMb - progress.receivedMb) / progress.speedMbps)
        .ceil()
        .clamp(0, 99999);
    final left =
    secs >= 60 ? '${secs ~/ 60} min ${secs % 60} s left' : '$secs s left';
    return '${progress.speedMbps.toStringAsFixed(1)} MB/s · $left';
  }

  @override
  Widget build(BuildContext context) {
    final total = progress.totalMb;
    final percent = progress.completed
        ? 100
        : (total == 0
        ? 0
        : (progress.receivedMb / total * 100).clamp(0, 100).floor());

    final barProgress = progress.completed
        ? 1.0
        : (total == 0 ? 0.0 : (progress.receivedMb / total).clamp(0.0, 1.0));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
          child: Text(
            progress.completed ? 'Transfer complete' : 'Receiving',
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
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.card,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 68,
                          height: 68,
                          decoration: BoxDecoration(
                            color: AppColors.pill,
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Icon(
                            progress.completed
                                ? Icons.check_circle_outline_rounded
                                : Icons.arrow_downward_rounded,
                            color: AppColors.accent,
                            size: 30,
                          ),
                        ),
                        const SizedBox(width: 20),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'From ${progress.senderName}',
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
                                _subtitle,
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
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: barProgress,
                        minHeight: 8,
                        color: AppColors.accent,
                        backgroundColor: AppColors.pillMuted,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      progress.error != null
                          ? 'Transfer failed'
                          : '${progress.receivedMb.toStringAsFixed(1)} of '
                          '${total.toStringAsFixed(1)} MB · $percent%',
                      style: TextStyle(
                        fontSize: 17,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              for (var i = 0; i < progress.files.length; i++)
                Padding(
                  padding: const EdgeInsets.only(top: 16),
                  child: _IncomingProgressFileCard(
                    file: progress.files[i],
                    done: progress.completed || i < progress.activeIndex,
                    active: !progress.completed &&
                        progress.error == null &&
                        i == progress.activeIndex,
                    fraction: progress.activeFraction,
                  ),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: SizedBox(
            height: 64,
            child: progress.completed || progress.error != null
                ? FilledButton(
              onPressed: appState.dismissReceivingProgress,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.accent,
                foregroundColor:
                appState.palette.isDark ? AppColors.bg : Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(22),
                ),
              ),
              child: const Text(
                'Done',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
            )
                : OutlinedButton(
              onPressed: appState.cancelReceiving,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.textPrimary,
                side: BorderSide(color: AppColors.border),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(22),
                ),
              ),
              child: const Text(
                'Cancel transfer',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _IncomingProgressFileCard extends StatelessWidget {
  final IncomingFile file;
  final bool done;
  final bool active;
  final double fraction;

  const _IncomingProgressFileCard({
    required this.file,
    required this.done,
    required this.active,
    required this.fraction,
  });

  IconData get _kindIcon => switch (file.kind) {
    IncomingFileKind.document => Icons.article_outlined,
    IncomingFileKind.image => Icons.image_outlined,
    IncomingFileKind.other => Icons.insert_drive_file_outlined,
  };

  @override
  Widget build(BuildContext context) {
    final String badge;
    final Color badgeBg;
    final Color badgeFg;

    if (done) {
      badge = 'Done';
      badgeBg = AppColors.pill;
      badgeFg = AppColors.accent;
    } else if (active) {
      badge = '${(fraction * 100).floor()}%';
      badgeBg = AppColors.pillMuted;
      badgeFg = AppColors.textSecondary;
    } else {
      badge = 'Waiting';
      badgeBg = AppColors.pillMuted;
      badgeFg = AppColors.textSecondary;
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: AppColors.pill,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  done ? Icons.check_rounded : _kindIcon,
                  color: AppColors.accent,
                  size: 26,
                ),
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Text(
                  file.name,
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
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: fraction.clamp(0.0, 1.0),
                minHeight: 8,
                color: AppColors.accent,
                backgroundColor: AppColors.pillMuted,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _RadarCircle extends StatelessWidget {
  final Animation<double> animation;
  const _RadarCircle({required this.animation});

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1,
      child: LayoutBuilder(builder: (context, c) {
        final size = c.maxWidth.clamp(0.0, 340.0);
        return Center(
          child: AnimatedBuilder(
            animation: animation,
            builder: (context, _) {
              final t = Curves.easeInOut.transform(animation.value);
              return SizedBox(
                width: size,
                height: size,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    _circle(size * (0.96 + 0.04 * t), AppColors.ringOuter),
                    _circle(size * (0.76 + 0.02 * t), AppColors.ringMid),
                    _circle(size * 0.58, AppColors.ringInner),
                    SizedBox(
                      width: 48,
                      height: 60,
                      child: CustomPaint(
                        painter: _ArrowPainter(color: AppColors.accent),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        );
      }),
    );
  }

  Widget _circle(double d, Color color) => Container(
    width: d,
    height: d,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
  );
}

class _ArrowPainter extends CustomPainter {
  final Color color;
  const _ArrowPainter({required this.color});

  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    final shaft = w * 0.28;
    final path = Path()
      ..moveTo(w / 2 - shaft, 0)
      ..lineTo(w / 2 + shaft, 0)
      ..lineTo(w / 2 + shaft, h * 0.50)
      ..lineTo(w, h * 0.50)
      ..lineTo(w / 2, h)
      ..lineTo(0, h * 0.50)
      ..lineTo(w / 2 - shaft, h * 0.50)
      ..close();
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeJoin = StrokeJoin.miter,
    );
  }

  @override
  bool shouldRepaint(covariant _ArrowPainter old) => old.color != color;
}