import 'package:app/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('home screen shows the app name', (tester) async {
    await tester.pumpWidget(const NavIqApp());
    expect(find.text('NavIQ'), findsOneWidget);
  });
}
