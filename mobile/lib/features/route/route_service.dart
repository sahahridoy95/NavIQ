import 'dart:convert';
import 'dart:math';

import '../../core/http.dart';
import '../alarm/alarm_logic.dart';

/// Road route (FOSSGIS OSRM) and current weather (Open-Meteo).
const routeModes = ['car', 'bike', 'foot', 'air'];

class RouteResult {
  const RouteResult(this.points, this.metres, this.seconds);
  final List<(double, double)> points; // (lat, lon)
  final double metres, seconds;
}

RouteResult parseRoute(String body) {
  final json = jsonDecode(body) as Map<String, dynamic>;
  if (json['code'] != 'Ok') throw const FormatException('no route');
  final route = (json['routes'] as List).first as Map<String, dynamic>;
  final coordinates = (route['geometry'] as Map)['coordinates'] as List;
  return RouteResult(
    [
      for (final c in coordinates.cast<List<dynamic>>())
        ((c[1] as num).toDouble(), (c[0] as num).toDouble())
    ],
    (route['distance'] as num).toDouble(),
    (route['duration'] as num).toDouble(),
  );
}

/// Great-circle line for flights; time assumes about 700 km/h in the air
/// plus nothing for the airport, so it is only a rough guide.
RouteResult airRoute(
    double fromLat, double fromLon, double toLat, double toLon) {
  const rad = pi / 180;
  final metres = distanceM(fromLat, fromLon, toLat, toLon);
  final d = metres / 6371000;
  final points = <(double, double)>[];
  for (var i = 0; i <= 64; i++) {
    if (d == 0) break;
    final f = i / 64;
    final a = sin((1 - f) * d) / sin(d), b = sin(f * d) / sin(d);
    final x = a * cos(fromLat * rad) * cos(fromLon * rad) +
        b * cos(toLat * rad) * cos(toLon * rad);
    final y = a * cos(fromLat * rad) * sin(fromLon * rad) +
        b * cos(toLat * rad) * sin(toLon * rad);
    final z = a * sin(fromLat * rad) + b * sin(toLat * rad);
    points.add((atan2(z, sqrt(x * x + y * y)) / rad, atan2(y, x) / rad));
  }
  return RouteResult(points, metres, metres / (700 / 3.6));
}

Future<RouteResult> fetchRoute(String mode, double fromLat, double fromLon,
        double toLat, double toLon) async =>
    mode == 'air'
        ? airRoute(fromLat, fromLon, toLat, toLon)
        : parseRoute(await httpText(Uri.parse(
        'https://routing.openstreetmap.de/routed-$mode/route/v1/driving/'
        '$fromLon,$fromLat;$toLon,$toLat?overview=full&geometries=geojson')));

class Weather {
  const Weather(this.celsius, this.code);
  final double celsius;
  final int code; // WMO weather code
}

Weather parseWeather(String body) {
  final now = (jsonDecode(body) as Map)['current'] as Map;
  return Weather((now['temperature_2m'] as num).toDouble(),
      (now['weather_code'] as num).toInt());
}

/// Groups WMO codes into the words shown to the traveller.
String weatherKind(int code) {
  if (code <= 1) return 'clear';
  if (code <= 3) return 'cloud';
  if (code == 45 || code == 48) return 'fog';
  if (code >= 95) return 'storm';
  if (code >= 71 && code <= 77 || code == 85 || code == 86) return 'snow';
  return 'rain';
}

Future<Weather> fetchWeather(double lat, double lon) async =>
    parseWeather(await httpText(Uri.https('api.open-meteo.com', '/v1/forecast', {
      'latitude': '$lat',
      'longitude': '$lon',
      'current': 'temperature_2m,weather_code',
    })));

String formatDuration(double seconds, bool bn) {
  final minutes = (seconds / 60).round();
  final h = minutes ~/ 60, m = minutes % 60;
  final hours = bn ? 'ঘণ্টা' : 'h', mins = bn ? 'মিনিট' : 'min';
  return h == 0 ? '$m $mins' : '$h $hours $m $mins';
}
