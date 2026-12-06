import 'i18n.dart';
import 'questions.dart';
import 'state.dart';
import 'world.dart';

// ---------------------------------------------------------------------------
// Theme planets: school-style tasks around one topic (like a workbook unit):
// reading + comprehension, word problems, clock / calendar / measures,
// Polish spelling & punctuation, and a mixed boss.
// All texts are original.
// ---------------------------------------------------------------------------

typedef MC = (String q, List<String> opts, int ans, String expl);
typedef Spell = (String word, String right, String wrong, String why);

class ThemeData {
  final String title, text;
  final List<MC> read;
  final List<Q Function()> problems;
  final List<Q Function()> measures;
  final List<Spell> spell;
  final List<(String, String)> punct; // sentence without mark, right mark
  final List<String> alpha; // words to put in alphabetical order
  final List<MC> lang;
  final List<(String, String, String, String)> cards; // emoji, year, title, text
  const ThemeData({
    this.cards = const [],
    required this.title,
    required this.text,
    required this.read,
    required this.problems,
    required this.measures,
    required this.spell,
    required this.punct,
    required this.alpha,
    required this.lang,
  });
}

List<String> get themeStationNames => [tr('Czytaj'), tr('Licz'), tr('Zegar i miary'), tr('Polski'), tr('Boss')];
const themeStationIcons = ['📖', '🧮', '⏰', '✍️', '👾'];

// ---------------------------------------------------------------------------
// Helpers
// ---------------------------------------------------------------------------

Q _mc(String key, MC m, {bool shuffle = true}) {
  final (q, opts, ans, expl) = m;
  if (!shuffle || opts.length == 2) return Q(key: key, ans: ans, pre: '', story: q, choices: opts, expl: expl);
  final order = shuffled([for (var i = 0; i < opts.length; i++) i]);
  return Q(key: key, ans: order.indexOf(ans), pre: '', story: q, choices: [for (final i in order) opts[i]], expl: expl);
}

Q _num(String key, String story, int ans, String expl, {String post = ''}) =>
    Q(key: key, ans: ans, pre: 'Odpowiedź:', post: post, story: story, expl: expl);

/// Picks a different value from [a] in [lo..hi].
int _other(int a, int lo, int hi, Set<int> used) {
  for (var i = 0; i < 50; i++) {
    final v = lo + rnd(hi - lo + 1);
    if (v != a && !used.contains(v)) return v;
  }
  return a + 1;
}

const months = [
  'styczeń', 'luty', 'marzec', 'kwiecień', 'maj', 'czerwiec', //
  'lipiec', 'sierpień', 'wrzesień', 'październik', 'listopad', 'grudzień'
];
const monthsIn = [
  'w styczniu', 'w lutym', 'w marcu', 'w kwietniu', 'w maju', 'w czerwcu', //
  'w lipcu', 'w sierpniu', 'we wrześniu', 'w październiku', 'w listopadzie', 'w grudniu'
];

String roman(int n) {
  const v = [10, 9, 5, 4, 1], s = ['X', 'IX', 'V', 'IV', 'I'];
  var out = '';
  for (var i = 0; i < v.length; i++) {
    while (n >= v[i]) {
      out += s[i];
      n -= v[i];
    }
  }
  return out;
}

String hm(int h, int m) => '$h:${m.toString().padLeft(2, '0')}';

/// "How many hours ... it ended at X. When did it start?" — answer picked on clocks.
Q clockQ(String Function(String dur, String end) story, {List<int> mins = const [0, 15, 30, 45]}) {
  final d = 1 + rnd(3);
  final sh = 8 + rnd(6), sm = pick(mins);
  final eh = sh + d;
  final durTxt = d == 1 ? 'godzinę' : '$d godziny';
  final right = 'clock:${sh % 12}:$sm';
  final w1 = 'clock:${eh % 12}:$sm'; // the end time
  final w2 = 'clock:${(sh + (d == 1 ? 2 : d - 1)) % 12}:${(sm + 30) % 60}';
  final opts = shuffled({right, w1, w2}.toList());
  return Q(
    key: 'th:clock',
    ans: opts.indexOf(right),
    pre: '',
    story: story(durTxt, hm(eh, sm)),
    choices: opts,
    expl: 'Cofamy się o $d ${pl(d, ['godzinę', 'godziny', 'godzin'])} od ${hm(eh, sm)}: to ${hm(sh, sm)}. '
        'Na zegarze krótka wskazówka pokazuje godzinę, a długa minuty.',
  );
}

/// Month written in Roman numerals.
Q romanQ(String Function(String monthIn) story) {
  final m = 1 + rnd(12);
  final used = <int>{m};
  final a = m == 6 ? 4 : (m == 4 ? 6 : _other(m, 1, 12, used));
  used.add(a);
  final b = _other(m, 1, 12, used);
  final opts = shuffled([roman(m), roman(a), roman(b)]);
  return Q(
    key: 'th:roman',
    ans: opts.indexOf(roman(m)),
    pre: '',
    story: '${story(monthsIn[m - 1])} Jak zapisać numer tego miesiąca liczbą rzymską?',
    choices: opts,
    expl: '${months[m - 1][0].toUpperCase()}${months[m - 1].substring(1)} to $m. miesiąc roku, czyli ${roman(m)}. '
        'Pamiętaj: I = 1, V = 5, X = 10. Mniejsza liczba przed większą odejmuje się (IV = 4), po większej dodaje się (VI = 6).',
  );
}

/// Pick the thermometer that shows [t].
Q thermoQ(String Function(int t) story, List<int> temps) {
  final t = pick(temps);
  final w1 = -t;
  final w2 = (t + 5 != w1 && t + 5 <= 30) ? t + 5 : t - 5;
  final opts = shuffled(['thermo:$t', 'thermo:$w1', 'thermo:$w2']);
  return Q(
    key: 'th:thermo',
    ans: opts.indexOf('thermo:$t'),
    pre: '',
    story: story(t),
    choices: opts,
    expl: t < 0
        ? '$t°C to mróz: słupek kończy się PONIŻEJ zera, na kresce ${-t}.'
        : '$t°C to ciepło nad zerem: słupek kończy się POWYŻEJ zera, na kresce $t.',
  );
}

/// Perimeter of a rectangle (or square) a × b.
Q rectQ(String Function(int a, int b) story) {
  final sq = rnd(4) == 0;
  final a = 2 + rnd(8), b = sq ? a : 1 + rnd(a);
  final o = 2 * (a + b);
  return Q(
    key: 'th:rect',
    ans: o,
    pre: 'Odpowiedź:',
    post: 'm',
    story: story(a, b),
    visual: 'rect:$a:$b',
    expl: 'Obwód to suma wszystkich boków: $a + $b + $a + $b = $o m. Krócej: 2 × $a + 2 × $b = $o.',
  );
}

/// Days of a trip in three parts; ask for days or weeks.
Q weeksQ(String Function(int a, int b, int c) story) {
  final w = 1 + rnd(3);
  final total = 7 * w;
  final a = 2 + rnd(total - 6), b = 2 + rnd(total - a - 4), c = total - a - b;
  final askWeeks = rnd(2) == 0;
  return Q(
    key: 'th:weeks',
    ans: askWeeks ? w : total,
    pre: 'Odpowiedź:',
    post: askWeeks ? pl(w, ['tydzień', 'tygodnie', 'tygodni']) : 'dni',
    story: '${story(a, b, c)} ${askWeeks ? 'Ile to tygodni?' : 'Ile dni trwało to razem?'}',
    expl: 'Razem: $a + $b + $c = $total dni. ${askWeeks ? 'Tydzień ma 7 dni, więc $total : 7 = $w.' : ''}',
  );
}

Q unitsQ() {
  final kind = rnd(5);
  final n = 2 + rnd(4);
  return switch (kind) {
    0 => _num('th:units', 'Ile minut to $n ${pl(n, ['godzina', 'godziny', 'godzin'])}?', n * 60, 'Godzina ma 60 minut: $n × 60 = ${n * 60}.', post: 'min'),
    1 => _num('th:units', 'Ile centymetrów ma $n ${pl(n, ['metr', 'metry', 'metrów'])}?', n * 100,
        '1 m = 100 cm, więc $n m = ${n * 100} cm.', post: 'cm'),
    2 => _num('th:units', 'Ile dni to $n ${pl(n, ['tydzień', 'tygodnie', 'tygodni'])}?', n * 7, 'Tydzień ma 7 dni: $n × 7 = ${n * 7}.', post: 'dni'),
    3 => _num('th:units', 'Ile miesięcy to $n ${pl(n, ['rok', 'lata', 'lat'])}?', n * 12, 'Rok ma 12 miesięcy: $n × 12 = ${n * 12}.', post: 'mies.'),
    _ => _num('th:units', 'Ile to pół godziny i kwadrans razem?', 45, 'Pół godziny = 30 min, kwadrans = 15 min. 30 + 15 = 45.',
        post: 'min'),
  };
}

const _alphabet = 'aąbcćdeęfghijklłmnńoóprsśtuvwxyzźż';
int _cmpPl(String a, String b) {
  for (var i = 0; i < a.length && i < b.length; i++) {
    final x = _alphabet.indexOf(a[i]), y = _alphabet.indexOf(b[i]);
    if (x != y) return x.compareTo(y);
  }
  return a.length.compareTo(b.length);
}

Q alphaQ(List<String> words) {
  final w = shuffled(words).take(4).toList();
  final right = [...w]..sort(_cmpPl);
  final opts = <String>{right.join(', ')};
  while (opts.length < 3) {
    opts.add(shuffled(w).join(', '));
  }
  final o = shuffled(opts.toList());
  return Q(
    key: 'th:alpha',
    ans: o.indexOf(right.join(', ')),
    pre: '',
    story: 'Który zestaw jest ułożony w kolejności alfabetycznej?',
    choices: o,
    expl: 'Patrzymy na pierwsze litery: ${right.map((e) => e[0]).join(', ')}. '
        'Gdy pierwsze litery są takie same, porównujemy drugie. Dobrze: ${right.join(', ')}.',
  );
}

Q spellQ(Spell s) {
  final (word, right, wrong, why) = s;
  final full = word.replaceFirst('_', right);
  final opts = shuffled([right, wrong]);
  return Q(
    key: 'th:spell',
    ans: opts.indexOf(right),
    pre: '',
    story: 'Uzupełnij brakującą literę:\n${word.replaceFirst('_', ' … ')}',
    choices: opts,
    expl: '$full — $why.',
  );
}

Q punctQ((String, String) p) {
  final (s, mark) = p;
  const opts = ['.', '!', '?'];
  final why = switch (mark) {
    '?' => 'To pytanie, więc stawiamy znak zapytania.',
    '!' => 'To polecenie albo okrzyk (wyraża emocje), więc stawiamy wykrzyknik.',
    _ => 'To zwykłe zdanie oznajmujące — kończy się kropką.',
  };
  return Q(key: 'th:punct', ans: opts.indexOf(mark), pre: '', story: 'Jaki znak postawić na końcu?\n$s …', choices: opts, expl: why);
}

// ---------------------------------------------------------------------------
// Content
// ---------------------------------------------------------------------------

final _las = ThemeData(
  title: 'Leśne miasto',
  text: '''Ola pojechała z tatą do lasu. Pan leśniczy pokazał im wysoki kopiec przy pniu starej sosny.
— To mrowisko — powiedział. — Nad ziemią jest zbudowane z igieł, gałązek i liści. Ale większa część kryje się pod ziemią: setki małych komór połączonych korytarzami, jak w labiryncie.
W jednym mrowisku może mieszkać nawet sto tysięcy mrówek! Każda ma swoją pracę. Robotnice przynoszą jedzenie, naprawiają mrowisko i opiekują się larwami. Królowa przez cały dzień składa jaja. Gdy ktoś zaatakuje, robotnice bronią się, pryskając kwasem mrówkowym.
— Mrówki to sprzątacze lasu — dodał leśniczy. — Zjadają owady, które szkodzą drzewom. Dlatego mrowiska są w Polsce chronione. Nie wolno ich rozkopywać ani niszczyć.
Ola obiecała, że będzie oglądać mrówki tylko z daleka.''',
  read: [
    ('Gdzie leśniczy pokazał mrowisko?', ['przy pniu starej sosny', 'nad rzeką', 'na środku łąki'], 0,
        'W tekście: „wysoki kopiec przy pniu starej sosny”.'),
    ('Z czego zbudowana jest część mrowiska nad ziemią?', ['z igieł, gałązek i liści', 'z piasku i kamieni', 'z błota i trawy'], 0,
        'Leśniczy mówi, że mrowisko nad ziemią jest z igieł, gałązek i liści.'),
    ('Kto w mrowisku składa jaja?', ['robotnice', 'królowa', 'leśniczy'], 1, 'Jaja składa królowa — przez cały dzień.'),
    ('Czym bronią się robotnice?', ['kwasem mrówkowym', 'żądłem', 'ostrymi kolcami'], 0, 'Robotnice pryskają kwasem mrówkowym.'),
    ('Dlaczego mrówki to „sprzątacze lasu”?', ['zjadają owady, które szkodzą drzewom', 'zamiatają leśne ścieżki', 'zbierają śmieci po ludziach'],
        0, 'Mrówki zjadają szkodniki drzew.'),
    ('Ile mrówek może mieszkać w jednym mrowisku?', ['sto', 'tysiąc', 'sto tysięcy'], 2, 'Nawet sto tysięcy, czyli 100 000!'),
    ('Mrowiska w Polsce są chronione.', ['Prawda', 'Fałsz'], 0, 'Prawda — nie wolno ich niszczyć.'),
    ('Większa część mrowiska jest nad ziemią.', ['Prawda', 'Fałsz'], 1, 'Fałsz — większa część kryje się pod ziemią.'),
  ],
  problems: [
    () {
      final a = 60 + rnd(40), b = 20 + rnd(a - 30);
      return _num('las:book', 'Książka „Tajemnice lasu” ma $a stron. Ola przeczytała już $b. Ile stron zostało jej do przeczytania?',
          a - b, '$a − $b = ${a - b}. Sprawdzenie: ${a - b} + $b = $a.', post: 'stron');
    },
    () {
      final p = 3 + rnd(7), k = 3 + rnd(7);
      return _num('las:album', 'Ola wkleiła zdjęcia grzybów do albumu: na $p stronach, po $k zdjęć na każdej. Ile zdjęć jest w albumie?',
          p * k, '$p stron po $k zdjęć: $p × $k = ${p * k}.', post: 'zdjęć');
    },
    () {
      final x = 45 + rnd(45), y = 11 + rnd(25);
      return _num('las:price', 'Lornetka kosztowała $x zł, a atlas grzybów był o $y zł tańszy. Ile kosztował atlas?', x - y,
          '„O $y zł tańszy” — odejmujemy: $x − $y = ${x - y} zł.', post: 'zł');
    },
    () {
      final a = 15 + rnd(35), b = 12 + rnd(35);
      return _num('las:cones', 'Ola zebrała $a szyszek, a tata $b. Ile szyszek zebrali razem?', a + b, '$a + $b = ${a + b}.',
          post: 'szyszek');
    },
    () {
      final k = 2 + rnd(5), m = 3 + rnd(7);
      return _num('las:div', 'Leśniczy posadził ${k * m} małych drzewek w $k równych rzędach. Ile drzewek jest w każdym rzędzie?', m,
          '${k * m} : $k = $m, bo $k × $m = ${k * m}.', post: 'drzewek');
    },
    () {
      final a = 3 + rnd(6), n = 2 + rnd(4);
      return _num('las:times', 'Ola znalazła $a żołędzi, a tata $n razy więcej. Ile żołędzi znalazł tata?',
          a * n, '„$n razy więcej” to mnożenie: $a × $n = ${a * n}.', post: 'żołędzi');
    },
  ],
  measures: [
    () => clockQ((d, e) => 'Ola obserwowała mrówki przez $d. Skończyła o $e. O której zaczęła? Wskaż zegar.'),
    () => romanQ((m) => 'Ola była w lesie $m.'),
    () => thermoQ((t) => 'Rano w lesie było $t°C. Który termometr to pokazuje?', [-10, -5, 5, 10, 15, 20]),
    () => rectQ((a, b) => 'Leśniczy chce ogrodzić siatką ${a == b ? 'kwadratowy' : 'prostokątny'} kawałek lasu z młodymi drzewkami: '
        '$a m na $b m. Ile metrów siatki potrzebuje?'),
    () => weeksQ((a, b, c) => 'Ola była na obozie leśnym: $a dni spała w namiocie, $b w schronisku, a ostatnie $c dni u leśniczego.'),
    unitsQ,
  ],
  spell: [
    ('mr_wka', 'ó', 'u', 'bo mrowisko — ó wymienia się na o'),
    ('dr_żka', 'ó', 'u', 'bo droga — ó wymienia się na o'),
    ('n_żka', 'ó', 'u', 'bo noga — ó wymienia się na o'),
    ('d_ewo', 'rz', 'ż', 'po literze d piszemy rz'),
    ('g_yb', 'rz', 'ż', 'po literze g piszemy rz'),
    ('k_ak', 'rz', 'ż', 'po literze k piszemy rz'),
    ('b_oza', 'rz', 'ż', 'po literze b piszemy rz'),
    ('w_os', 'rz', 'ż', 'po literze w piszemy rz'),
  ],
  punct: [
    ('Czy mrówki są pożyteczne', '?'),
    ('Nie niszcz mrowiska', '!'),
    ('W lesie rosną sosny i dęby', '.'),
    ('Ale ogromne mrowisko', '!'),
    ('Gdzie mieszka królowa mrówek', '?'),
    ('Leśniczy opiekuje się lasem', '.'),
  ],
  alpha: ['mrówka', 'las', 'sosna', 'królowa', 'igła', 'dąb', 'wiewiórka', 'grzyb', 'larwa', 'kopiec'],
  lang: [
    ('Dokończ: Pracowity jak …', ['mrówka', 'leniwiec', 'kamień'], 0, 'Mówimy „pracowity jak mrówka”, bo mrówki ciągle pracują.'),
    ('Które słowo to czynność (co robi?)', ['buduje', 'mrowisko', 'zielony'], 0, '„Buduje” mówi, co ktoś robi — to czasownik.'),
    ('Które słowo to nazwa zwierzęcia?', ['wiewiórka', 'szumi', 'wysoki'], 0, 'Wiewiórka to zwierzę (rzeczownik).'),
    ('Wyraz przeciwny do „wysoki”:', ['niski', 'duży', 'zielony'], 0, 'Wysoki ↔ niski.'),
    ('Co NIE jest drzewem?', ['paproć', 'sosna', 'brzoza'], 0, 'Paproć to roślina, ale nie drzewo.'),
  ],
);

final _laka = ThemeData(
  title: 'Brzęczące lato',
  text: '''Kuba spędzał wakacje u babci na wsi. Za domem rozciągała się łąka pełna kwiatów: maków, chabrów i koniczyny. Nad nią unosił się wesoły brzęk.
— To pszczoły — wyjaśniła babcia. — Zbierają z kwiatów słodki nektar i pyłek. Z nektaru robią w ulu miód.
W ulu mieszka jedna królowa i tysiące robotnic. Robotnice latają do kwiatów, budują plastry z wosku i karmią młode pszczoły. Pszczoła ma żądło, ale używa go tylko w obronie. Gdy siedzisz spokojnie, nic ci nie zrobi.
Na łące Kuba zobaczył też kolorowe motyle. Babcia opowiedziała mu, że każdy motyl był kiedyś gąsienicą. Gąsienica zamienia się w poczwarkę, a z poczwarki wylatuje motyl.
— Pszczoły i motyle przenoszą pyłek z kwiatka na kwiatek — dodała babcia. — Dzięki nim rosną owoce w naszym sadzie.''',
  read: [
    ('Gdzie Kuba spędzał wakacje?', ['u babci na wsi', 'nad morzem', 'w górach'], 0, 'Kuba był u babci na wsi.'),
    ('Co pszczoły zbierają z kwiatów?', ['nektar i pyłek', 'liście i płatki', 'wodę i piasek'], 0, 'Pszczoły zbierają nektar i pyłek.'),
    ('Z czego pszczoły robią miód?', ['z nektaru', 'z wosku', 'z liści'], 0, 'Miód powstaje z nektaru.'),
    ('Z czego zbudowane są plastry w ulu?', ['z wosku', 'z miodu', 'z gałązek'], 0, 'Robotnice budują plastry z wosku.'),
    ('Kim był motyl, zanim zaczął latać?', ['gąsienicą, potem poczwarką', 'pszczołą', 'kijanką'], 0,
        'Gąsienica → poczwarka → motyl.'),
    ('Dlaczego pszczoły są ważne dla sadu?', ['przenoszą pyłek, więc rosną owoce', 'odstraszają ptaki', 'podlewają drzewa'], 0,
        'Przenosząc pyłek, pszczoły pomagają roślinom wydać owoce.'),
    ('Pszczoła używa żądła tylko w obronie.', ['Prawda', 'Fałsz'], 0, 'Prawda — gdy siedzisz spokojnie, nic ci nie zrobi.'),
    ('W ulu mieszka wiele królowych.', ['Prawda', 'Fałsz'], 1, 'Fałsz — w ulu jest jedna królowa.'),
  ],
  problems: [
    () {
      final s = 3 + rnd(7), j = 2 + rnd(8);
      return _num('laka:jars', 'Babcia rozlała miód do słoików: $s półek, na każdej $j słoików. Ile słoików miodu ma babcia?', s * j,
          '$s × $j = ${s * j}.', post: 'słoików');
    },
    () {
      final a = 30 + rnd(50), b = 10 + rnd(a - 15);
      return _num('laka:flowers', 'Na łące kwitło $a maków. Kuba policzył, że $b już przekwitło. Ile maków jeszcze kwitnie?', a - b,
          '$a − $b = ${a - b}.', post: 'maków');
    },
    () {
      final x = 25 + rnd(40), y = 8 + rnd(15);
      return _num('laka:price', 'Słoik miodu kosztuje $x zł, a świeca z wosku jest o $y zł droższa. Ile kosztuje świeca?', x + y,
          '„O $y zł droższa” — dodajemy: $x + $y = ${x + y} zł.', post: 'zł');
    },
    () {
      final k = 2 + rnd(4), m = 4 + rnd(6);
      return _num('laka:div', 'Kuba zerwał ${k * m} kwiatów i zrobił z nich $k jednakowe bukiety. Ile kwiatów jest w jednym bukiecie?', m,
          '${k * m} : $k = $m.', post: 'kwiatów');
    },
    () {
      final n = 3 + rnd(6);
      return _num('laka:legs', 'Owad ma 6 nóg. Ile nóg ma razem $n pszczół?', 6 * n, '$n × 6 = ${6 * n}.', post: 'nóg');
    },
    () {
      final a = 12 + rnd(30), b = 15 + rnd(30), c = 5 + rnd(20);
      return _num('laka:sum', 'Kuba widział rano $a motyli, w południe $b, a wieczorem $c. Ile motyli widział razem?', a + b + c,
          '$a + $b + $c = ${a + b + c}.', post: 'motyli');
    },
  ],
  measures: [
    () => clockQ((d, e) => 'Kuba pomagał babci przy ulach przez $d. Skończył o $e. O której zaczął? Wskaż zegar.'),
    () => romanQ((m) => 'Lipy najpiękniej pachną $m.'),
    () => thermoQ((t) => 'W południe na łące było $t°C. Który termometr to pokazuje?', [15, 20, 25, 10]),
    () => rectQ((a, b) => 'Babcia ma ${a == b ? 'kwadratowy' : 'prostokątny'} ogródek z kwiatami dla pszczół: $a m na $b m. '
        'Ile metrów płotka trzeba, żeby go ogrodzić?'),
    () => weeksQ((a, b, c) => 'Kuba był u babci: $a dni w czerwcu, $b dni w lipcu i jeszcze $c dni w sierpniu.'),
    unitsQ,
  ],
  spell: [
    ('t_miel', 'rz', 'ż', 'po literze t piszemy rz'),
    ('p_yroda', 'rz', 'ż', 'po literze p piszemy rz'),
    ('pszcz_łka', 'ó', 'u', 'bo pszczoła — ó wymienia się na o'),
    ('kwiat_w', 'ó', 'u', 'zakończenie -ów piszemy przez ó'),
    ('mi_d', 'ó', 'u', 'bo miody — ó wymienia się na o'),
    ('kr_wka', 'ó', 'u', 'bo krowa — ó wymienia się na o'),
    ('ogr_d', 'ó', 'u', 'bo ogrody — ó wymienia się na o'),
    ('k_ew', 'rz', 'ż', 'po literze k piszemy rz'),
  ],
  punct: [
    ('Czy pszczoła mnie użądli', '?'),
    ('Uważaj, tam jest ul', '!'),
    ('Motyl usiadł na maku', '.'),
    ('Jaki pyszny miód', '!'),
    ('Ile pszczół mieszka w ulu', '?'),
    ('Babcia ma trzy ule', '.'),
  ],
  alpha: ['pszczoła', 'motyl', 'mak', 'ul', 'miód', 'łąka', 'koniczyna', 'gąsienica', 'babcia', 'wosk'],
  lang: [
    ('Dokończ: Pracowita jak …', ['pszczółka', 'kamień', 'chmura'], 0, 'Mówimy też „pracowita jak pszczółka”.'),
    ('Które słowo to czynność?', ['brzęczy', 'pszczoła', 'żółty'], 0, '„Brzęczy” mówi, co robi pszczoła.'),
    ('Jaki jest miód? Wybierz cechę:', ['słodki', 'leci', 'ul'], 0, '„Słodki” opisuje miód — to przymiotnik.'),
    ('Wyraz przeciwny do „ciepło”:', ['zimno', 'gorąco', 'jasno'], 0, 'Ciepło ↔ zimno.'),
    ('Co NIE jest owadem?', ['pająk', 'pszczoła', 'motyl'], 0, 'Pająk ma 8 nóg — to nie owad. Owady mają 6 nóg.'),
  ],
);

final _morze = ThemeData(
  title: 'Nad Bałtykiem',
  text: '''Zosia z rodzicami pojechała nad Morze Bałtyckie. Pierwszego dnia spacerowała po szerokiej, piaszczystej plaży. Fale szumiały, a nad wodą krzyczały białe mewy.
Na brzegu Zosia znalazła mały, żółty kamyk. Tata wyjaśnił, że to bursztyn. Bursztyn powstał bardzo dawno temu z żywicy drzew i przez tysiące lat stwardniał jak kamień.
Następnego dnia rodzina popłynęła statkiem do fokarium. Foki to ssaki, które świetnie pływają, ale odpoczywają na lądzie. Opiekunka opowiedziała, że kiedyś fok w Bałtyku było bardzo mało. Ludzie zaczęli je chronić i teraz znów można je spotkać na plażach.
— Jeśli zobaczysz fokę na piasku, nie podchodź do niej — powiedziała. — Ona tylko odpoczywa.
W Bałtyku żyją też ryby, na przykład dorsze i śledzie. Zosia postanowiła, że nigdy nie zostawi śmieci na plaży.''',
  read: [
    ('Jakie ptaki krzyczały nad wodą?', ['mewy', 'wróble', 'bociany'], 0, 'Nad wodą krzyczały białe mewy.'),
    ('Z czego powstał bursztyn?', ['z żywicy drzew', 'z muszli', 'z piasku'], 0, 'Bursztyn powstał z żywicy drzew.'),
    ('Czym popłynęła rodzina do fokarium?', ['statkiem', 'kajakiem', 'pociągiem'], 0, 'Popłynęli statkiem.'),
    ('Kim są foki?', ['ssakami', 'rybami', 'ptakami'], 0, 'Foki to ssaki.'),
    ('Co zrobić, gdy zobaczysz fokę na plaży?', ['nie podchodzić', 'pogłaskać ją', 'zanieść ją do wody'], 0,
        'Nie podchodzimy — foka tylko odpoczywa.'),
    ('Jakie ryby żyją w Bałtyku według tekstu?', ['dorsze i śledzie', 'rekiny i płaszczki', 'karpie i szczupaki'], 0,
        'W tekście: dorsze i śledzie.'),
    ('Kiedyś fok w Bałtyku było bardzo mało.', ['Prawda', 'Fałsz'], 0, 'Prawda — potem ludzie zaczęli je chronić.'),
    ('Bursztyn powstał w zeszłym roku.', ['Prawda', 'Fałsz'], 1, 'Fałsz — powstawał przez tysiące lat.'),
  ],
  problems: [
    () {
      final a = 20 + rnd(40), b = 10 + rnd(30);
      return _num('morze:shells', 'Zosia zebrała $a muszelek, a jej brat $b. Ile muszelek mają razem?', a + b, '$a + $b = ${a + b}.',
          post: 'muszelek');
    },
    () {
      final r = 3 + rnd(7), m = 4 + rnd(6);
      return _num('morze:boat', 'Na statku jest $r rzędów ławek, po $m miejsc w rzędzie. Ile osób może usiąść?', r * m,
          '$r × $m = ${r * m}.', post: 'osób');
    },
    () {
      final x = 50 + rnd(40), y = 12 + rnd(25);
      return _num('morze:price', 'Bilet na statek kosztował $x zł, a bilet do fokarium był o $y zł tańszy. Ile kosztował bilet do fokarium?',
          x - y, '$x − $y = ${x - y} zł.', post: 'zł');
    },
    () {
      final k = 2 + rnd(4), m = 3 + rnd(7);
      return _num('morze:div', 'Opiekunka podzieliła ${k * m} ryb po równo między $k foki. Ile ryb dostała każda foka?', m,
          '${k * m} : $k = $m.', post: 'ryb');
    },
    () {
      final a = 70 + rnd(29), b = 25 + rnd(40);
      return _num('morze:book', 'Przewodnik „Morze i jego mieszkańcy” ma $a stron. Zosia przeczytała $b. Ile stron zostało?', a - b,
          '$a − $b = ${a - b}.', post: 'stron');
    },
    () {
      final n = 2 + rnd(4), a = 4 + rnd(6);
      return _num('morze:times', 'Zosia znalazła $a bursztynów, a tata $n razy więcej. Ile bursztynów znalazł tata?', a * n,
          '$a × $n = ${a * n}.', post: 'bursztynów');
    },
  ],
  measures: [
    () => clockQ((d, e) => 'Rejs statkiem trwał $d. Statek wrócił do portu o $e. O której wypłynął? Wskaż zegar.'),
    () => romanQ((m) => 'Zosia była nad morzem $m.'),
    () => thermoQ((t) => 'Woda w morzu miała $t°C. Który termometr to pokazuje?', [15, 20, 10, 5]),
    () => rectQ((a, b) => 'Zosia narysowała na piasku ${a == b ? 'kwadratowy' : 'prostokątny'} zamek: $a m na $b m. '
        'Ile metrów ma jego obwód?'),
    () => weeksQ((a, b, c) => 'Rodzina była nad morzem: $a dni w Gdańsku, $b dni w Łebie i $c dni w Helu.'),
    unitsQ,
  ],
  spell: [
    ('mo_e', 'rz', 'ż', 'bo morski — rz wymienia się na r'),
    ('b_eg', 'rz', 'ż', 'po literze b piszemy rz'),
    ('p_ypływ', 'rz', 'ż', 'po literze p piszemy rz'),
    ('k_yk', 'rz', 'ż', 'po literze k piszemy rz'),
    ('ł_dka', 'ó', 'u', 'bo łodzie — ó wymienia się na o'),
    ('statk_w', 'ó', 'u', 'zakończenie -ów piszemy przez ó'),
    ('t_cina', 'rz', 'ż', 'po literze t piszemy rz'),
  ],
  punct: [
    ('Czy foki umieją pływać', '?'),
    ('Nie podchodź do foki', '!'),
    ('Mewy latają nad plażą', '.'),
    ('Jaki piękny bursztyn', '!'),
    ('Kiedy odpływa statek', '?'),
    ('W Bałtyku żyją dorsze', '.'),
  ],
  alpha: ['foka', 'mewa', 'bursztyn', 'statek', 'plaża', 'dorsz', 'śledź', 'fala', 'muszla', 'port'],
  lang: [
    ('Które słowo to czynność?', ['pływa', 'foka', 'mokry'], 0, '„Pływa” mówi, co robi foka.'),
    ('Wyraz przeciwny do „głęboki”:', ['płytki', 'mokry', 'niebieski'], 0, 'Głęboki ↔ płytki.'),
    ('Które zwierzę to ssak?', ['foka', 'dorsz', 'mewa'], 0, 'Foka to ssak. Dorsz to ryba, a mewa to ptak.'),
    ('Jaka jest plaża w tekście?', ['piaszczysta', 'kamienista', 'trawiasta'], 0, 'W tekście: „piaszczystej plaży”.'),
    ('Co pasuje do słowa „morze”?', ['fale', 'liście', 'śnieg'], 0, 'Na morzu są fale.'),
  ],
);

final _zima = ThemeData(
  title: 'Zimowy las',
  text: '''Spadł pierwszy śnieg. Antek z mamą poszli do parku przy lesie, żeby powiesić karmnik dla ptaków.
— Jak zwierzęta przetrwają taki mróz? — zapytał Antek.
Mama wyjaśniła, że każde zwierzę ma swój sposób. Niedźwiedź przesypia zimę w gawrze, a jeż chowa się pod stertą liści i zapada w sen zimowy. Wiewiórka nie śpi całą zimę. Jesienią schowała orzechy i żołędzie w różnych kryjówkach, a teraz ich szuka.
Niektóre ptaki, na przykład bociany, odleciały jesienią do ciepłych krajów. Inne, jak sikorki i wróble, zostały w Polsce. Zimą trudno im znaleźć jedzenie, dlatego ludzie dokarmiają je ziarnem i słoniną.
— Pamiętaj, nie dajemy ptakom chleba — dodała mama. — Szkodzi im.
Antek nasypał ziaren do karmnika. Po chwili przyleciały dwie sikorki.''',
  read: [
    ('Po co Antek z mamą poszli do parku?', ['żeby powiesić karmnik', 'żeby lepić bałwana', 'żeby jeździć na sankach'], 0,
        'Poszli powiesić karmnik dla ptaków.'),
    ('Gdzie niedźwiedź przesypia zimę?', ['w gawrze', 'w dziupli', 'w gnieździe'], 0, 'Niedźwiedź śpi w gawrze.'),
    ('Co robi wiewiórka zimą?', ['szuka schowanych orzechów', 'śpi całą zimę', 'odlatuje'], 0,
        'Wiewiórka nie śpi — szuka zapasów z jesieni.'),
    ('Które ptaki odleciały do ciepłych krajów?', ['bociany', 'sikorki', 'wróble'], 0, 'Bociany odlatują jesienią.'),
    ('Czym ludzie dokarmiają ptaki zimą?', ['ziarnem i słoniną', 'chlebem', 'cukierkami'], 0, 'Ziarnem i słoniną.'),
    ('Dlaczego nie dajemy ptakom chleba?', ['bo im szkodzi', 'bo jest za drogi', 'bo ptaki go nie widzą'], 0, 'Chleb szkodzi ptakom.'),
    ('Jeż zimą zapada w sen.', ['Prawda', 'Fałsz'], 0, 'Prawda — chowa się pod liśćmi i śpi.'),
    ('Sikorki odlatują na zimę.', ['Prawda', 'Fałsz'], 1, 'Fałsz — sikorki zostają w Polsce.'),
  ],
  problems: [
    () {
      final a = 20 + rnd(40), b = 5 + rnd(a - 10);
      return _num('zima:nuts', 'Wiewiórka schowała jesienią $a orzechów. Zimą zjadła już $b. Ile orzechów jej zostało?', a - b,
          '$a − $b = ${a - b}.', post: 'orzechów');
    },
    () {
      final d = 3 + rnd(5), g = 2 + rnd(8);
      return _num('zima:seeds', 'Antek codziennie sypie do karmnika $g garści ziaren. Ile garści wysypie przez $d dni?', g * d,
          '$d × $g = ${g * d}.', post: 'garści');
    },
    () {
      final x = 30 + rnd(40), y = 9 + rnd(20);
      return _num('zima:price', 'Sanki kosztowały $x zł, a karmnik był o $y zł tańszy. Ile kosztował karmnik?', x - y,
          '$x − $y = ${x - y} zł.', post: 'zł');
    },
    () {
      final k = 2 + rnd(4), m = 3 + rnd(7);
      return _num('zima:div', 'Mama pokroiła ${k * m} kawałków słoniny i rozwiesiła je równo w $k karmnikach. Ile kawałków jest w jednym karmniku?',
          m, '${k * m} : $k = $m.', post: 'kawałków');
    },
    () {
      final a = 8 + rnd(15), b = 5 + rnd(15);
      return _num('zima:birds', 'Do karmnika przyleciało $a sikorek i $b wróbli. Ile ptaków przyleciało razem?', a + b,
          '$a + $b = ${a + b}.', post: 'ptaków');
    },
    () {
      final n = 2 + rnd(4), a = 3 + rnd(6);
      return _num('zima:snowman', 'Antek ulepił $a bałwanków, a jego klasa $n razy więcej. Ile bałwanków ulepiła klasa?', a * n,
          '$a × $n = ${a * n}.', post: 'bałwanków');
    },
  ],
  measures: [
    () => clockQ((d, e) => 'Antek jeździł na sankach przez $d. Wrócił do domu o $e. O której wyszedł? Wskaż zegar.'),
    () => romanQ((m) => 'Pierwszy śnieg spadł $m.'),
    () => thermoQ((t) => 'Termometr za oknem pokazuje $t°C. Który to termometr?', [-15, -10, -5, 5, -20]),
    () => rectQ((a, b) => 'Na ${a == b ? 'kwadratowym' : 'prostokątnym'} lodowisku o bokach $a m i $b m trzeba postawić bandę dookoła. '
        'Ile metrów bandy potrzeba?'),
    () => weeksQ((a, b, c) => 'Ferie Antka: $a dni u dziadków, $b dni na nartach i $c dni w domu.'),
    unitsQ,
  ],
  spell: [
    ('mr_z', 'ó', 'u', 'bo mrozy — ó wymienia się na o'),
    ('st_g', 'ó', 'u', 'bo stogi — ó wymienia się na o'),
    ('ł_żko', 'ó', 'u', 'bo łoże — ó wymienia się na o'),
    ('ptak_w', 'ó', 'u', 'zakończenie -ów piszemy przez ó'),
    ('p_ezimować', 'rz', 'ż', 'po literze p piszemy rz'),
    ('g_ać', 'rz', 'ż', 'po literze g piszemy rz'),
    ('pot_eba', 'rz', 'ż', 'po literze t piszemy rz'),
  ],
  punct: [
    ('Czy jeż śpi zimą', '?'),
    ('Nie dawaj ptakom chleba', '!'),
    ('Sikorki przyleciały do karmnika', '.'),
    ('Ale dziś mróz', '!'),
    ('Gdzie wiewiórka schowała orzechy', '?'),
    ('Niedźwiedź śpi w gawrze', '.'),
  ],
  alpha: ['jeż', 'sikorka', 'mróz', 'gawra', 'karmnik', 'niedźwiedź', 'wiewiórka', 'bocian', 'śnieg', 'zima'],
  lang: [
    ('Które słowo to czynność?', ['śpi', 'jeż', 'zimny'], 0, '„Śpi” mówi, co robi jeż.'),
    ('Wyraz przeciwny do „zima”:', ['lato', 'śnieg', 'mróz'], 0, 'Zima ↔ lato.'),
    ('Który ptak odlatuje na zimę?', ['bocian', 'sikorka', 'wróbel'], 0, 'Bocian odlatuje do ciepłych krajów.'),
    ('Jaki jest śnieg? Wybierz cechę:', ['biały', 'pada', 'zima'], 0, '„Biały” opisuje śnieg.'),
    ('Co robi niedźwiedź zimą?', ['śpi w gawrze', 'buduje gniazdo', 'odlatuje'], 0, 'Niedźwiedź przesypia zimę.'),
  ],
);

final themeData = <int, ThemeData>{
  11: _las, 12: _laka, 13: _morze, 14: _zima, 15: _halloween, 16: _swieta, 17: _wielkanoc, 18: _historia, //
};

final _halloween = ThemeData(
  title: 'Noc dyń i nietoperzy',
  text: '''Pod koniec października Maja z bratem wydrążyli wielką dynię. Wycięli w niej oczy i uśmiech, a w środku postawili lampion. Wieczorem dynia świeciła na parapecie jak latarnia.
Dynia to warzywo. Rośnie na długich pędach przy ziemi i może być naprawdę ogromna. Z jej miąższu można ugotować zupę, a pestki są smaczne i zdrowe.
Kiedy zrobiło się ciemno, nad ogrodem przeleciały nietoperze. Nietoperz to jedyny ssak, który naprawdę lata. W dzień śpi, wisząc głową w dół, a nocą poluje na komary i ćmy. W ciemności „widzi uszami”: wydaje cichutkie piski i słucha, jak odbijają się od przeszkód.
Na gałęzi starej lipy siedziała sowa. Sowy też polują nocą. Potrafią obrócić głowę prawie do tyłu i latają zupełnie bezszelestnie.
— Noc wcale nie jest straszna — powiedziała Maja. — Po prostu wtedy pracują inne zwierzęta!''',
  read: [
    ('Co Maja postawiła w środku dyni?', ['lampion', 'kwiatek', 'cukierki'], 0, 'W środku dyni stał lampion.'),
    ('Czym jest dynia?', ['warzywem', 'owocem z drzewa', 'grzybem'], 0, 'W tekście: dynia to warzywo.'),
    ('Kiedy nietoperze polują?', ['nocą', 'w południe', 'rano'], 0, 'Nietoperze polują nocą.'),
    ('Jak śpi nietoperz?', ['wisząc głową w dół', 'w gnieździe', 'pod ziemią'], 0, 'Nietoperz śpi głową w dół.'),
    ('Jak nietoperz „widzi” w ciemności?', ['słucha odbitych pisków', 'świeci oczami', 'węchem'], 0,
        'Wydaje piski i słucha echa — „widzi uszami”.'),
    ('Na co polują nietoperze?', ['na komary i ćmy', 'na myszy', 'na ryby'], 0, 'Na komary i ćmy.'),
    ('Sowy latają bezszelestnie.', ['Prawda', 'Fałsz'], 0, 'Prawda — sowa leci zupełnie cicho.'),
    ('Nietoperz to ptak.', ['Prawda', 'Fałsz'], 1, 'Fałsz — nietoperz to ssak, który lata.'),
  ],
  problems: [
    () {
      final d = 3 + rnd(6), p = 3 + rnd(7);
      return _num('hw:seeds', 'Maja wyjęła pestki z $d dyń, z każdej po $p garści. Ile garści pestek ma razem?', d * p, '$d × $p = ${d * p}.',
          post: 'garści');
    },
    () {
      final a = 40 + rnd(50), b = 12 + rnd(a - 20);
      return _num('hw:candy', 'W misce było $a cukierków. Dzieci zjadły $b. Ile cukierków zostało?', a - b, '$a − $b = ${a - b}.',
          post: 'cukierków');
    },
    () {
      final k = 2 + rnd(4), m = 3 + rnd(7);
      return _num('hw:div', 'Brat rozdzielił ${k * m} lampionów po równo na $k okna. Ile lampionów stoi w każdym oknie?', m,
          '${k * m} : $k = $m.', post: 'lampionów');
    },
    () {
      final x = 15 + rnd(30), y = 6 + rnd(12);
      return _num('hw:price', 'Duża dynia kosztowała $x zł, a mała była o $y zł tańsza. Ile kosztowała mała dynia?', x - y,
          '$x − $y = ${x - y} zł.', post: 'zł');
    },
    () {
      final n = 2 + rnd(4), a = 4 + rnd(6);
      return _num('hw:bats', 'Rano Maja widziała $a nietoperzy, a wieczorem $n razy więcej. Ile nietoperzy widziała wieczorem?', a * n,
          '$a × $n = ${a * n}.', post: 'nietoperzy');
    },
    () {
      final a = 20 + rnd(40), b = 15 + rnd(40);
      return _num('hw:sum', 'Nietoperz zjadł w nocy $a komarów i $b ciem. Ile owadów zjadł razem?', a + b, '$a + $b = ${a + b}.',
          post: 'owadów');
    },
  ],
  measures: [
    () => clockQ((d, e) => 'Maja i brat drążyli dynię przez $d. Skończyli o $e. O której zaczęli? Wskaż zegar.'),
    () => romanQ((m) => 'Dynie zbiera się $m.'),
    () => thermoQ((t) => 'W noc Halloween było $t°C. Który termometr to pokazuje?', [5, 10, -5, 0, 15]),
    () => rectQ((a, b) => 'Grządka z dyniami ma ${a == b ? 'kształt kwadratu' : 'kształt prostokąta'}: $a m na $b m. Ile metrów płotka trzeba dookoła?'),
    unitsQ,
  ],
  spell: [
    ('s_wa', 'o', 'ó', 'sowa piszemy przez zwykłe o'),
    ('n_c', 'o', 'ó', 'noc piszemy przez zwykłe o'),
    ('g_ra', 'ó', 'u', 'bo górski — ó wymienia się na o'),
    ('nietope_', 'rz', 'ż', 'zakończenie -erz piszemy przez rz (nietoperz, rycerz)'),
    ('st_aszny', 'rz', 'ż', 'po literze t piszemy rz'),
    ('dyni_w', 'ó', 'u', 'zakończenie -ów piszemy przez ó'),
    ('k_t', 'o', 'ó', 'kot piszemy przez zwykłe o'),
  ],
  punct: [
    ('Czy nietoperz to ptak', '?'),
    ('Ale wielka dynia', '!'),
    ('Sowa siedzi na lipie', '.'),
    ('Uważaj na świecę', '!'),
    ('Kiedy polują sowy', '?'),
    ('Dynia świeci na parapecie', '.'),
  ],
  alpha: ['dynia', 'nietoperz', 'sowa', 'lampion', 'noc', 'komar', 'pestka', 'ćma', 'księżyc', 'brat'],
  lang: [
    ('Które słowo to czynność?', ['świeci', 'dynia', 'ciemny'], 0, '„Świeci” mówi, co robi dynia.'),
    ('Wyraz przeciwny do „ciemno”:', ['jasno', 'nocą', 'straszno'], 0, 'Ciemno ↔ jasno.'),
    ('Które zwierzę to ssak, który lata?', ['nietoperz', 'sowa', 'ćma'], 0, 'Nietoperz to latający ssak.'),
    ('Jaka jest dynia? Wybierz cechę:', ['pomarańczowa', 'świeci', 'pestka'], 0, '„Pomarańczowa” opisuje dynię.'),
    ('Kiedy jest Halloween?', ['31 października', '24 grudnia', '1 czerwca'], 0, 'Halloween jest 31 października.'),
  ],
);

final _swieta = ThemeData(
  title: 'Wigilia u babci',
  text: '''24 grudnia cała rodzina Kasi przyjechała do babci. Rano ubierali choinkę: bombki, łańcuchy i złotą gwiazdę na czubku.
Kiedy zrobiło się ciemno, Kasia stanęła przy oknie. W Polsce wieczerzę wigilijną zaczyna się, gdy na niebie pojawi się pierwsza gwiazdka.
— Jest! — zawołała Kasia.
Przed kolacją wszyscy podzielili się opłatkiem i złożyli sobie życzenia. Na stole stało dwanaście potraw: barszcz z uszkami, pierogi, ryba, kompot z suszu i inne. Pod obrusem leżało trochę sianka, a przy stole zostawiono jedno puste miejsce dla niespodziewanego gościa.
Po kolacji rodzina śpiewała kolędy, a pod choinką czekały prezenty. Babcia opowiedziała, że w Wigilię zwierzęta podobno mówią ludzkim głosem.
— Sprawdzę to u naszego kota! — zaśmiała się Kasia.''',
  read: [
    ('Kiedy jest Wigilia?', ['24 grudnia', '31 grudnia', '6 grudnia'], 0, 'Wigilia jest 24 grudnia.'),
    ('Kiedy zaczyna się wieczerzę wigilijną?', ['gdy pojawi się pierwsza gwiazdka', 'w południe', 'o północy'], 0,
        'Czekamy na pierwszą gwiazdkę.'),
    ('Czym dzielimy się przed kolacją?', ['opłatkiem', 'chlebem', 'pierogiem'], 0, 'Dzielimy się opłatkiem i składamy życzenia.'),
    ('Ile potraw stało na stole?', ['dwanaście', 'pięć', 'dwadzieścia'], 0, 'Tradycyjnie jest 12 potraw.'),
    ('Dla kogo jest puste miejsce przy stole?', ['dla niespodziewanego gościa', 'dla kota', 'dla Mikołaja'], 0,
        'Dla niespodziewanego gościa.'),
    ('Co leżało pod obrusem?', ['sianko', 'prezenty', 'bombki'], 0, 'Pod obrusem kładzie się trochę sianka.'),
    ('Po kolacji rodzina śpiewała kolędy.', ['Prawda', 'Fałsz'], 0, 'Prawda.'),
    ('Choinkę ubierali wieczorem po kolacji.', ['Prawda', 'Fałsz'], 1, 'Fałsz — ubierali ją rano.'),
  ],
  problems: [
    () {
      final p = 3 + rnd(6), u = 4 + rnd(6);
      return _num('sw:pierogi', 'Babcia ulepiła $p tacki pierogów, po $u na każdej. Ile pierogów ulepiła?', p * u, '$p × $u = ${p * u}.',
          post: 'pierogów');
    },
    () {
      final a = 30 + rnd(40), b = 8 + rnd(20);
      return _num('sw:bombki', 'Na choince wisiało $a bombek. Kasia dowiesiła jeszcze $b. Ile bombek jest teraz?', a + b,
          '$a + $b = ${a + b}.', post: 'bombek');
    },
    () {
      final k = 2 + rnd(5), m = 3 + rnd(6);
      return _num('sw:div', 'Pod choinką leżało ${k * m} prezentów dla $k dzieci, każde dostało tyle samo. Ile prezentów dostało każde dziecko?',
          m, '${k * m} : $k = $m.', post: 'prezentów');
    },
    () {
      final x = 60 + rnd(60), y = 15 + rnd(30);
      return _num('sw:price', 'Choinka kosztowała $x zł, a lampki były o $y zł tańsze. Ile kosztowały lampki?', x - y,
          '$x − $y = ${x - y} zł.', post: 'zł');
    },
    () {
      final g = 3 + rnd(6);
      return _num('sw:potrawy', 'Każda z $g rodzin przygotowała 12 potraw wigilijnych. Ile potraw przygotowały razem?', g * 12,
          '$g × 12 = ${g * 12}. Możesz policzyć: $g × 10 + $g × 2 = ${g * 10} + ${g * 2}.', post: 'potraw');
    },
    () {
      final d = 1 + rnd(20);
      return _num('sw:days', 'Dziś jest $d grudnia. Ile dni zostało do Wigilii (24 grudnia)?', 24 - d, '24 − $d = ${24 - d}.',
          post: 'dni');
    },
  ],
  measures: [
    () => clockQ((d, e) => 'Kasia z tatą jechali do babci przez $d. Dojechali o $e. O której wyjechali? Wskaż zegar.'),
    () => romanQ((m) => 'Wigilia jest $m.'),
    () => thermoQ((t) => 'W Wigilię za oknem było $t°C. Który termometr to pokazuje?', [-10, -5, 0, -15, 5]),
    () => rectQ((a, b) => 'Babcia ma ${a == b ? 'kwadratowy' : 'prostokątny'} obrus: $a m na $b m. Ile metrów koronki potrzeba na jego brzeg?'),
    unitsQ,
  ],
  spell: [
    ('g_iazdka', 'w', 'f', 'gwiazdka — słyszymy „f”, ale piszemy w (bo gwiazda)'),
    ('ko_ęda', 'l', 'ł', 'kolęda piszemy przez l'),
    ('bomb_k', 'e', 'ę', 'bombek — bez ogonka'),
    ('p_ezent', 'rz', 'ż', 'po literze p piszemy rz'),
    ('_yczenia', 'ż', 'rz', 'bo życzyć — na początku ż'),
    ('opłat_k', 'e', 'a', 'opłatek'),
    ('ch_inka', 'o', 'ó', 'choinka piszemy przez o'),
  ],
  punct: [
    ('Czy już widać pierwszą gwiazdkę', '?'),
    ('Wesołych Świąt', '!'),
    ('Na stole stoi barszcz', '.'),
    ('Ale piękna choinka', '!'),
    ('Ile jest potraw wigilijnych', '?'),
    ('Rodzina śpiewa kolędy', '.'),
  ],
  alpha: ['choinka', 'opłatek', 'kolęda', 'barszcz', 'pierogi', 'gwiazdka', 'prezent', 'bombka', 'sianko', 'życzenia'],
  lang: [
    ('Które słowo to czynność?', ['śpiewa', 'kolęda', 'wesoły'], 0, '„Śpiewa” mówi, co ktoś robi.'),
    ('Wyraz przeciwny do „pusty”:', ['pełny', 'stary', 'mały'], 0, 'Pusty ↔ pełny.'),
    ('Co wieszamy na choince?', ['bombki', 'pierogi', 'opłatek'], 0, 'Na choince wiszą bombki.'),
    ('Jak nazywamy świąteczne piosenki?', ['kolędy', 'kołysanki', 'hymny'], 0, 'Kolędy.'),
    ('Ile miesięcy ma rok, w którym są Święta?', ['12', '10', '7'], 0, 'Rok ma 12 miesięcy.'),
  ],
);

final _wielkanoc = ThemeData(
  title: 'Wielkanocny koszyczek',
  text: '''Wiosną, przed Wielkanocą, Staś z mamą malowali jajka. Pomalowane farbami albo woskiem jajka to pisanki. Mama pokazała też kraszanki — jajka gotowane w łupinach cebuli, które robią się brązowe.
W Wielką Sobotę Staś niósł do kościoła koszyczek ze święconką. W środku były pisanki, chleb, sól, kawałek kiełbasy i cukrowy baranek. Koszyczek przystroili gałązkami bukszpanu.
W niedzielę wielkanocną rodzina zjadła uroczyste śniadanie i podzieliła się jajkiem.
A w poniedziałek był śmigus-dyngus! Od rana wszyscy oblewali się wodą. Staś miał pistolet na wodę, ale siostra była szybsza i pierwsza oblała go z butelki.
— To na szczęście! — śmiała się.
Na podwórku kwitły już tulipany, a na wierzbie pojawiły się puszyste bazie.''',
  read: [
    ('Jak nazywają się jajka malowane farbami lub woskiem?', ['pisanki', 'kraszanki', 'baranki'], 0, 'To pisanki.'),
    ('Jak robi się kraszanki?', ['gotuje się jajka w łupinach cebuli', 'maluje się je flamastrem', 'owija się je papierem'], 0,
        'Kraszanki gotuje się w łupinach cebuli.'),
    ('Kiedy Staś niósł święconkę?', ['w Wielką Sobotę', 'w poniedziałek', 'w piątek'], 0, 'W Wielką Sobotę.'),
    ('Czym przystroili koszyczek?', ['bukszpanem', 'bombkami', 'balonami'], 0, 'Gałązkami bukszpanu.'),
    ('Co robi się w śmigus-dyngus?', ['oblewa się wodą', 'szuka się jajek', 'puszcza się latawce'], 0,
        'W lany poniedziałek oblewamy się wodą.'),
    ('Kto pierwszy oblał Stasia?', ['siostra', 'mama', 'tata'], 0, 'Siostra była szybsza.'),
    ('W koszyczku był cukrowy baranek.', ['Prawda', 'Fałsz'], 0, 'Prawda.'),
    ('Wielkanoc jest zimą.', ['Prawda', 'Fałsz'], 1, 'Fałsz — Wielkanoc jest wiosną.'),
  ],
  problems: [
    () {
      final k = 3 + rnd(6), j = 3 + rnd(5);
      return _num('wn:eggs', 'Staś pomalował jajka do $k koszyczków, po $j w każdym. Ile pisanek pomalował?', k * j, '$k × $j = ${k * j}.',
          post: 'pisanek');
    },
    () {
      final a = 20 + rnd(30), b = 5 + rnd(a - 8);
      return _num('wn:hunt', 'W ogrodzie ukryto $a czekoladowych jajek. Dzieci znalazły $b. Ile jajek jest jeszcze ukrytych?', a - b,
          '$a − $b = ${a - b}.', post: 'jajek');
    },
    () {
      final k = 2 + rnd(4), m = 3 + rnd(7);
      return _num('wn:div', 'Mama podzieliła ${k * m} pisanek po równo do $k koszyczków. Ile pisanek jest w każdym?', m,
          '${k * m} : $k = $m.', post: 'pisanek');
    },
    () {
      final a = 5 + rnd(10), b = 3 + rnd(8);
      return _num('wn:water', 'W śmigus-dyngus Staś oblał siostrę $a razy, a ona jego o $b razy więcej. Ile razy siostra oblała Stasia?',
          a + b, '„O $b więcej” — dodajemy: $a + $b = ${a + b}.', post: 'razy');
    },
    () {
      final x = 12 + rnd(20), n = 2 + rnd(3);
      return _num('wn:tulips', 'Na grządce rośnie $x tulipanów, a na drugiej $n razy więcej. Ile tulipanów jest na drugiej grządce?', x * n,
          '$x × $n = ${x * n}.', post: 'tulipanów');
    },
  ],
  measures: [
    () => clockQ((d, e) => 'Staś malował pisanki przez $d. Skończył o $e. O której zaczął? Wskaż zegar.'),
    () => romanQ((m) => 'W tym roku Wielkanoc była $m.'),
    () => thermoQ((t) => 'W lany poniedziałek było $t°C. Który termometr to pokazuje?', [10, 15, 5, 20]),
    () => rectQ((a, b) => 'Grządka z tulipanami ma $a m na $b m. Ile metrów ma jej obwód?'),
    unitsQ,
  ],
  spell: [
    ('pisank_', 'i', 'y', 'pisanki — po k piszemy i'),
    ('koszycz_k', 'e', 'ę', 'koszyczek'),
    ('wi_sna', 'o', 'ó', 'wiosna piszemy przez o'),
    ('ba_anek', 'r', 'rz', 'baranek'),
    ('kw_ty', 'ia', 'ja', 'kwiaty'),
    ('ma_owany', 'l', 'ł', 'malowany piszemy przez l'),
    ('tulipan_w', 'ó', 'u', 'zakończenie -ów piszemy przez ó'),
  ],
  punct: [
    ('Czy pomalujesz ze mną pisanki', '?'),
    ('Wesołego Alleluja', '!'),
    ('W koszyczku jest chleb i sól', '.'),
    ('Ale jestem mokry', '!'),
    ('Gdzie ukryłeś jajka', '?'),
    ('Na wierzbie są bazie', '.'),
  ],
  alpha: ['pisanka', 'baranek', 'koszyczek', 'bazie', 'tulipan', 'wiosna', 'chleb', 'sól', 'jajko', 'woda'],
  lang: [
    ('Które słowo to czynność?', ['maluje', 'pisanka', 'kolorowy'], 0, '„Maluje” mówi, co ktoś robi.'),
    ('Wyraz przeciwny do „mokry”:', ['suchy', 'zimny', 'czysty'], 0, 'Mokry ↔ suchy.'),
    ('Jaka pora roku to czas Wielkanocy?', ['wiosna', 'zima', 'jesień'], 0, 'Wielkanoc jest wiosną.'),
    ('Jak inaczej nazywamy lany poniedziałek?', ['śmigus-dyngus', 'tłusty czwartek', 'andrzejki'], 0, 'Śmigus-dyngus.'),
    ('Co pasuje do słowa „wiosna”?', ['kwiaty', 'śnieg', 'bałwan'], 0, 'Wiosną kwitną kwiaty.'),
  ],
);

final _historia = ThemeData(
  title: 'Karty z historii Polski',
  cards: [
    ('🦅', '', 'Godło i flaga', 'Godło Polski to biały orzeł w złotej koronie na czerwonym tle. Flaga jest biało-czerwona: biel na górze, czerwień na dole.'),
    ('🐉', 'legenda', 'Smok Wawelski', 'Według legendy pod Wawelem w Krakowie mieszkał smok. Pokonał go sprytny szewc — podrzucił mu barana wypchanego siarką.'),
    ('⛪', '966', 'Chrzest Polski', 'Książę Mieszko I przyjął chrzest. Ten rok uważa się za początek państwa polskiego.'),
    ('👑', '1025', 'Pierwszy król', 'Bolesław Chrobry, syn Mieszka I, został koronowany na pierwszego króla Polski.'),
    ('🏫', '1364', 'Akademia Krakowska', 'Król Kazimierz Wielki założył w Krakowie uczelnię — dziś to Uniwersytet Jagielloński. Mówi się, że zastał Polskę drewnianą, a zostawił murowaną.'),
    ('⚔️', '1410', 'Bitwa pod Grunwaldem', 'Wojska króla Władysława Jagiełły pokonały Krzyżaków. To jedna z największych bitew średniowiecznej Europy.'),
    ('☀️', '1543', 'Mikołaj Kopernik', 'Wydano dzieło Kopernika, w którym pokazał, że to Ziemia krąży wokół Słońca, a nie Słońce wokół Ziemi.'),
    ('📜', '1791', 'Konstytucja 3 Maja', 'Polska uchwaliła konstytucję — pierwszą taką w Europie i drugą na świecie. Dlatego 3 maja to święto.'),
    ('🗺️', '1795', 'Rozbiory', 'Sąsiednie państwa podzieliły Polskę między siebie. Przez 123 lata nie było jej na mapie, ale Polacy nie zapomnieli o ojczyźnie.'),
    ('🎹', '1810', 'Fryderyk Chopin', 'Urodził się wielki kompozytor i pianista. Jego muzyka jest znana na całym świecie.'),
    ('🧪', '1867', 'Maria Skłodowska-Curie', 'Urodziła się w Warszawie. Jako jedyna kobieta zdobyła dwie Nagrody Nobla w dwóch różnych naukach.'),
    ('🇵🇱', '1918', 'Niepodległość', '11 listopada Polska odzyskała niepodległość. Co roku świętujemy wtedy Narodowe Święto Niepodległości.'),
  ],
  text: '''Polska ma bardzo długą historię — ponad tysiąc lat! Zaczęła się w 966 roku, kiedy książę Mieszko I przyjął chrzest. Jego syn, Bolesław Chrobry, został pierwszym królem.
Król Kazimierz Wielki budował zamki i miasta, a w Krakowie założył uczelnię. W 1410 roku pod Grunwaldem wojska Władysława Jagiełły pokonały Krzyżaków.
Polacy mieli też wielkich uczonych i artystów. Mikołaj Kopernik odkrył, że Ziemia krąży wokół Słońca. Fryderyk Chopin komponował piękną muzykę, a Maria Skłodowska-Curie zdobyła dwie Nagrody Nobla.
W 1791 roku uchwalono Konstytucję 3 Maja. Niedługo potem sąsiedzi podzielili Polskę i przez 123 lata nie było jej na mapie. Dopiero 11 listopada 1918 roku Polska odzyskała niepodległość.''',
  read: [
    ('Kto przyjął chrzest w 966 roku?', ['Mieszko I', 'Bolesław Chrobry', 'Kazimierz Wielki'], 0, 'Mieszko I — w 966 roku.'),
    ('Kto był pierwszym królem Polski?', ['Bolesław Chrobry', 'Mieszko I', 'Władysław Jagiełło'], 0, 'Bolesław Chrobry, w 1025 roku.'),
    ('Kogo pokonano pod Grunwaldem?', ['Krzyżaków', 'Smoka', 'Rzymian'], 0, 'W 1410 roku pokonano Krzyżaków.'),
    ('Co odkrył Mikołaj Kopernik?', ['że Ziemia krąży wokół Słońca', 'że Ziemia jest płaska', 'nowy kontynent'], 0,
        'Ziemia krąży wokół Słońca.'),
    ('Ile Nagród Nobla zdobyła Maria Skłodowska-Curie?', ['dwie', 'jedną', 'pięć'], 0, 'Dwie — z fizyki i chemii.'),
    ('Kiedy obchodzimy Święto Niepodległości?', ['11 listopada', '3 maja', '1 stycznia'], 0, '11 listopada (1918 rok).'),
    ('Jak wygląda godło Polski?', ['biały orzeł w koronie na czerwonym tle', 'czerwony smok na białym tle', 'złoty lew'], 0,
        'Biały orzeł w złotej koronie na czerwonym tle.'),
    ('Kto był znanym polskim kompozytorem?', ['Fryderyk Chopin', 'Mikołaj Kopernik', 'Mieszko I'], 0, 'Fryderyk Chopin.'),
    ('Konstytucja 3 Maja była pierwszą taką w Europie.', ['Prawda', 'Fałsz'], 0, 'Prawda.'),
    ('Kopernik był muzykiem.', ['Prawda', 'Fałsz'], 1, 'Fałsz — Kopernik był astronomem.'),
  ],
  problems: [
    () {
      const ev = [(966, 'chrztu Polski'), (1025, 'koronacji pierwszego króla'), (1410, 'bitwy pod Grunwaldem'), (1791, 'Konstytucji 3 Maja'), (1918, 'odzyskania niepodległości')];
      final e = pick(ev);
      final y = DateTime.now().year;
      return _num('hi:years', 'Mamy $y rok. Ile lat minęło od ${e.$2} (${e.$1} r.)?', y - e.$1,
          'Odejmujemy: $y − ${e.$1} = ${y - e.$1}.', post: 'lat');
    },
    () => _num('hi:rozbiory', 'Polski nie było na mapie od 1795 do 1918 roku. Ile to lat?', 123, '1918 − 1795 = 123.', post: 'lat'),
    () => _num('hi:king', 'Ile lat minęło od chrztu Polski (966) do koronacji Bolesława Chrobrego (1025)?', 59, '1025 − 966 = 59.', post: 'lat'),
    () {
      final n = 3 + rnd(6), w = 4 + rnd(6);
      return _num('hi:castle', 'Zamek ma $n wież, a w każdej jest $w okien. Ile okien mają wszystkie wieże?', n * w, '$n × $w = ${n * w}.',
          post: 'okien');
    },
    () {
      final k = 2 + rnd(4), m = 4 + rnd(6);
      return _num('hi:knights', '${k * m} rycerzy ustawiło się w $k równych rzędach. Ilu rycerzy stoi w rzędzie?', m, '${k * m} : $k = $m.',
          post: 'rycerzy');
    },
    () => _num('hi:chopin', 'Chopin urodził się w 1810 roku, a Skłodowska-Curie w 1867. O ile lat później urodziła się Maria?', 57,
        '1867 − 1810 = 57.', post: 'lat'),
  ],
  measures: [
    () {
      final c = pick([(10, 'X'), (11, 'XI'), (14, 'XIV'), (15, 'XV'), (16, 'XVI'), (18, 'XVIII'), (19, 'XIX'), (20, 'XX')]);
      final opts = shuffled({c.$2, roman(c.$1 - 1 > 10 ? 10 : c.$1 - 1), '${c.$2}I'}.toList());
      return Q(
        key: 'hi:century',
        ans: opts.indexOf(c.$2),
        pre: '',
        story: 'Wiek zapisujemy liczbą rzymską. Jak zapisać ${c.$1}. wiek?',
        choices: opts,
        expl: '${c.$1} = ${c.$2}. X = 10, V = 5, I = 1. Np. XV = 10 + 5 = 15.',
      );
    },
    () {
      const ev = [(966, 'X'), (1410, 'XV'), (1543, 'XVI'), (1791, 'XVIII'), (1918, 'XX')];
      final e = pick(ev);
      final opts = shuffled(['X', 'XV', 'XVI', 'XVIII', 'XX'].where((x) => x != e.$2).take(2).toList()..add(e.$2));
      return Q(
        key: 'hi:whichcentury',
        ans: opts.indexOf(e.$2),
        pre: '',
        story: 'Rok ${e.$1} to który wiek?',
        choices: opts,
        expl: 'Lata ${(e.$1 ~/ 100) * 100 + 1}–${(e.$1 ~/ 100 + 1) * 100} to ${e.$2} wiek. Sztuczka: weź pierwsze cyfry i dodaj 1.',
      );
    },
    () => romanQ((m) => 'Konstytucję uchwalono 3 maja.'),
    () => clockQ((d, e) => 'Zwiedzanie zamku na Wawelu trwało $d. Skończyło się o $e. O której się zaczęło? Wskaż zegar.'),
  ],
  spell: [
    ('kr_l', 'ó', 'u', 'bo królowa — ó wymienia się na o'),
    ('ryce_', 'rz', 'ż', 'zakończenie -erz piszemy przez rz (rycerz, żołnierz)'),
    ('_ołnierz', 'ż', 'rz', 'żołnierz — na początku ż'),
    ('g_d', 'ó', 'u', 'gród — bo grody'),
    ('na_ód', 'r', 'rz', 'naród'),
    ('zam_k', 'e', 'ę', 'zamek'),
    ('niepodleg_ość', 'ł', 'l', 'niepodległość'),
  ],
  punct: [
    ('Kto był pierwszym królem Polski', '?'),
    ('Niech żyje Polska', '!'),
    ('Kopernik był astronomem', '.'),
    ('Ale wielki zamek', '!'),
    ('W którym roku była bitwa pod Grunwaldem', '?'),
    ('Kraków był stolicą Polski', '.'),
  ],
  alpha: ['Mieszko', 'Bolesław', 'Kopernik', 'Chopin', 'Grunwald', 'Kraków', 'Warszawa', 'orzeł', 'zamek', 'król'],
  lang: [
    ('Jakie kolory ma polska flaga?', ['biały i czerwony', 'niebieski i żółty', 'zielony i biały'], 0, 'Flaga jest biało-czerwona.'),
    ('Jak nazywa się stolica Polski?', ['Warszawa', 'Kraków', 'Gniezno'], 0, 'Stolica to Warszawa.'),
    ('Kto pokonał Smoka Wawelskiego w legendzie?', ['szewc', 'rycerz', 'król'], 0, 'Sprytny szewc.'),
    ('Która rzeka płynie przez Warszawę i Kraków?', ['Wisła', 'Odra', 'Warta'], 0, 'Wisła.'),
    ('Który ptak jest w godle Polski?', ['orzeł', 'bocian', 'sowa'], 0, 'Biały orzeł.'),
  ],
);

// ---------------------------------------------------------------------------
// Station builder
// ---------------------------------------------------------------------------

List<Q> _pickN(List<Q Function()> gens, int n) {
  final g = shuffled(gens);
  return [for (var i = 0; i < n; i++) g[i % g.length]()];
}

Q _tableQ() {
  final known = app.intro.isEmpty ? [2, 10] : app.intro;
  return qMul(pick(known), 1 + rnd(10));
}

Lesson buildThemeStation(Planet p, int s) {
  final d = themeData[p.id]!;
  final k = p.short.toLowerCase();
  final stages = <Stage>[];
  switch (s) {
    case 1:
      stages.add(Stage(d.cards.isNotEmpty ? 'Karty historii' : 'Czytaj: ${d.title}',
          [for (final m in shuffled(d.read).take(8)) _mc('$k:read', m)],
          passage: d.text, passageTitle: d.title, cards: d.cards));
    case 2:
      stages.add(Stage('Licz', _pickN(d.problems, 8),
          tip: 'Zadania z treścią: przeczytaj uważnie, znajdź liczby i zastanów się — dodać, odjąć, pomnożyć czy podzielić?'));
    case 3:
      stages.add(Stage('Zegar i miary', [..._pickN(d.measures, 6), ..._pickN(d.measures, 2)],
          tip: 'Zegary, termometry, kalendarz i obwody. Obwód to suma długości wszystkich boków.'));
    case 4:
      stages.add(Stage(
          'Polski',
          shuffled([
            ...shuffled(d.spell).take(4).map(spellQ),
            ...shuffled(d.punct).take(2).map(punctQ),
            alphaQ(d.alpha),
            ...shuffled(d.lang).take(2).map((m) => _mc('$k:lang', m)),
          ]),
          tip: 'Ó piszemy, gdy wymienia się na o, e, a (mrówka – mrowisko) i w końcówce -ów. '
              'Rz piszemy, gdy wymienia się na r (morze – morski) oraz po b, p, d, t, g, k, ch, j, w.'));
    default:
      stages.add(Stage(
          'Boss planety',
          shuffled([
            ...shuffled(d.read).take(2).map((m) => _mc('$k:read', m)),
            ..._pickN(d.problems, 3),
            ..._pickN(d.measures, 2),
            spellQ(pick(d.spell)),
            punctQ(pick(d.punct)),
            _mc('$k:lang', pick(d.lang)),
            _tableQ(),
            _tableQ(),
          ]),
          passage: d.text,
          passageTitle: d.title,
          cards: d.cards,
          tip: 'Boss! Wszystko po trochu. Potrzebujesz 80% dobrych odpowiedzi. Tekst możesz przeczytać jeszcze raz przyciskiem 📖.'));
  }
  return Lesson(stages, planet: p.id, station: s);
}
