import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_state.dart';

/// Shown after every file has been sent.
class TransferCompleteScreen extends StatelessWidget {
  final String deviceName;
  final int fileCount;
  final double totalMb;
  final int seconds;

  /// "Done": the user is finished.
  final VoidCallback onDone;

  /// "Send more": the user wants to start another transfer.
  final VoidCallback onSendMore;

  const TransferCompleteScreen({
    super.key,
    required this.deviceName,
    required this.fileCount,
    required this.totalMb,
    required this.seconds,
    required this.onDone,
    required this.onSendMore,
  });

  // Non-breaking spaces keep "9 s" from wrapping onto two lines.
  String get _duration => seconds >= 60
      ? '${seconds ~/ 60}\u00A0min\u00A0${seconds % 60}\u00A0s'
      : '$seconds\u00A0s';

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) => PopScope(
        // System back counts as "Done".
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) onDone();
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Flexible(child: _CheckBadge()),
                    const SizedBox(height: 28),
                    Text(
                      'Transfer complete',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      '$fileCount ${fileCount == 1 ? 'file' : 'files'} · '
                          '${totalMb.toStringAsFixed(1)} MB sent to $deviceName '
                          'in $_duration',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 18,
                        height: 1.4,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(
                height: 62,
                child: FilledButton(
                  onPressed: onDone,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.accent,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(22),
                    ),
                  ),
                  child: const Text(
                    'Done',
                    style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(
                height: 62,
                child: OutlinedButton(
                  onPressed: onSendMore,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.textPrimary,
                    side: BorderSide(color: AppColors.border),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(22),
                    ),
                  ),
                  child: const Text(
                    'Send more',
                    style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}

/// Three rings with a check mark, same look as the Receive radar.
/// Pops in with a short scale animation when the screen appears.
class _CheckBadge extends StatelessWidget {
  const _CheckBadge();

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1,
      child: LayoutBuilder(builder: (context, c) {
        final size = c.maxWidth.clamp(0.0, 330.0);
        return Center(
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0.7, end: 1.0),
            duration: const Duration(milliseconds: 550),
            curve: Curves.easeOutBack,
            builder: (context, scale, child) =>
                Transform.scale(scale: scale, child: child),
            child: SizedBox(
              width: size,
              height: size,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  _ring(size, AppColors.ringOuter),
                  _ring(size * 0.80, AppColors.ringMid),
                  _ring(size * 0.63, AppColors.ringInner),
                  SizedBox(
                    width: size * 0.17,
                    height: size * 0.17,
                    child: CustomPaint(
                      painter: _CheckPainter(color: AppColors.accent),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }),
    );
  }

  Widget _ring(double d, Color color) => Container(
    width: d,
    height: d,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
  );
}

class _CheckPainter extends CustomPainter {
  final Color color;
  const _CheckPainter({required this.color});

  @override
  void paint(Canvas canvas, Size s) {
    final path = Path()
      ..moveTo(0, s.height * 0.55)
      ..lineTo(s.width * 0.36, s.height * 0.95)
      ..lineTo(s.width, 0);
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant _CheckPainter old) => old.color != color;
}