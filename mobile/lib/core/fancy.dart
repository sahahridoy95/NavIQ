import 'dart:math';

import 'package:flutter/material.dart';

import 'theme.dart';

/// Dots that fade out towards the bottom-left, like print halftone.
class HalftonePainter extends CustomPainter {
  const HalftonePainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const step = 11.0;
    for (var y = step / 2; y < size.height; y += step) {
      for (var x = step / 2; x < size.width; x += step) {
        final t = (x / size.width) * (1 - y / size.height);
        if (t < 0.08) continue;
        canvas.drawCircle(Offset(x, y), min(4, t * 5),
            Paint()..color = color.withValues(alpha: 0.35 * t));
      }
    }
  }

  @override
  bool shouldRepaint(HalftonePainter old) => old.color != color;
}

/// Small rounded gradient square holding an icon.
class IconBadge extends StatelessWidget {
  const IconBadge(this.icon, {super.key, this.colors = const [teal, ocean]});

  final IconData icon;
  final List<Color> colors;

  @override
  Widget build(BuildContext context) => Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: colors),
        ),
        child: Icon(icon, size: 19, color: Colors.white),
      );
}

/// Floating surface used for everything drawn over the map.
class Floating extends StatelessWidget {
  const Floating({super.key, required this.child, this.radius = 24});

  final Widget child;
  final double radius;

  @override
  Widget build(BuildContext context) => Material(
        elevation: 4,
        shadowColor: Colors.black45,
        borderRadius: BorderRadius.circular(radius),
        clipBehavior: Clip.antiAlias,
        color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.96),
        child: child,
      );
}
