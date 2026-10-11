import 'package:flutter/material.dart';

import 'app_colors.dart';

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

  bool _quickSave = false;
  final String _deviceName = 'Swift Mango';
  final String _ip = '192.168.1.24';
  final String _savePath = 'Downloads/NearbyShare';

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 24),
          const Text(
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
                Flexible(child: _RadarCircle(animation: _pulse)),
                const SizedBox(height: 16),
                Text(
                  _deviceName,
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Visible on $_ip',
                  style: const TextStyle(
                    fontSize: 17,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          _SettingCard(
            title: 'Quick save',
            subtitle: 'Accept files automatically',
            trailing: Switch(
              value: _quickSave,
              onChanged: (v) => setState(() => _quickSave = v),
              activeColor: AppColors.accent,
              inactiveThumbColor: AppColors.textSecondary,
              inactiveTrackColor: AppColors.ringMid,
              trackOutlineColor: WidgetStateProperty.all(AppColors.border),
            ),
            onTap: () => setState(() => _quickSave = !_quickSave),
          ),
          const SizedBox(height: 16),
          _SettingCard(
            title: 'Save to',
            subtitle: _savePath,
            trailing: const Icon(Icons.chevron_right_rounded,
                color: AppColors.textSecondary),
            onTap: () {
              // TODO: open a directory picker and update the save path.
            },
          ),
          const SizedBox(height: 24),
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
                    const SizedBox(
                      width: 48,
                      height: 60,
                      child: CustomPaint(painter: _ArrowPainter()),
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
  const _ArrowPainter();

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
        ..color = AppColors.accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeJoin = StrokeJoin.miter,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

class _SettingCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget trailing;
  final VoidCallback onTap;

  const _SettingCard({
    required this.title,
    required this.subtitle,
    required this.trailing,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 17,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              trailing,
            ],
          ),
        ),
      ),
    );
  }
}