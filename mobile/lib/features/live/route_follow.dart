import 'dart:math';

import '../alarm/alarm_logic.dart';

/// Compass direction from a to b, 0 = north, clockwise.
double bearingDeg(double lat1, double lon1, double lat2, double lon2) {
  const rad = pi / 180;
  final dl = (lon2 - lon1) * rad;
  final y = sin(dl) * cos(lat2 * rad);
  final x = cos(lat1 * rad) * sin(lat2 * rad) -
      sin(lat1 * rad) * cos(lat2 * rad) * cos(dl);
  return (atan2(y, x) / rad + 360) % 360;
}

/// How far the traveller is from the route, and how much of it is left.
({double off, double left}) routeProgress(
    List<(double, double)> route, double lat, double lon) {
  if (route.isEmpty) return (off: 0, left: 0);
  const m = 111320.0;
  final k = cos(lat * pi / 180) * m;
  (double, double) xy((double, double) p) =>
      ((p.$2 - lon) * k, (p.$1 - lat) * m);
  var best = double.infinity, bestSegment = 0;
  var bestPoint = route.first;
  for (var i = 0; i + 1 < route.length; i++) {
    final (ax, ay) = xy(route[i]);
    final (bx, by) = xy(route[i + 1]);
    final dx = bx - ax, dy = by - ay;
    final len = dx * dx + dy * dy;
    final t = len == 0 ? 0.0 : (-(ax * dx + ay * dy) / len).clamp(0.0, 1.0);
    final px = ax + dx * t, py = ay + dy * t;
    final d = sqrt(px * px + py * py);
    if (d < best) {
      best = d;
      bestSegment = i;
      bestPoint = (
        route[i].$1 + (route[i + 1].$1 - route[i].$1) * t,
        route[i].$2 + (route[i + 1].$2 - route[i].$2) * t,
      );
    }
  }
  var left = 0.0;
  var from = bestPoint;
  for (var i = bestSegment + 1; i < route.length; i++) {
    left += distanceM(from.$1, from.$2, route[i].$1, route[i].$2);
    from = route[i];
  }
  if (route.length == 1) {
    best = distanceM(lat, lon, route.first.$1, route.first.$2);
  }
  return (off: best, left: left);
}
