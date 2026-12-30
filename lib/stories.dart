import 'dart:math';

import 'package:flutter/material.dart';

import 'i18n.dart';
import 'questions.dart';
import 'state.dart';
import 'theme.dart';
import 'visuals.dart';

// ---------------------------------------------------------------------------
// Word problems ("zadania z treścią") built from a math structure + a context,
// plus logic tasks, plus the interactive "?" help that shows a child how to
// turn the words into a math operation.
//
// Methodology (see the OOmi curriculum map, section "Zadania z treścią"):
//  * Each task has ONE math structure, the thing the child must recognise:
//      mul    equal groups joined together            → ×
//      share  a whole split equally into N groups     → : (podział)
//      fit    how many groups of G fit in the whole   → : (mieszczenie)
//      more   "k razy więcej"                         → ×
//      less   "k razy mniej"                          → :
//      plus   groups + some extra (two steps)         → × then +
//      need   how many are still missing              → × then −
//      extra  share, but with a number you must NOT use (zbędne dane)
//      cost   price × quantity                        → ×
//      change money paid − cost (reszta)              → × then −
//      unit   price of 1 from price of several        → : then ×
//      rest   division with remainder (ile zostanie)  → :
//      mulU / shareU  the same in litres, kg, cm, minutes
//  * Every structure is told in several contexts and three sentence orders.
//  * The picture shows the STRUCTURE, never the countable answer.
//  * Harder structures unlock as the child learns more tables.
// ---------------------------------------------------------------------------

class _Ctx {
  final String id;
  final String item; // forms after a number (acc.): 'książkę|książki|książek'
  final String box; // 'półkę|półki|półek'
  final bool intoDo; // true: "do 3 pudełek" (genitive), false: "na 3 półki"
  final String each; // "na każdej półce"
  final String be; // used with "po": "stoi po 4 książki"
  final String itemE, boxE; // emoji; boxE 'shelf' is drawn as a plank
  const _Ctx(this.id, this.item, this.box, this.intoDo, this.each, this.be, this.itemE, this.boxE);

  String items(int n) => '$n ${plt(n, tr(item))}';
  String get itemsG => tr(item).split('|')[2]; // "Ile książek"
  String get itemsPl => tr(item).split('|')[1]; // "książki"
  String get itemsNom => _cap(itemsPl); // "Książki"
  String get boxesG => tr(box).split('|')[2]; // "Ile półek"
  String boxes(int n) => '$n ${plt(n, tr(box))}';
  String into(int n) => intoDo ? tr('do {0} {1}', [n, boxesG]) : tr('na {0}', [boxes(n)]);
  String get eachT => tr(each);
  String get beT => tr(be);
}

const _ctxs = [
  _Ctx('book', 'książkę|książki|książek', 'półkę|półki|półek', false, 'na każdej półce', 'stoi', '📚', 'shelf'),
  _Ctx('egg', 'jajko|jajka|jajek', 'pudełko|pudełka|pudełek', true, 'w każdym pudełku', 'leży', '🥚', '📦'),
  _Ctx('apple', 'jabłko|jabłka|jabłek', 'koszyk|koszyki|koszyków', true, 'w każdym koszyku', 'leży', '🍎', '🧺'),
  _Ctx('cookie', 'ciastko|ciastka|ciastek', 'talerz|talerze|talerzy', false, 'na każdym talerzu', 'leży', '🍪', '🍽️'),
  _Ctx('flower', 'kwiatek|kwiatki|kwiatków', 'wazon|wazony|wazonów', true, 'w każdym wazonie', 'stoi', '🌷', '🏺'),
  _Ctx('sticker', 'naklejkę|naklejki|naklejek', 'stronę|strony|stron', false, 'na każdej stronie', 'jest', '⭐', '📄'),
  _Ctx('crystal', 'kryształ|kryształy|kryształów', 'skrzynię|skrzynie|skrzyń', true, 'w każdej skrzyni', 'leży', '💎', '🧰'),
  _Ctx('seed', 'nasionko|nasionka|nasionek', 'doniczkę|doniczki|doniczek', true, 'w każdej doniczce', 'jest', '🌱', '🪴'),
  _Ctx('crayon', 'kredkę|kredki|kredek', 'pudełko|pudełka|pudełek', true, 'w każdym pudełku', 'jest', '🖍️', '📦'),
];

/// Shop items for money tasks: (id, one item "jeden zeszyt", forms after a number, emoji).
const _shop = [
  ('notebook', 'jeden zeszyt', 'zeszyt|zeszyty|zeszytów', '📓'),
  ('lolly', 'jeden lizak', 'lizak|lizaki|lizaków', '🍭'),
  ('balloon', 'jeden balon', 'balon|balony|balonów', '🎈'),
  ('pencil', 'jeden ołówek', 'ołówek|ołówki|ołówków', '✏️'),
  ('roll', 'jedna bułka', 'bułkę|bułki|bułek', '🥐'),
  ('ticket', 'jeden bilet', 'bilet|bilety|biletów', '🎟️'),
];

/// Measure contexts for mulU / shareU.
const _units = ['water', 'potato', 'ribbon', 'time'];

String _parts(int n) => plt(n, tr('równą część|równe części|równych części'));

String _cap(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

List<String> get _who => [tr('Zosia'), tr('Ola'), tr('Kuba'), tr('Lena'), tr('Maja'), tr('Tymek'), tr('Antek'), tr('Hania'), tr('Staś'), tr('Ida')];
List<String> get _girls => [tr('Zosia'), tr('Ola'), tr('Ania'), tr('Lena'), tr('Maja'), tr('Hania'), tr('Ida')];
List<String> get _boys => [tr('Kuba'), tr('Tymek'), tr('Antek'), tr('Staś')];

final _rand = Random();
T _pk<T>(List<T> a) => a[_rand.nextInt(a.length)];

// ---------------------------------------------------------------------------
// Help data: what the "?" explainer shows for one task.
// ---------------------------------------------------------------------------

/// Rules that map words to an operation. Shown as a cheat sheet in the help.
List<(String, String, String)> get helpRules => [
      (tr('razem, po tyle samo'), '×', tr('łączymy równe grupy')),
      (tr('po równo'), ':', tr('dzielimy na równe części')),
      (tr('ile razy się mieści'), ':', tr('liczymy, ile grup wyjdzie')),
      (tr('razy więcej'), '×', tr('bierzemy tyle samo kilka razy')),
      (tr('razy mniej'), ':', tr('dzielimy na tyle części')),
      (tr('jeszcze, dodatkowo'), '+', tr('dokładamy')),
      (tr('reszta, brakuje, zostanie'), '−', tr('odejmujemy')),
    ];

class StoryHelp {
  final String story;
  final List<String> keys; // key words to highlight in the story
  final String? skip; // a number phrase that is NOT needed (zbędne dane)
  final String think; // what happens, in words
  final String mode; // animation: mul, share, fit, more, less, none
  final String itemE, boxE;
  final int a, b;
  final List<int> rules; // indexes into helpRules
  final String equation; // with "?" instead of the answer
  const StoryHelp({
    required this.story,
    required this.keys,
    this.skip,
    required this.think,
    required this.mode,
    this.itemE = '',
    this.boxE = '',
    this.a = 0,
    this.b = 0,
    required this.rules,
    required this.equation,
  });
}

typedef _T = ({int ans, String txt, String ex, String? vis, StoryHelp help});

/// Kinds a child of this level gets. Level = number of tables already introduced.
List<String> _kindsFor(int level) => [
      'mul', 'mul', 'share', 'share', 'fit', 'fit', 'cost', 'mulU', 'shareU',
      if (level >= 2) ...['more', 'less', 'change'],
      if (level >= 3) ...['plus', 'need', 'extra'],
      if (level >= 4) ...['unit', 'rest'],
    ];

final List<String> _recent = []; // last kind|ctx used, to avoid repeats

/// A word problem using table [t] and factor [k].
Q storyTask(int t, int k, {String? kind}) {
  if (k < 2) k = 2;
  if (t < 2) t = 2;
  final level = app.intro.length;
  for (var tries = 0; tries < 12; tries++) {
    final String kd = kind ?? _pk<String>(_kindsFor(level));
    final c = _pk(_ctxs);
    final v = _rand.nextInt(3);
    final sig = '$kd|${c.id}';
    if (_recent.contains(sig) && tries < 11) continue;
    _recent.add(sig);
    if (_recent.length > 5) _recent.removeAt(0);
    final s = _build(kd, c, t, k, v);
    return Q(key: '${t}x${k}', ans: s.ans, pre: tr('Odpowiedź:'), story: s.txt, expl: s.ex, visual: s.vis, help: s.help);
  }
  throw StateError('unreachable');
}

_T _build(String kind, _Ctx c, int t, int k, int v) {
  final names = (_who..shuffle(_rand)).take(2).toList();
  final n1 = names[0], n2 = names[1];
  StoryHelp h(String txt, List<String> keys, String think, String mode, int a, int b, List<int> rules, String eq, {String? skip}) =>
      StoryHelp(story: txt, keys: keys, skip: skip, think: think, mode: mode, itemE: c.itemE, boxE: c.boxE, a: a, b: b, rules: rules, equation: eq);

  switch (kind) {
    case 'share':
      final n = t * k;
      final txt = [
        tr('{0} ma {1}. Chce je rozłożyć po równo {2}. Ile {3} będzie {4}?', [n1, c.items(n), c.into(t), c.itemsG, c.eachT]),
        tr('{0} trzeba rozłożyć po równo {1}. Ile {2} będzie {3}?', [_cap(c.items(n)), c.into(t), c.itemsG, c.eachT]),
        tr('Ile {0} będzie {1}, jeśli {2} rozłoży {3} po równo {4}?', [c.itemsG, c.eachT, n1, c.items(n), c.into(t)]),
      ][v];
      return (
        ans: k,
        txt: txt,
        ex: tr('Dzielimy całość na {0} {1} → {2} : {3} = {4}, bo {5} × {6} = {7}.', [t, _parts(t), n, t, k, t, k, n]),
        vis: 'story:share:${c.id}:$n:$t',
        help: h(txt, [tr('po równo'), c.eachT], tr('Mamy jedną dużą kupkę ({0}) i rozkładamy ją po równo na {1} części. Po jednym do każdej, aż się skończą.', [n, t]),
            'share', n, t, [1], '$n : $t = ?'),
      );
    case 'fit':
      final n = t * k;
      final txt = [
        tr('{0} ma {1}. {2} mieści się po {3}. Ile {4} zapełni?', [n1, c.items(n), _cap(c.eachT), c.items(t), c.boxesG]),
        tr('Ile {0} potrzeba na {1}, jeśli {2} mieści się po {3}?', [c.boxesG, c.items(n), c.eachT, c.items(t)]),
        tr('{0} układa {1}, po {2} {3}. Ile {4} zapełni?', [n1, c.items(n), c.items(t), c.eachT, c.boxesG]),
      ][v];
      return (
        ans: k,
        txt: txt,
        ex: tr('Sprawdzamy, ile razy {0} mieści się w {1} → {2} : {3} = {4}, bo {5} × {6} = {7}.', [t, n, n, t, k, k, t, n]),
        vis: 'story:fit:${c.id}:$n:$t',
        help: h(txt, [tr('mieści się po'), tr('po {0}', [t]), tr('Ile {0}', [c.boxesG])],
            tr('Z kupki ({0}) zabieramy grupy po {1}. Szukamy, ile takich grup wyjdzie.', [n, t]), 'fit', n, t, [2], '$n : $t = ?'),
      );
    case 'more':
      final a = k, m = t <= 5 ? t : 2 + _rand.nextInt(4);
      final txt = [
        tr('{0} ma {1}. {2} ma {3} razy więcej. Ile {4} ma {5}?', [n1, c.items(a), n2, m, c.itemsG, n2]),
        tr('{0} ma {1}, a {2} – {3} razy tyle. Ile {4} ma {5}?', [n1, c.items(a), n2, m, c.itemsG, n2]),
        tr('Ile {0} ma {1}, jeśli ma {2} razy więcej niż {3}, a {4} ma {5}?', [c.itemsG, n2, m, n1, n1, c.items(a)]),
      ][v];
      return (
        ans: a * m,
        txt: txt,
        ex: tr('„{0} razy więcej” to {1} razy po {2} → {3} × {4} = {5}.', [m, m, a, m, a, a * m]),
        vis: 'story:more:${c.id}:$a:$m',
        help: h(txt, [tr('razy więcej'), tr('razy tyle')], tr('{0} ma jedną kupkę. {1} ma takich kupek aż {2}.', [n1, n2, m]), 'more', a, m, [3], '$m × $a = ?'),
      );
    case 'less':
      final m = t <= 5 ? t : 2 + _rand.nextInt(4), n = m * k;
      final txt = [
        tr('{0} ma {1}. {2} ma {3} razy mniej. Ile {4} ma {5}?', [n1, c.items(n), n2, m, c.itemsG, n2]),
        tr('{0} ma {1}, a {2} – {3} razy mniej. Ile {4} ma {5}?', [n1, c.items(n), n2, m, c.itemsG, n2]),
        tr('Ile {0} ma {1}, jeśli ma {2} razy mniej niż {3}, a {4} ma {5}?', [c.itemsG, n2, m, n1, n1, c.items(n)]),
      ][v];
      return (
        ans: k,
        txt: txt,
        ex: tr('„{0} razy mniej” to dzielenie na {1} {2} → {3} : {4} = {5}.', [m, m, _parts(m), n, m, k]),
        vis: 'story:less:${c.id}:$n:$m',
        help: h(txt, [tr('razy mniej')], tr('Kupkę, którą ma {0}, dzielimy na {1} {2}. {3} ma tylko jedną taką część.', [n1, m, _parts(m), n2]), 'less', n, m, [4], '$n : $m = ?'),
      );
    case 'plus':
      final e = 1 + _rand.nextInt(9);
      final txt = [
        tr('{0} ma {1}. {2} {3} po {4}. Poza tym {5} ma jeszcze {6} osobno. Ile {7} ma razem?', [n1, c.boxes(t), _cap(c.eachT), c.beT, c.items(k), n1, c.items(e), c.itemsG]),
        tr('{0} {1} po {2}, a {3} ma jeszcze {4}. Ile {5} ma razem, jeśli ma {6}?', [_cap(c.eachT), c.beT, c.items(k), n1, c.items(e), c.itemsG, c.boxes(t)]),
        tr('Ile {0} ma {1}? Ma {2}, {3} {4} po {5}, i jeszcze {6} osobno.', [c.itemsG, n1, c.boxes(t), c.eachT, c.beT, c.items(k), c.items(e)]),
      ][v];
      return (
        ans: t * k + e,
        txt: txt,
        ex: tr('Najpierw grupy: {0} × {1} = {2}. Potem dodajemy resztę: {3} + {4} = {5}.', [t, k, t * k, t * k, e, t * k + e]),
        vis: 'story:mul:${c.id}:$t:$k',
        help: h(txt, [tr('po {0}', [k]), tr('jeszcze'), tr('razem')],
            tr('Dwa kroki. Najpierw łączymy {0} {1} po {2}. Potem dokładamy {3} osobno.', [t, plt(t, tr('równą grupę|równe grupy|równych grup')), k, e]), 'mul', t, k, [0, 5], '$t × $k + $e = ?'),
      );
    case 'need':
      final total = t * k, have = max(1, total - 1 - _rand.nextInt(min(9, total - 1)));
      final txt = [
        tr('{0} ma {1} i chce, żeby {2} było po {3}. Na razie ma {4}. Ile {5} jeszcze brakuje?', [n1, c.boxes(t), c.eachT, c.items(k), c.items(have), c.itemsG]),
        tr('{0} ma być po {1}. {2} ma {3} i {4}. Ile {5} jeszcze brakuje?', [_cap(c.eachT), c.items(k), n1, c.boxes(t), c.items(have), c.itemsG]),
        tr('Ile {0} brakuje? {1} ma {2}, chce mieć {3} po {4}, a ma dopiero {5}.', [c.itemsG, n1, c.boxes(t), c.eachT, c.items(k), c.items(have)]),
      ][v];
      return (
        ans: total - have,
        txt: txt,
        ex: tr('Potrzeba {0} × {1} = {2}. Jest {3}, więc brakuje {4} − {5} = {6}.', [t, k, total, have, total, have, total - have]),
        vis: 'story:mul:${c.id}:$t:$k',
        help: h(txt, [tr('po {0}', [k]), tr('brakuje')],
            tr('Dwa kroki. Najpierw liczymy, ile ma być razem: {0} {1} po {2}. Potem odejmujemy to, co już jest ({3}).', [t, plt(t, tr('grupa|grupy|grup')), k, have]), 'mul', t, k, [0, 6],
            '$t × $k − $have = ?'),
      );
    case 'extra':
      final n = t * k;
      final o = _pk(_ctxs.where((x) => x.id != c.id && x.itemE != c.itemE).toList());
      final x = 2 + _rand.nextInt(15);
      final skip = o.items(x);
      final txt = [
        tr('{0} ma {1} i {2}. {3} rozkłada po równo {4}. Ile {5} będzie {6}?', [n1, c.items(n), skip, c.itemsNom, c.into(t), c.itemsG, c.eachT]),
        tr('Na stole leży {0} i {1}. {2} trzeba rozłożyć po równo {3}. Ile {4} będzie {5}?', [c.items(n), skip, c.itemsNom, c.into(t), c.itemsG, c.eachT]),
        tr('{0} ma {1}, {2} i {3}. {4} dzieli po równo {5}. Ile {6} będzie {7}?', [n1, c.boxes(t), c.items(n), skip, c.itemsNom, c.into(t), c.itemsG, c.eachT]),
      ][v];
      return (
        ans: k,
        txt: txt,
        ex: tr('Uwaga, jedna liczba jest niepotrzebna! Liczymy tylko {0}: {1} : {2} = {3}.', [c.itemsPl, n, t, k]),
        vis: 'story:share:${c.id}:$n:$t',
        help: h(txt, [tr('po równo'), c.eachT],
            tr('Pytanie jest tylko o {0}. {1} są tu niepotrzebne, pomijamy je. {2} rozkładamy po równo na {3} części.', [c.itemsPl, _cap(o.itemsPl), c.itemsNom, t]),
            'share', n, t, [1], '$n : $t = ?', skip: skip),
      );
    case 'cost':
    case 'change':
    case 'unit':
      return _money(kind, t, k, v, n1);
    case 'rest':
      final r = 1 + _rand.nextInt(max(1, t - 1)), n = t * k + r;
      final askRest = _rand.nextBool();
      final txt = askRest
          ? tr('{0} ma {1}. {2} mieści się po {3}. {0} zapełnia, ile się da. Ile {4} zostanie?', [n1, c.items(n), _cap(c.eachT), c.items(t), c.itemsG])
          : tr('{0} ma {1}. {2} mieści się po {3}. Ile {4} {0} zapełni do pełna?', [n1, c.items(n), _cap(c.eachT), c.items(t), c.boxesG]);
      return (
        ans: askRest ? r : k,
        txt: txt,
        ex: tr('{0} : {1} = {2} reszty {3}, bo {4} × {5} = {6}, a {7} − {8} = {9}.', [n, t, k, r, k, t, k * t, n, k * t, r]),
        vis: 'story:fit:${c.id}:$n:$t',
        help: h(txt, [tr('mieści się po'), if (askRest) tr('zostanie') else tr('do pełna')],
            tr('Zabieramy grupy po {0}, dopóki się da. Pełne grupy to wynik dzielenia, a to, co nie wystarczy na całą grupę, to reszta.', [t]),
            'fit', n, t, [2, 6], askRest ? '$n : $t = … ${tr('reszty')} ?' : '$n : $t = ? ${tr('reszty')} …'),
      );
    case 'mulU':
      return _measure(true, t, k);
    case 'shareU':
      return _measure(false, t, k);
    default: // mul
      final txt = [
        tr('{0} ma {1}. {2} {3} po {4}. Ile {5} jest razem?', [n1, c.boxes(t), _cap(c.eachT), c.beT, c.items(k), c.itemsG]),
        tr('{0} rozkłada {1} {2}, po {3} {4}. Ile {5} jest razem?', [n1, c.itemsPl, c.into(t), k, c.eachT, c.itemsG]),
        tr('Ile {0} jest razem, jeśli {1} ma {2}, a {3} {4} po {5}?', [c.itemsG, n1, c.boxes(t), c.eachT, c.beT, c.items(k)]),
      ][v];
      return (
        ans: t * k,
        txt: txt,
        ex: tr('Łączymy {0} {1} po {2} → {3} × {4} = {5}.', [t, plt(t, tr('równą grupę|równe grupy|równych grup')), k, t, k, t * k]),
        vis: 'story:mul:${c.id}:$t:$k',
        help: h(txt, [tr('po {0}', [k]), c.eachT, tr('razem')], tr('Mamy {0} {1} i w każdej jest tyle samo ({2}). Łączymy je w jedną kupkę.', [t, plt(t, tr('grupę|grupy|grup')), k]), 'mul', t, k,
            [0], '$t × $k = ?'),
      );
  }
}

_T _money(String kind, int t, int k, int v, String n1) {
  final s = _pk(_shop);
  final things = '$t ${plt(t, tr(s.$3))}';
  final one = tr(s.$2);
  StoryHelp h(String txt, List<String> keys, String think, List<int> rules, String eq, {String mode = 'mul', int? a, int? b}) =>
      StoryHelp(story: txt, keys: keys, think: think, mode: mode, itemE: s.$4, boxE: 'none', a: a ?? t, b: b ?? k, rules: rules, equation: eq);
  switch (kind) {
    case 'change':
      final total = t * k;
      final pay = [10, 20, 50, 100, 200].firstWhere((p) => p > total);
      final txt = [
        tr('{0} ma {1} zł. Kupuje {2} po {3} zł. Ile reszty dostanie?', [n1, pay, things, k]),
        tr('Kupujesz {0} po {1} zł i płacisz banknotem {2} zł. Ile reszty dostaniesz?', [things, k, pay]),
        tr('Ile reszty z {0} zł dostanie {1}, jeśli kupi {2} po {3} zł?', [pay, n1, things, k]),
      ][v];
      return (
        ans: pay - total,
        txt: txt,
        ex: tr('Zakupy kosztują {0} × {1} = {2} zł. Reszta: {3} − {4} = {5} zł.', [t, k, total, pay, total, pay - total]),
        vis: 'story:mul:${s.$1}:$t:$k:zł',
        help: h(txt, [tr('po {0} zł', [k]), tr('reszty')],
            tr('Dwa kroki. Najpierw liczymy, ile kosztują wszystkie zakupy. Potem odejmujemy to od {0} zł.', [pay]), [0, 6], '$pay − $t × $k = ?'),
      );
    case 'unit':
      final ms = [2, 3, 4, 5, 6, 7, 8, 9].where((x) => x != t).toList();
      final m = ms[_rand.nextInt(ms.length)];
      final txt = tr('{0} {1} {2} zł. Ile trzeba zapłacić za {3} {4}?', [things, plt(t, tr('kosztuje|kosztują|kosztuje')), t * k, m, plt(m, tr(s.$3))]);
      return (
        ans: m * k,
        txt: txt,
        ex: tr('Najpierw cena jednej sztuki: {0} : {1} = {2} zł. Potem {3} × {4} = {5} zł.', [t * k, t, k, m, k, m * k]),
        vis: null,
        help: h(txt, [tr('za {0}', [m])],
            tr('Dwa kroki. Najpierw dzielimy cenę po równo, żeby wiedzieć, ile kosztuje jedna sztuka. Potem bierzemy tę cenę {0} razy.', [m]), [1, 0],
            '${t * k} : $t = ?   ? × $m = ?',
            mode: 'share', a: t * k, b: t),
      );
    default: // cost
      final txt = [
        tr('{0} kosztuje {1} zł. Ile zapłacisz za {2}?', [_cap(one), k, things]),
        tr('{0} kupuje {1} po {2} zł za sztukę. Ile płaci razem?', [n1, things, k]),
        tr('Ile trzeba zapłacić za {0}, jeśli {1} kosztuje {2} zł?', [things, one, k]),
      ][v];
      return (
        ans: t * k,
        txt: txt,
        ex: tr('{0} razy po {1} zł → {2} × {3} = {4} zł.', [t, k, t, k, t * k]),
        vis: 'story:mul:${s.$1}:$t:$k:zł',
        help: h(txt, [tr('po {0} zł', [k]), tr('kosztuje'), tr('razem')],
            tr('Każda sztuka kosztuje tyle samo ({0} zł). Płacimy {1} razy po {2} zł.', [k, t, k]), [0], '$t × $k = ?'),
      );
  }
}

_T _measure(bool mul, int t, int k) {
  final u = _pk(_units);
  final n = t * k;
  late String txt;
  late List<String> keys;
  switch (u) {
    case 'water':
      txt = mul
          ? tr('W jednej beczce jest {0} l wody. Ile litrów wody jest w {1} beczkach?', [k, t])
          : tr('{0} l wody rozlewamy po równo do {1} {2}. Ile litrów będzie w każdej beczce?', [n, t, plt(t, tr('beczki|beczek|beczek'))]);
      keys = mul ? [tr('W jednej'), tr('beczkach')] : [tr('po równo'), tr('w każdej')];
    case 'potato':
      txt = mul
          ? tr('Jeden worek ziemniaków waży {0} kg. Ile kilogramów ziemniaków jest w {1} workach?', [k, t])
          : tr('{0} kg ziemniaków dzielimy po równo do {1} {2}. Ile kilogramów będzie w każdym worku?', [n, t, plt(t, tr('worka|worków|worków'))]);
      keys = mul ? [tr('Jeden worek'), tr('workach')] : [tr('po równo'), tr('w każdym')];
    case 'ribbon':
      txt = mul
          ? tr('Na jedną kokardkę idzie {0} cm wstążki. Ile centymetrów wstążki potrzeba na {1}?', [k, '$t ${plt(t, tr('kokardkę|kokardki|kokardek'))}'])
          : tr('Wstążkę o długości {0} cm tniemy na {1} {2}. Ile centymetrów ma każdy kawałek?', [n, t, plt(t, tr('równy kawałek|równe kawałki|równych kawałków'))]);
      keys = mul ? [tr('Na jedną'), tr('potrzeba na')] : [tr('równ'), tr('każdy kawałek')];
    default: // time
      txt = mul
          ? tr('Jedna runda gry trwa {0} min. Ile minut potrzeba na {1}?', [k, '$t ${plt(t, tr('rundę|rundy|rund'))}'])
          : tr('Mama ma {0} minut i dzieli je po równo na {1} {2}. Ile minut potrwa każda zabawa?', [n, t, plt(t, tr('zabawę|zabawy|zabaw'))]);
      keys = mul ? [tr('Jedna runda'), tr('potrzeba na')] : [tr('po równo'), tr('każda')];
  }
  final unit = {'water': 'l', 'potato': 'kg', 'ribbon': 'cm', 'time': 'min'}[u]!;
  final e = _emojiFor(u);
  final think = mul
      ? tr('Jedna część to {0} {1}. Takich części jest {2}. Łączymy je razem.', [k, unit, t])
      : tr('Całość ({0} {1}) dzielimy po równo na {2} części.', [n, unit, t]);
  final ex = mul
      ? tr('{0} razy po {1} {2} → {3} × {4} = {5} {6}.', [t, k, unit, t, k, n, unit])
      : tr('Dzielimy {0} {1} na {2} {3} → {4} : {5} = {6} {7}.', [n, unit, t, _parts(t), n, t, k, unit]);
  final help = StoryHelp(
      story: txt,
      keys: keys,
      think: think,
      mode: mul ? 'mul' : 'share',
      itemE: e.$1,
      boxE: e.$2,
      a: mul ? t : n,
      b: mul ? k : t,
      rules: [mul ? 0 : 1],
      equation: mul ? '$t × $k = ? $unit' : '$n : $t = ? $unit');
  return (ans: mul ? n : k, txt: txt, ex: ex, vis: 'story:${mul ? 'mul' : 'share'}:$u:${mul ? t : n}:${mul ? k : t}:$unit', help: help);
}

// ---------------------------------------------------------------------------
// Logic tasks: sequences, ordering, balances, combinations, "think of a number".
// ---------------------------------------------------------------------------

Q qLogic({String? kind}) {
  final level = app.intro.length;
  final kinds = ['seq', 'seq', 'order', 'order', 'balance', if (level >= 2) 'combo', if (level >= 3) ...['think', 'seq2']];
  switch (kind ?? _pk(kinds)) {
    case 'order':
      final g = (_girls..shuffle(_rand)).take(3).toList();
      final adj = _pk([
        (tr('wyższa'), tr('najwyższa'), tr('najniższa')),
        (tr('starsza'), tr('najstarsza'), tr('najmłodsza')),
        (tr('szybsza'), tr('najszybsza'), tr('najwolniejsza')),
      ]);
      final s1 = tr('{0} jest {1} od {2}.', [g[0], adj.$1, _gen(g[1])]), s2 = tr('{0} jest {1} od {2}.', [g[1], adj.$1, _gen(g[2])]);
      final top = _rand.nextBool();
      final sentences = level >= 3 && _rand.nextBool() ? '$s2 $s1' : '$s1 $s2';
      final story = tr('{0} Która z nich jest {1}?', [sentences, top ? adj.$2 : adj.$3]);
      final ans = top ? g[0] : g[2];
      final opts = shuffled(g);
      return Q(
        key: 'logic:order',
        ans: opts.indexOf(ans),
        pre: '',
        story: story,
        choices: opts,
        expl: tr('Ustawiamy je w rzędzie: {0} → {1} → {2}. {3} jest {4}.', [g[0], g[1], g[2], ans, top ? adj.$2 : adj.$3]),
        help: StoryHelp(
            story: story,
            keys: [adj.$1, top ? adj.$2 : adj.$3],
            think: tr('Ustaw dziewczynki w rzędzie: na początku ta, która jest {0}. Każde zdanie mówi, kto stoi przed kim.', [adj.$2]),
            mode: 'none',
            rules: const [],
            equation: '? → ? → ?'),
      );
    case 'balance':
      final fr = _pk([('🍎', '🍐'), ('⭐', '🌙'), ('🍪', '🍩'), ('💎', '🪙')]);
      final x = 2 + _rand.nextInt(8), n = 2 + _rand.nextInt(2);
      if (_rand.nextBool()) {
        final story = tr('{0} = {1}. Ile jest warte jedno {2}?', [List.filled(n, fr.$1).join(' + '), n * x, fr.$1]);
        return Q(
          key: 'logic:balance',
          ans: x,
          pre: '${fr.$1} =',
          story: story,
          expl: tr('{0} takie same rzeczy razem dają {1}, więc jedna to {2} : {3} = {4}.', [n, n * x, n * x, n, x]),
          help: StoryHelp(
              story: story,
              keys: const [],
              think: tr('Wszystkie {0} są takie same. Razem dają {1}, więc dzielimy po równo.', [fr.$1, n * x]),
              mode: 'none',
              rules: const [1],
              equation: '${n * x} : $n = ?'),
        );
      }
      final y = 2 + _rand.nextInt(8);
      final story = tr('{0} + {1} = {2}, a {3} = {4}. Ile jest warte {5}?', [fr.$1, fr.$2, x + y, fr.$1, x, fr.$2]);
      return Q(
        key: 'logic:balance',
        ans: y,
        pre: '${fr.$2} =',
        story: story,
        expl: tr('Razem jest {0}, a {1} to {2}. Zostaje {3} − {4} = {5}.', [x + y, fr.$1, x, x + y, x, y]),
        help: StoryHelp(
            story: story,
            keys: const [],
            think: tr('Znamy całość ({0}) i jedną część ({1}). Druga część to to, co zostanie.', [x + y, x]),
            mode: 'none',
            rules: const [6],
            equation: '${x + y} − $x = ?'),
      );
    case 'combo':
      final a = 2 + _rand.nextInt(3), b = 2 + _rand.nextInt(3);
      final story = tr('W lodziarni są {0} {1} lodów i {2} {3} polewy. Ile różnych deserów (jeden smak i jedna polewa) można zrobić?',
          [a, plt(a, tr('smak|smaki|smaków')), b, plt(b, tr('rodzaj|rodzaje|rodzajów'))]);
      return Q(
        key: 'logic:combo',
        ans: a * b,
        pre: tr('Odpowiedź:'),
        story: story,
        expl: tr('Do każdego z {0} smaków pasuje każda z {1} polew → {2} × {3} = {4}.', [a, b, a, b, a * b]),
        help: StoryHelp(
            story: story,
            keys: [tr('różnych'), tr('jeden smak i jedna polewa')],
            think: tr('Weź pierwszy smak i dobierz do niego każdą polewę: to {0} deserów. Tak samo z każdym smakiem.', [b]),
            mode: 'mul',
            itemE: '🍨',
            boxE: 'none',
            a: a,
            b: b,
            rules: const [0],
            equation: '$a × $b = ?'),
      );
    case 'think':
      final boy = _pk(_boys);
      final m = 2 + _rand.nextInt(4), x = 2 + _rand.nextInt(9), e = 1 + _rand.nextInt(9);
      final story = tr('{0} pomyślał liczbę. Pomnożył ją przez {1} i dodał {2}. Wyszło {3}. Jaką liczbę pomyślał?', [boy, m, e, m * x + e]);
      return Q(
        key: 'logic:think',
        ans: x,
        pre: tr('Odpowiedź:'),
        story: story,
        expl: tr('Idziemy od końca: {0} − {1} = {2}, potem {3} : {4} = {5}.', [m * x + e, e, m * x, m * x, m, x]),
        help: StoryHelp(
            story: story,
            keys: [tr('Pomnożył'), tr('dodał'), tr('Wyszło')],
            think: tr('Cofamy się od końca i robimy wszystko odwrotnie: zamiast dodawać, odejmujemy, a zamiast mnożyć, dzielimy.'),
            mode: 'none',
            rules: const [6, 1],
            equation: '( ${m * x + e} − $e ) : $m = ?'),
      );
    case 'seq2': // ×2 or ×3
      final m = _pk([2, 3]), s = 1 + _rand.nextInt(3);
      final terms = [s, s * m, s * m * m, s * m * m * m];
      final story = tr('Jaka liczba będzie następna? {0}, …', [terms.join(', ')]);
      return Q(
        key: 'logic:seq',
        ans: terms.last * m,
        pre: tr('Następna:'),
        story: story,
        expl: tr('Każda liczba jest {0} razy większa od poprzedniej: {1} × {2} = {3}.', [m, terms.last, m, terms.last * m]),
        help: StoryHelp(
            story: story,
            keys: const [],
            think: tr('Tym razem nie dodajemy tyle samo. Sprawdź, ile razy następna liczba jest większa od poprzedniej.'),
            mode: 'none',
            rules: const [3],
            equation: '${terms.last} × ? = ?'),
      );
    default: // seq: + step, later also − step
      final step = 2 + _rand.nextInt(8), a = 1 + _rand.nextInt(20);
      final down = level >= 2 && _rand.nextInt(3) == 0;
      final terms = down ? [for (var i = 0; i < 4; i++) a + step * 5 - i * step] : [for (var i = 0; i < 4; i++) a + i * step];
      final next = down ? terms.last - step : terms.last + step;
      final story = tr('Jaka liczba będzie następna? {0}, …', [terms.join(', ')]);
      return Q(
        key: 'logic:seq',
        ans: next,
        pre: tr('Następna:'),
        story: story,
        expl: tr('Każda kolejna liczba jest o {0} {1}: {2} {3} {4} = {5}.', [step, down ? tr('mniejsza') : tr('większa'), terms.last, down ? '−' : '+', step, next]),
        help: StoryHelp(
            story: story,
            keys: const [],
            think: tr('Sprawdź, o ile zmienia się liczba od jednej do następnej. Czy rośnie, czy maleje?'),
            mode: 'none',
            rules: down ? const [6] : const [5],
            equation: '${terms.last} ${down ? '−' : '+'} ? = ?'),
      );
  }
}

/// Genitive of a girl's name after "od": Ola → Oli, Zosia → Zosi, Ida → Idy, Maja → Mai.
String _gen(String n) {
  if (n.endsWith('ia')) return n.substring(0, n.length - 1);
  if (n.endsWith('ja')) return '${n.substring(0, n.length - 2)}i';
  if (n.endsWith('la') || n.endsWith('ka') || n.endsWith('ga')) return '${n.substring(0, n.length - 1)}i';
  if (n.endsWith('a')) return '${n.substring(0, n.length - 1)}y';
  return n;
}

// ---------------------------------------------------------------------------
// Picture hint above a word problem: the STRUCTURE, never the answer.
// Spec: story:<mode>:<ctx>:<a>:<b>[:unit]
// ---------------------------------------------------------------------------

(String, String) _emojiFor(String id) {
  for (final c in _ctxs) {
    if (c.id == id) return (c.itemE, c.boxE);
  }
  for (final s in _shop) {
    if (s.$1 == id) return (s.$4, 'none');
  }
  return switch (id) {
    'water' => ('💧', '🛢️'),
    'potato' => ('🥔', '🛍️'),
    'ribbon' => ('🎀', 'none'),
    'time' => ('⏱️', 'none'),
    _ => ('⭐', '📦'),
  };
}

Widget storyVisual(String spec) {
  final p = spec.split(':');
  if (p.length < 5) return const SizedBox.shrink();
  final e = _emojiFor(p[2]);
  return StoryHint(mode: p[1], itemE: e.$1, boxE: e.$2, a: int.tryParse(p[3]) ?? 0, b: int.tryParse(p[4]) ?? 0, unit: p.length > 5 ? p[5] : '');
}

Widget _badge(String s, {Color color = C.sky}) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(12)),
      child: Text(s, style: baloo(16, color: Colors.white)),
    );

Widget _holder(String boxE) => switch (boxE) {
      'shelf' => Container(width: 46, height: 9, decoration: BoxDecoration(color: const Color(0xFFB7824E), borderRadius: BorderRadius.circular(4))),
      'none' => const SizedBox(height: 2),
      _ => Text(boxE, style: const TextStyle(fontSize: 34)),
    };

Widget _group(String itemE, String boxE, {String? label, bool empty = false, Color color = C.sky}) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        if (label != null) _badge(label, color: color),
        const SizedBox(height: 2),
        Opacity(opacity: empty ? .35 : 1, child: Text(itemE, style: TextStyle(fontSize: boxE == 'none' ? 28 : 18))),
        _holder(boxE),
      ]),
    );

Widget _pile(String itemE, String label) => Column(mainAxisSize: MainAxisSize.min, children: [
      _badge(label, color: label.startsWith('?') ? C.gem : C.ink),
      const SizedBox(height: 2),
      Text('$itemE$itemE\n$itemE$itemE$itemE', textAlign: TextAlign.center, style: const TextStyle(fontSize: 20, height: 1.0)),
    ]);

Widget _arrow(String caption) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text(caption, style: nunito(13, weight: FontWeight.w700, color: C.muted)),
        Icon(Icons.arrow_forward_rounded, size: 30, color: C.muted),
      ]),
    );

Widget _dots() => Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: Text('…', style: baloo(26, color: C.muted)));

/// Groups in a row; long rows are shortened with "…".
List<Widget> _groups(int count, Widget Function(int i) one) {
  if (count <= 5) return [for (var i = 0; i < count; i++) one(i)];
  return [one(0), one(1), one(2), _dots(), one(count - 1)];
}

Widget _bar(int units, String label, {required double unit, Color color = C.sky}) => Row(mainAxisSize: MainAxisSize.min, children: [
      for (var i = 0; i < units; i++)
        Container(
          width: unit,
          height: 26,
          margin: const EdgeInsets.only(right: 3),
          decoration: BoxDecoration(color: color.withValues(alpha: .85), borderRadius: BorderRadius.circular(7)),
          alignment: Alignment.center,
          child: i == 0 ? Text(label, style: baloo(15, color: Colors.white)) : null,
        ),
    ]);

class StoryHint extends StatefulWidget {
  final String mode, itemE, boxE, unit;
  final int a, b;
  const StoryHint({super.key, required this.mode, required this.itemE, required this.boxE, required this.a, required this.b, this.unit = ''});
  @override
  State<StoryHint> createState() => _StoryHintState();
}

class _StoryHintState extends State<StoryHint> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100))..forward();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Widget _in(int i, int n, Widget child) {
    final start = (i / (n + 1)).clamp(0.0, .8);
    final anim = CurvedAnimation(parent: _c, curve: Interval(start, min(1.0, start + .35), curve: Curves.easeOutCubic));
    return AnimatedBuilder(
      animation: anim,
      builder: (_, ch) => Opacity(opacity: anim.value, child: Transform.translate(offset: Offset(0, 10 * (1 - anim.value)), child: ch)),
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.a, b = widget.b, i = widget.itemE, x = widget.boxE;
    final u = widget.unit.isEmpty ? '' : ' ${widget.unit}';
    late final List<Widget> parts;
    switch (widget.mode) {
      case 'share':
        parts = [
          _pile(i, '$a$u'),
          _arrow(tr('po równo')),
          Row(mainAxisSize: MainAxisSize.min, children: _groups(b, (_) => _group(i, x, label: '?', empty: true, color: C.gem))),
        ];
      case 'fit':
        parts = [
          _pile(i, '$a'),
          _arrow(tr('po {0}', [b])),
          Row(mainAxisSize: MainAxisSize.min, children: [_group(i, x, label: '$b'), _group(i, x, label: '$b'), _dots(), _badge(tr('ile?'), color: C.gem)]),
        ];
      case 'more':
      case 'less':
        final more = widget.mode == 'more';
        final unit = (180 / max(2, b)).clamp(22.0, 46.0);
        return Center(
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Text(i, style: const TextStyle(fontSize: 26)),
            const SizedBox(width: 10),
            Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              _in(0, 3, _bar(more ? 1 : b, '$a', unit: unit)),
              const SizedBox(height: 8),
              _in(1, 3, _bar(more ? b : 1, '?', unit: unit, color: C.gem)),
              const SizedBox(height: 4),
              _in(2, 3, Text(more ? tr('{0} razy tyle', [b]) : tr('{0} razy mniej', [b]), style: nunito(13, weight: FontWeight.w700, color: C.muted))),
            ]),
          ]),
        );
      default: // mul
        parts = [Row(mainAxisSize: MainAxisSize.min, children: _groups(a, (_) => _group(i, x, label: '$b$u'))), _arrow(tr('razem')), _pile(i, '?$u')];
    }
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.end, children: [
        for (var k = 0; k < parts.length; k++) _in(k, parts.length, parts[k]),
      ]),
    );
  }
}

// ---------------------------------------------------------------------------
// The "?" help: picture + "Jak to rozwiązać?" button above a task, and the
// 4-step explainer that opens from it.
// ---------------------------------------------------------------------------

/// Picture and help button shown above a task. Tapping the picture opens the help too.
Widget storyPrompt(BuildContext context, Q q) {
  final help = q.help;
  void open() => showStoryHelp(context, help!);
  return Column(mainAxisSize: MainAxisSize.min, children: [
    if (q.visual != null) GestureDetector(onTap: help == null ? null : open, child: taskVisual(q.visual!)),
    if (help != null) ...[
      const SizedBox(height: 8),
      _HelpPill(onTap: open),
    ],
  ]);
}

class _HelpPill extends StatefulWidget {
  final VoidCallback onTap;
  const _HelpPill({required this.onTap});
  @override
  State<_HelpPill> createState() => _HelpPillState();
}

class _HelpPillState extends State<_HelpPill> {
  bool _down = false;
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTapDown: (_) => setState(() => _down = true),
        onTapCancel: () => setState(() => _down = false),
        onTapUp: (_) => setState(() => _down = false),
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: _down ? .96 : 1,
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOut,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
            decoration: BoxDecoration(
                color: C.gem.withValues(alpha: .12), borderRadius: BorderRadius.circular(20), border: Border.all(color: C.gem.withValues(alpha: .4))),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Container(
                width: 22,
                height: 22,
                alignment: Alignment.center,
                decoration: const BoxDecoration(color: C.gem, shape: BoxShape.circle),
                child: Text('?', style: baloo(16, color: Colors.white)),
              ),
              const SizedBox(width: 8),
              Text(tr('Jak to rozwiązać?'), style: nunito(15, weight: FontWeight.w800, color: C.gemDark)),
            ]),
          ),
        ),
      );
}

void showStoryHelp(BuildContext context, StoryHelp h) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => StoryHelpSheet(h),
  );
}

class StoryHelpSheet extends StatefulWidget {
  final StoryHelp h;
  final int initialStep;
  const StoryHelpSheet(this.h, {super.key, this.initialStep = 0});
  @override
  State<StoryHelpSheet> createState() => _StoryHelpSheetState();
}

class _StoryHelpSheetState extends State<StoryHelpSheet> {
  late int step = widget.initialStep;
  static const _n = 4;

  @override
  Widget build(BuildContext context) {
    final titles = [tr('1. Czytamy uważnie'), tr('2. Co się dzieje?'), tr('3. Jakie działanie?'), tr('4. Zapisujemy')];
    return SafeArea(
      child: Container(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * .85),
        margin: const EdgeInsets.all(10),
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
        decoration: BoxDecoration(color: C.card, borderRadius: BorderRadius.circular(26)),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            for (var i = 0; i < _n; i++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOut,
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: i == step ? 22 : 8,
                height: 8,
                decoration: BoxDecoration(color: i <= step ? C.gem : C.line, borderRadius: BorderRadius.circular(4)),
              ),
          ]),
          const SizedBox(height: 10),
          Text(titles[step], textAlign: TextAlign.center, style: baloo(24)),
          const SizedBox(height: 12),
          Flexible(
            child: SingleChildScrollView(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                switchInCurve: Curves.easeOut,
                transitionBuilder: (ch, a) =>
                    FadeTransition(opacity: a, child: SlideTransition(position: Tween(begin: const Offset(.04, 0), end: Offset.zero).animate(a), child: ch)),
                child: KeyedSubtree(key: ValueKey(step), child: _page(step)),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(children: [
            Expanded(
                child: step > 0
                    ? _navBtn(tr('Wstecz'), () => setState(() => step--), primary: false)
                    : _navBtn(tr('Zamknij'), () => Navigator.pop(context), primary: false)),
            const SizedBox(width: 10),
            Expanded(child: step < _n - 1 ? _navBtn(tr('Dalej'), () => setState(() => step++)) : _navBtn(tr('Liczę sam!'), () => Navigator.pop(context))),
          ]),
        ]),
      ),
    );
  }

  Widget _navBtn(String label, VoidCallback onTap, {bool primary = true}) => GestureDetector(
        onTap: onTap,
        child: Container(
          height: 50,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: primary ? C.gem : C.bg, borderRadius: BorderRadius.circular(16)),
          child: Text(label, style: baloo(20, color: primary ? Colors.white : C.ink)),
        ),
      );

  Widget _page(int s) {
    final h = widget.h;
    switch (s) {
      case 0:
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          _Highlighted(h),
          const SizedBox(height: 12),
          Wrap(spacing: 10, runSpacing: 6, children: [
            _legend(const Color(0xFFFFE08A), tr('liczby')),
            if (h.keys.isNotEmpty) _legend(C.gem.withValues(alpha: .25), tr('ważne słowa')),
            _legend(C.sky.withValues(alpha: .2), tr('pytanie')),
            if (h.skip != null) _legend(C.line, tr('niepotrzebne')),
          ]),
        ]);
      case 1:
        return Column(children: [
          if (h.mode != 'none') ...[Center(child: HelpAnim(h)), const SizedBox(height: 12)],
          Text(h.think, textAlign: TextAlign.center, style: nunito(18, weight: FontWeight.w600)),
        ]);
      case 2:
        final rules = helpRules;
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          for (final r in h.rules) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: C.gem.withValues(alpha: .12), borderRadius: BorderRadius.circular(16)),
              child: Row(children: [
                SizedBox(width: 44, child: Text(rules[r].$2, textAlign: TextAlign.center, style: baloo(46, color: C.gemDark))),
                const SizedBox(width: 10),
                Expanded(
                  child: Text.rich(TextSpan(children: [
                    TextSpan(text: '„${rules[r].$1}”\n', style: nunito(17, weight: FontWeight.w800, color: C.gemDark)),
                    TextSpan(text: rules[r].$3, style: nunito(16)),
                  ])),
                ),
              ]),
            ),
            const SizedBox(height: 8),
          ],
          if (h.rules.isEmpty)
            Text(tr('Tu nie liczymy od razu. Najpierw ustaw wszystko po kolei, krok po kroku.'), textAlign: TextAlign.center, style: nunito(17, weight: FontWeight.w600)),
          const SizedBox(height: 6),
          Text(tr('Ściągawka'), style: nunito(14, weight: FontWeight.w800, color: C.muted)),
          const SizedBox(height: 4),
          for (var i = 0; i < rules.length; i++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Opacity(
                opacity: h.rules.contains(i) ? 1 : .55,
                child: Row(children: [
                  SizedBox(width: 30, child: Text(rules[i].$2, textAlign: TextAlign.center, style: baloo(20, color: h.rules.contains(i) ? C.gemDark : C.muted))),
                  Expanded(child: Text('„${rules[i].$1}” – ${rules[i].$3}', style: nunito(14))),
                ]),
              ),
            ),
        ]);
      default:
        return Column(children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 10),
            decoration: BoxDecoration(color: C.bg, borderRadius: BorderRadius.circular(18)),
            child: FittedBox(fit: BoxFit.scaleDown, child: _Equation(h.equation)),
          ),
          const SizedBox(height: 12),
          Text(tr('Teraz policz sam i wpisz wynik. Dasz radę!'), textAlign: TextAlign.center, style: nunito(18, weight: FontWeight.w700)),
        ]);
    }
  }

  Widget _legend(Color c, String t) => Row(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 16, height: 16, decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(4))),
        const SizedBox(width: 4),
        Text(t, style: nunito(13, weight: FontWeight.w700, color: C.muted)),
      ]);
}

/// The story with numbers, key words, the question and unneeded data marked.
class _Highlighted extends StatelessWidget {
  final StoryHelp h;
  const _Highlighted(this.h);
  @override
  Widget build(BuildContext context) {
    final txt = h.story;
    final low = txt.toLowerCase();
    final base = nunito(20, weight: FontWeight.w600).copyWith(height: 1.5);
    // Question = the sentence that ends with "?".
    var qEnd = txt.lastIndexOf('?'), qStart = -1;
    if (qEnd >= 0) {
      qStart = qEnd;
      while (qStart > 0 && !'.!'.contains(txt[qStart - 1])) {
        qStart--;
      }
      qEnd++;
    }
    bool inQ(int j) => qStart >= 0 && j >= qStart && j < qEnd;
    // Marks per character: 0 plain, 1 number, 2 key word, 3 skip.
    final mark = List.filled(txt.length, 0);
    for (final k in h.keys) {
      if (k.trim().isEmpty) continue;
      var i = low.indexOf(k.toLowerCase());
      while (i >= 0) {
        for (var j = i; j < i + k.length && j < txt.length; j++) {
          mark[j] = 2;
        }
        i = low.indexOf(k.toLowerCase(), i + k.length);
      }
    }
    for (final m in RegExp(r'\d+').allMatches(txt)) {
      for (var j = m.start; j < m.end; j++) {
        mark[j] = 1;
      }
    }
    if (h.skip != null) {
      final i = txt.indexOf(h.skip!);
      if (i >= 0) {
        for (var j = i; j < i + h.skip!.length; j++) {
          mark[j] = 3;
        }
      }
    }
    TextStyle styleAt(int i) {
      var s = base;
      if (inQ(i)) s = s.copyWith(backgroundColor: C.sky.withValues(alpha: .2));
      return switch (mark[i]) {
        1 => s.copyWith(backgroundColor: const Color(0xFFFFE08A), fontWeight: FontWeight.w900),
        2 => s.copyWith(backgroundColor: C.gem.withValues(alpha: .25), color: C.gemDark, fontWeight: FontWeight.w800),
        3 => s.copyWith(backgroundColor: C.line, color: C.muted, decoration: TextDecoration.lineThrough),
        _ => s,
      };
    }

    final spans = <InlineSpan>[];
    var start = 0;
    for (var i = 1; i <= txt.length; i++) {
      if (i == txt.length || mark[i] != mark[start] || inQ(i) != inQ(start)) {
        spans.add(TextSpan(text: txt.substring(start, i), style: styleAt(start)));
        start = i;
      }
    }
    return Text.rich(TextSpan(children: spans));
  }
}

/// Equation with "?" boxes in place of unknown numbers.
class _Equation extends StatelessWidget {
  final String eq;
  const _Equation(this.eq);
  @override
  Widget build(BuildContext context) {
    final parts = eq.split(' ');
    return Row(mainAxisSize: MainAxisSize.min, children: [
      for (final p in parts)
        p == '?'
            ? Container(
                margin: const EdgeInsets.symmetric(horizontal: 4),
                width: 46,
                height: 50,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: C.gem.withValues(alpha: .15), borderRadius: BorderRadius.circular(12), border: Border.all(color: C.gem, width: 2)),
                child: Text('?', style: baloo(32, color: C.gemDark)),
              )
            : p.isEmpty
                ? const SizedBox(width: 14)
                : Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: Text(p, style: baloo(p.length > 3 ? 26 : 36))),
    ]);
  }
}

/// Looping animation of what happens in the story: dealing out, joining, grouping, comparing.
/// It shows the action, never the final count.
class HelpAnim extends StatefulWidget {
  final StoryHelp h;
  const HelpAnim(this.h, {super.key});
  @override
  State<HelpAnim> createState() => _HelpAnimState();
}

class _HelpAnimState extends State<HelpAnim> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 3400))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  double _seg(double t, double a, double b) => Curves.easeInOutCubic.transform(((t - a) / (b - a)).clamp(0.0, 1.0));

  @override
  Widget build(BuildContext context) {
    final h = widget.h;
    return SizedBox(
      width: 310,
      height: 140,
      child: AnimatedBuilder(
        animation: _c,
        builder: (_, __) {
          final t = _c.value;
          final kids = <Widget>[];
          Widget at(double x, double y, Widget child, {double op = 1}) => Positioned(left: x, top: y, child: Opacity(opacity: op.clamp(0.0, 1.0), child: child));
          final item = Text(h.itemE, style: const TextStyle(fontSize: 22));
          switch (h.mode) {
            case 'share':
              final n = min(h.b, 4);
              kids.add(at(4, 34, _pile(h.itemE, '${h.a}')));
              for (var i = 0; i < n; i++) {
                final bx = 112.0 + i * 48;
                kids.add(at(bx, 72, _group(h.itemE, h.boxE, empty: true)));
              }
              // Two rounds of dealing: one item to each group in turn.
              for (var r = 0; r < 2; r++) {
                for (var i = 0; i < n; i++) {
                  final bx = 112.0 + i * 48;
                  final s0 = .05 + (r * n + i) * (.62 / (2 * n)), s1 = s0 + .62 / (2 * n);
                  final p = _seg(t, s0, s1);
                  if (p > 0) kids.add(at(34 + (bx + 6 - 34) * p, 40 + (44 - 14.0 * r - 40) * p - 34 * sin(pi * p), item));
                }
              }
              if (h.b > 4) kids.add(at(112.0 + 4 * 48 - 6, 86, Text('…', style: baloo(24, color: C.muted))));
              kids.add(at(112, 4, Text(tr('po jednym do każdej…'), style: nunito(14, weight: FontWeight.w700, color: C.muted)), op: _seg(t, .7, .8)));
            case 'fit':
              kids.add(at(4, 34, _pile(h.itemE, '${h.a}')));
              for (var i = 0; i < 2; i++) {
                final bx = 116.0 + i * 64;
                kids.add(at(bx, 72, _group(h.itemE, h.boxE, empty: true)));
                final p = _seg(t, .08 + i * .3, .34 + i * .3);
                if (p > 0) kids.add(at(34 + (bx + 4 - 34) * p, 34 + 26 * p - 30 * sin(pi * p), _badge(tr('po {0}', [h.b]))));
              }
              kids.add(at(250, 80, _badge(tr('ile?'), color: C.gem), op: _seg(t, .74, .84)));
            case 'more':
            case 'less':
              final more = h.mode == 'more';
              final m = max(2, h.b);
              final unit = (220 / m).clamp(22.0, 54.0);
              kids.add(at(0, 20, Text(h.itemE, style: const TextStyle(fontSize: 26))));
              if (more) {
                kids.add(at(40, 18, _bar(1, '${h.a}', unit: unit)));
                for (var i = 0; i < m; i++) {
                  final p = _seg(t, .08 + i * (.6 / m), .08 + (i + 1) * (.6 / m));
                  if (p > 0) kids.add(at(40 + (unit + 3) * i * p, 18 + 54 * p, _bar(1, i == 0 ? '${h.a}' : '', unit: unit, color: C.gem), op: p));
                }
              } else {
                kids.add(at(40, 18, _bar(m, '${h.a}', unit: unit)));
                final p = _seg(t, .25, .65);
                kids.add(at(40, 18 + 54 * p, _bar(1, '?', unit: unit, color: C.gem), op: p));
              }
              kids.add(at(40, 110, Text(more ? tr('{0} razy tyle', [m]) : tr('{0} razy mniej', [m]), style: nunito(14, weight: FontWeight.w700, color: C.muted)),
                  op: _seg(t, .7, .8)));
            default: // mul: groups slide together into one pile
              final n = min(h.a, 4);
              for (var i = 0; i < n; i++) {
                final x0 = 4.0 + i * 52, x1 = 236.0;
                final p = _seg(t, .2 + i * .08, .55 + i * .08);
                kids.add(at(x0 + (x1 - x0) * p, 40 - 22 * sin(pi * p), _group(h.itemE, h.boxE, label: '${h.b}'), op: 1 - _seg(t, .8, .9) * .5));
              }
              if (h.a > 4) kids.add(at(4.0 + 4 * 52 - 8, 62, Text('…', style: baloo(24, color: C.muted)), op: 1 - _seg(t, .15, .25)));
              kids.add(at(244, 4, _badge('?', color: C.gem), op: _seg(t, .75, .85)));
              kids.add(at(120, 116, Text(tr('łączymy razem'), style: nunito(14, weight: FontWeight.w700, color: C.muted)), op: _seg(t, .7, .8)));
          }
          return Stack(clipBehavior: Clip.none, children: kids);
        },
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Varied formats on the same skills: find the wrong one, missing sign,
// compare (<, =, >), choose the operation that fits a story.
// ---------------------------------------------------------------------------

/// A task in a different format, using table [t] and the tables the child knows.
Q qFormat(int t, {String? kind}) {
  final known = {...app.intro, t}.where((x) => x >= 2).toList();
  if (known.isEmpty) known.add(2);
  int f() => 2 + _rand.nextInt(8);
  switch (kind ?? _pk(['wrong', 'wrong', 'sign', 'compare', 'pickop', 'pickop'])) {
    case 'sign':
      for (var tries = 0; tries < 20; tries++) {
        final op = _pk(['×', ':', '+', '−']);
        final a0 = _pk(known), b0 = f();
        late int a, b, r;
        switch (op) {
          case '×':
            (a, b, r) = (a0, b0, a0 * b0);
          case ':':
            (a, b, r) = (a0 * b0, a0, b0);
          case '+':
            (a, b, r) = (a0 * 3 + b0, b0 + 4, a0 * 3 + b0 * 2 + 4);
          default:
            (a, b, r) = (a0 * 5 + 10, b0, a0 * 5 + 10 - b0);
        }
        int? calc(String o) => switch (o) {
              '×' => a * b,
              ':' => b != 0 && a % b == 0 ? a ~/ b : null,
              '+' => a + b,
              _ => a - b,
            };
        if (['×', ':', '+', '−'].where((o) => calc(o) == r).length != 1) continue;
        const opts = ['+', '−', '×', ':'];
        final story = tr('Jaki znak pasuje? {0} ? {1} = {2}', [a, b, r]);
        return Q(
          key: 'fmt:sign',
          ans: opts.indexOf(op),
          pre: '',
          story: story,
          choices: opts,
          expl: tr('{0} {1} {2} = {3}.', [a, op, b, r]),
          help: StoryHelp(
              story: story,
              keys: const [],
              think: tr('Wynik jest {0} niż {1}. Czy liczba urosła trochę, bardzo, zmalała trochę, czy dużo? Sprawdź każdy znak po kolei.',
                  [r > a ? tr('większy') : tr('mniejszy'), a]),
              mode: 'none',
              rules: const [0, 1, 5, 6],
              equation: '$a ? $b = $r'),
        );
      }
      return qFormat(t, kind: 'compare');
    case 'compare':
      final a = _pk(known), b = f(), p = a * b;
      final other = _rand.nextInt(3) == 0 ? p : p + (_rand.nextBool() ? 1 : -1) * (1 + _rand.nextInt(6));
      const opts = ['<', '=', '>'];
      final right = p < other ? '<' : (p == other ? '=' : '>');
      final story = tr('Wstaw znak <, = albo >: {0} × {1} ? {2}', [a, b, other]);
      return Q(
        key: 'fmt:compare',
        ans: opts.indexOf(right),
        pre: '',
        story: story,
        choices: opts,
        expl: tr('{0} × {1} = {2}, więc {3} {4} {5}.', [a, b, p, p, right, other]),
        help: StoryHelp(
            story: story,
            keys: const [],
            think: tr('Najpierw policz lewą stronę. Potem porównaj dwie liczby: dziób < > otwiera się do większej.'),
            mode: 'none',
            rules: const [0],
            equation: '$a × $b = ?'),
      );
    case 'pickop':
      final q = storyTask(t, f(), kind: _pk(['mul', 'share', 'fit', 'more', 'less']));
      final eq = q.help!.equation.split(' = ').first; // e.g. "12 : 3"
      final parts = eq.split(' ');
      final x = parts.first, y = parts.last;
      final opts = shuffled({eq, '$x × $y', '$x : $y', '$x + $y', '$x − $y'}.toList()).take(4).toList();
      if (!opts.contains(eq)) opts[0] = eq;
      return Q(
        key: 'fmt:pickop',
        ans: opts.indexOf(eq),
        pre: '',
        story: '${q.story}\n${tr('Jakim działaniem to policzysz?')}',
        choices: opts,
        expl: '${tr('Pasuje: {0}.', [eq])} ${q.expl}',
        visual: q.visual,
        help: q.help,
      );
    default: // wrong: one of four equations is wrong
      final eqs = <String>[];
      final used = <String>{};
      while (eqs.length < 4) {
        final a = _pk(known), b = f();
        final div = _rand.nextInt(3) == 0;
        final s = div ? '${a * b} : $a = $b' : '$a × $b = ${a * b}';
        if (used.add(s)) eqs.add(s);
      }
      final w = _rand.nextInt(4);
      final good = eqs[w];
      final res = int.parse(good.split(' = ').last);
      final bad = res + _pk([-2, -1, 1, 2, 5, -5].where((d) => res + d > 0).toList());
      eqs[w] = '${good.split(' = ').first} = $bad';
      return Q(
        key: 'fmt:wrong',
        ans: w,
        pre: '',
        story: tr('Jedno działanie jest złe. Znajdź je!'),
        choices: eqs,
        expl: tr('{0}, a nie {1}.', [good, bad]),
        help: StoryHelp(
            story: tr('Jedno działanie jest złe. Znajdź je!'),
            keys: [tr('złe')],
            think: tr('Sprawdź każde działanie po kolei. Dzielenie sprawdzisz mnożeniem: jeśli 12 : 3 = 4, to 3 × 4 musi dać 12.'),
            mode: 'none',
            rules: const [0, 1],
            equation: '? × ? = ?'),
      );
  }
}
