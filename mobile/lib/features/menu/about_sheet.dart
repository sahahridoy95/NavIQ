import 'package:flutter/material.dart';

import '../../core/build_info.dart';
import '../../core/fancy.dart';
import '../../core/strings.dart';
import '../../core/theme.dart';

/// Developer card that tilts in 3D under the finger, with a moving shine.
class AboutCard extends StatefulWidget {
  const AboutCard({super.key, required this.strings});

  final Strings strings;

  @override
  State<AboutCard> createState() => _AboutCardState();
}

class _AboutCardState extends State<AboutCard> {
  Offset _tilt = Offset.zero;

  @override
  Widget build(BuildContext context) {
    const white = TextStyle(color: Colors.white);
    return Center(
      child: GestureDetector(
        onPanUpdate: (d) => setState(() {
          final t = _tilt + d.delta / 150;
          _tilt = Offset(t.dx.clamp(-1.0, 1.0), t.dy.clamp(-1.0, 1.0));
        }),
        onPanEnd: (_) => setState(() => _tilt = Offset.zero),
        child: Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.0015)
            ..rotateX(-_tilt.dy * 0.3)
            ..rotateY(_tilt.dx * 0.3),
          child: Material(
            elevation: 16,
            borderRadius: BorderRadius.circular(28),
            clipBehavior: Clip.antiAlias,
            child: Container(
              width: 300,
              decoration: const BoxDecoration(
                  gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [navy, teal])),
              foregroundDecoration: BoxDecoration(
                  gradient: LinearGradient(
                      begin: Alignment(-1 + _tilt.dx * 2, -1),
                      end: Alignment(1 + _tilt.dx * 2, 1),
                      stops: const [0.35, 0.5, 0.65],
                      colors: [
                    Colors.white.withValues(alpha: 0),
                    Colors.white.withValues(alpha: 0.18),
                    Colors.white.withValues(alpha: 0),
                  ])),
              child: CustomPaint(
                painter: const HalftonePainter(amber),
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.public, size: 56, color: amber),
                    const Text('NavIQ',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 28,
                            fontWeight: FontWeight.bold)),
                    Text(widget.strings.slogan, style: white),
                    const SizedBox(height: 16),
                    Text(widget.strings.developer,
                        style: const TextStyle(color: amber)),
                    const Text('Hridoy Saha',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    const Text('Made with Claude and GitHub', style: white),
                    const SizedBox(height: 8),
                    const Text('$buildDate · build $buildNumber',
                        style: white),
                    const SizedBox(height: 8),
                    const Text(
                        '© OpenStreetMap · OpenFreeMap · OSRM · Open-Meteo · EOX',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.white70, fontSize: 11)),
                  ]),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
