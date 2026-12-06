import 'package:flutter/material.dart';

import 'questions.dart';
import 'state.dart';
import 'themes.dart';

/// One planet = one level. Each has 5 stations (missions); the 5th is the boss.
class Planet {
  final int id; // 1..10
  final String name, short, about;
  final int table; // main multiplication table (0 = mixed)
  final Color glow;
  final List<String> extras; // extra task kinds for the "Misja" station
  const Planet(this.id, this.name, this.short, this.about, this.table, this.glow, this.extras);
  String get asset => 'assets/img/planet_$id.webp';
  bool get isTheme => id > 10;
  String stationName(int s) => (isTheme ? themeStationNames : stationNames)[s - 1];
  String stationIcon(int s) => (isTheme ? themeStationIcons : stationIcons)[s - 1];
}

/// Theme planets ("Planety wiedzy"): reading, word problems, measures and Polish
/// around one topic. Las is open from the start; the next one opens after each math planet.
const themePlanets = [
  Planet(11, 'Planeta Las', 'Las', 'Mrówki i mieszkańcy lasu: czytanie, zadania, zegar i ortografia.', 0, Color(0xFF5BD67A), []),
  Planet(12, 'Planeta Łąka', 'Łąka', 'Pszczoły, motyle i kwiaty: czytanie, zadania, miary i ortografia.', 0, Color(0xFFFFD84D), []),
  Planet(15, 'Planeta Halloween', 'Halloween', 'Dynie, nietoperze i sowy: czytanie, zadania, zegar i ortografia.', 0, Color(0xFFB45CFF), []),
  Planet(13, 'Planeta Morze', 'Morze', 'Bałtyk, foki i bursztyn: czytanie, zadania, miary i ortografia.', 0, Color(0xFF4DB8FF), []),
  Planet(14, 'Planeta Zima', 'Zima', 'Zwierzęta zimą: czytanie, zadania, termometr i ortografia.', 0, Color(0xFFCFEFFF), []),
  Planet(16, 'Planeta Święta', 'Święta', 'Wigilia i polskie tradycje świąteczne: czytanie, zadania i ortografia.', 0, Color(0xFFFF6B6B), []),
  Planet(17, 'Planeta Wielkanoc', 'Wielkanoc', 'Pisanki, święconka i śmigus-dyngus: czytanie, zadania i ortografia.', 0, Color(0xFF9BE15D), []),
  Planet(18, 'Planeta Historia', 'Historia', 'Karty z historii Polski: od Mieszka I do niepodległości.', 0, Color(0xFFFFD27A), []),
];

String themeEmoji(int id) => const {11: '🌲', 12: '🐝', 13: '🌊', 14: '❄️', 15: '🎃', 16: '🎄', 17: '🐣', 18: '🏰'}[id] ?? '🪐';

Planet planetById(int id) => id > 10 ? themePlanets.firstWhere((p) => p.id == id) : planets[id - 1];

const planets = [
  Planet(1, 'Księżyc Dwójek', 'Księżyc', 'Mnożenie i dzielenie przez 2, podwajanie i dodawanie do 20.', 2, Color(0xFFDCE3F0),
      ['double', 'add20']),
  Planet(2, 'Wyspy Dziesiątek', 'Wyspy', 'Przez 10, dodawanie pełnych dziesiątek i liczenie dziesiątkami.', 10, Color(0xFF3FD0E6),
      ['tens', 'add100']),
  Planet(3, 'Złota Planeta Piątek', 'Złota', 'Przez 5 i zadania z pieniędzmi.', 5, Color(0xFFFFC928), ['money', 'add100']),
  Planet(4, 'Czerwona Trójka', 'Czerwona', 'Przez 3 i odejmowanie do 100.', 3, Color(0xFFFF7A4D), ['sub100', 'story']),
  Planet(5, 'Lodowa Czwórka', 'Lodowa', 'Przez 4: podwój dwa razy. Brakujące liczby.', 4, Color(0xFF8FD8FF), ['missing', 'double']),
  Planet(6, 'Pierścienie Szóstki', 'Pierścienie', 'Przez 6 i zadania z treścią.', 6, Color(0xFFFFB3C7), ['story', 'sub100']),
  Planet(7, 'Kryształowa Siódemka', 'Kryształowa', 'Przez 7 — najtrudniejsza tabliczka!', 7, Color(0xFFC77DFF), ['missing', 'story']),
  Planet(8, 'Wulkan Ósemek', 'Wulkan', 'Przez 8 i działania dwukrokowe.', 8, Color(0xFFFF8A3D), ['twostep', 'story']),
  Planet(9, 'Mgławica Dziewiątek', 'Mgławica', 'Przez 9 i sztuczka z sumą cyfr.', 9, Color(0xFF7C5CFF), ['twostep', 'missing']),
  Planet(10, 'Gwiazda Mistrzów', 'Gwiazda', 'Wszystko razem: wielki finał!', 0, Color(0xFFFFE066), ['twostep', 'story', 'money']),
];

const stationNames = ['Poznaj', 'Ćwicz', 'Dziel', 'Misja', 'Boss'];
const stationIcons = ['📖', '✏️', '➗', '🚀', '👾'];

/// Accuracy needed to pass a station (boss needs more).
int passPercent(int station) => station == 5 ? 80 : 60;

int starsFor(int acc) => acc >= 90 ? 3 : (acc >= 75 ? 2 : 1);

/// Lumi's evolution stage (0 egg … 5 cosmic) from the number of finished planets.
int petStage(int planetsDone) => const [0, 1, 2, 2, 3, 3, 4, 4, 4, 5, 5][planetsDone.clamp(0, 10)];
const petNames = ['Jajko', 'Maluszek', 'Bobas', 'Mały odkrywca', 'Nastolatek', 'Kosmiczna forma'];
const petNext = [1, 2, 4, 6, 9, 10]; // planets needed for the next stage
String petAsset(int stage, [String? kind]) {
  final k = kind ?? app.petKind;
  return k == 'lumi' ? 'assets/img/pet_$stage.webp' : 'assets/img/pet_${k}_$stage.webp';
}

/// Creatures the child can choose from. Progress (evolution) is shared — only the look changes.
class Species {
  final String id, type, about;
  final Color color;
  const Species(this.id, this.type, this.about, this.color);
}

const species = [
  Species('lumi', 'Gwiezdny stworek', 'Puchaty przybysz z gwiazd z czułkami.', Color(0xFF9B7BFF)),
  Species('kot', 'Księżycowy kotek', 'Mruczy do księżyca, a z ogona sypie gwiazdki.', Color(0xFFFF9EB0)),
  Species('smok', 'Kryształowy smok', 'Ma kryształowe różki, a kiedyś rozwinie wielkie skrzydła.', Color(0xFF4FD1B8)),
  Species('lis', 'Słoneczny lis', 'Z każdą planetą rośnie mu nowy świecący ogon.', Color(0xFFFFA63D)),
];

Species get mySpecies => species.firstWhere((e) => e.id == app.petKind, orElse: () => species.first);

// ---------------------------------------------------------------------------
// Station builder
// ---------------------------------------------------------------------------

List<int> _tablesUpTo(int planetId) =>
    [for (final p in planets) if (p.id <= planetId && p.table > 0) p.table];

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
  if (p.isTheme) return buildThemeStation(p, s);
  final known = _tablesUpTo(p.id - 1);
  final t = p.table == 0 ? pick(_tablesUpTo(9)) : p.table;
  List<int> ks(int n) => p.table == 0 ? [for (var i = 0; i < n; i++) 1 + rnd(10)] : app.weightedK(t, n);
  int tt() => p.table == 0 ? pick(_tablesUpTo(9)) : t;
  final stages = <Stage>[];
  switch (s) {
    case 1:
      final k = ks(12);
      stages.add(Stage('Poznaj: przez ${p.table == 0 ? 'wszystko' : t}', [for (final x in k) qMul(tt(), x)],
          introTable: p.table == 0 ? 0 : t, tip: p.table == 0 ? 'Wielki finał: wszystkie tabliczki razem!' : null));
    case 2:
      final k = ks(12);
      stages.add(Stage('Ćwicz', [for (var i = 0; i < k.length; i++) i % 3 == 2 ? qMiss(tt(), k[i]) : qMul(tt(), k[i])]));
    case 3:
      final k = ks(10);
      final qs = [for (final x in k) qDiv(tt(), x)];
      if (known.isNotEmpty) {
        for (var i = 0; i < 2; i++) {
          qs.add(qDiv(pick(known), 1 + rnd(10)));
        }
      }
      stages.add(Stage('Dziel', shuffled(qs),
          tip: 'Dzielenie to mnożenie od tyłu: jeśli $t × 4 = ${t * 4}, to ${t * 4} : $t = 4.'));
    case 4:
      final qs = <Q>[for (var i = 0; i < 8; i++) _extra(p.extras[i % p.extras.length], p)];
      qs.add(qStory(tt(), 2 + rnd(9)));
      qs.add(qStory(tt(), 2 + rnd(9)));
      stages.add(Stage('Misja', shuffled(qs), tip: p.about));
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
      stages.add(Stage('Boss planety', shuffled(qs),
          tip: 'Boss! Potrzebujesz co najmniej 80% dobrych odpowiedzi, żeby polecieć na następną planetę.'));
  }
  return Lesson(stages, planet: p.id, station: s);
}
