import 'package:flutter/material.dart';

import '../i18n.dart';
import 'tokens.dart';

/// How a creature leaves its egg: every planet has its own material and rhythm.
enum HatchStyle { crystal, sun, blossom }

/// A biome of the Home planet with its egg and creature. Positions are fractions of the Home picture.
class Biome {
  final String id, sound;
  final int world; // planet id whose rescue brings this egg
  final HatchStyle style;
  final Offset egg; // where the egg touches the ground
  final Color light;
  final Duration incubation; // experimental, to be balanced
  const Biome(this.id, this.world, this.sound, this.style, this.egg, this.light, this.incubation);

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
const birthArt = '$_dir/birth.webp', shellArt = '$_dir/shell_front.webp', universeArt = '$_dir/universe.webp', planetArt = '$_dir/planet.webp', pathArt = '$_dir/path.webp', guardianArt = '$_dir/guardian.webp';
const orionBaby = '$_dir/orion_baby.webp', orionYoung = '$_dir/orion_young.webp';

/// Orion grows with the rescued planets: the four stages of the evolution sheet.
class OrionStage {
  final int planets; // rescued planets needed
  final String art, name;
  final double aspect, width; // height / width of the art; width on the Home picture
  const OrionStage(this.planets, this.art, this.name, this.aspect, this.width);
}

List<OrionStage> get orionStages => [
      OrionStage(0, orionBaby, tr('Maluch'), 760 / 725, .27),
      OrionStage(2, orionYoung, tr('Młody odkrywca'), 900 / 860, .30),
      OrionStage(5, '$_dir/orion_grown.webp', tr('Dorosły Orion'), 900 / 719, .28),
      OrionStage(9, '$_dir/orion_galactic.webp', tr('Galaktyczny Orion'), 900 / 1091, .40),
    ];
int orionStageAt(int planetsDone) => orionStages.lastIndexWhere((s) => planetsDone >= s.planets);

/// Orion's faces for the missions.
String orionFace(String mood) => '$_dir/orion_$mood.webp';
const introFilm = '$_dir/birth_of_the_universe.mp4';
const homeAspect = 1960 / 952; // height / width of the Home picture
const homeTop = .15, homeBottom = .72; // where the island starts and ends in the picture
const orionSpot = Offset(.375, .553);

const biomes = [
  Biome('star', 1, 'lumi', HatchStyle.blossom, Offset(.857, .530), OT.magic, Duration(minutes: 30)),
  Biome('sun', 4, 'lis', HatchStyle.sun, Offset(.612, .522), OT.reward, Duration(hours: 2)),
  Biome('crystal', 5, 'smok', HatchStyle.crystal, Offset(.148, .533), OT.highlight, Duration(hours: 6)),
];

/// The egg that waits on a planet, if its creature is already drawn.
Biome? eggOf(int world) => biomes.where((b) => b.world == world).firstOrNull;

Biome biomeById(String id) => biomes.firstWhere((b) => b.id == id);

String stateName(int i) =>
    [tr('Zamrożone'), tr('Budzi się'), tr('Rośnie'), tr('Pęka'), tr('Gotowe')][i];

const stateIcons = [Icons.ac_unit_rounded, Icons.wb_twilight_rounded, Icons.trending_up_rounded, Icons.bolt_rounded, Icons.egg_rounded];
const stateColors = [OT.ice, OT.highlight, OT.energy, OT.magic, OT.reward];
