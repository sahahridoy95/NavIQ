import 'package:app/core/strings.dart';
import 'package:app/features/alarm/alarm_logic.dart';
import 'package:app/features/offline/offline_rules.dart';
import 'package:app/features/places/places.dart';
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

  test('both languages have the slogan', () {
    expect(const Strings(true).slogan, 'প্রতিটি পথের সঙ্গী');
    expect(const Strings(false).slogan, isNotEmpty);
  });
}
