import 'dart:math';
import 'i18n.dart';

import 'state.dart';

final _r = Random();
int rnd(int n) => _r.nextInt(n);
T pick<T>(List<T> a) => a[_r.nextInt(a.length)];
List<T> shuffled<T>(Iterable<T> a) => a.toList()..shuffle(_r);

/// Polish plural: [one, few (2–4), many].
String pl(int n, List<String> f) {
  if (n == 1) return f[0];
  final a = n % 10, b = n % 100;
  if (a >= 2 && a <= 4 && !(b >= 12 && b <= 14)) return f[1];
  return f[2];
}

Map<int, String> get tips => {
  2: tr('Mnożenie przez 2 to podwajanie: 2 × 7 = 7 + 7 = 14.'),
  10: tr('Przez 10 jest najłatwiej: dopisz zero! 10 × 6 = 60.'),
  5: tr('Wyniki zawsze kończą się na 0 albo 5. 5 × 8 to połowa z 10 × 8 = 80, czyli 40.'),
  3: tr('Licz trójkami: 3, 6, 9, 12, 15, 18, 21, 24, 27, 30.'),
  4: tr('Podwój dwa razy: 4 × 6 → 6 + 6 = 12 → 12 + 12 = 24.'),
  6: tr('6 × liczba = 5 × liczba + jeszcze raz ta liczba. 6 × 7 = 35 + 7 = 42.'),
  7: tr('Trudny, ale da się! Zapamiętaj: 5, 6, 7, 8 → 56 = 7 × 8.'),
  8: tr('Podwój trzy razy: 8 × 3 → 6 → 12 → 24.'),
  9: tr('Sztuczka: suma cyfr wyniku zawsze daje 9. 9 × 6 = 54, a 5 + 4 = 9.'),
};

class Q {
  final String key;
  final int ans;
  final String pre, post;
  final String? story;
  final String expl;
  final int gridRows, gridCols;

  /// Multiple choice: when set, [ans] is the index of the right option.
  /// An option starting with `clock:H:M` or `thermo:T` is drawn as a picture.
  final List<String>? choices;

  /// Picture above the question: `rect:A:B` (rectangle with sides), `clock:H:M`, `thermo:T`.
  final String? visual;

  /// Animated theory topic (see theory.dart) and the step that explains this task.
  final String? theory;
  final int theoryStep;
  Q({
    this.theory,
    this.theoryStep = 0,
    this.choices,
    this.visual,
    required this.key,
    required this.ans,
    required this.pre,
    this.post = '',
    this.story,
    required this.expl,
    this.gridRows = 0,
    this.gridCols = 0,
  });

  bool get isChoice => choices != null;

  /// Saved with an unfinished lesson, so the child can continue later.
  Map<String, dynamic> toJson() => {
        'key': key, 'ans': ans, 'pre': pre, 'post': post, 'story': story, 'expl': expl,
        'gr': gridRows, 'gc': gridCols, 'choices': choices, 'visual': visual, 'theory': theory, 'ts': theoryStep,
      };
  factory Q.fromJson(Map j) => Q(
        key: j['key'] as String,
        ans: (j['ans'] as num).toInt(),
        pre: (j['pre'] ?? '') as String,
        post: (j['post'] ?? '') as String,
        story: j['story'] as String?,
        expl: (j['expl'] ?? '') as String,
        gridRows: (j['gr'] as num? ?? 0).toInt(),
        gridCols: (j['gc'] as num? ?? 0).toInt(),
        choices: (j['choices'] as List?)?.cast<String>(),
        visual: j['visual'] as String?,
        theory: j['theory'] as String?,
        theoryStep: (j['ts'] as num? ?? 0).toInt(),
      );

  /// Right answer as text for the feedback line.
  String get ansText {
    if (choices == null) return '${ans}';
    final c = choices![ans];
    if (c.startsWith('clock:') || c.startsWith('thermo:') || c.startsWith('frac:') || c.startsWith('jug:') || c.startsWith('ribbon:')) return tr('obrazek {0}', ['abcd'[ans]]);
    return c;
  }
}

String _fk(int t, int k) => '${t}x${k}';

Q qMul(int t, int k) {
  final sw = _r.nextBool();
  final a = sw ? k : t, b = sw ? t : k;
  final sum = a <= 6 ? ':\n${List.filled(a, '${b}').join(' + ')} = ${a * b}' : '.';
  return Q(key: _fk(t, k), ans: t * k, pre: '${a} × ${b} =', expl: tr('{0} × {1} to {2} razy po {3}{4}', [a, b, a, b, sum]), gridRows: a, gridCols: b);
}

Q qMiss(int t, int k) {
  final steps = [for (var i = 1; i <= k; i++) t * i].join(', ');
  return Q(
    key: _fk(t, k),
    ans: k,
    pre: '${t} ×',
    post: '= ${t * k}',
    expl: tr('Ile razy {0} daje {1}? Liczymy: {2} — to {3} {4}.\n{5} × {6} = {7}', [t, t * k, steps, k, plt(k, 'raz|razy|razy'), t, k, t * k]),
    gridRows: k,
    gridCols: t,
  );
}

Q qDiv(int t, int k) {
  final c = t * k;
  return Q(
    key: _fk(t, k),
    ans: k,
    pre: '${c} : ${t} =',
    expl: tr('Dzielenie to mnożenie od tyłu. Pomyśl: {0} × ? = {1}.\n', [t, c]) +
        tr('Bo {0} × {1} = {2}, więc {3} : {4} = {5}.\n', [t, k, c, c, t, k]) +
        tr('Podziel {0} kropek na {1} równe rzędy — w każdym jest {2}.', [c, t, k]),
    gridRows: t,
    gridCols: k,
  );
}

List<String> get _names => [tr('Zosia'), tr('Ola'), tr('Kuba'), tr('Lena'), tr('Maja'), tr('Tymek'), tr('Antek'), tr('Hania')];

typedef _Story = ({int ans, String txt, String ex});

final List<_Story Function(int t, int k)> _stories = [
  (t, k) => (
        ans: t * k,
        txt: tr('{0} ma {1} {2} kredek, a w każdym po {3} {4}. Ile kredek jest razem?', [pick(_names), t, plt(t, tr('pudełko|pudełka|pudełek')), k, plt(k, tr('kredkę|kredki|kredek'))]),
        ex: tr('{0} pudełek po {1} → {2} × {3} = {4}', [t, k, t, k, t * k])
      ),
  (t, k) => (
        ans: t * k,
        txt: tr('W grze za każdy poziom dostajesz {0} {1}. Przechodzisz {2} {3}. Ile monet zbierzesz?', [k, plt(k, tr('monetę|monety|monet')), t, plt(t, tr('poziom|poziomy|poziomów'))]),
        ex: tr('{0} poziomów po {1} monet → {2} × {3} = {4}', [t, k, t, k, t * k])
      ),
  (t, k) => (
        ans: t * k,
        txt: tr('Bilet do kina kosztuje {0} zł. Ile trzeba zapłacić za {1} {2}?', [k, t, plt(t, tr('bilet|bilety|biletów'))]),
        ex: tr('{0} biletów po {1} zł → {2} × {3} = {4} zł', [t, k, t, k, t * k])
      ),
  (t, k) => (
        ans: k,
        txt: tr('{0} ma {1} {2} i dzieli je po równo między {3} {4}. Ile cukierków dostanie każda?', [pick(_names), t * k, plt(t * k, tr('cukierka|cukierki|cukierków')), t, plt(t, tr('koleżankę|koleżanki|koleżanek'))]),
        ex: tr('Dzielimy {0} na {1} równe części → {2} : {3} = {4}, bo {5} × {6} = {7}', [t * k, t, t * k, t, k, t, k, t * k])
      ),
  (t, k) => (
        ans: k,
        txt: tr('Masz {0} {1}. Na każdej stronie albumu naklejasz po {2}. Ile stron zapełnisz?', [t * k, plt(t * k, tr('naklejkę|naklejki|naklejek')), t]),
        ex: tr('Ile razy {0} mieści się w {1}? → {2} : {3} = {4}', [t, t * k, t * k, t, k])
      ),
  (t, k) => (
        ans: t * k,
        txt: tr('Na półce stoi {0} {1} książek, a w każdym rzędzie po {2} {3}. Ile książek stoi na półce?', [t, plt(t, tr('rząd|rzędy|rzędów')), k, plt(k, tr('książkę|książki|książek'))]),
        ex: tr('{0} rzędów po {1} → {2} × {3} = {4}', [t, k, t, k, t * k])
      ),
];

Q qStory(int t, int k) {
  final s = pick(_stories)(t, k);
  return Q(key: _fk(t, k), ans: s.ans, pre: tr('Odpowiedź:'), story: s.txt, expl: s.ex);
}

Q qAdd(int a, int b) => Q(
      key: 'add',
      ans: a + b,
      pre: '${a} + ${b} =',
      expl: tr('Dodaj najpierw dziesiątki, potem jedności: {0} + {1} = {2}, ', [a ~/ 10 * 10, b ~/ 10 * 10, a ~/ 10 * 10 + b ~/ 10 * 10]) +
          tr('{0} + {1} = {2}. Razem {3}.', [a % 10, b % 10, a % 10 + b % 10, a + b]),
    );

Q qSub(int a, int b) => Q(
      key: 'sub',
      ans: a - b,
      pre: '${a} − ${b} =',
      expl: tr('Sprawdź dodawaniem: {0} + {1} = {2}. Możesz odejmować po kawałku: najpierw {3}, potem {4}.', [a - b, b, a, b ~/ 10 * 10, b % 10]),
    );

Q qDouble(int n) => Q(
      key: 'double',
      ans: 2 * n,
      pre: '${n} + ${n} =',
      expl: tr('To podwojenie: {0} + {1} = 2 × {2} = {3}.', [n, n, n, 2 * n]),
      gridRows: n <= 10 ? 2 : 0,
      gridCols: n <= 10 ? n : 0,
    );

Q qMoney(int price, int count) {
  final items = pick([
    'lizak|lizaki|lizaków',
    'naklejka|naklejki|naklejek',
    'batonik|batoniki|batoników',
    'balon|balony|balonów',
  ]);
  return Q(
    key: '${price}x${count}',
    ans: price * count,
    pre: tr('Razem:'),
    post: tr('zł'),
    story: tr('Jeden {0} kosztuje {1} zł. Ile zapłacisz za {2} {3}?', [tr(items).split('|')[0], price, count, plt(count, tr(items))]),
    expl: tr('{0} razy po {1} zł → {2} × {3} = {4} zł.', [count, price, count, price, price * count]),
  );
}

Q qTwoStep(int t, int k, int add) {
  final plus = _r.nextBool();
  final v = plus ? t * k + add : t * k - add;
  if (!plus && v < 0) return qTwoStep(t, k, 1);
  final op = plus ? '+' : '−';
  return Q(
    key: '${t}x${k}',
    ans: v,
    pre: '${t} × ${k} ${op} ${add} =',
    expl: tr('Najpierw mnożenie: {0} × {1} = {2}. Potem {3} {4} {5} = {6}.', [t, k, t * k, t * k, op, add, v]),
  );
}

class Stage {
  final String name;
  final int introTable; // 0 = none
  final String? tip;
  final List<Q> qs;

  /// Reading text shown before the questions (and available during them).
  final String? passage, passageTitle;
  final List<(String, String, String, String)> cards; // fact cards (emoji, year, title, text)
  final String? theory; // animated theory topic shown in the intro
  Stage(this.name, this.qs, {this.introTable = 0, this.tip, this.passage, this.passageTitle, this.cards = const [], this.theory});
  bool get hasIntro => introTable > 0 || tip != null || passage != null || theory != null;

  Map<String, dynamic> toJson() => {
        'name': name, 'it': introTable, 'tip': tip, 'qs': [for (final q in qs) q.toJson()],
        'passage': passage, 'pt': passageTitle, 'theory': theory,
        'cards': [for (final c in cards) [c.$1, c.$2, c.$3, c.$4]],
      };
  factory Stage.fromJson(Map j) => Stage(
        j['name'] as String,
        [for (final q in (j['qs'] as List)) Q.fromJson(q as Map)],
        introTable: (j['it'] as num? ?? 0).toInt(),
        tip: j['tip'] as String?,
        passage: j['passage'] as String?,
        passageTitle: j['pt'] as String?,
        theory: j['theory'] as String?,
        cards: [
          for (final c in (j['cards'] as List? ?? const []))
            ((c as List)[0] as String, c[1] as String, c[2] as String, c[3] as String)
        ],
      );
}

class Lesson {
  final List<Stage> stages;
  final bool extra;
  final int planet, station; // 0 = free training
  Lesson(this.stages, {this.extra = false, this.planet = 0, this.station = 0});
}

Lesson buildLesson() {
  final cur = app.current();
  final t = cur == 0 ? pick(tableOrder) : cur;
  final fresh = !app.intro.contains(t);
  final known = app.intro.where((x) => x != t).toList();
  final warm = known.isEmpty ? [10] : known;
  final st = <Stage>[];
  st.add(Stage(tr('Rozgrzewka'), [
    for (var i = 0; i < 6; i++)
      () {
        final a = pick(warm);
        return qMul(a, app.weightedK(a, 1).first);
      }()
  ]));
  final ks = app.weightedK(t, 10);
  st.add(Stage(
    tr('Tabliczka przez {0}', [t]),
    [for (var i = 0; i < ks.length; i++) i < 3 ? qMiss(t, ks[i]) : qMul(t, ks[i])],
    introTable: (fresh || app.mastery(t) < .3) ? t : 0,
  ));
  final dq = [for (final k in app.weightedK(t, 8)) qDiv(t, k)];
  if (known.isNotEmpty) {
    for (var i = 0; i < 2; i++) {
      dq.add(qDiv(pick(known), 1 + rnd(10)));
    }
  }
  st.add(Stage(tr('Dzielenie'), shuffled(dq),
      tip: tr('Dzielenie to mnożenie od tyłu: jeśli 3 × 4 = 12, to 12 : 3 = 4 i 12 : 4 = 3.')));
  final pool = [t, ...known];
  st.add(Stage(tr('Zadania z treścią'), [qStory(t, 2 + rnd(9)), qStory(pick(pool), 2 + rnd(9)), qStory(pick(pool), 2 + rnd(9))]));
  return Lesson(st);
}

Lesson buildExtra() {
  final pool = app.intro.isEmpty ? [2, 10] : app.intro;
  return Lesson([
    Stage(tr('Trening dodatkowy'), [
      for (var i = 0; i < 10; i++)
        () {
          final a = pick(pool);
          final k = app.weightedK(a, 1).first;
          return i % 3 == 2 ? qDiv(a, k) : qMul(a, k);
        }()
    ])
  ], extra: true);
}
