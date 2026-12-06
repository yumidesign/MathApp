import 'package:flutter/material.dart';

import 'state.dart';

/// Colour tokens — same names as the Figma "Tokens" collection.
class C {
  static const bg = Color(0xFFE6F4FF);
  static const sky = Color(0xFF2AA7F5);
  static const card = Color(0xFFFFFFFF);
  static const ink = Color(0xFF10243A);
  static const muted = Color(0xFF4E6378);
  static const line = Color(0xFFCFE3F3);
  static const coin = Color(0xFFFFC928);
  static const coinDark = Color(0xFFE09A00);
  static const red = Color(0xFFFF5A3C);
  static const redDark = Color(0xFFB8341F);
  static const ok = Color(0xFF1F9D55);
  static const okDark = Color(0xFF157443);
  static const okBg = Color(0xFFE2F7EA);
  static const bad = Color(0xFFD93A24);
  static const badBg = Color(0xFFFFE9E4);
  static const night = Color(0xFF1B2A4A);
  static const gem = Color(0xFF7C5CFF);
  static const gemDark = Color(0xFF5B3FD6);
  static const gold = Color(0xFFFFB800);
  static const xp = Color(0xFF22C55E);
}

/// Rounded display face (Latin only — use [nunito] for Cyrillic text).
TextStyle baloo(double size, {Color color = C.ink, double height = 1.05}) => TextStyle(
      // Baloo 2 has no Cyrillic: Ukrainian/Russian headings use heavy Nunito.
      fontFamily: (app.lang == 'uk' || app.lang == 'ru') ? 'Nunito' : 'Baloo2',
      fontSize: size,
      height: height,
      color: color,
      fontWeight: FontWeight.w800,
      fontVariations: [FontVariation('wght', (app.lang == 'uk' || app.lang == 'ru') ? 900 : 800)],
    );

TextStyle nunito(double size, {FontWeight weight = FontWeight.w400, Color color = C.ink, double height = 1.4}) =>
    TextStyle(
      fontFamily: 'Nunito',
      fontSize: size,
      height: height,
      color: color,
      fontWeight: weight,
      fontVariations: [FontVariation('wght', weight.value.toDouble())],
    );

ThemeData appTheme() => ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: Colors.transparent,
      colorScheme: ColorScheme.fromSeed(seedColor: C.sky, surface: C.bg),
      fontFamily: 'Nunito',
      textTheme: TextTheme(bodyMedium: nunito(17)),
    );
