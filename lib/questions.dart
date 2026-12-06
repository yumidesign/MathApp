import 'dart:math';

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

const tips = {
  2: 'Mnożenie przez 2 to podwajanie: 2 × 7 = 7 + 7 = 14.',
  10: 'Przez 10 jest najłatwiej: dopisz zero! 10 × 6 = 60.',
  5: 'Wyniki zawsze kończą się na 0 albo 5. 5 × 8 to połowa z 10 × 8 = 80, czyli 40.',
  3: 'Licz trójkami: 3, 6, 9, 12, 15, 18, 21, 24, 27, 30.',
  4: 'Podwój dwa razy: 4 × 6 → 6 + 6 = 12 → 12 + 12 = 24.',
  6: '6 × liczba = 5 × liczba + jeszcze raz ta liczba. 6 × 7 = 35 + 7 = 42.',
  7: 'Trudny, ale da się! Zapamiętaj: 5, 6, 7, 8 → 56 = 7 × 8.',
  8: 'Podwój trzy razy: 8 × 3 → 6 → 12 → 24.',
  9: 'Sztuczka: suma cyfr wyniku zawsze daje 9. 9 × 6 = 54, a 5 + 4 = 9.',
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
  const Q({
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

  /// Right answer as text for the feedback line.
  String get ansText {
    if (choices == null) return '$ans';
    final c = choices![ans];
    if (c.startsWith('clock:') || c.startsWith('thermo:')) return 'obrazek ${'abcd'[ans]}';
    return c;
  }
}

String _fk(int t, int k) => '${t}x$k';

Q qMul(int t, int k) {
  final sw = _r.nextBool();
  final a = sw ? k : t, b = sw ? t : k;
  final sum = a <= 6 ? ':\n${List.filled(a, '$b').join(' + ')} = ${a * b}' : '.';
  return Q(key: _fk(t, k), ans: t * k, pre: '$a × $b =', expl: '$a × $b to $a razy po $b$sum', gridRows: a, gridCols: b);
}

Q qMiss(int t, int k) {
  final steps = [for (var i = 1; i <= k; i++) t * i].join(', ');
  return Q(
    key: _fk(t, k),
    ans: k,
    pre: '$t ×',
    post: '= ${t * k}',
    expl: 'Ile razy $t daje ${t * k}? Liczymy: $steps — to $k ${pl(k, ['raz', 'razy', 'razy'])}.\n$t × $k = ${t * k}',
    gridRows: k,
    gridCols: t,
  );
}

Q qDiv(int t, int k) {
  final c = t * k;
  return Q(
    key: _fk(t, k),
    ans: k,
    pre: '$c : $t =',
    expl: 'Dzielenie to mnożenie od tyłu. Pomyśl: $t × ? = $c.\n'
        'Bo $t × $k = $c, więc $c : $t = $k.\n'
        'Podziel $c kropek na $t równe rzędy — w każdym jest $k.',
    gridRows: t,
    gridCols: k,
  );
}

const _names = ['Zosia', 'Ola', 'Kuba', 'Lena', 'Maja', 'Tymek', 'Antek', 'Hania'];

typedef _Story = ({int ans, String txt, String ex});

final List<_Story Function(int t, int k)> _stories = [
  (t, k) => (
        ans: t * k,
        txt: '${pick(_names)} ma $t ${pl(t, ['pudełko', 'pudełka', 'pudełek'])} kredek, a w każdym po $k ${pl(k, ['kredkę', 'kredki', 'kredek'])}. Ile kredek jest razem?',
        ex: '$t pudełek po $k → $t × $k = ${t * k}'
      ),
  (t, k) => (
        ans: t * k,
        txt: 'W grze za każdy poziom dostajesz $k ${pl(k, ['monetę', 'monety', 'monet'])}. Przechodzisz $t ${pl(t, ['poziom', 'poziomy', 'poziomów'])}. Ile monet zbierzesz?',
        ex: '$t poziomów po $k monet → $t × $k = ${t * k}'
      ),
  (t, k) => (
        ans: t * k,
        txt: 'Bilet do kina kosztuje $k zł. Ile trzeba zapłacić za $t ${pl(t, ['bilet', 'bilety', 'biletów'])}?',
        ex: '$t biletów po $k zł → $t × $k = ${t * k} zł'
      ),
  (t, k) => (
        ans: k,
        txt: '${pick(_names)} ma ${t * k} ${pl(t * k, ['cukierka', 'cukierki', 'cukierków'])} i dzieli je po równo między $t ${pl(t, ['koleżankę', 'koleżanki', 'koleżanek'])}. Ile cukierków dostanie każda?',
        ex: 'Dzielimy ${t * k} na $t równe części → ${t * k} : $t = $k, bo $t × $k = ${t * k}'
      ),
  (t, k) => (
        ans: k,
        txt: 'Masz ${t * k} ${pl(t * k, ['naklejkę', 'naklejki', 'naklejek'])}. Na każdej stronie albumu naklejasz po $t. Ile stron zapełnisz?',
        ex: 'Ile razy $t mieści się w ${t * k}? → ${t * k} : $t = $k'
      ),
  (t, k) => (
        ans: t * k,
        txt: 'Na półce stoi $t ${pl(t, ['rząd', 'rzędy', 'rzędów'])} książek, a w każdym rzędzie po $k ${pl(k, ['książkę', 'książki', 'książek'])}. Ile książek stoi na półce?',
        ex: '$t rzędów po $k → $t × $k = ${t * k}'
      ),
];

Q qStory(int t, int k) {
  final s = pick(_stories)(t, k);
  return Q(key: _fk(t, k), ans: s.ans, pre: 'Odpowiedź:', story: s.txt, expl: s.ex);
}

Q qAdd(int a, int b) => Q(
      key: 'add',
      ans: a + b,
      pre: '$a + $b =',
      expl: 'Dodaj najpierw dziesiątki, potem jedności: ${a ~/ 10 * 10} + ${b ~/ 10 * 10} = ${a ~/ 10 * 10 + b ~/ 10 * 10}, '
          '${a % 10} + ${b % 10} = ${a % 10 + b % 10}. Razem ${a + b}.',
    );

Q qSub(int a, int b) => Q(
      key: 'sub',
      ans: a - b,
      pre: '$a − $b =',
      expl: 'Sprawdź dodawaniem: ${a - b} + $b = $a. Możesz odejmować po kawałku: najpierw ${b ~/ 10 * 10}, potem ${b % 10}.',
    );

Q qDouble(int n) => Q(
      key: 'double',
      ans: 2 * n,
      pre: '$n + $n =',
      expl: 'To podwojenie: $n + $n = 2 × $n = ${2 * n}.',
      gridRows: n <= 10 ? 2 : 0,
      gridCols: n <= 10 ? n : 0,
    );

Q qMoney(int price, int count) {
  final items = pick([
    ['lizak', 'lizaki', 'lizaków'],
    ['naklejka', 'naklejki', 'naklejek'],
    ['batonik', 'batoniki', 'batoników'],
    ['balon', 'balony', 'balonów'],
  ]);
  return Q(
    key: '${price}x$count',
    ans: price * count,
    pre: 'Razem:',
    post: 'zł',
    story: 'Jeden ${items[0]} kosztuje $price zł. Ile zapłacisz za $count ${pl(count, items)}?',
    expl: '$count razy po $price zł → $count × $price = ${price * count} zł.',
  );
}

Q qTwoStep(int t, int k, int add) {
  final plus = _r.nextBool();
  final v = plus ? t * k + add : t * k - add;
  if (!plus && v < 0) return qTwoStep(t, k, 1);
  final op = plus ? '+' : '−';
  return Q(
    key: '${t}x$k',
    ans: v,
    pre: '$t × $k $op $add =',
    expl: 'Najpierw mnożenie: $t × $k = ${t * k}. Potem ${t * k} $op $add = $v.',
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
  Stage(this.name, this.qs, {this.introTable = 0, this.tip, this.passage, this.passageTitle, this.cards = const []});
  bool get hasIntro => introTable > 0 || tip != null || passage != null;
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
  st.add(Stage('Rozgrzewka', [
    for (var i = 0; i < 6; i++)
      () {
        final a = pick(warm);
        return qMul(a, app.weightedK(a, 1).first);
      }()
  ]));
  final ks = app.weightedK(t, 10);
  st.add(Stage(
    'Tabliczka przez $t',
    [for (var i = 0; i < ks.length; i++) i < 3 ? qMiss(t, ks[i]) : qMul(t, ks[i])],
    introTable: (fresh || app.mastery(t) < .3) ? t : 0,
  ));
  final dq = [for (final k in app.weightedK(t, 8)) qDiv(t, k)];
  if (known.isNotEmpty) {
    for (var i = 0; i < 2; i++) {
      dq.add(qDiv(pick(known), 1 + rnd(10)));
    }
  }
  st.add(Stage('Dzielenie', shuffled(dq),
      tip: 'Dzielenie to mnożenie od tyłu: jeśli 3 × 4 = 12, to 12 : 3 = 4 i 12 : 4 = 3.'));
  final pool = [t, ...known];
  st.add(Stage('Zadania z treścią', [qStory(t, 2 + rnd(9)), qStory(pick(pool), 2 + rnd(9)), qStory(pick(pool), 2 + rnd(9))]));
  return Lesson(st);
}

Lesson buildExtra() {
  final pool = app.intro.isEmpty ? [2, 10] : app.intro;
  return Lesson([
    Stage('Trening dodatkowy', [
      for (var i = 0; i < 10; i++)
        () {
          final a = pick(pool);
          final k = app.weightedK(a, 1).first;
          return i % 3 == 2 ? qDiv(a, k) : qMul(a, k);
        }()
    ])
  ], extra: true);
}
