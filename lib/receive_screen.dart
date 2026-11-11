import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_state.dart';
import 'incoming_transfer_sheet.dart';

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

  final String _ip = '192.168.1.24';
  bool _sheetOpen = false;

  @override
  void initState() {
    super.initState();
    appState.addListener(_showPendingTransfer);
  }

  @override
  void dispose() {
    appState.removeListener(_showPendingTransfer);
    _pulse.dispose();
    super.dispose();
  }

  /// Opens the accept/decline sheet when a transfer request arrives.
  Future<void> _showPendingTransfer() async {
    final transfer = appState.pendingTransfer;
    if (transfer == null || _sheetOpen || !mounted) return;
    _sheetOpen = true;

    final accepted = await showIncomingTransferSheet(context, transfer);
    _sheetOpen = false;
    appState.clearPendingTransfer();
    if (!mounted) return;

    final n = transfer.files.length;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.card,
          content: Text(
            accepted
                ? 'Receiving $n ${n == 1 ? 'file' : 'files'} '
                '(${transfer.totalMb.toStringAsFixed(1)} MB) '
                'from ${transfer.senderName}…'
                : 'Declined files from ${transfer.senderName}',
            style: TextStyle(color: AppColors.textPrimary),
          ),
        ),
      );
    // TODO: tell the sender we accepted/declined and start the real download.
  }

  @override
  Widget build(BuildContext context) {
    // Rebuilds when the device name or theme changes in Settings.
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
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
                    // Tap the radar to preview an incoming request (no backend yet).
                    Flexible(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: appState.simulateIncomingTransfer,
                        child: _RadarCircle(animation: _pulse),
                      ),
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
                      'Visible on $_ip',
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

/// Outlined block arrow pointing down.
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