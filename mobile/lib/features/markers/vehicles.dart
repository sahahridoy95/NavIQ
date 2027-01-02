import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// Travel kinds: icon, body colour, Bangla and English name.
const travelKinds = <String, (IconData, Color, String, String)>{
  'walk': (Icons.directions_walk, Color(0xFF1A73E8), 'হাঁটা', 'Walk'),
  'cycle': (Icons.pedal_bike, Color(0xFF12A594), 'সাইকেল', 'Cycle'),
  'rickshaw': (Icons.pedal_bike, Color(0xFFD6409F), 'রিকশা', 'Rickshaw'),
  'cng': (Icons.electric_rickshaw, Color(0xFF30A46C), 'সিএনজি/অটো', 'CNG/Auto'),
  'moto': (Icons.two_wheeler, Color(0xFFE5484D), 'মোটরসাইকেল', 'Motorcycle'),
  'car': (Icons.directions_car, Color(0xFF3A5BC7), 'গাড়ি', 'Car'),
  'bus': (Icons.directions_bus, Color(0xFFF76B15), 'বাস', 'Bus'),
  'train': (Icons.train, Color(0xFF8E4EC6), 'ট্রেন', 'Train'),
  'boat': (Icons.directions_boat, Color(0xFF0090FF), 'নৌযান', 'Boat'),
  'plane': (Icons.flight, Color(0xFF47607A), 'বিমান', 'Plane'),
};

/// A top-down model of the traveller, nose up, built from shapes: contact
/// shadow, extruded side, lit top face, glossy glass and glowing lamps.
Future<Uint8List> vehicleImage(String kind) async {
  const size = 132.0, c = Offset(66, 64);
  final color = travelKinds[kind]!.$2;
  final dark = Color.lerp(color, Colors.black, 0.45)!;
  final light = Color.lerp(color, Colors.white, 0.35)!;
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  final blur = const MaskFilter.blur(BlurStyle.normal, 7);

  // Soft halo so the model stands out on any map.
  canvas.drawCircle(
      c,
      58,
      Paint()
        ..shader = ui.Gradient.radial(
            c, 58, [color.withValues(alpha: 0.35), color.withValues(alpha: 0)]));

  Path box(double w, double h, double nose, double tail, [double dy = 0]) =>
      Path()
        ..addRRect(RRect.fromRectAndCorners(
            Rect.fromCenter(center: c.translate(0, dy), width: w, height: h),
            topLeft: Radius.circular(nose),
            topRight: Radius.circular(nose),
            bottomLeft: Radius.circular(tail),
            bottomRight: Radius.circular(tail)));

  void solid(Path path) {
    canvas.drawPath(
        path.shift(const Offset(6, 11)),
        Paint()
          ..color = Colors.black45
          ..maskFilter = blur);
    for (var d = 7.0; d > 0; d--) {
      canvas.drawPath(path.shift(Offset(0, d)), Paint()..color = dark);
    }
    final b = path.getBounds();
    canvas.drawPath(
        path,
        Paint()
          ..shader = ui.Gradient.linear(
              b.topLeft, b.bottomRight, [light, color, dark], [0, 0.55, 1]));
    canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..color = Colors.white);
  }

  void glass(double w, double h, double dy) {
    final r = Rect.fromCenter(center: c.translate(0, dy), width: w, height: h);
    canvas.drawRRect(
        RRect.fromRectAndRadius(r, const Radius.circular(5)),
        Paint()
          ..shader = ui.Gradient.linear(r.topLeft, r.bottomRight, const [
            Color(0xFFE8F6FF),
            Color(0xFF5B7C99),
            Color(0xFF22384D)
          ], const [
            0,
            0.4,
            1
          ]));
  }

  void lamps(double dx, double dy) {
    for (final x in [-dx, dx]) {
      canvas.drawCircle(
          c.translate(x, dy),
          6,
          Paint()
            ..color = const Color(0xCCFFE27A)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5));
      canvas.drawCircle(
          c.translate(x, dy), 2.6, Paint()..color = const Color(0xFFFFF6CC));
    }
  }

  void wheel(double x, double y, [double h = 22]) => canvas.drawRRect(
      RRect.fromRectAndRadius(
          Rect.fromCenter(center: c.translate(x, y), width: 9, height: h),
          const Radius.circular(4)),
      Paint()..color = const Color(0xFF1C2024));

  void head(double dy, double r) {
    final at = c.translate(0, dy);
    canvas.drawCircle(
        at,
        r,
        Paint()
          ..shader = ui.Gradient.radial(at.translate(-r / 3, -r / 3), r * 1.6,
              const [Color(0xFFFFE0C2), Color(0xFFB9825A)]));
  }

  switch (kind) {
    case 'walk':
      solid(Path()..addOval(Rect.fromCenter(center: c, width: 58, height: 36)));
      head(-3, 14);
      canvas.drawPath(
          Path()
            ..moveTo(66, 8)
            ..lineTo(79, 30)
            ..lineTo(53, 30)
            ..close(),
          Paint()..color = color);
    case 'cycle' || 'moto':
      wheel(0, -34, 30);
      wheel(0, 34, 30);
      solid(box(kind == 'moto' ? 22 : 12, 54, 10, 10));
      solid(Path()
        ..addOval(Rect.fromCenter(center: c, width: 40, height: 24)));
      head(-4, 11);
      if (kind == 'moto') lamps(0, -34);
    case 'rickshaw':
      wheel(0, -40, 26);
      wheel(-27, 24);
      wheel(27, 24);
      solid(box(10, 60, 5, 5, -12));
      head(-16, 10);
      solid(box(48, 38, 18, 8, 22));
    case 'cng':
      wheel(0, -40, 18);
      wheel(-28, 22);
      wheel(28, 22);
      solid(box(48, 80, 26, 12));
      glass(32, 16, -22);
      lamps(8, -36);
    case 'bus':
      solid(box(48, 104, 12, 10));
      glass(38, 16, -38);
      for (final y in [-14.0, 10.0, 34.0]) {
        glass(30, 16, y);
      }
      lamps(16, -50);
    case 'train':
      solid(box(40, 110, 20, 8));
      glass(26, 18, -36);
      glass(26, 24, -4);
      glass(26, 24, 30);
      lamps(9, -50);
    case 'boat':
      solid(Path()
        ..moveTo(66, 6)
        ..quadraticBezierTo(104, 44, 92, 116)
        ..lineTo(40, 116)
        ..quadraticBezierTo(28, 44, 66, 6)
        ..close());
      solid(box(32, 42, 10, 8, 14));
      glass(22, 12, 2);
    case 'plane':
      solid(Path()
        ..moveTo(66, 4)
        ..quadraticBezierTo(76, 16, 74, 44)
        ..lineTo(124, 72)
        ..lineTo(122, 82)
        ..lineTo(74, 70)
        ..lineTo(72, 98)
        ..lineTo(90, 112)
        ..lineTo(88, 120)
        ..lineTo(66, 112)
        ..lineTo(44, 120)
        ..lineTo(42, 112)
        ..lineTo(60, 98)
        ..lineTo(58, 70)
        ..lineTo(10, 82)
        ..lineTo(8, 72)
        ..lineTo(58, 44)
        ..quadraticBezierTo(56, 16, 66, 4)
        ..close());
      glass(10, 14, -40);
    default:
      wheel(-25, -24);
      wheel(25, -24);
      wheel(-25, 26);
      wheel(25, 26);
      solid(box(48, 92, 20, 12));
      glass(36, 20, -14);
      glass(34, 13, 24);
      lamps(14, -42);
  }

  final image =
      await recorder.endRecording().toImage(size.toInt(), size.toInt());
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  return data!.buffer.asUint8List();
}
