import 'dart:ui';

import '../i18n.dart';
import '../state.dart';
import '../world.dart';

/// A planet of the main journey as the child sees it. Lessons, stars and unlocking come from the
/// planet with the same [id] in world.dart and state.dart.
class World {
  final int id, number; // number = the times table; 0 for the Golden Kingdom
  final String name;
  final double hue; // turn of the planet picture's colour, in degrees
  final Offset? spot; // place in the Universe picture
  const World(this.id, this.number, this.name, this.hue, [this.spot]);

  String get title => number == 0 ? name : '$name · $number';
  Planet get planet => planetById(id);
  int get passed => [for (var s = 1; s <= 5; s++) if (app.passed(id, s)) s].length;

  /// The next mission; null when the planet is rescued.
  int? get next => [for (var s = 1; s <= 5; s++) if (!app.passed(id, s)) s].firstOrNull;
}

/// From the bottom of the map to the top, in the order of [AppState.journey].
const _numbered = [
  World(1, 2, 'Duomi', -32, Offset(.245, .831)),
  World(4, 3, 'Triomi', 12, Offset(.398, .775)),
  World(5, 4, 'Tetra', 0, Offset(.540, .705)),
  World(3, 5, 'Penta', 45, Offset(.377, .641)),
  World(6, 6, 'Hexa', 100, Offset(.243, .585)),
  World(7, 7, 'Septa', -12, Offset(.198, .522)),
  World(8, 8, 'Octa', -62, Offset(.251, .462)),
  World(9, 9, 'Nona', -20, Offset(.347, .406)),
  World(2, 10, 'Deca', 25, Offset(.496, .355)),
];
World get goldenKingdom => World(10, 0, tr('Złote Królestwo'), 145);
List<World> get worlds => [..._numbered, goldenKingdom];
World worldOf(int id) => worlds.firstWhere((w) => w.id == id);
World get currentWorld => worldOf(app.currentPlanet);
World worldBefore(World w) => worlds[worlds.indexWhere((x) => x.id == w.id) - 1];
