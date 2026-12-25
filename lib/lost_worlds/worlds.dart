import 'package:flutter/material.dart';

import '../i18n.dart';
import 'tokens.dart';

/// How a creature leaves its egg: every planet has its own material and rhythm.
enum HatchStyle { crystal, sun, blossom }

/// A biome of the Home planet with its egg and creature. Positions are fractions of the Home picture.
class Biome {
  final String id, planet, sound;
  final HatchStyle style;
  final Offset egg; // where the egg touches the ground
  final Color light;
  final Duration incubation; // experimental, to be balanced
  const Biome(this.id, this.planet, this.sound, this.style, this.egg, this.light, this.incubation);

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

// Art cut from the approved screens and from the Orion evolution sheet v3.1 (never redrawn).
const _dir = 'assets/lost_worlds';
const homeArt = '$_dir/home.webp', skyArt = '$_dir/sky.webp', welcomeArt = '$_dir/welcome.webp', storyArt = '$_dir/story.webp';
const birthArt = '$_dir/birth.webp', shellArt = '$_dir/shell_front.webp', universeArt = '$_dir/universe.webp', tetraArt = '$_dir/tetra.webp';
const orionBaby = '$_dir/orion_baby.webp', orionYoung = '$_dir/orion_young.webp';
const introFilm = '$_dir/birth_of_the_universe.mp4';
const homeAspect = 1960 / 952; // height / width of the Home picture
const homeTop = .15, homeBottom = .72; // where the island starts and ends in the picture
const orionSpot = Offset(.375, .553);

const biomes = [
  Biome('tetra', 'Tetra · 4', 'smok', HatchStyle.crystal, Offset(.148, .533), OT.highlight, Duration(hours: 2)),
  Biome('triomi', 'Triomi · 3', 'lumi', HatchStyle.blossom, Offset(.857, .530), OT.magic, Duration(minutes: 30)),
  Biome('deca', 'Deca · 10', 'lis', HatchStyle.sun, Offset(.612, .522), OT.reward, Duration(hours: 6)),
];

Biome biomeById(String id) => biomes.firstWhere((b) => b.id == id);

String stateName(int i) =>
    [tr('Zamrożone'), tr('Budzi się'), tr('Rośnie'), tr('Pęka'), tr('Gotowe')][i];

const stateIcons = [Icons.ac_unit_rounded, Icons.wb_twilight_rounded, Icons.trending_up_rounded, Icons.bolt_rounded, Icons.egg_rounded];
const stateColors = [OT.ice, OT.highlight, OT.energy, OT.magic, OT.reward];
