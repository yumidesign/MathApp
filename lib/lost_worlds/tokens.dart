import 'package:flutter/material.dart';

/// Design tokens of "oomi — The Lost Worlds", sampled from Yumi's approved screens.
/// Semantic names only: screens never use raw hex values.
abstract final class OT {
  // surfaces
  static const space = Color(0xFF0A0A30);
  static const surface = Color(0xFF18134B);
  static const elevated = Color(0xFF2A2068);
  static const border = Color(0xFF5B45A8);
  // text
  static const text = Color(0xFFF1EEFF);
  static const textMuted = Color(0xFFB9B1E3);
  static const onAccent = Color(0xFF1B1259); // dark ink on lavender, mint and gold
  // meaning
  static const action = Color(0xFF8A55F2);
  static const highlight = Color(0xFFD893FA);
  static const energy = Color(0xFF8DDCD4);
  static const reward = Color(0xFFFFC94A);
  static const magic = Color(0xFFF08BD8);
  static const locked = Color(0xFF7A72A8);
  static const ice = Color(0xFFBFE0FF);

  // main button and outlined tiles
  static const button = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFC17AFB), Color(0xFF8E5AF4), Color(0xFF7345EC), Color(0xFF8A58F2)], stops: [0, .3, .78, 1]);
  static const buttonEdge = Color(0xFFEBC6FF);
  static const line = Color(0xFF9A63E8);

  // spacing
  static const s4 = 4.0, s8 = 8.0, s12 = 12.0, s16 = 16.0, s24 = 24.0, s32 = 32.0, s48 = 48.0;
  // radius
  static const r8 = 8.0, r12 = 12.0, r20 = 20.0, r28 = 28.0, rFull = 999.0;
  // touch
  static const target = 48.0, cta = 56.0;

  // motion (section 29)
  static const press = Duration(milliseconds: 150);
  static const change = Duration(milliseconds: 250);
  static const sheet = Duration(milliseconds: 350);
  static const camera = Duration(milliseconds: 1500);
  static const hatch = Duration(milliseconds: 7000);
  static const idle = Duration(seconds: 4);
  static const easeOut = Cubic(.23, 1, .32, 1);
  static const easeInOut = Cubic(.77, 0, .175, 1);

  // type: Nunito covers Polish, Ukrainian and English
  static TextStyle _t(double size, double line, int w, Color c) => TextStyle(
      fontFamily: 'Nunito', fontSize: size, height: line / size, color: c, fontWeight: FontWeight.values[w ~/ 100 - 1],
      fontVariations: [FontVariation('wght', w.toDouble())], decoration: TextDecoration.none);
  static TextStyle display([Color c = text]) => _t(36, 44, 900, c);
  static TextStyle h1([Color c = text]) => _t(28, 36, 900, c);
  static TextStyle h2([Color c = text]) => _t(22, 28, 800, c);
  static TextStyle body([Color c = text]) => _t(16, 24, 600, c);
  static TextStyle label([Color c = text]) => _t(16, 24, 800, c);
  static TextStyle caption([Color c = text]) => _t(12, 16, 800, c);
}
