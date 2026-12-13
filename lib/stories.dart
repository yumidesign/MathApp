import 'dart:math';

import 'package:flutter/material.dart';

import 'i18n.dart';
import 'questions.dart';
import 'state.dart';
import 'theme.dart';

// ---------------------------------------------------------------------------
// Word problems ("zadania z treścią") built from a math structure + a context.
//
// Methodology (see the OOmi curriculum map, section "Zadania z treścią"):
//  * Each task has ONE math structure, the thing the child must recognise:
//      mul   – equal groups joined together           → ×
//      share – a whole split equally into N groups    → ÷ (podział)
//      fit   – how many groups of G fit in the whole  → ÷ (mieszczenie)
//      more  – "k razy więcej"                        → ×
//      less  – "k razy mniej"                         → ÷
//      plus  – groups + some extra (two steps)        → × then +
//      need  – how many are still missing (two steps) → × then −
//      extra – share, but with a number you must NOT use (zbędne dane)
//  * The same structure is told in several contexts (books on shelves, eggs
//    in boxes, crystals in chests…) and several sentence orders, so tasks do
//    not all sound the same.
//  * The picture above the task shows the STRUCTURE (a pile and empty shelves,
//    groups joining into one pile), never the countable answer.
//  * Harder structures unlock as the child learns more tables.
// ---------------------------------------------------------------------------

class _Ctx {
  final String id;
  final String item; // 'książkę|książki|książek' – forms after a number (acc.)
  final String box; // 'półkę|półki|półek'
  final bool intoDo; // true: "do 3 pudełek" (genitive), false: "na 3 półki"
  final String each; // "na każdej półce" (where things are)
  final String be; // verb used with "po": "stoi po 4 książki"
  final String fits; // "mieści się"
  final String itemE, boxE; // emoji; boxE 'shelf' is drawn as a plank
  const _Ctx(this.id, this.item, this.box, this.intoDo, this.each, this.be, this.fits, this.itemE, this.boxE);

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

List<_Ctx> get _ctxs => const [
      _Ctx('book', 'książkę|książki|książek', 'półkę|półki|półek', false, 'na każdej półce', 'stoi', 'mieści się', '📚', 'shelf'),
      _Ctx('egg', 'jajko|jajka|jajek', 'pudełko|pudełka|pudełek', true, 'w każdym pudełku', 'leży', 'mieści się', '🥚', '📦'),
      _Ctx('apple', 'jabłko|jabłka|jabłek', 'koszyk|koszyki|koszyków', true, 'w każdym koszyku', 'leży', 'mieści się', '🍎', '🧺'),
      _Ctx('cookie', 'ciastko|ciastka|ciastek', 'talerz|talerze|talerzy', false, 'na każdym talerzu', 'leży', 'mieści się', '🍪', '🍽️'),
      _Ctx('flower', 'kwiatek|kwiatki|kwiatków', 'wazon|wazony|wazonów', true, 'w każdym wazonie', 'stoi', 'mieści się', '🌷', '🏺'),
      _Ctx('sticker', 'naklejkę|naklejki|naklejek', 'stronę|strony|stron', false, 'na każdej stronie', 'jest', 'mieści się', '⭐', '📄'),
      _Ctx('crystal', 'kryształ|kryształy|kryształów', 'skrzynię|skrzynie|skrzyń', true, 'w każdej skrzyni', 'leży', 'mieści się', '💎', '🧰'),
      _Ctx('seed', 'nasionko|nasionka|nasionek', 'doniczkę|doniczki|doniczek', true, 'w każdej doniczce', 'jest', 'mieści się', '🌱', '🪴'),
      _Ctx('crayon', 'kredkę|kredki|kredek', 'pudełko|pudełka|pudełek', true, 'w każdym pudełku', 'jest', 'mieści się', '🖍️', '📦'),
    ];

String _cap(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

List<String> get _who => [tr('Zosia'), tr('Ola'), tr('Kuba'), tr('Lena'), tr('Maja'), tr('Tymek'), tr('Antek'), tr('Hania'), tr('Staś'), tr('Ida')];

typedef _T = ({int ans, String txt, String ex, String vis});

final _rand = Random();
T _pk<T>(List<T> a) => a[_rand.nextInt(a.length)];

/// Kinds a child of this level gets. Level = number of tables already introduced.
List<String> _kindsFor(int level) => [
      'mul', 'mul', 'share', 'share', 'fit', 'fit',
      if (level >= 2) ...['more', 'less'],
      if (level >= 3) ...['plus', 'need', 'extra'],
    ];

final List<String> _recent = []; // last kind|ctx|variant used, to avoid repeats

/// A word problem using table [t] and factor [k].
Q storyTask(int t, int k, {String? kind}) {
  if (k < 2) k = 2;
  final level = app.intro.length;
  for (var tries = 0; tries < 12; tries++) {
    final String kd = kind ?? _pk<String>(_kindsFor(level));
    final c = _pk(_ctxs);
    final v = _rand.nextInt(3);
    final sig = '$kd|${c.id}';
    if (_recent.contains(sig) && tries < 11) continue;
    _recent.add(sig);
    if (_recent.length > 4) _recent.removeAt(0);
    final s = _build(kd, c, t, k, v);
    return Q(key: '${t}x${k}', ans: s.ans, pre: tr('Odpowiedź:'), story: s.txt, expl: s.ex, visual: s.vis);
  }
  throw StateError('unreachable');
}

_T _build(String kind, _Ctx c, int t, int k, int v) {
  final names = (_who..shuffle(_rand)).take(2).toList();
  final n1 = names[0], n2 = names[1];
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
        ex: tr('Dzielimy całość na {0} równe części → {1} : {2} = {3}, bo {4} × {5} = {6}.', [t, n, t, k, t, k, n]),
        vis: 'story:share:${c.id}:$n:$t',
      );
    case 'fit':
      final n = t * k;
      final txt = [
        tr('{0} ma {1}. {2} {3} po {4}. Ile {5} zapełni?', [n1, c.items(n), _cap(c.eachT), tr(c.fits), c.items(t), c.boxesG]),
        tr('Ile {0} potrzeba na {1}, jeśli {2} {3} po {4}?', [c.boxesG, c.items(n), c.eachT, tr(c.fits), c.items(t)]),
        tr('{0} układa {1}, po {2} {3}. Ile {4} zapełni?', [n1, c.items(n), c.items(t), c.eachT, c.boxesG]),
      ][v];
      return (
        ans: k,
        txt: txt,
        ex: tr('Sprawdzamy, ile razy {0} mieści się w {1} → {2} : {3} = {4}, bo {5} × {6} = {7}.', [t, n, n, t, k, k, t, n]),
        vis: 'story:fit:${c.id}:$n:$t',
      );
    case 'more':
      final a = k, m = t <= 5 ? t : 2 + _rand.nextInt(4); // keep "razy" small and friendly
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
        ex: tr('„{0} razy mniej” to dzielenie na {1} równe części → {2} : {3} = {4}.', [m, m, n, m, k]),
        vis: 'story:less:${c.id}:$n:$m',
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
      );
    case 'extra':
      final n = t * k;
      final o = _pk(_ctxs.where((x) => x.id != c.id && x.itemE != c.itemE).toList());
      final x = 2 + _rand.nextInt(15);
      final txt = [
        tr('{0} ma {1} i {2}. {3} rozkłada po równo {4}. Ile {5} będzie {6}?', [n1, c.items(n), o.items(x), c.itemsNom, c.into(t), c.itemsG, c.eachT]),
        tr('Na stole leży {0} i {1}. {2} trzeba rozłożyć po równo {3}. Ile {4} będzie {5}?', [c.items(n), o.items(x), c.itemsNom, c.into(t), c.itemsG, c.eachT]),
        tr('{0} ma {1}, {2} i {3}. {4} dzieli po równo {5}. Ile {6} będzie {7}?', [n1, c.boxes(t), c.items(n), o.items(x), c.itemsNom, c.into(t), c.itemsG, c.eachT]),
      ][v];
      return (
        ans: k,
        txt: txt,
        ex: tr('Uwaga, jedna liczba jest niepotrzebna! Liczymy tylko {0}: {1} : {2} = {3}.', [c.itemsG, n, t, k]),
        vis: 'story:share:${c.id}:$n:$t',
      );
    default: // mul
      final txt = [
        tr('{0} ma {1}. {2} {3} po {4}. Ile {5} jest razem?', [n1, c.boxes(t), _cap(c.eachT), c.beT, c.items(k), c.itemsG]),
        tr('{0} rozkłada {1} {2}, po {3} {4}. Ile {5} jest razem?', [n1, c.itemsPl, c.into(t), k, c.eachT, c.itemsG]),
        tr('Ile {0} jest razem, jeśli {1} ma {2}, a {3} {4} po {5}?', [c.itemsG, n1, c.boxes(t), c.eachT, c.beT, c.items(k)]),
      ][v];
      return (
        ans: t * k,
        txt: txt,
        ex: tr('Łączymy {0} równe grupy po {1} → {2} × {3} = {4}.', [t, k, t, k, t * k]),
        vis: 'story:mul:${c.id}:$t:$k',
      );
  }
}

// ---------------------------------------------------------------------------
// Picture hint: shows the structure of the task, not the answer.
// Spec: story:<mode>:<ctx>:<a>:<b>
//   mul   a groups of b, joined into one pile "?"
//   share pile of a split into b empty groups "?"
//   fit   pile of a, groups of b each, "ile?"
//   more  one bar a, then b equal bars "?"
//   less  b equal bars making a, one bar "?"
// ---------------------------------------------------------------------------

Widget storyVisual(String spec) {
  final p = spec.split(':');
  if (p.length < 5) return const SizedBox.shrink();
  final c = _ctxs.firstWhere((x) => x.id == p[2], orElse: () => _ctxs.first);
  return StoryHint(mode: p[1], itemE: c.itemE, boxE: c.boxE, a: int.tryParse(p[3]) ?? 0, b: int.tryParse(p[4]) ?? 0);
}

class StoryHint extends StatefulWidget {
  final String mode, itemE, boxE;
  final int a, b;
  const StoryHint({super.key, required this.mode, required this.itemE, required this.boxE, required this.a, required this.b});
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

  // Element i of n appears in turn: fade + small rise.
  Widget _in(int i, int n, Widget child) {
    final start = (i / (n + 1)).clamp(0.0, .8);
    final anim = CurvedAnimation(parent: _c, curve: Interval(start, min(1.0, start + .35), curve: Curves.easeOutCubic));
    return AnimatedBuilder(
      animation: anim,
      builder: (_, ch) => Opacity(opacity: anim.value, child: Transform.translate(offset: Offset(0, 10 * (1 - anim.value)), child: ch)),
      child: child,
    );
  }

  Widget _badge(String s, {Color color = C.sky}) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(12)),
        child: Text(s, style: baloo(16, color: Colors.white)),
      );

  Widget _box({String? label, bool empty = false, Color color = C.sky}) {
    final holder = widget.boxE == 'shelf'
        ? Container(width: 46, height: 9, decoration: BoxDecoration(color: const Color(0xFFB7824E), borderRadius: BorderRadius.circular(4)))
        : Text(widget.boxE, style: const TextStyle(fontSize: 34));
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        if (label != null) _badge(label, color: color),
        const SizedBox(height: 2),
        Opacity(opacity: empty ? .35 : 1, child: Text(widget.itemE, style: const TextStyle(fontSize: 18))),
        holder,
      ]),
    );
  }

  Widget _pile(String label) => Column(mainAxisSize: MainAxisSize.min, children: [
        _badge(label, color: label == '?' ? C.gem : C.ink),
        const SizedBox(height: 2),
        Text('${widget.itemE}${widget.itemE}\n${widget.itemE}${widget.itemE}${widget.itemE}',
            textAlign: TextAlign.center, style: const TextStyle(fontSize: 20, height: 1.0)),
      ]);

  Widget _arrow(String caption) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(caption, style: nunito(13, weight: FontWeight.w700, color: C.muted)),
          Icon(Icons.arrow_forward_rounded, size: 30, color: C.muted),
        ]),
      );

  /// Groups shown in a row; long rows are shortened with "…".
  List<Widget> _groups(int count, Widget Function(int i) one) {
    if (count <= 5) return [for (var i = 0; i < count; i++) one(i)];
    return [one(0), one(1), one(2), Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: Text('…', style: baloo(26, color: C.muted))), one(count - 1)];
  }

  Widget _bar(int units, String label, {required double unit, Color color = C.sky}) => Row(mainAxisSize: MainAxisSize.min, children: [
        for (var i = 0; i < units; i++)
          Container(
            width: unit,
            height: 26,
            margin: const EdgeInsets.only(right: 3),
            decoration: BoxDecoration(color: color.withValues(alpha: .85), borderRadius: BorderRadius.circular(7)),
            alignment: Alignment.center,
            child: i == 0 || units == 1 ? Text(label, style: baloo(15, color: Colors.white)) : null,
          ),
      ]);

  @override
  Widget build(BuildContext context) {
    final a = widget.a, b = widget.b;
    late final List<Widget> parts;
    switch (widget.mode) {
      case 'share': // a things into b groups
        parts = [_pile('$a'), _arrow(tr('po równo')), Row(mainAxisSize: MainAxisSize.min, children: _groups(b, (_) => _box(label: '?', empty: true, color: C.gem)))];
      case 'fit': // a things, b in each group, how many groups?
        parts = [
          _pile('$a'),
          _arrow(tr('po {0}', [b])),
          Row(mainAxisSize: MainAxisSize.min, children: [
            _box(label: '$b'),
            _box(label: '$b'),
            Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: Text('…', style: baloo(26, color: C.muted))),
            _badge(tr('ile?'), color: C.gem),
          ]),
        ];
      case 'more':
      case 'less':
        final more = widget.mode == 'more';
        final unit = (180 / max(2, b)).clamp(22.0, 46.0);
        parts = [
          Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            _in(0, 3, _bar(more ? 1 : b, '$a', unit: unit)),
            const SizedBox(height: 8),
            _in(1, 3, _bar(more ? b : 1, '?', unit: unit, color: C.gem)),
            const SizedBox(height: 4),
            _in(2, 3, Text(more ? tr('{0} razy tyle', [b]) : tr('{0} razy mniej', [b]), style: nunito(13, weight: FontWeight.w700, color: C.muted))),
          ]),
        ];
        return Center(child: Row(mainAxisSize: MainAxisSize.min, children: [Text(widget.itemE, style: const TextStyle(fontSize: 26)), const SizedBox(width: 10), ...parts]));
      default: // mul: a groups of b → joined
        parts = [Row(mainAxisSize: MainAxisSize.min, children: _groups(a, (_) => _box(label: '$b'))), _arrow(tr('razem')), _pile('?')];
    }
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.end, children: [
        for (var i = 0; i < parts.length; i++) _in(i, parts.length, parts[i]),
      ]),
    );
  }
}
