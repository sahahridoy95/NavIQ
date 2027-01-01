import 'dart:math';

import 'package:flutter/material.dart';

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

/// Gradient card with a cut corner that sinks when pressed.
class PressCard extends StatefulWidget {
  const PressCard(
      {super.key,
      required this.icon,
      required this.label,
      required this.colors,
      required this.onTap});

  final IconData icon;
  final String label;
  final List<Color> colors;
  final VoidCallback onTap;

  @override
  State<PressCard> createState() => _PressCardState();
}

class _PressCardState extends State<PressCard> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    const shape = RoundedRectangleBorder(
        borderRadius: BorderRadius.only(
            topLeft: Radius.circular(28),
            bottomRight: Radius.circular(28),
            topRight: Radius.circular(8),
            bottomLeft: Radius.circular(8)));
    return AnimatedScale(
      scale: _down ? 0.94 : 1,
      duration: const Duration(milliseconds: 100),
      child: Material(
        elevation: _down ? 1 : 6,
        shape: shape,
        clipBehavior: Clip.antiAlias,
        child: Ink(
          decoration: BoxDecoration(
              gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: widget.colors)),
          child: InkWell(
            onTap: widget.onTap,
            onHighlightChanged: (v) => setState(() => _down = v),
            child: CustomPaint(
              painter: const HalftonePainter(Colors.white),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(widget.icon, color: Colors.white, size: 28),
                    const SizedBox(height: 6),
                    Text(widget.label,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: Colors.white, fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
