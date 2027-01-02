import 'package:flutter/material.dart';

const teal = Color(0xFF0FB5A6);
const amber = Color(0xFFFFB020);
const navy = Color(0xFF0B1B2B);
const ocean = Color(0xFF0B6E99);

const brandGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [teal, ocean]);

ThemeData navIqTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final scheme = ColorScheme.fromSeed(
    seedColor: teal,
    brightness: brightness,
    surface: dark ? const Color(0xFF101C2A) : Colors.white,
  );
  const pill = StadiumBorder();
  return ThemeData(
    colorScheme: scheme,
    visualDensity: VisualDensity.compact,
    filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
            shape: pill, minimumSize: const Size(64, 44))),
    chipTheme: const ChipThemeData(shape: pill, showCheckmark: false),
    bottomSheetTheme: const BottomSheetThemeData(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)))),
    snackBarTheme:
        const SnackBarThemeData(behavior: SnackBarBehavior.floating),
  );
}
