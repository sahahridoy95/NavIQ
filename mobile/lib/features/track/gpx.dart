/// GPX 1.1 track, readable by other map apps.
String gpxTrack(List<(double, double, DateTime)> points) {
  final b = StringBuffer('<?xml version="1.0" encoding="UTF-8"?>\n'
      '<gpx version="1.1" creator="NavIQ" '
      'xmlns="http://www.topografix.com/GPX/1/1">\n<trk><trkseg>\n');
  for (final (lat, lon, time) in points) {
    b.writeln('<trkpt lat="$lat" lon="$lon">'
        '<time>${time.toUtc().toIso8601String()}</time></trkpt>');
  }
  b.write('</trkseg></trk>\n</gpx>\n');
  return b.toString();
}
