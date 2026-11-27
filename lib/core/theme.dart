import 'package:flutter/material.dart';

class Brand {
  static const navy = Color(0xFF0B2545);
  static const blue = Color(0xFF1363C6);
  static const cyan = Color(0xFF22D3EE);
  static const ok = Color(0xFF16A34A);
  static const warn = Color(0xFFD97706);
  static const bad = Color(0xFFDC2626);
}

ThemeData buildTheme(Brightness b) {
  final dark = b == Brightness.dark;
  final scheme = ColorScheme.fromSeed(
    seedColor: Brand.blue,
    brightness: b,
    primary: dark ? const Color(0xFF7CB8FF) : Brand.blue,
    secondary: Brand.cyan,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    fontFamily: 'Tajawal',
    scaffoldBackgroundColor: dark ? const Color(0xFF0A1220) : const Color(0xFFF5F8FC),
    appBarTheme: AppBarTheme(
      backgroundColor: dark ? const Color(0xFF0A1220) : const Color(0xFFF5F8FC),
      foregroundColor: dark ? Colors.white : Brand.navy,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
          fontFamily: 'Tajawal', fontSize: 20, fontWeight: FontWeight.w800,
          color: dark ? Colors.white : Brand.navy),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: dark ? const Color(0xFF111C30) : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: dark ? const Color(0xFF1E2C47) : const Color(0xFFE3EAF3)),
      ),
      margin: EdgeInsets.zero,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: dark ? const Color(0xFF111C30) : Colors.white,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: dark ? const Color(0xFF0F1A2E) : Colors.white,
      indicatorColor: Brand.cyan.withValues(alpha: 0.25),
    ),
  );
}
