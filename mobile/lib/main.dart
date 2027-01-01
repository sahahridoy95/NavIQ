import 'package:flutter/material.dart';

import 'core/language.dart';
import 'core/strings.dart';
import 'core/theme.dart';
import 'features/map/map_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await loadLanguage();
  runApp(const NavIqApp());
}

class NavIqApp extends StatelessWidget {
  const NavIqApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Strings>(
      valueListenable: appStrings,
      builder: (context, strings, _) => MaterialApp(
        title: 'NavIQ',
        debugShowCheckedModeBanner: false,
        theme: navIqTheme(Brightness.light),
        darkTheme: navIqTheme(Brightness.dark),
        home: const MapScreen(),
      ),
    );
  }
}
