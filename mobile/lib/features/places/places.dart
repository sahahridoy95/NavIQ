import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../../core/http.dart';

/// OpenStreetMap search (Nominatim, on submit only) and nearby (Overpass).
class Place {
  const Place(this.name, this.nameBn, this.lat, this.lon,
      {this.kind = '', this.phone = ''});
  final String name, nameBn, kind, phone;
  final double lat, lon;

  /// Empty when the map has no name; the screen then shows the category.
  String label(bool bn) => bn && nameBn.isNotEmpty ? nameBn : name;

  Map<String, Object> toJson() => {
        'name': name,
        'nameBn': nameBn,
        'lat': lat,
        'lon': lon,
        'kind': kind,
        'phone': phone,
      };

  static Place fromJson(Map<String, dynamic> j) => Place(j['name'] as String,
      j['nameBn'] as String, j['lat'] as double, j['lon'] as double,
      kind: '${j['kind'] ?? ''}', phone: '${j['phone'] ?? ''}');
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
  'fire': '"amenity"="fire_station"',
  'clinic': '"amenity"="clinic"',
  'market': '"amenity"="marketplace"',
  'grocery': r'"shop"~"^(convenience|general|grocery)$"',
  'mall': '"shop"="mall"',
  'toilet': '"amenity"="toilets"',
  'post': '"amenity"="post_office"',
  'parking': '"amenity"="parking"',
};

/// Kinds that are useful even when OpenStreetMap has no name for them.
const _namelessOk = {'atm', 'toilet', 'parking', 'fuel'};

String overpassQuery(String filter, double lat, double lon,
        [int radius = 3000]) =>
    '[out:json][timeout:20];nwr(around:$radius,$lat,$lon)[$filter];'
    'out center 150;';

List<Place> parseOverpass(String body, [String kind = '']) {
  final elements = (jsonDecode(body) as Map)['elements'] as List;
  final places = <Place>[];
  for (final e in elements.cast<Map<String, dynamic>>()) {
    final tags = (e['tags'] as Map?) ?? const {};
    final at = (e['center'] as Map?) ?? e;
    final lat = at['lat'], lon = at['lon'];
    final name = '${tags['name'] ?? tags['name:en'] ?? tags['operator'] ?? ''}';
    if (name.isEmpty && !_namelessOk.contains(kind)) continue;
    if (lat is! num || lon is! num) continue;
    final phone = '${tags['phone'] ?? tags['contact:phone'] ?? ''}';
    places.add(Place(
        name, '${tags['name:bn'] ?? ''}', lat.toDouble(), lon.toDouble(),
        kind: kind, phone: phone.split(';').first.trim()));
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
    var places = <Place>[];
    // Look close first, then wider where little is mapped.
    for (final radius in const [3000, 15000]) {
      final query = overpassQuery(categories[category]!, lat, lon, radius);
      places = parseOverpass(
          await httpText(Uri.https('overpass-api.de', '/api/interpreter'),
              form: 'data=${Uri.encodeQueryComponent(query)}'),
          category);
      if (places.isNotEmpty) break;
    }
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
