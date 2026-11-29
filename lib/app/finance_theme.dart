import 'package:flutter/material.dart';

ThemeData financeTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final surface = dark ? const Color(0xff19241e) : Colors.white;
  final background = dark ? const Color(0xff101713) : const Color(0xfff4f8f5);
  final primary = dark ? const Color(0xff83e3b4) : const Color(0xff176449);
  final text = dark ? const Color(0xffedf6f0) : const Color(0xff13251d);
  final scheme =
      ColorScheme.fromSeed(seedColor: primary, brightness: brightness).copyWith(
        primary: primary,
        onPrimary: dark ? const Color(0xff10241b) : Colors.white,
        surface: surface,
        onSurface: text,
        onSurfaceVariant: dark
            ? const Color(0xffafc2b7)
            : const Color(0xff456057),
        tertiary: dark ? const Color(0xffffab82) : const Color(0xff9a431e),
        secondary: dark ? const Color(0xffa6b9ff) : const Color(0xff3556a8),
      );
  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: background,
    visualDensity: VisualDensity.standard,
    appBarTheme: AppBarTheme(
      backgroundColor: background,
      foregroundColor: text,
    ),
    navigationBarTheme: NavigationBarThemeData(backgroundColor: surface),
    inputDecorationTheme: const InputDecorationTheme(
      border: OutlineInputBorder(),
    ),
  );
}
