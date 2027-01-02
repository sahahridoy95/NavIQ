import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../../core/http.dart';

/// OpenStreetMap search (Nominatim, on submit only) and nearby (Overpass).
class Place {
  const Place(this.name, this.nameBn, this.lat, this.lon);
  final String name, nameBn;
  final double lat, lon;

  String label(bool bn) => bn && nameBn.isNotEmpty ? nameBn : name;

  Map<String, Object> toJson() =>
      {'name': name, 'nameBn': nameBn, 'lat': lat, 'lon': lon};

  static Place fromJson(Map<String, dynamic> j) => Place(j['name'] as String,
      j['nameBn'] as String, j['lat'] as double, j['lon'] as double);
}

/// Category key to OSM tag filter.
const categories = <String, String>{
  'hospital': '"amenity"="hospital"',
  'pharmacy': '"amenity"="pharmacy"',
  'police': '"amenity"="police"',
  'atm': '"amenity"="atm"',
  'bank': '"amenity"="bank"',
  'food': '"amenity"="restaurant"',
  'fuel': '"amenity"="fuel"',
  'shop': '"shop"="supermarket"',
  'park': '"leisure"="park"',
  'sight': '"tourism"="attraction"',
  'station': '"railway"="station"',
  'bus': '"amenity"="bus_station"',
  'launch': '"amenity"="ferry_terminal"',
  'hotel': '"tourism"="hotel"',
  'prayer': '"amenity"="place_of_worship"',
  'school': '"amenity"="school"',
};

String overpassQuery(String filter, double lat, double lon) =>
    '[out:json][timeout:20];nwr(around:3000,$lat,$lon)[$filter];'
    'out center 40;';

List<Place> parseOverpass(String body) {
  final elements = (jsonDecode(body) as Map)['elements'] as List;
  final places = <Place>[];
  for (final e in elements.cast<Map<String, dynamic>>()) {
    final tags = (e['tags'] as Map?) ?? const {};
    final at = (e['center'] as Map?) ?? e;
    final lat = at['lat'], lon = at['lon'];
    final name = '${tags['name'] ?? tags['name:en'] ?? tags['operator'] ?? ''}';
    if (name.isEmpty || lat is! num || lon is! num) continue;
    places.add(Place(
        name, '${tags['name:bn'] ?? ''}', lat.toDouble(), lon.toDouble()));
  }
  return places;
}

List<Place> parseNominatim(String body) => [
      for (final e in (jsonDecode(body) as List).cast<Map<String, dynamic>>())
        Place('${e['display_name']}', '', double.parse('${e['lat']}'),
            double.parse('${e['lon']}')),
    ];

Uri searchUri(String text, bool bn, {String? country}) =>
    Uri.https('nominatim.openstreetmap.org', '/search', {
      'q': text,
      'format': 'jsonv2',
      'limit': '15',
      'accept-language': bn ? 'bn,en' : 'en',
      if (country != null) 'countrycodes': country,
    });

/// Bangladesh first; the rest of the world only when nothing matches there.
Future<List<Place>> searchPlaces(String text, bool bn) async {
  final local = parseNominatim(
      await httpText(searchUri(text, bn, country: 'bd')));
  if (local.isNotEmpty) return local;
  // Nominatim allows at most one request a second.
  await Future<void>.delayed(const Duration(milliseconds: 1100));
  return parseNominatim(await httpText(searchUri(text, bn)));
}

Future<File> _cacheFile(String category) async {
  final dir = await getApplicationSupportDirectory();
  return File('${dir.path}/places_$category.json');
}

/// Returns fresh results, or the last saved ones when the network fails.
Future<(List<Place>, bool saved)> nearby(
    String category, double lat, double lon) async {
  try {
    final query = overpassQuery(categories[category]!, lat, lon);
    final places = parseOverpass(await httpText(
        Uri.https('overpass-api.de', '/api/interpreter'),
        form: 'data=${Uri.encodeQueryComponent(query)}'));
    final file = await _cacheFile(category);
    await file.writeAsString(jsonEncode([for (final p in places) p.toJson()]));
    return (places, false);
  } catch (_) {
    final file = await _cacheFile(category);
    if (!await file.exists()) rethrow;
    final list = jsonDecode(await file.readAsString()) as List;
    return (
      [for (final j in list.cast<Map<String, dynamic>>()) Place.fromJson(j)],
      true
    );
  }
}
