import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tabliczka/lost_worlds/home_screen.dart';
import 'package:tabliczka/lost_worlds/incubation.dart';
import 'package:tabliczka/lost_worlds/journey.dart';
import 'package:tabliczka/lost_worlds/worlds.dart';
import 'package:tabliczka/state.dart';
import 'package:tabliczka/world.dart';

void rescue(int id) {
  for (var s = 1; s <= 5; s++) {
    app.completeStation(id, s, 100, pass: passPercent(s), newStars: 3);
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    app.reset();
  });

  test('the map follows the tables from 2 to 10 and matches the lessons', () {
    expect([for (final w in worlds) w.id], AppState.journey);
    for (final w in worlds) {
      expect(w.planet.table, w.number);
    }
  });

  test('planets open one after another, side worlds after their planet', () {
    for (var i = 0; i < worlds.length; i++) {
      expect(app.currentPlanet, worlds[i].id);
      for (var j = 0; j < worlds.length; j++) {
        expect(app.planetUnlocked(worlds[j].id), j <= i);
      }
      rescue(worlds[i].id);
    }
    expect(app.planetsDone, 10);
    expect(themePlanets.every((p) => app.planetUnlocked(p.id)), isTrue);
  });

  test('missions only use tables the child has already met', () {
    for (var i = 0; i < 9; i++) {
      final met = [for (final w in worlds.take(i + 1)) w.number];
      for (final s in [1, 2, 3, 5]) {
        for (final q in buildStation(worlds[i].planet, s).stages.expand((x) => x.qs)) {
          final m = RegExp(r'^(\d+)x\d+$').firstMatch(q.key);
          if (m != null) expect(met, contains(int.parse(m.group(1)!)), reason: '${worlds[i].name} $s ${q.key}');
        }
      }
    }
  });

  test('hearts are exactly the mistakes the boss forgives', () {
    for (final n in [13, 15]) {
      final h = bossHearts(n);
      expect(((n - h) * 100 / n).round() >= passPercent(5), isTrue);
      expect(((n - h - 1) * 100 / n).round() >= passPercent(5), isFalse);
    }
  });

  test('a rescued planet brings its egg home once', () {
    final s = HomeStore(clock: () => 1000);
    syncEggs(s);
    expect(s.eggs, isEmpty);
    rescue(1);
    syncEggs(s);
    syncEggs(s);
    expect([for (final e in s.eggs) e.planet], ['star']);
    expect(s.of('star')!.state(s.now), EggState.frozen);
  });

  test('Orion grows with the rescued planets', () {
    expect([0, 1, 2, 4, 5, 8, 9, 10].map(orionStageAt), [0, 0, 1, 1, 2, 2, 3, 3]);
  });
}
