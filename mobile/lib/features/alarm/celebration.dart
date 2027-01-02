import 'dart:math';

import 'package:flutter/material.dart';

/// Particles bursting over the map while the arrival alarm rings.
class Celebration extends StatefulWidget {
  const Celebration({super.key});

  @override
  State<Celebration> createState() => _CelebrationState();
}

class _CelebrationState extends State<Celebration>
    with SingleTickerProviderStateMixin {
  late final _time = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1600))
    ..repeat();

  @override
  void dispose() {
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: CustomPaint(size: Size.infinite, painter: _Burst(_time)),
      );
}

class _Burst extends CustomPainter {
  _Burst(this.time) : super(repaint: time);
  final Animation<double> time;

  static const _colors = [
    Color(0xFFFFB020),
    Color(0xFF12A594),
    Color(0xFFE5484D),
    Color(0xFF1A73E8),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final centre = Offset(size.width / 2, size.height * 0.42);
    final random = Random(7);
    for (var i = 0; i < 90; i++) {
      final angle = random.nextDouble() * 2 * pi;
      final reach = 80 + random.nextDouble() * size.width * 0.6;
      final t = (time.value + random.nextDouble()) % 1;
      final at = centre +
          Offset(cos(angle), sin(angle)) * (reach * t) +
          Offset(0, 160 * t * t);
      canvas.drawCircle(
          at,
          2 + random.nextDouble() * 4,
          Paint()
            ..color = _colors[i % _colors.length].withValues(alpha: 1 - t));
    }
  }

  @override
  bool shouldRepaint(_Burst old) => false;
}
