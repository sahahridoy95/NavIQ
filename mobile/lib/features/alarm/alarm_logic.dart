import 'dart:math';

const earthRadiusM = 6371000.0;

/// Haversine distance in metres.
double distanceM(double lat1, double lon1, double lat2, double lon2) {
  double rad(double d) => d * pi / 180;
  final a = pow(sin(rad(lat2 - lat1) / 2), 2) +
      cos(rad(lat1)) * cos(rad(lat2)) * pow(sin(rad(lon2 - lon1) / 2), 2);
  return 2 * earthRadiusM * asin(sqrt(a));
}

/// A fix far less precise than the radius is ignored to avoid false alarms.
bool hasArrived(double distance, double radius, double accuracy) =>
    distance <= radius && accuracy <= max(radius, 500);

String formatDistance(double metres) => metres < 1000
    ? '${metres.round()} m'
    : '${(metres / 1000).toStringAsFixed(1)} km';

/// Points of a circle on the ground, for drawing the wake radius.
List<(double, double)> circlePoints(double lat, double lon, double radiusM) {
  final dLat = radiusM / earthRadiusM * 180 / pi;
  final dLon = dLat / cos(lat * pi / 180);
  return [
    for (var i = 0; i <= 64; i++)
      (lat + dLat * sin(i * pi / 32), lon + dLon * cos(i * pi / 32)),
  ];
}

/// When GPS is lost on the way (tunnel, inside a bus), ring once the last known
/// speed would have carried the traveller into the alarm circle.
bool shouldRingBlind(
        double lastMetres, double speed, int silentSeconds, double radius) =>
    silentSeconds >= 60 &&
    speed > 3 &&
    lastMetres - speed * silentSeconds <= radius;
