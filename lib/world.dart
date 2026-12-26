import 'package:flutter/material.dart';
import 'i18n.dart';

import 'questions.dart';
import 'state.dart';
import 'themes.dart';
import 'measures.dart';

/// One planet = one level. Each has 5 stations (missions); the 5th is the boss.
class Planet {
  final int id; // 1..10
  final String name, short, about;
  final int table; // main multiplication table (0 = mixed)
  final Color glow;
  final List<String> extras; // extra task kinds for the "Misja" station
  const Planet(this.id, this.name, this.short, this.about, this.table, this.glow, this.extras);
  String get asset => 'assets/img/planet_${id}.webp';
  bool get isTheme => id > 10;
  bool get isLab => id == 19;
  String stationName(int s) => (isLab ? labStationNames : (isTheme ? themeStationNames : stationNames))[s - 1];
  String stationIcon(int s) => (isLab ? labStationIcons : (isTheme ? themeStationIcons : stationIcons))[s - 1];
}

/// Theme planets ("Planety wiedzy"): reading, word problems, measures and Polish
/// around one topic. Las is open from the start; the next one opens after each math planet.
List<Planet> get themePlanets => [
  Planet(19, tr('Laboratorium Miar'), tr('Miary'), tr('Ułamki, litry, kilogramy i metry — z animowanymi doświadczeniami.'), 0, Color(0xFF3FE0C5), []),
  Planet(11, tr('Planeta Las'), tr('Las'), tr('Mrówki i mieszkańcy lasu: czytanie, zadania, zegar i ortografia.'), 0, Color(0xFF5BD67A), []),
  Planet(12, tr('Planeta Łąka'), tr('Łąka'), tr('Pszczoły, motyle i kwiaty: czytanie, zadania, miary i ortografia.'), 0, Color(0xFFFFD84D), []),
  Planet(15, tr('Planeta Halloween'), tr('Halloween'), tr('Dynie, nietoperze i sowy: czytanie, zadania, zegar i ortografia.'), 0, Color(0xFFB45CFF), []),
  Planet(13, tr('Planeta Morze'), tr('Morze'), tr('Bałtyk, foki i bursztyn: czytanie, zadania, miary i ortografia.'), 0, Color(0xFF4DB8FF), []),
  Planet(14, tr('Planeta Zima'), tr('Zima'), tr('Zwierzęta zimą: czytanie, zadania, termometr i ortografia.'), 0, Color(0xFFCFEFFF), []),
  Planet(16, tr('Planeta Święta'), tr('Święta'), tr('Wigilia i polskie tradycje świąteczne: czytanie, zadania i ortografia.'), 0, Color(0xFFFF6B6B), []),
  Planet(17, tr('Planeta Wielkanoc'), tr('Wielkanoc'), tr('Pisanki, święconka i śmigus-dyngus: czytanie, zadania i ortografia.'), 0, Color(0xFF9BE15D), []),
  Planet(18, tr('Planeta Historia'), tr('Historia'), tr('Karty z historii Polski: od Mieszka I do niepodległości.'), 0, Color(0xFFFFD27A), []),
];

String themeEmoji(int id) => {19: '🧪', 11: '🌲', 12: '🐝', 13: '🌊', 14: '❄️', 15: '🎃', 16: '🎄', 17: '🐣', 18: '🏰'}[id] ?? '🪐';

Planet planetById(int id) => id > 10 ? themePlanets.firstWhere((p) => p.id == id) : planets[id - 1];

List<Planet> get planets => [
  Planet(1, tr('Księżyc Dwójek'), tr('Księżyc'), tr('Mnożenie i dzielenie przez 2, podwajanie i dodawanie do 20.'), 2, Color(0xFFDCE3F0),
      ['double', 'add20']),
  Planet(2, tr('Wyspy Dziesiątek'), tr('Wyspy'), tr('Przez 10, dodawanie pełnych dziesiątek i liczenie dziesiątkami.'), 10, Color(0xFF3FD0E6),
      ['tens', 'add100']),
  Planet(3, tr('Złota Planeta Piątek'), tr('Złota'), tr('Przez 5 i zadania z pieniędzmi.'), 5, Color(0xFFFFC928), ['money', 'add100']),
  Planet(4, tr('Czerwona Trójka'), tr('Czerwona'), tr('Przez 3 i odejmowanie do 100.'), 3, Color(0xFFFF7A4D), ['sub100', 'story']),
  Planet(5, tr('Lodowa Czwórka'), tr('Lodowa'), tr('Przez 4: podwój dwa razy. Brakujące liczby.'), 4, Color(0xFF8FD8FF), ['missing', 'double']),
  Planet(6, tr('Pierścienie Szóstki'), tr('Pierścienie'), tr('Przez 6 i zadania z treścią.'), 6, Color(0xFFFFB3C7), ['story', 'sub100']),
  Planet(7, tr('Kryształowa Siódemka'), tr('Kryształowa'), tr('Przez 7 — najtrudniejsza tabliczka!'), 7, Color(0xFFC77DFF), ['missing', 'story']),
  Planet(8, tr('Wulkan Ósemek'), tr('Wulkan'), tr('Przez 8 i działania dwukrokowe.'), 8, Color(0xFFFF8A3D), ['twostep', 'story']),
  Planet(9, tr('Mgławica Dziewiątek'), tr('Mgławica'), tr('Przez 9 i sztuczka z sumą cyfr.'), 9, Color(0xFF7C5CFF), ['twostep', 'missing']),
  Planet(10, tr('Gwiazda Mistrzów'), tr('Gwiazda'), tr('Wszystko razem: wielki finał!'), 0, Color(0xFFFFE066), ['twostep', 'story', 'money']),
];

List<String> get stationNames => [tr('Poznaj'), tr('Ćwicz'), tr('Dziel'), tr('Misja'), tr('Boss')];
const stationIcons = ['📖', '✏️', '➗', '🚀', '👾'];

/// Accuracy needed to pass a station (boss needs more).
int passPercent(int station) => station == 5 ? 80 : 60;

/// Mistakes a boss of [n] questions forgives (it needs 80 %).
int bossHearts(int n) {
  var bad = 0;
  while (((n - bad - 1) * 100 / n).round() >= passPercent(5)) {
    bad++;
  }
  return bad;
}

int starsFor(int acc) => acc >= 90 ? 3 : (acc >= 75 ? 2 : 1);

/// Lumi's evolution stage (0 egg … 5 cosmic) from the number of finished planets.
int petStage(int planetsDone) => [0, 1, 2, 2, 3, 3, 4, 4, 4, 5, 5][planetsDone.clamp(0, 10)];
List<String> get petNames => [tr('Jajko'), tr('Maluszek'), tr('Bobas'), tr('Mały odkrywca'), tr('Nastolatek'), tr('Kosmiczna forma')];
const petNext = [1, 2, 4, 6, 9, 10]; // planets needed for the next stage
String petAsset(int stage, [String? kind]) {
  final k = kind ?? app.petKind;
  return k == 'lumi' ? 'assets/img/pet_${stage}.webp' : 'assets/img/pet_${k}_${stage}.webp';
}

/// Creatures the child can choose from. Progress (evolution) is shared — only the look changes.
class Species {
  final String id, type, about;
  final Color color;
  const Species(this.id, this.type, this.about, this.color);
}

List<Species> get species => [
  Species('lumi', tr('Gwiezdny stworek'), tr('Puchaty przybysz z gwiazd z czułkami.'), Color(0xFF9B7BFF)),
  Species('kot', tr('Księżycowy kotek'), tr('Mruczy do księżyca, a z ogona sypie gwiazdki.'), Color(0xFFFF9EB0)),
  Species('smok', tr('Kryształowy smok'), tr('Ma kryształowe różki, a kiedyś rozwinie wielkie skrzydła.'), Color(0xFF4FD1B8)),
  Species('lis', tr('Słoneczny lis'), tr('Z każdą planetą rośnie mu nowy świecący ogon.'), Color(0xFFFFA63D)),
];

Species get mySpecies => species.firstWhere((e) => e.id == app.petKind, orElse: () => species.first);

// ---------------------------------------------------------------------------
// Station builder
// ---------------------------------------------------------------------------

/// Tables of the first [n] planets of the journey.
List<int> _tablesUpTo(int n) =>
    [for (final id in AppState.journey.take(n)) if (planetById(id).table > 0) planetById(id).table];

Q _extra(String kind, Planet p) {
  final t = p.table == 0 ? pick(_tablesUpTo(9)) : p.table;
  switch (kind) {
    case 'double':
      return qDouble(2 + rnd(24));
    case 'add20':
      final a = 2 + rnd(12);
      return qAdd(a, 1 + rnd(20 - a));
    case 'tens':
      final a = 1 + rnd(8);
      return qAdd(a * 10, (1 + rnd(9 - a)) * 10);
    case 'add100':
      final a = 10 + rnd(60);
      return qAdd(a, 5 + rnd(95 - a));
    case 'sub100':
      final a = 20 + rnd(80);
      return qSub(a, 3 + rnd(a - 5));
    case 'money':
      return qMoney(t, 2 + rnd(8));
    case 'missing':
      return qMiss(t, 1 + rnd(10));
    case 'twostep':
      return qTwoStep(t, 2 + rnd(8), 1 + rnd(20));
    default:
      return qStory(t, 2 + rnd(9));
  }
}

/// Builds the lesson for planet [p], station [s] (1..5).
Lesson buildStation(Planet p, int s) {
  if (p.isLab) return buildLabStation(s);
  if (p.isTheme) return buildThemeStation(p, s);
  final known = _tablesUpTo(AppState.journey.indexOf(p.id));
  final t = p.table == 0 ? pick(_tablesUpTo(9)) : p.table;
  List<int> ks(int n) => p.table == 0 ? [for (var i = 0; i < n; i++) 1 + rnd(10)] : app.weightedK(t, n);
  int tt() => p.table == 0 ? pick(_tablesUpTo(9)) : t;
  final stages = <Stage>[];
  switch (s) {
    case 1:
      final k = ks(12);
      stages.add(Stage(tr('Poznaj: przez {0}', [p.table == 0 ? 'wszystko' : t]), [for (final x in k) qMul(tt(), x)],
          introTable: p.table == 0 ? 0 : t, tip: p.table == 0 ? tr('Wielki finał: wszystkie tabliczki razem!') : null));
    case 2:
      final k = ks(12);
      stages.add(Stage(tr('Ćwicz'), [for (var i = 0; i < k.length; i++) i % 3 == 2 ? qMiss(tt(), k[i]) : qMul(tt(), k[i])]));
    case 3:
      final k = ks(10);
      final qs = [for (final x in k) qDiv(tt(), x)];
      if (known.isNotEmpty) {
        for (var i = 0; i < 2; i++) {
          qs.add(qDiv(pick(known), 1 + rnd(10)));
        }
      }
      stages.add(Stage(tr('Dziel'), shuffled(qs),
          tip: tr('Dzielenie to mnożenie od tyłu: jeśli {0} × 4 = {1}, to {2} : {3} = 4.', [t, t * 4, t * 4, t])));
    case 4:
      final qs = <Q>[for (var i = 0; i < 8; i++) _extra(p.extras[i % p.extras.length], p)];
      qs.add(qStory(tt(), 2 + rnd(9)));
      qs.add(qStory(tt(), 2 + rnd(9)));
      stages.add(Stage(tr('Misja'), shuffled(qs), tip: p.about));
    default:
      final qs = <Q>[
        for (final x in ks(6)) qMul(tt(), x),
        for (final x in ks(4)) qDiv(tt(), x),
        _extra(p.extras.first, p),
        _extra(p.extras.last, p),
        qStory(tt(), 2 + rnd(9)),
      ];
      if (known.isNotEmpty) {
        final a = pick(known);
        qs.add(qMul(a, 1 + rnd(10)));
        qs.add(qDiv(pick(known), 1 + rnd(10)));
      }
      stages.add(Stage(tr('Boss planety'), shuffled(qs),
          tip: tr('Boss! Potrzebujesz co najmniej 80% dobrych odpowiedzi, żeby polecieć na następną planetę.')));
  }
  return Lesson(stages, planet: p.id, station: s);
}
