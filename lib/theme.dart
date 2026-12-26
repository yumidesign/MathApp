import 'package:flutter/material.dart';

/// Colour tokens of the shared screens, in the violet key of "The Lost Worlds" (see lost_worlds/tokens.dart).
class C {
  static const bg = Color(0xFF241B62);
  static const sky = Color(0xFFD893FA);
  static const card = Color(0xFF18134B);
  static const ink = Color(0xFFF1EEFF);
  static const muted = Color(0xFFB9B1E3);
  static const line = Color(0xFF4A3A94);
  static const coin = Color(0xFFFFC94A);
  static const coinDark = Color(0xFFFFC94A);
  static const red = Color(0xFFF0669B);
  static const redDark = Color(0xFF8E2E6B);
  static const ok = Color(0xFF7FE8B4);
  static const okDark = Color(0xFF2B9C6D);
  static const okBg = Color(0xFF17415A);
  static const bad = Color(0xFFFF9DB4);
  static const badBg = Color(0xFF4A1D5C);
  static const night = Color(0xFF18134B);
  static const gem = Color(0xFFD893FA);
  static const gemDark = Color(0xFF8A55F2);
  static const gold = Color(0xFFFFC94A);
  static const onLight = Color(0xFF1B1259); // dark ink for drawings on white and gold
  static const xp = Color(0xFF22C55E);
}

/// Headings: heavy Nunito, the one typeface of the new concept.
TextStyle baloo(double size, {Color color = C.ink, double height = 1.12}) =>
    nunito(size * .92, weight: FontWeight.w900, color: color, height: height);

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
      colorScheme: ColorScheme.fromSeed(seedColor: C.gemDark, surface: C.card, brightness: Brightness.dark),
      fontFamily: 'Nunito',
      textTheme: TextTheme(bodyMedium: nunito(17)),
    );
