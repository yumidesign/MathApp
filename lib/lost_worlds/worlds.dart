import 'package:flutter/material.dart';

import '../i18n.dart';
import 'tokens.dart';

/// How a creature leaves its egg: every planet has its own material and rhythm.
enum HatchStyle { crystal, sun, blossom }

/// A biome of the Home planet with its egg and creature. Positions are fractions of the planet
/// picture and come from tools/home_world (layout.json).
class Biome {
  final String id, planet, sound;
  final HatchStyle style;
  final Offset egg; // where the egg touches the ground
  final Rect layer; // area covered by the frozen / bloom layers
  final Color light;
  final Duration incubation; // experimental, to be balanced
  const Biome(this.id, this.planet, this.sound, this.style, this.egg, this.layer, this.light, this.incubation);

  String art(String part) => 'assets/lost_worlds/${id}_$part.webp';
  String get creature => switch (style) {
        HatchStyle.crystal => tr('Kryształowy smok'),
        HatchStyle.sun => tr('Słoneczny lis'),
        HatchStyle.blossom => tr('Gwiezdny stworek'),
      };
  String get defaultName => switch (style) {
        HatchStyle.crystal => 'Kryształek',
        HatchStyle.sun => 'Iskierka',
        HatchStyle.blossom => 'Pyłek',
      };
}

const homeArt = 'assets/lost_worlds/home.webp', orionArt = 'assets/lost_worlds/orion.webp';
const homeAspect = 1.5; // height / width of the planet picture
const orionSpot = Offset(0.5054, 0.3753);

const biomes = [
  Biome('tetra', 'Tetra · 4', 'smok', HatchStyle.crystal, Offset(0.2377, 0.4634), Rect.fromLTRB(0.0, 0.1866, 0.5109, 0.6413), OT.highlight, Duration(hours: 2)),
  Biome('triomi', 'Triomi · 3', 'lumi', HatchStyle.blossom, Offset(0.4329, 0.6474), Rect.fromLTRB(0.1349, 0.4403, 0.7302, 0.8145), OT.magic, Duration(minutes: 30)),
  Biome('deca', 'Deca · 10', 'lis', HatchStyle.sun, Offset(0.7504, 0.4167), Rect.fromLTRB(0.4705, 0.1457, 1.0, 0.5974), OT.reward, Duration(hours: 6)),
];

Biome biomeById(String id) => biomes.firstWhere((b) => b.id == id);

String stateName(int i) =>
    [tr('Zamrożone'), tr('Budzi się'), tr('Rośnie'), tr('Pęka'), tr('Gotowe')][i];

const stateIcons = [Icons.ac_unit_rounded, Icons.wb_twilight_rounded, Icons.trending_up_rounded, Icons.bolt_rounded, Icons.egg_rounded];
const stateColors = [OT.ice, OT.highlight, OT.energy, OT.magic, OT.reward];
