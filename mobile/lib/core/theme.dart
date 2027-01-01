import 'package:flutter/material.dart';

const teal = Color(0xFF0FB5A6);
const amber = Color(0xFFFFB020);
const navy = Color(0xFF0B1B2B);

ThemeData navIqTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final scheme = ColorScheme.fromSeed(
    seedColor: teal,
    brightness: brightness,
    surface: dark ? navy : null,
  );
  return ThemeData(colorScheme: scheme);
}
