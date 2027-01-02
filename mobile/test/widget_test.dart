import 'dart:convert';

import 'package:app/core/strings.dart';
import 'package:app/features/alarm/alarm_logic.dart';
import 'package:app/features/emergency/emergency_sheet.dart';
import 'package:app/features/live/live_hud.dart';
import 'package:app/features/map/map_style.dart';
import 'package:app/features/map/satellite_style.dart';
import 'package:app/features/offline/offline_rules.dart';
import 'package:app/features/places/places.dart';
import 'package:app/features/reports/reports.dart';
import 'package:app/features/route/route_service.dart';
import 'package:app/features/track/gpx.dart';
import 'package:app/features/update/update_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('distance Dhaka to Narayanganj is about 22 km', () {
    final d = distanceM(23.8103, 90.4125, 23.6238, 90.5000);
    expect(d, closeTo(22600, 1000));
  });

  test('arrival needs the radius and a usable fix', () {
    expect(hasArrived(900, 1000, 20), isTrue);
    expect(hasArrived(1100, 1000, 20), isFalse);
    expect(hasArrived(300, 500, 2000), isFalse);
  });

  test('nearby results skip unnamed entries and read way centres', () {
    final places = parseOverpass('{"elements":['
        '{"lat":23.1,"lon":90.1,"tags":{"name":"A","name:bn":"ক"}},'
        '{"center":{"lat":23.2,"lon":90.2},"tags":{"name":"B"}},'
        '{"lat":23.3,"lon":90.3,"tags":{}}]}');
    expect(places.map((p) => p.label(true)), ['ক', 'B']);
    expect(Place.fromJson(places.first.toJson()).nameBn, 'ক');
  });

  test('search results are parsed', () {
    final places = parseNominatim(
        '[{"display_name":"Dhaka","lat":"23.8","lon":"90.4"}]');
    expect(places.single.lat, 23.8);
  });

  test('every category has a name in both languages', () {
    for (final key in categories.keys) {
      expect(const Strings(true).category(key), isNot(key));
      expect(const Strings(false).category(key), isNot(key));
    }
  });

  test('only a small area can be downloaded', () {
    expect(areaSmallEnough(0.2, 0.2), isTrue);
    expect(areaSmallEnough(2, 0.2), isFalse);
  });

  test('route response is parsed and timed', () {
    final r = parseRoute('{"code":"Ok","routes":[{"distance":1500,'
        '"duration":3900,"geometry":{"coordinates":[[90.4,23.8],[90.5,23.6]]}}]}');
    expect(r.points.first, (23.8, 90.4));
    expect(formatDuration(r.seconds, false), '1 h 5 min');
    expect(() => parseRoute('{"code":"NoRoute"}'), throwsFormatException);
  });

  test('weather is parsed and grouped', () {
    final w =
        parseWeather('{"current":{"temperature_2m":21.4,"weather_code":61}}');
    expect(w.celsius, 21.4);
    expect(weatherKind(w.code), 'rain');
    expect(weatherKind(0), 'clear');
  });

  test('both languages have the slogan', () {
    expect(const Strings(true).slogan, 'প্রতিটি পথের সঙ্গী');
    expect(const Strings(false).slogan, isNotEmpty);
  });

  test('search prefers Bangladesh', () {
    expect(searchUri('x', true, country: 'bd').queryParameters['countrycodes'],
        'bd');
    expect(searchUri('x', true).queryParameters.containsKey('countrycodes'),
        isFalse);
  });

  test('emergency numbers and satellite style are well formed', () {
    expect(emergencyNumbers.map((e) => e.$1), containsAll(['999', '102']));
    final style = jsonDecode(satelliteStyle) as Map;
    expect((style['layers'] as List).single['source'], 'satellite');
  });

  test('update is offered only for a newer build', () {
    const json = '{"build":9,"version":"2027.01.02","arm64":"u64",'
        '"arm64_sha256":"h64","arm32":"u32","arm32_sha256":"h32"}';
    expect(parseUpdate(json, 9, arm64: true), isNull);
    expect(parseUpdate(json, 8, arm64: true)!.url, 'u64');
    expect(parseUpdate(json, 8, arm64: false)!.sha256, 'h32');
  });

  test('travel mode follows speed', () {
    expect([0.0, 1.4, 4.0, 15.0].map(travelMode),
        ['still', 'walk', 'cycle', 'vehicle']);
  });

  test('map labels are switched to Latin, road numbers stay', () {
    final style = jsonDecode(prepareStyle('{"sources":{},"layers":['
        '{"id":"a","layout":{"text-field":["get","name:nonlatin"]}},'
        '{"id":"b","layout":{"text-field":["to-string",["get","ref"]]}},'
        '{"id":"c"}]}')) as Map;
    final layers = (style['layers'] as List).cast<Map>();
    expect((layers[0]['layout'] as Map)['text-field'].first, 'coalesce');
    expect((layers[1]['layout'] as Map)['text-field'].first, 'to-string');
  });

  test('gpx holds every point', () {
    final gpx = gpxTrack([(23.8, 90.4, DateTime.utc(2027, 1, 2))]);
    expect(gpx, contains('<trkpt lat="23.8" lon="90.4">'));
    expect(gpx, contains('<time>2027-01-02T00:00:00.000Z</time>'));
  });

  test('overlays are added only when chosen', () {
    const base = '{"sources":{},"layers":[]}';
    expect(composeStyle(base, satellite: false, rail: false, sea: false), base);
    final style = jsonDecode(
        composeStyle(base, satellite: false, rail: true, sea: true)) as Map;
    expect((style['layers'] as List).map((l) => (l as Map)['id']),
        ['rail', 'sea']);
  });

  test('air route is a great circle between both ends', () {
    final r = airRoute(23.84, 90.40, 22.25, 91.81);
    expect(r.points.first.$1, closeTo(23.84, 0.001));
    expect(r.points.last.$2, closeTo(91.81, 0.001));
    expect(r.metres, closeTo(228000, 8000));
  });

  test('alarm rings when GPS is lost close to the stop', () {
    expect(shouldRingBlind(3000, 15, 150, 1000), isTrue);
    expect(shouldRingBlind(3000, 15, 30, 1000), isFalse);
    expect(shouldRingBlind(3000, 0, 600, 1000), isFalse);
  });

  test('reports are parsed and unknown kinds skipped', () {
    final reports = parseReports('[{"id":1,"kind":"jam","lat":23,"lon":90},'
        '{"id":2,"kind":"x","lat":23,"lon":90}]');
    expect(reports.single.kind, 'jam');
    expect(reportsUri('https://a.b', 1, 2, 3, 4).query,
        contains('lat=gte.1.0'));
  });
}
