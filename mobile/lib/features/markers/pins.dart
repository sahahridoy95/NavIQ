import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// Draws a glossy 3D-style map pin with a ground shadow, as PNG bytes.
Future<Uint8List> pinImage(IconData icon, Color color) async {
  const w = 96.0, h = 124.0, c = Offset(48, 46), r = 38.0;
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);

  canvas.drawOval(
      Rect.fromCenter(center: const Offset(48, 116), width: 44, height: 13),
      Paint()
        ..color = Colors.black38
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4));

  final pin = Path()
    ..moveTo(48, 116)
    ..cubicTo(40, 96, 10, 76, 10, 46)
    ..arcToPoint(const Offset(86, 46), radius: const Radius.circular(r))
    ..cubicTo(86, 76, 56, 96, 48, 116)
    ..close();
  canvas.drawPath(
      pin,
      Paint()
        ..shader = ui.Gradient.radial(const Offset(32, 24), 88, [
          Color.lerp(color, Colors.white, 0.45)!,
          color,
          Color.lerp(color, Colors.black, 0.4)!,
        ], [
          0,
          0.45,
          1
        ]));
  canvas.drawPath(
      pin,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = Colors.white);

  final glyph = TextPainter(
    textDirection: TextDirection.ltr,
    text: TextSpan(
        text: String.fromCharCode(icon.codePoint),
        style: TextStyle(
            fontSize: 40,
            fontFamily: icon.fontFamily,
            package: icon.fontPackage,
            color: Colors.white)),
  )..layout();
  glyph.paint(canvas, c - Offset(glyph.width / 2, glyph.height / 2));

  final image =
      await recorder.endRecording().toImage(w.toInt(), h.toInt());
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  return data!.buffer.asUint8List();
}
