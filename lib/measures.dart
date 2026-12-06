import 'questions.dart';
import 'theory.dart';

// ---------------------------------------------------------------------------
// "Laboratorium miar": fractions of a whole, capacity (l, ½ l, ¼ l, ml),
// mass (kg, ½ kg, ¼ kg, dag, g), length (m, cm, mm) and word problems.
// Every task links to the animated theory step that explains it.
// ---------------------------------------------------------------------------

List<String> get labStationNames => ['Ułamki', 'Pojemność', 'Masa', 'Długość', 'Boss: zadania'];
const labStationIcons = ['🍕', '🧃', '⚖️', '📏', '🧠'];
const labTopics = ['frac', 'cap', 'mass', 'len', 'word'];

Q _n(String topic, int step, String story, int ans, String expl, {String post = '', String? visual}) =>
    Q(key: 'lab:$topic', ans: ans, pre: 'Odpowiedź:', post: post, story: story, expl: expl, theory: topic, theoryStep: step, visual: visual);

Q _c(String topic, int step, String story, List<String> opts, int right, String expl, {String? visual}) {
  final o = shuffled(opts.toSet().toList());
  return Q(
      key: 'lab:$topic',
      ans: o.indexOf(opts[right]),
      pre: '',
      story: story,
      choices: o,
      expl: expl,
      theory: topic,
      theoryStep: step,
      visual: visual);
}

int _fracStep(int n, int k) => k > 1 ? 3 : (n == 2 ? 0 : (n == 4 ? 1 : 2));

// ---------------- fractions ----------------
final _frac = <Q Function()>[
  // which picture shows k/n
  () {
    final n = pick([2, 3, 4, 6, 8]);
    final k = n <= 3 ? 1 : 1 + rnd(n - 1);
    final shape = pick(['pizza', 'bar']);
    final right = 'frac:$shape:$n:$k';
    final w1 = 'frac:$shape:${n == 2 ? 3 : (n == 3 ? 4 : n - 1)}:${k >= n - 1 ? 1 : k}';
    final w2 = n <= 3 ? 'frac:$shape:${n + 3}:1' : 'frac:$shape:$n:${k < n - 1 ? k + 1 : k - 1}';
    return _c('frac', _fracStep(n, k), 'Który obrazek pokazuje ${fracStr(k, n)} (${fracName(k, n)})?', [right, w1, w2], 0,
        'Całość jest podzielona na $n równych części (dolna liczba), a zaznaczonych jest $k (górna liczba).');
  },
  // name the fraction on the picture
  () {
    final n = pick([2, 3, 4, 5, 8]);
    final k = 1 + rnd(n - 1);
    final wrong1 = '${n - k}/$n';
    final opts = [fracStr(k, n), k == n - k ? '1/${n + 1}' : wrong1, '$k/${n + 2}'];
    return _c('frac', _fracStep(n, k), 'Jaką część czekolady zaznaczono na pomarańczowo?', opts, 0,
        'Czekolada ma $n równych kawałków, zaznaczono $k. To ${fracStr(k, n)} — ${fracName(k, n)}.',
        visual: 'frac:bar:$n:$k');
  },
  // part of a number
  () {
    final n = pick([2, 2, 3, 4, 4, 5]);
    final m = n * (2 + rnd(8));
    final th = pick([('cukierków', 'dała bratu', 'dostał brat'), ('naklejek', 'oddała Zosi', 'dostała Zosia'), ('kredek', 'pożyczyła Kubie', 'dostał Kuba')]);
    return _n('frac', n == 2 ? 6 : 5, 'Ola ma $m ${th.$1}. ${fracStr(1, n)} z nich ${th.$2}. Ile ${th.$1} ${th.$3}?',
        m ~/ n, '${fracStr(1, n)} z $m to $m : $n = ${m ~/ n}. Sprawdzam: ${m ~/ n} × $n = $m.');
  },
  () {
    final n = pick([2, 4, 3, 10]);
    final m = n * (2 + rnd(9));
    return _n('frac', n == 2 ? 6 : 5, 'Ile to ${fracStr(1, n)} z $m?', m ~/ n, 'Dzielimy $m na $n równe części: $m : $n = ${m ~/ n}.');
  },
  // compare unit fractions
  () {
    final a = pick([2, 3, 4]), b = a + 1 + rnd(4);
    final thing = pick(['pizzy', 'czekolady', 'tortu']);
    return _c('frac', 4, 'Co jest większe: ${fracStr(1, a)} $thing czy ${fracStr(1, b)} tej samej $thing?',
        ['${fracStr(1, a)} $thing', '${fracStr(1, b)} $thing', 'tyle samo'], 0,
        'Im na więcej części dzielimy, tym mniejszy kawałek. Dlatego ${fracStr(1, a)} > ${fracStr(1, b)}.');
  },
  // how many parts make a whole
  () {
    final n = pick([2, 3, 4, 8]);
    final w = 1 + rnd(3);
    return _n('frac', n == 4 ? 1 : 0,
        'Ile kawałków po ${fracStr(1, n)} jest w ${w == 1 ? 'jednej całej pizzy' : '$w całych pizzach'}?', n * w,
        'Jedna całość to $n części po ${fracStr(1, n)}${w > 1 ? ', więc $w całości to $w × $n = ${n * w}' : ''}.');
  },
  // k/n of a number
  () {
    final n = pick([3, 4]);
    final k = n - 1;
    final m = n * (2 + rnd(4));
    return _n('frac', 3, 'Ile to ${fracStr(k, n)} z $m?', m ~/ n * k,
        'Najpierw ${fracStr(1, n)} z $m: $m : $n = ${m ~/ n}. Potem bierzemy $k takie części: $k × ${m ~/ n} = ${m ~/ n * k}.');
  },
];


// ---------------- capacity ----------------
final _cap = <Q Function()>[
  () {
    final n = 1 + rnd(4);
    return _n('cap', 1, 'Ile butelek po ½ l trzeba przelać, żeby napełnić naczynie $n l?', 2 * n,
        '½ l + ½ l = 1 l, czyli na każdy litr potrzeba 2 butelek. $n × 2 = ${2 * n}.');
  },
  () {
    final n = 1 + rnd(3);
    return _n('cap', 5, 'Ile szklanek po ¼ l można nalać z dzbanka $n l?', 4 * n, '1 l to 4 szklanki po ¼ l. $n × 4 = ${4 * n}.');
  },
  () {
    final big = pick([2, 3, 4]);
    return _c('cap', 3, 'Do słoja $big l wlano 1 l wody. Jaką część słoja zajmuje woda?', [fracStr(1, big), fracStr(1, big + 1), 'cały słój'], 0,
        'Słój $big l ma $big równe części po 1 l. Woda wypełnia 1 z nich — to ${fracStr(1, big)}.',
        visual: 'jug:${big * 1000}:1000:$big');
  },
  () {
    final s = pick([1, 2, 3, 5]);
    final k = 2 + rnd(4);
    return _n('cap', 4, 'Wiadro ma ${s * k} l. Ile razy trzeba wlać butelkę $s l, żeby je napełnić?', k,
        'Liczymy, ile razy $s l mieści się w ${s * k} l: ${s * k} : $s = $k. Sprawdzam: $k × $s = ${s * k}.');
  },
  () {
    final k = 1 + rnd(3);
    final left = 4 - k;
    return _c('cap', 5, 'W dzbanku był 1 l soku. Nalano $k ${k == 1 ? 'szklankę' : 'szklanki'} po ¼ l. Ile soku zostało?',
        [fracStr(left, 4) == '2/4' ? '½ l' : '${fracStr(left, 4)} l', '${k == 1 ? '½' : '¾'} l', '1 l'], 0,
        '1 l = 4 ćwiartki. Wylano $k, zostało ${4 - k}: ${left == 2 ? '2/4 l, czyli ½ l' : '${fracStr(left, 4)} l'}.');
  },
  () {
    final v = pick([(1, '1 l', 1000), (2, '½ l', 500), (3, '¼ l', 250), (4, '2 l', 2000)]);
    return _n('cap', 6, 'Ile mililitrów to ${v.$2}?', v.$3, '1 l = 1000 ml, ½ l = 500 ml, ¼ l = 250 ml.', post: 'ml');
  },
  () {
    final a = 2 + rnd(4), x = 2 + rnd(3), y = pick([2, 5]);
    final total = x * y + a * 5;
    return _n('word', 1, 'Akwarium ma $total l. Wlano już $x wiadra po $y l. Ile litrów jeszcze brakuje?', total - x * y,
        'Wlano $x × $y = ${x * y} l. Brakuje $total − ${x * y} = ${total - x * y} l.',
        post: 'l');
  },
  () => _c('cap', 1, 'Co zmieści więcej wody: 2 butelki po ½ l czy 1 butelka 1 l?', ['tyle samo', '2 butelki po ½ l', 'butelka 1 l'], 0,
      '½ l + ½ l = 1 l — tyle samo!'),
  () {
    final n = 2 + rnd(4);
    return _n('cap', 2, 'Kasia wypiła rano ½ l mleka, a wieczorem ½ l. Mama wypiła $n l. Ile litrów mleka wypiły razem?', n + 1,
        '½ l + ½ l = 1 l. Razem: 1 l + $n l = ${n + 1} l.',
        post: 'l');
  },
];

// ---------------- mass ----------------
final _mass = <Q Function()>[
  () {
    final n = 1 + rnd(4);
    return _n('mass', 0, 'Ile torebek mąki po ½ kg waży tyle, co $n kg?', 2 * n, '1 kg = ½ kg + ½ kg, czyli 2 torebki na każdy kilogram: $n × 2 = ${2 * n}.');
  },
  () {
    final n = 1 + rnd(3);
    return _n('mass', 1, 'Ile torebek po ¼ kg potrzeba, żeby zrównoważyć na wadze $n kg?', 4 * n, '1 kg = 4 × ¼ kg. $n × 4 = ${4 * n}.');
  },
  () {
    final v = pick([('1 kg', 100), ('½ kg', 50), ('¼ kg', 25), ('2 kg', 200), ('3 kg', 300)]);
    return _n('mass', 3, 'Ile dekagramów to ${v.$1}?', v.$2, '1 kg = 100 dag, ½ kg = 50 dag, ¼ kg = 25 dag.', post: 'dag');
  },
  () {
    final v = pick([('1 kg', 1000), ('½ kg', 500), ('2 kg', 2000), ('5 dag', 50), ('10 dag', 100)]);
    return _n('mass', 4, 'Ile gramów to ${v.$1}?', v.$2, '1 kg = 1000 g, 1 dag = 10 g.', post: 'g');
  },
  () {
    final a = 1 + rnd(5), b = 1 + rnd(4);
    return _n('word', 2, 'Mama kupiła $a kg jabłek i $b kg ziemniaków. Ile kilogramów niesie w torbie?', a + b, 'Dodajemy: $a kg + $b kg = ${a + b} kg.',
        post: 'kg');
  },
  () {
    final n = 2 + rnd(4);
    return _n('mass', 3, 'Kostka masła waży 20 dag. Ile dekagramów ważą $n kostki?', 20 * n,
        '$n × 20 dag = ${20 * n} dag${n == 5 ? ', czyli 1 kg' : ''}.',
        post: 'dag');
  },
  () => _c('mass', 5, 'Co jest cięższe: 1 kg piórek czy 1 kg żelaza?', ['tyle samo', '1 kg żelaza', '1 kg piórek'], 0,
      'Oba ważą 1 kg! Piórek jest tylko dużo więcej, bo są lekkie.'),
  () {
    final x = pick([25, 50, 75, 40, 60]);
    return _n('mass', 3, 'Na wadze leży $x dag cukru. Ile dekagramów brakuje do 1 kg?', 100 - x, '1 kg = 100 dag. 100 − $x = ${100 - x} dag.', post: 'dag');
  },
  () {
    final n = 2 + rnd(3);
    return _c('mass', 0, 'W szafce było $n kg mąki. Do ciasta zużyto ½ kg. Ile mąki zostało?',
        ['${n - 1}½ kg', '${n - 1} kg', '$n½ kg'], 0, '$n kg − ½ kg = ${n - 1} kg i ½ kg, czyli ${n - 1}½ kg.');
  },
];

// ---------------- length ----------------
final _len = <Q Function()>[
  () {
    final n = 1 + rnd(5);
    return _n('len', 0, 'Ile centymetrów to $n m?', 100 * n, '1 m = 100 cm, więc $n m = ${100 * n} cm.', post: 'cm');
  },
  () {
    final h = rnd(2) == 0;
    return _n('len', h ? 1 : 2, 'Ile centymetrów ma ${h ? '½ m' : '¼ m'}?', h ? 50 : 25,
        h ? '100 : 2 = 50, więc ½ m = 50 cm.' : '100 : 4 = 25, więc ¼ m = 25 cm.',
        post: 'cm');
  },
  () {
    final k = pick([2, 4, 5, 10]);
    return _n('len', k == 4 ? 2 : (k == 5 ? 4 : 1), 'Metrową tasiemkę pocięto na $k równych kawałków. Ile centymetrów ma każdy kawałek?', 100 ~/ k,
        '1 m = 100 cm. 100 : $k = ${100 ~/ k} cm. Sprawdzam: $k × ${100 ~/ k} = 100.',
        post: 'cm');
  },
  () {
    final m = 1 + rnd(3), x = pick([20, 25, 30, 50, 60, 75]);
    return _n('len', 5, 'Ania miała $m m wstążki. Odcięła $x cm. Ile centymetrów wstążki jej zostało?', 100 * m - x,
        '$m m = ${100 * m} cm. ${100 * m} − $x = ${100 * m - x} cm.',
        post: 'cm');
  },
  () {
    final x = 10 * (2 + rnd(8));
    return _n('len', 0, 'Kuba ma sznurek długości $x cm. Ile centymetrów brakuje mu do 1 m?', 100 - x, '1 m = 100 cm. 100 − $x = ${100 - x} cm.',
        post: 'cm');
  },
  () => _c('len', 2, 'Tasiemkę 1 m podzielono na równe kawałki. Jaką część metra ma jeden kawałek?', ['¼', '½', '1/3'], 0,
      'Są 4 równe kawałki, więc każdy to ¼ metra, czyli 25 cm.',
      visual: 'ribbon:100:25,25,25,25'),
  () {
    final v = pick([('1 cm', 10, 'mm'), ('5 cm', 50, 'mm'), ('1 km', 1000, 'm'), ('2 km', 2000, 'm')]);
    return _n('len', 6, 'Ile ${v.$3 == 'mm' ? 'milimetrów' : 'metrów'} to ${v.$1}?', v.$2, '1 cm = 10 mm, 1 km = 1000 m.', post: v.$3);
  },
  () {
    final k = pick([2, 4, 5]);
    return _n('len', 3, '$k kawałki po ${100 ~/ k} cm złożono razem. Ile to centymetrów?', 100,
        '$k × ${100 ~/ k} cm = 100 cm, czyli dokładnie 1 m.',
        post: 'cm');
  },
];

// ---------------- word problems (boss) ----------------
final _word = <Q Function()>[
  () {
    final m = 1 + rnd(2), p = pick([20, 25, 50]);
    return _n('word', 3, 'Ola ma $m m wstążki. Robi kokardki, każda z $p cm. Ile kokardek zrobi?', 100 * m ~/ p,
        'Najpierw zamieniam: $m m = ${100 * m} cm. Potem dzielę: ${100 * m} : $p = ${100 * m ~/ p}.');
  },
  () {
    final a = 2 + rnd(3), b = pick([1, 2]);
    return _n('word', 1, 'Tata kupił $a butelki wody po 2 l i jedną butelkę $b l. Ile litrów wody kupił?', a * 2 + b,
        '$a × 2 l = ${a * 2} l. Dodaję ${b} l: ${a * 2} + $b = ${a * 2 + b} l.',
        post: 'l');
  },
  () {
    final w = 2 * (3 + rnd(4)), c = 2;
    return _n('word', 1, 'W wiadrze jest $w l wody. Do konewki wlewamy po $c l. Ile konewek napełnimy?', w ~/ c,
        '$w : $c = ${w ~/ c}. Sprawdzam: ${w ~/ c} × $c = $w.');
  },
  () {
    final n = 2 + rnd(3);
    return _n('word', 2, 'Na naleśniki potrzeba ½ kg mąki. Ile razy można zrobić naleśniki z $n kg mąki?', 2 * n,
        'W 1 kg są 2 połówki, więc w $n kg: $n × 2 = ${2 * n}.');
  },
  () {
    final x = pick([('¼ m', 25), ('½ m', 50)]);
    return _n('word', 3, 'Sznurek ma 1 m. Ania odcięła ${x.$1}. Ile centymetrów sznurka zostało?', 100 - x.$2,
        '${x.$1} = ${x.$2} cm. 100 − ${x.$2} = ${100 - x.$2} cm.',
        post: 'cm');
  },
  () {
    final per = 3 + rnd(5), n = pick([3, 4, 5]);
    return _c('word', 4, 'Kasia podzieliła ${per * n} naklejek po równo między $n osoby. Każda dostała $per. Którym działaniem to sprawdzisz?',
        ['$per × $n = ${per * n}', '$per + $n = ${per + n}', '${per * n} − $n = ${per * n - n}'], 0,
        'Dzielenie sprawdzamy mnożeniem: $per × $n = ${per * n}. Zgadza się!');
  },
  () {
    final n = 2 + rnd(3);
    return _n('word', 1, 'Dzbanek ma $n l. Ile szklanek po ¼ l z niego nalejemy?', 4 * n, 'Z 1 l są 4 szklanki po ¼ l. $n × 4 = ${4 * n}.');
  },
  () {
    final a = 3 + rnd(4);
    return _n('word', 2, 'Babcia miała $a kg mąki. Upiekła 2 ciasta, na każde zużyła 1 kg. Ile kilogramów mąki zostało?', a - 2,
        'Zużyła 2 × 1 kg = 2 kg. $a − 2 = ${a - 2} kg.',
        post: 'kg');
  },
];

List<Q> _take(List<Q Function()> gens, int n) {
  final g = shuffled(gens);
  return [for (var i = 0; i < n; i++) g[i % g.length]()];
}

/// Builds a station of the measures lab (1..5).
Lesson buildLabStation(int s) {
  const tips = [
    'Ułamek mówi, na ile RÓWNYCH części dzielimy całość (liczba na dole) i ile części bierzemy (liczba na górze).',
    '1 l = 2 × ½ l = 4 × ¼ l. 1 l = 1000 ml.',
    '1 kg = 2 × ½ kg = 4 × ¼ kg. 1 kg = 100 dag = 1000 g.',
    '1 m = 100 cm. ½ m = 50 cm, ¼ m = 25 cm. 1 cm = 10 mm.',
    'Czytaj uważnie, zamień jednostki (np. 1 m = 100 cm), wybierz działanie i sprawdź wynik!',
  ];
  final topic = labTopics[s - 1];
  final qs = switch (s) {
    1 => _take(_frac, 8),
    2 => _take(_cap, 8),
    3 => _take(_mass, 8),
    4 => _take(_len, 8),
    _ => shuffled([..._take(_word, 5), ..._take(_cap, 2), ..._take(_mass, 2), ..._take(_len, 2), ..._take(_frac, 1)]),
  };
  return Lesson([
    Stage(s == 5 ? 'Boss: zadania z treścią' : labStationNames[s - 1], qs, tip: tips[s - 1], theory: topic),
  ], planet: 19, station: s);
}
