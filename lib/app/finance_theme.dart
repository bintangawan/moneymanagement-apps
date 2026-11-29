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
        primaryContainer: dark
            ? const Color(0xff244838)
            : const Color(0xffdef2e7),
        onPrimaryContainer: dark
            ? const Color(0xffbdffde)
            : const Color(0xff124d38),
        surface: surface,
        onSurface: text,
        onSurfaceVariant: dark
            ? const Color(0xffafc2b7)
            : const Color(0xff456057),
        tertiary: dark ? const Color(0xffffab82) : const Color(0xff9a431e),
        secondary: dark ? const Color(0xffa6b9ff) : const Color(0xff3556a8),
        outlineVariant: dark
            ? const Color(0xff43564c)
            : const Color(0xffd4e1d9),
      );
  final rounded = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(14),
  );
  final border = OutlineInputBorder(
    borderRadius: BorderRadius.circular(14),
    borderSide: BorderSide(color: scheme.outlineVariant),
  );
  return ThemeData(
    colorScheme: scheme,
    fontFamily: 'Hanken Grotesk',
    scaffoldBackgroundColor: background,
    visualDensity: VisualDensity.standard,
    appBarTheme: AppBarTheme(
      backgroundColor: background,
      foregroundColor: text,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: TextStyle(
        fontFamily: 'Hanken Grotesk',
        color: text,
        fontSize: 20,
        fontWeight: FontWeight.w700,
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: surface,
      indicatorColor: scheme.primaryContainer,
      surfaceTintColor: Colors.transparent,
      height: 68,
    ),
    dividerTheme: DividerThemeData(color: scheme.outlineVariant),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: surface,
      border: border,
      enabledBorder: border,
      helperMaxLines: 3,
      errorMaxLines: 3,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 48),
        shape: rounded,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 48),
        shape: rounded,
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: surface,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
    ),
  );
}
