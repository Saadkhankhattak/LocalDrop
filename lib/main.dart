import 'package:flutter/material.dart';

void main() => runApp(const NearbyShareApp());

class AppColors {
  static const bg = Color(0xFF0F1715);
  static const card = Color(0xFF1A2321);
  static const border = Color(0xFF2C3836);
  static const accent = Color(0xFF5CC8AE);
  static const ringOuter = Color(0xFF16201E);
  static const ringMid = Color(0xFF1E2D2A);
  static const ringInner = Color(0xFF243531);
  static const textPrimary = Color(0xFFF2F5F4);
  static const textSecondary = Color(0xFF9AA6A3);
}

class NearbyShareApp extends StatelessWidget {
  const NearbyShareApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: AppColors.bg,
        colorScheme: const ColorScheme.dark(primary: AppColors.accent),
      ),
      home: const HomeShell(),
    );
  }
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  static const _items = <_NavItem>[
    _NavItem('Receive', Icons.arrow_downward_rounded),
    _NavItem('Send', Icons.arrow_upward_rounded),
    _NavItem('History', Icons.history_rounded),
    _NavItem('Settings', Icons.settings_outlined),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: IndexedStack(
          index: _index,
          children: [
            const ReceiveScreen(),
            for (final i in _items.skip(1))
              Center(
                child: Text(i.label,
                    style: const TextStyle(color: AppColors.textSecondary)),
              ),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: AppColors.card,
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 72,
            child: Row(
              children: [
                for (var i = 0; i < _items.length; i++)
                  Expanded(
                    child: InkWell(
                      onTap: () => setState(() => _index = i),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            _items[i].icon,
                            size: 24,
                            color: i == _index
                                ? AppColors.accent
                                : AppColors.textSecondary,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _items[i].label,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: i == _index
                                  ? FontWeight.w600
                                  : FontWeight.w400,
                              color: i == _index
                                  ? AppColors.accent
                                  : AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem {
  final String label;
  final IconData icon;
  const _NavItem(this.label, this.icon);
}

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
  String _savePath = 'Downloads/NearbyShare';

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
              trackOutlineColor:
              WidgetStateProperty.all(AppColors.border),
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
              // TODO: open a directory picker and update _savePath.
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
                    SizedBox(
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