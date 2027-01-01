import 'package:app/core/strings.dart';
import 'package:app/features/alarm/alarm_logic.dart';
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

  test('both languages have the slogan', () {
    expect(const Strings(true).slogan, 'প্রতিটি পথের সঙ্গী');
    expect(const Strings(false).slogan, isNotEmpty);
  });
}
