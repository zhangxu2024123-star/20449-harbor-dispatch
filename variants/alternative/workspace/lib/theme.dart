import 'package:flutter/material.dart';

/// Harbour-desk palette: deep tidal navy, chalk paper and signal colours.
class HarborColors {
  const HarborColors._();

  static const Color ink = Color(0xFF0F2731);
  static const Color deep = Color(0xFF173F4B);
  static const Color fog = Color(0xFFF1EDE2);
  static const Color paper = Color(0xFFFFFDF7);
  static const Color sea = Color(0xFF2C7A77);
  static const Color seaPale = Color(0xFFDCEBE6);
  static const Color tide = Color(0xFF8BB9B2);
  static const Color amber = Color(0xFFE2A13C);
  static const Color amberPale = Color(0xFFFBEBCF);
  static const Color rust = Color(0xFFB05A3C);
  static const Color rustPale = Color(0xFFF6E0D6);
  static const Color slate = Color(0xFF5A6E74);
  static const Color line = Color(0xFFDCD6C8);
  static const Color mist = Color(0xFFB9CEC9);
}

class HarborTheme {
  const HarborTheme._();

  static ThemeData get light {
    final ColorScheme scheme = ColorScheme.fromSeed(
      seedColor: HarborColors.sea,
      brightness: Brightness.light,
    ).copyWith(
      primary: HarborColors.sea,
      onPrimary: Colors.white,
      secondary: HarborColors.amber,
      onSecondary: HarborColors.ink,
      surface: HarborColors.fog,
      onSurface: HarborColors.ink,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: HarborColors.fog,
      fontFamily: 'Roboto',
      appBarTheme: const AppBarTheme(
        backgroundColor: HarborColors.ink,
        foregroundColor: Colors.white,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      dividerColor: HarborColors.line,
      splashFactory: InkRipple.splashFactory,
    );
  }
}
