import 'dart:ui' show PlatformDispatcher;
import 'dart:convert';
import 'dart:math';
import 'i18n.dart';
import 'world.dart' show petStage;

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

String ymd(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
String today() => ymd(DateTime.now());
DateTime mondayOf(DateTime d) {
  final x = DateTime(d.year, d.month, d.day);
  return x.subtract(Duration(days: x.weekday - 1));
}

/// Order in which the times tables are learned.
const tableOrder = [2, 10, 5, 3, 4, 6, 7, 8, 9];

class DayLog {
  bool lesson;
  int pts, ok, bad, min, st;
  DayLog({this.lesson = false, this.pts = 0, this.ok = 0, this.bad = 0, this.min = 0, this.st = 0});
  Map<String, dynamic> toJson() => {'lesson': lesson, 'pts': pts, 'ok': ok, 'bad': bad, 'min': min, 'st': st};
  factory DayLog.fromJson(Map j) => DayLog(
        lesson: j['lesson'] == true,
        pts: (j['pts'] ?? 0) as int,
        ok: (j['ok'] ?? 0) as int,
        bad: (j['bad'] ?? 0) as int,
        min: (j['min'] ?? 0) as int,
        st: (j['st'] ?? 0) as int,
      );
}

/// All progress. The JSON format is the same as the web version's backup code,
/// so a backup code from the browser version can be restored here.
/// One thing in the rewards shop.
class Offer {
  final String id, emoji, title, img;
  final int cost, robux, zl, bonus;
  const Offer(this.id, this.emoji, this.title, this.cost, {this.robux = 0, this.zl = 0, this.bonus = 0, this.img = 'gift'});
  String get asset => 'assets/img/shop_$img.webp';
  bool get custom => id.startsWith('r:') && img == 'gift';
  String get kind => robux > 0 ? 'robux' : (zl > 0 ? 'zl' : 'reward');
}

class AppState extends ChangeNotifier {
  static const _key = 'mathrobux_exp'; // separate progress from the stable version
  final _rng = Random();

  String name = '';
  int age = 0; // 0 = not set
  String petKind = 'lumi', petName = 'Lumi';
  String _lang = _deviceLang();
  /// Polish only while kLanguageChoice is off; the saved choice is kept for later.
  String get lang => kLanguageChoice ? _lang : 'pl';
  set lang(String v) => _lang = v;
  static String _deviceLang() {
    final l = PlatformDispatcher.instance.locale.languageCode;
    return const ['pl', 'uk', 'ru', 'en'].contains(l) ? l : 'pl';
  }
  bool sound = true, voice = true;
  bool dev = false; // developer mode: everything open + skip button in lessons
  Map<String, int> stickers = {}; // pack id -> how many stickers collected
  List<String> stickersSeen = [];
  List<int> seenUnlocks = []; // theme planets whose unlock animation was shown
  List<int> streakClaimed = []; // streak milestones already rewarded
  String goalDay = ''; // day when the daily goal bonus was given
  String streakSeenDay = ''; // day when the streak scene was last shown
  int earned = 0; // all points ever earned (before spending)
  String pin = '1234';
  bool pinSet = false;
  int ratePts = 1500, rateRobux = 400, plus = 10, minus = 2, bal = 0;
  Map<String, int> facts = {};
  List<int> intro = [];
  Map<String, DayLog> days = {};
  List<Map<String, dynamic>> log = [];
  // ---------- rewards shop (managed by the parent) ----------
  bool robuxOn = true, pocketOn = true;
  int ratePocket = 100; // points for 1 zł of pocket money
  static const pocketAmounts = [5, 10, 20];
  static List<Map<String, dynamic>> defaultRewards() => [
        {'id': 'game', 'emoji': '🎮', 'title': '30 minut gry', 'cost': 300, 'on': true},
        {'id': 'movie', 'emoji': '🎬', 'title': 'Wybieram film na wieczór', 'cost': 250, 'on': true},
        {'id': 'dessert', 'emoji': '🍦', 'title': 'Lody albo deser', 'cost': 400, 'on': true},
        {'id': 'late', 'emoji': '🌙', 'title': 'Później spać (+30 min)', 'cost': 500, 'on': true},
        {'id': 'dinner', 'emoji': '🍕', 'title': 'Wybieram obiad', 'cost': 600, 'on': true},
        {'id': 'book', 'emoji': '📚', 'title': 'Nowa książka', 'cost': 1200, 'on': true},
        {'id': 'toy', 'emoji': '🧸', 'title': 'Mała zabawka', 'cost': 1500, 'on': true},
        {'id': 'trip', 'emoji': '🎡', 'title': 'Wyjście: kino, basen albo park', 'cost': 2000, 'on': true},
      ];
  List<Map<String, dynamic>> rewards = defaultRewards();
  List<Map<String, dynamic>> pending = []; // child's Robux requests waiting for the parent
  Map<String, List<int>> stats = {}; // key -> [ok, bad]
  bool saveOk = true;

  // ---------- game ----------
  int gems = 0, xp = 0, casesSolved = 0;
  List<String> owned = ['hair', 'blue', 'none', 'sky'];
  Map<String, String> wear = {'head': 'hair', 'shirt': 'blue', 'extra': 'none', 'bg': 'sky', 'skin': '0', 'hairc': '0'};
  bool onboarded = false;
  Map<String, int> stars = {}; // 'planet:station' -> best stars (0 = not passed)
  int petSeen = 0; // last pet stage the child has seen (for the evolution scene)
  List<String> badges = [];
  String chestDay = '';
  Map<String, int> anomalyGems = {}; // day -> gems earned in anomaly game
  int anomalyPerfect = 0;

  SharedPreferences? _prefs;

  Future<void> load() async {
    try {
      _prefs = await SharedPreferences.getInstance();
      final s = _prefs!.getString(_key);
      if (s != null) fromJson(jsonDecode(s) as Map);
    } catch (_) {
      saveOk = false;
    }
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'age': age,
        'petKind': petKind,
        'petName': petName,
        'lang': _lang,
        'sound': sound,
        'dev': dev,
        'voice': voice,
        'stickers': stickers,
        'stickersSeen': stickersSeen,
        'seenUnlocks': seenUnlocks,
        'streakClaimed': streakClaimed,
        'goalDay': goalDay,
        'streakSeenDay': streakSeenDay,
        'earned': earned,
        'pin': pin,
        'pinSet': pinSet,
        'rate': {'pts': ratePts, 'robux': rateRobux},
        'plus': plus,
        'minus': minus,
        'bal': bal,
        'facts': facts,
        'intro': intro,
        'days': days.map((k, v) => MapEntry(k, v.toJson())),
        'log': log,
        'pending': pending,
        'robuxOn': robuxOn,
        'pocketOn': pocketOn,
        'ratePocket': ratePocket,
        'rewards': rewards,
        'stats': stats.map((k, v) => MapEntry(k, {'ok': v[0], 'bad': v[1]})),
        'gems': gems,
        'xp': xp,
        'casesSolved': casesSolved,
        'owned': owned,
        'wear': wear,
        'badges': badges,
        'chestDay': chestDay,
        'anomalyGems': anomalyGems,
        'anomalyPerfect': anomalyPerfect,
        'onboarded': onboarded,
        'stars': stars,
        'petSeen': petSeen,
      };

  void fromJson(Map j) {
    name = (j['name'] ?? '') as String;
    age = (j['age'] ?? 0) as int;
    petKind = (j['petKind'] ?? 'lumi') as String;
    petName = (j['petName'] ?? 'Lumi') as String;
    _lang = (j['lang'] ?? _deviceLang()) as String;
    sound = (j['sound'] ?? true) as bool;
    dev = (j['dev'] ?? false) as bool;
    voice = (j['voice'] ?? true) as bool;
    stickers = ((j['stickers'] ?? {}) as Map).map((k, v) => MapEntry(k as String, (v as num).toInt()));
    stickersSeen = ((j['stickersSeen'] ?? []) as List).cast<String>();
    seenUnlocks = ((j['seenUnlocks'] ?? []) as List).map((e) => (e as num).toInt()).toList();
    streakClaimed = ((j['streakClaimed'] ?? []) as List).map((e) => (e as num).toInt()).toList();
    goalDay = (j['goalDay'] ?? '') as String;
    streakSeenDay = (j['streakSeenDay'] ?? '') as String;
    pin = (j['pin'] ?? '1234') as String;
    pinSet = j['pinSet'] == true;
    final rate = (j['rate'] ?? {}) as Map;
    ratePts = (rate['pts'] ?? 1500) as int;
    rateRobux = (rate['robux'] ?? 400) as int;
    plus = (j['plus'] ?? 10) as int;
    minus = (j['minus'] ?? 2) as int;
    bal = (j['bal'] ?? 0) as int;
    facts = ((j['facts'] ?? {}) as Map).map((k, v) => MapEntry(k as String, (v as num).toInt()));
    intro = ((j['intro'] ?? []) as List).map((e) => (e as num).toInt()).toList();
    days = ((j['days'] ?? {}) as Map).map((k, v) => MapEntry(k as String, DayLog.fromJson(v as Map)));
    log = ((j['log'] ?? []) as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
    pending = ((j['pending'] ?? []) as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
    robuxOn = j['robuxOn'] != false;
    pocketOn = j['pocketOn'] != false;
    ratePocket = (j['ratePocket'] ?? 100) as int;
    rewards = j['rewards'] == null
        ? defaultRewards()
        : (j['rewards'] as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
    stats = ((j['stats'] ?? {}) as Map).map((k, v) {
      final m = v as Map;
      return MapEntry(k as String, [(m['ok'] ?? 0) as int, (m['bad'] ?? 0) as int]);
    });
    gems = (j['gems'] ?? 0) as int;
    xp = (j['xp'] ?? 0) as int;
    casesSolved = (j['casesSolved'] ?? 0) as int;
    owned = ((j['owned'] ?? ['hair', 'blue', 'none', 'sky']) as List).map((e) => e as String).toList();
    final w = (j['wear'] ?? {}) as Map;
    wear = {
      'head': (w['head'] ?? 'hair') as String,
      'shirt': (w['shirt'] ?? 'blue') as String,
      'extra': (w['extra'] ?? 'none') as String,
      'bg': (w['bg'] ?? 'sky') as String,
      'skin': (w['skin'] ?? '0') as String,
      'hairc': (w['hairc'] ?? '0') as String,
    };
    onboarded = j['onboarded'] == true;
    stars = ((j['stars'] ?? {}) as Map).map((k, v) => MapEntry(k as String, (v as num).toInt()));
    petSeen = (j['petSeen'] ?? 0) as int;
    badges = ((j['badges'] ?? []) as List).map((e) => e as String).toList();
    chestDay = (j['chestDay'] ?? '') as String;
    anomalyGems = ((j['anomalyGems'] ?? {}) as Map).map((k, v) => MapEntry(k as String, (v as num).toInt()));
    anomalyPerfect = (j['anomalyPerfect'] ?? 0) as int;
    // older saves: estimate from daily points
    earned = (j['earned'] as num?)?.toInt() ?? days.values.fold<int>(0, (a, d) => a + max(0, d.pts));
  }

  // ---------- levels ----------
  int get level => 1 + sqrt(xp / 50).floor();
  int xpFor(int lvl) => 50 * (lvl - 1) * (lvl - 1);

  // ---------- badges ----------
  static List<(String, String, String)> get badgeList => [
    ('first', '🎉', tr('Pierwsza lekcja')),
    ('streak3', '🔥', tr('3 dni z rzędu')),
    ('streak7', '🌟', tr('7 dni z rzędu')),
    ('lessons10', '🏅', tr('10 lekcji')),
    ('table', '⭐', tr('Mistrzyni tabliczki')),
    ('robux', '💰', tr('Pierwsze Robuxy')),
    ('hatch', '🐣', tr('Wyklucie!')),
    ('planet3', '🪐', tr('3 planety')),
    ('cosmic', '🌌', tr('Kosmiczna forma')),
    ('reader', '📚', tr('Planeta wiedzy')),
    ('scholar', '🎓', tr('Wszystkie planety wiedzy')),
    ('streak14', '🏆', tr('14 dni z rzędu')),
  ];

  /// Grants badges whose condition is met; returns the newly earned ones.
  List<(String, String, String)> checkBadges() {
    final cond = <String, bool>{
      'first': days.values.any((d) => d.lesson),
      'streak3': streak() >= 3,
      'streak7': streak() >= 7,
      'lessons10': days.values.where((d) => d.lesson).length >= 10,
      'table': tableOrder.any((t) => intro.contains(t) && mastery(t) >= .8),
      'robux': log.isNotEmpty || pending.isNotEmpty,
      'hatch': planetsDone >= 1,
      'planet3': planetsDone >= 3,
      'cosmic': planetsDone >= 9,
      'reader': themesDone >= 1,
      'streak14': streak() >= 14,
      'scholar': themesDone >= 8,
    };
    final fresh = <(String, String, String)>[];
    for (final b in badgeList) {
      if ((cond[b.$1] ?? false) && !badges.contains(b.$1)) {
        badges.add(b.$1);
        fresh.add(b);
      }
    }
    if (fresh.isNotEmpty) save();
    return fresh;
  }

  // ---------- planets ----------
  int starsAt(int p, int s) => stars['${p}:${s}'] ?? 0;
  bool passed(int p, int s) => starsAt(p, s) > 0;
  bool planetDone(int p) => passed(p, 5);
  int get planetsDone {
    var n = 0;
    while (n < 10 && planetDone(n + 1)) {
      n++;
    }
    return n;
  }

  /// Planet the child is on now (1..10).
  int get currentPlanet => min(10, planetsDone + 1);
  /// Math planets 1..10 unlock one after another. Theme planets (11+) unlock
  /// as math planets are finished: Las is open from the start, then one more per math planet.
  /// Theme planets (11+) branch off a math planet and open when that planet is finished.
  bool planetUnlocked(int p) => dev || p == 19 ? true : (p > 10 ? planetDone(themeParent[p] ?? 1) : p <= currentPlanet);
  static const themeParent = {19: 1, 11: 1, 12: 2, 15: 3, 13: 4, 14: 5, 16: 6, 17: 7, 18: 8};
  int get themesDone => [for (final p in themeParent.keys) if (planetDone(p)) p].length;

  // ---------- daily goal & streak rewards ----------
  static const dailyGoal = 2; // missions per day
  static const goalBonus = 15;
  static const streakRewards = [(3, 30), (7, 70), (14, 150), (30, 300), (60, 500)]; // (days, pts)
  (int, int)? get nextStreakReward {
    for (final r in streakRewards) {
      if (!streakClaimed.contains(r.$1)) return r;
    }
    return null;
  }

  /// Call after a finished mission. Returns texts of rewards given now.
  List<String> claimDaily() {
    final out = <String>[];
    if (todayStations >= dailyGoal && goalDay != today()) {
      goalDay = today();
      addPts(goalBonus);
      out.add(tr('🎯 Cel dnia zrobiony! +{0} pkt', [goalBonus]));
    }
    final st = streak();
    for (final r in streakRewards) {
      if (st >= r.$1 && !streakClaimed.contains(r.$1)) {
        streakClaimed.add(r.$1);
        addPts(r.$2);
        out.add(tr('🔥 Seria {0} dni! +{1} pkt', [r.$1, r.$2]));
      }
    }
    if (out.isNotEmpty) save();
    return out;
  }

  /// Theme planets that just opened and whose unlock scene was not shown yet.
  List<int> get freshUnlocks => [for (final p in themeParent.keys) if (planetUnlocked(p) && !seenUnlocks.contains(p)) p];
  int get totalStars => stars.values.fold(0, (a, b) => a + b);
  int get robuxReceived => log.fold(0, (a, r) => a + ((r['robux'] ?? 0) as num).toInt());
  int get robuxWaiting => pending.fold(0, (a, r) => a + ((r['robux'] ?? 0) as num).toInt());
  int get okTotal => days.values.fold(0, (a, d) => a + d.ok);
  int get lessonsTotal => days.values.fold(0, (a, d) => a + d.st);
  int get minutesTotal => days.values.fold(0, (a, d) => a + d.min);
  bool stationUnlocked(int p, int s) =>
      dev ||
      planetUnlocked(p) && (p == 19 ? (s < 5 || [1, 2, 3, 4].every((x) => passed(p, x))) : (s == 1 || passed(p, s - 1)));
  int planetStars(int p) => [for (var s = 1; s <= 5; s++) starsAt(p, s)].fold(0, (a, b) => a + b);

  /// Records a finished station. Returns (stars, passedNow, firstPass, planetFinished).
  (int, bool, bool, bool) completeStation(int p, int s, int acc, {required int pass, required int newStars}) {
    final ok = acc >= pass;
    final first = ok && !passed(p, s);
    final wasDone = planetDone(p);
    if (ok && newStars > starsAt(p, s)) stars['${p}:${s}'] = newStars;
    if (ok) {
      final d = day();
      d.lesson = true;
      d.st++;
    }
    save();
    return (ok ? max(newStars, starsAt(p, s)) : 0, ok, first, !wasDone && planetDone(p));
  }

  /// Developer helper: marks every station of the main path (and their theme branches) as passed.
  void devPassAll() {
    for (var p = 1; p <= 19; p++) {
      for (var st = 1; st <= 5; st++) {
        stars['$p:$st'] = max(starsAt(p, st), 3);
      }
    }
    save();
  }

  /// Developer helper: rolls mission progress back so the child is on [planet] again.
  /// Main planets before it stay passed (3 stars), [planet] and everything after it,
  /// plus all theme planets, become not passed. Points, rewards and stickers stay.
  void devRollbackTo(int planet) {
    stars.clear();
    for (var p = 1; p < planet; p++) {
      for (var st = 1; st <= 5; st++) {
        stars['$p:$st'] = 3;
      }
    }
    petSeen = petStage(planetsDone);
    seenUnlocks.removeWhere((p) => !planetUnlocked(p));
    save();
  }

  /// Developer helper: clears mission stars (points, rewards and stickers stay).
  void devResetStars() {
    stars.clear();
    petSeen = 0;
    seenUnlocks.clear();
    save();
  }

  int get todayStations => days[today()]?.st ?? 0;

  // ---------- shop ----------
  bool buy(String id, int price) {
    if (owned.contains(id) || gems < price) return false;
    gems -= price;
    owned.add(id);
    save();
    return true;
  }

  void equip(String slot, String id) {
    wear[slot] = id;
    save();
  }

  bool get chestReady => (days[today()]?.lesson ?? false) && chestDay != today();

  void save() {
    try {
      _prefs?.setString(_key, jsonEncode(toJson()));
    } catch (_) {
      saveOk = false;
    }
    notifyListeners();
  }

  // ---------- backup ----------
  String backupCode() => base64Encode(utf8.encode(jsonEncode(toJson())));
  bool restore(String code) {
    try {
      final m = jsonDecode(utf8.decode(base64Decode(code.trim()))) as Map;
      if (m['bal'] is! num) return false;
      fromJson(m);
      save();
      return true;
    } catch (_) {
      return false;
    }
  }

  // ---------- days & points ----------
  DayLog day([String? d]) => days.putIfAbsent(d ?? today(), () => DayLog());

  void addPts(int n) {
    if (n > 0) earned += n;
    bal = max(0, bal + n);
    day().pts += n;
    save();
  }

  int weekPts() {
    final m = mondayOf(DateTime.now());
    var s = 0;
    for (var i = 0; i < 7; i++) {
      s += days[ymd(m.add(Duration(days: i)))]?.pts ?? 0;
    }
    return s;
  }

  int streak() {
    var n = 0;
    var x = DateTime.now();
    if (!(days[today()]?.lesson ?? false)) x = x.subtract(Duration(days: 1));
    while (days[ymd(x)]?.lesson ?? false) {
      n++;
      x = x.subtract(Duration(days: 1));
    }
    return n;
  }

  // ---------- Robux packages ----------
  /// Robux package sizes with a "saving bonus": bigger packages cost relatively fewer points.
  static const robuxPacks = [(400, 0), (800, 5), (1700, 10), (4500, 15)]; // (robux, % cheaper)

  /// Points needed for a package (rounded to 10). Base price comes from the parent's rate.
  int packCost(int robux, int bonusPct) => (ratePts * robux / rateRobux * (100 - bonusPct) / 100 / 10).round() * 10;

  List<(int robux, int bonus, int cost)> get packs => [for (final (r, b) in robuxPacks) (r, b, packCost(r, b))];

  /// Biggest package the child can take right now, or null.
  (int, int, int)? get bestAffordable {
    (int, int, int)? best;
    for (final p in packs) {
      if (p.$3 <= bal) best = p;
    }
    return best;
  }

  /// Next package the child cannot afford yet, or null when everything is affordable.
  (int, int, int)? get nextPack {
    for (final p in packs) {
      if (p.$3 > bal) return p;
    }
    return null;
  }

  /// Everything the child can buy, cheapest first.
  static const _art = {
    'game': 'game', 'movie': 'movie', 'dessert': 'icecream', 'late': 'moon',
    'dinner': 'pizza', 'book': 'book', 'toy': 'teddy', 'trip': 'trip',
  };
  List<Offer> get offers {
    final o = <Offer>[
      if (robuxOn)
        for (final (r, b, c) in packs) Offer('robux:$r', '💎', '$r Robux', c, robux: r, bonus: b, img: 'gems${packs.indexWhere((p) => p.$1 == r).clamp(0, 3) + 1}'),
      if (pocketOn)
        for (final z in pocketAmounts) Offer('zl:$z', '🪙', tr('{0} zł kieszonkowego', [z]), z * ratePocket, zl: z, img: z <= 5 ? 'coins' : (z <= 10 ? 'pouch' : 'piggy')),
      for (final r in rewards)
        if (r['on'] == true)
          Offer('r:${r['id']}', r['emoji'] as String, tr(r['title'] as String), (r['cost'] as num).toInt(), img: _art[r['id']] ?? 'gift'),
    ];
    o.sort((a, b) => a.cost.compareTo(b.cost));
    return o;
  }

  /// Cheapest thing the child can't afford yet.
  Offer? get nextOffer {
    for (final o in offers) {
      if (o.cost > bal) return o;
    }
    return null;
  }

  /// Short hint for the home screen / lesson result.
  String robuxHint() {
    final all = offers;
    if (all.isEmpty) return tr('Zbieraj punkty!');
    final can = all.where((o) => o.cost <= bal).length;
    final next = nextOffer;
    if (next == null) return tr('Możesz wymienić każdą nagrodę! 🎉');
    if (can > 0) return tr('Już możesz coś wybrać! Do „{0}” brakuje {1} pkt', [next.title, next.cost - bal]);
    return tr('Do „{0}” brakuje {1} pkt', [next.title, next.cost - bal]);
  }

  /// Progress (0..1) toward the next reward.
  double get robuxProgress {
    final next = nextOffer;
    if (next == null) return 1;
    final prev = offers.where((o) => o.cost <= bal).fold<int>(0, (a, o) => o.cost > a ? o.cost : a);
    return ((bal - prev) / (next.cost - prev)).clamp(0.0, 1.0).toDouble();
  }

  // ---------- rank: grows with all points ever earned (never goes down) ----------
  /// Lifetime points needed to reach rank [r]: 0, 100, 300, 600, 1000, 1500…
  static int rankFloor(int r) => 50 * r * (r - 1);
  int get rank {
    var r = 1;
    while (earned >= rankFloor(r + 1)) {
      r++;
    }
    return r;
  }

  int get toNextRank => rankFloor(rank + 1) - earned;
  double get rankProgress {
    final r = rank;
    return ((earned - rankFloor(r)) / (rankFloor(r + 1) - rankFloor(r))).clamp(0.0, 1.0).toDouble();
  }

  static String rankName(int r) {
    final names = [
      tr('Kadet'), tr('Pilot'), tr('Odkrywca'), tr('Nawigator'), tr('Kapitan'),
      tr('Komandor'), tr('Strażnik Gwiazd'), tr('Admirał'), tr('Mistrz Galaktyki'), tr('Legenda Kosmosu'),
    ];
    return names[(r - 1).clamp(0, names.length - 1)];
  }

  /// Average points one mission brings (from the child's own history).
  int get ptsPerMission {
    var pts = 0, st = 0;
    for (final d in days.values) {
      if (d.st > 0 && d.pts > 0) {
        pts += d.pts;
        st += d.st;
      }
    }
    if (st < 3) return 30;
    return max(10, (pts / st).round());
  }

  int missionsFor(int pts) => max(1, (pts / ptsPerMission).ceil());

  /// Rewards the child can take right now.
  List<Offer> get affordable => [for (final o in offers) if (o.cost <= bal) o];

  /// Rewards for the home track: everything affordable (best first, up to 3) then the next ones to save for.
  List<Offer> get rewardTrack {
    final all = offers;
    final can = all.where((o) => o.cost <= bal).toList().reversed.take(3).toList().reversed;
    final next = all.where((o) => o.cost > bal).take(4);
    return [...can, ...next];
  }

  /// One short motivating line for the home screen, most urgent first.
  String motivation() {
    final st = streak();
    final doneToday = days[today()]?.lesson ?? false;
    if (!doneToday && st > 0) return tr('🔥 Zrób dziś jedną misję, żeby seria nie zgasła!');
    final left = dailyGoal - todayStations;
    if (left > 0 && goalDay != today()) {
      return left == 1
          ? tr('🎯 Jeszcze 1 misja dziś i masz bonus +{0} pkt', [goalBonus])
          : tr('🎯 Zrób {0} {1} dziś i zgarnij bonus +{2} pkt', [left, plt(left, 'misja|misje|misji'), goalBonus]);
    }
    final next = nextOffer;
    if (next != null) {
      final need = next.cost - bal;
      final m = missionsFor(need);
      return m <= 1
          ? tr('🚀 Jeszcze {0} pkt (ok. 1 misja) do „{1}”!', [need, next.title])
          : tr('🚀 Jeszcze {0} pkt (ok. {1} {2}) do „{3}”', [need, m, plt(m, 'misja|misje|misji'), next.title]);
    }
    return tr('🎉 Możesz wymienić każdą nagrodę!');
  }

  /// Child asks for a reward: points are taken now and the request waits for the parent.
  bool requestOffer(Offer o) {
    if (o.cost > bal) return false;
    bal -= o.cost;
    pending.add({
      'd': today(),
      'pts': o.cost,
      'title': o.title,
      'emoji': o.emoji,
      if (o.robux > 0) 'robux': o.robux,
      if (o.zl > 0) 'zl': o.zl,
    });
    save();
    checkBadges();
    return true;
  }

  bool requestRobux(int robux, int cost) => requestOffer(Offer('robux:$robux', '💎', '$robux Robux', cost, robux: robux));

  /// Display line for a request / history entry (older entries only had robux).
  static String rewardLabel(Map r) {
    final e = r['emoji'] ?? '💎';
    final t = r['title'] ?? '${r['robux']} Robux';
    return '$e $t';
  }

  /// Parent bought the Robux.
  void confirmRequest(int i) {
    if (i < 0 || i >= pending.length) return;
    final r = pending.removeAt(i);
    log.add({...r, 'done': today()});
    save();
  }

  /// Parent cancels: points go back to the child.
  void cancelRequest(int i) {
    if (i < 0 || i >= pending.length) return;
    final r = pending.removeAt(i);
    bal += (r['pts'] as num).toInt();
    save();
  }


  // ---------- mastery ----------
  String fk(int t, int k) => '${t}x${k}';
  int box(int t, int k) => facts[fk(t, k)] ?? 0;
  double mastery(int t) {
    var s = 0;
    for (var k = 1; k <= 10; k++) {
      s += box(t, k);
    }
    return s / 50;
  }

  /// First table that is not introduced yet or not mastered (80 %). 0 = all done.
  int current() {
    for (final t in tableOrder) {
      if (!intro.contains(t) || mastery(t) < .8) return t;
    }
    return 0;
  }

  void introduce(int t) {
    if (intro.contains(t)) return;
    for (var k = 1; k <= 10; k++) {
      final m = facts[fk(k, t)];
      if (m != null && m > 0) facts[fk(t, k)] = max(0, m - 1);
    }
    intro.add(t);
    save();
  }

  /// n factors for table t, weakest first, shuffled.
  List<int> weightedK(int t, int n) {
    final ks = [for (var k = 1; k <= 10; k++) k]..shuffle(_rng);
    ks.sort((a, b) => box(t, a).compareTo(box(t, b)));
    final out = <int>[];
    while (out.length < n) {
      out.addAll(ks.take(n - out.length));
    }
    return out..shuffle(_rng);
  }

  void record(String key, bool ok, {required bool updateBox}) {
    final st = stats.putIfAbsent(key, () => [0, 0]);
    if (ok) {
      st[0]++;
      day().ok++;
      if (updateBox && !key.contains(':')) facts[key] = min(5, (facts[key] ?? 0) + 1);
    } else {
      st[1]++;
      day().bad++;
      if (!key.contains(':')) facts[key] = 0;
    }
  }
}

final app = AppState();
