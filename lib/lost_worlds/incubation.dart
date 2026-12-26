import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The five incubation states of Home v1.1.
enum EggState { frozen, awakening, growing, cracking, ready }

EggState stateFor(double progress) {
  if (progress >= 1) return EggState.ready;
  return EggState.values[(progress.clamp(0.0, 1.0) * 4).floor()];
}

/// One rescued egg on the Home planet. Progress comes only from the start time, so it goes on
/// while the app is closed. An egg at 100 % waits until the child taps it, for as long as it takes.
class Incubation {
  final String planet;
  int startedMs;
  final int durationMs;
  bool hatched;
  String name;
  Incubation(this.planet, this.startedMs, this.durationMs, {this.hatched = false, this.name = ''});

  double progress(int nowMs) => hatched ? 1 : ((nowMs - startedMs) / durationMs).clamp(0.0, 1.0).toDouble();
  int remainingMs(int nowMs) => hatched ? 0 : max(0, startedMs + durationMs - nowMs);
  EggState state(int nowMs) => stateFor(progress(nowMs));

  Map<String, dynamic> toJson() => {'planet': planet, 'start': startedMs, 'dur': durationMs, 'hatched': hatched, 'name': name};
  factory Incubation.fromJson(Map j) => Incubation(j['planet'] as String, (j['start'] as num).toInt(), (j['dur'] as num).toInt(),
      hatched: j['hatched'] == true, name: (j['name'] ?? '') as String);
}

/// Everything that lives on the Home planet.
class HomeStore extends ChangeNotifier {
  static const _key = 'oomi_lost_worlds_home_2';
  final int Function() _clock;
  HomeStore({int Function()? clock}) : _clock = clock ?? (() => DateTime.now().millisecondsSinceEpoch);

  final List<Incubation> eggs = [];
  bool introDone = false; // the opening story is shown once
  String orion = 'Orion'; // the name the child gave
  int _latest = 0; // the clock never runs backwards, even if the device time is changed
  SharedPreferences? _prefs;

  int get now => _latest = max(_latest, _clock());
  Incubation? of(String planet) => eggs.where((e) => e.planet == planet).firstOrNull;
  bool get anyIncubating => eggs.any((e) => !e.hatched && e.state(now) != EggState.ready);

  Future<void> load() async {
    try {
      _prefs = await SharedPreferences.getInstance();
      final s = _prefs!.getString(_key);
      if (s != null) restore(s);
    } catch (e) {
      debugPrint('Home progress could not be read: $e');
    }
  }

  String dump() => jsonEncode({'eggs': [for (final e in eggs) e.toJson()], 'latest': _latest, 'intro': introDone, 'orion': orion});
  void restore(String s) {
    final j = jsonDecode(s) as Map;
    final loaded = [for (final e in j['eggs'] as List) Incubation.fromJson(e as Map)];
    eggs
      ..clear()
      ..addAll(loaded);
    _latest = (j['latest'] as num).toInt();
    introDone = j['intro'] == true;
    orion = (j['orion'] ?? 'Orion') as String;
  }

  void _save() {
    _prefs?.setString(_key, dump());
    notifyListeners();
  }

  /// Puts a rescued egg into its biome. Each egg has its own clock.
  void place(String planet, Duration duration, {double startAt = 0}) {
    if (of(planet) != null) return;
    final d = duration.inMilliseconds;
    eggs.add(Incubation(planet, now - (d * startAt).round(), d));
    _save();
  }

  /// Only the child's tap leads here; returns false while the egg is not ready.
  bool hatch(String planet, {required String defaultName}) {
    final e = of(planet);
    if (e == null || e.hatched || e.state(now) != EggState.ready) return false;
    e.hatched = true;
    e.name = defaultName;
    _save();
    return true;
  }

  void rename(String planet, String name) {
    final n = name.trim();
    if (n.isEmpty) return;
    of(planet)?.name = n;
    _save();
  }

  void finishIntro(String name) {
    introDone = true;
    if (name.trim().isNotEmpty) orion = name.trim();
    _save();
  }

  // ---- preview tools (prototype only) ----

  /// Moves every unhatched egg forward by [part] of its own duration.
  void skip(double part) {
    for (final e in eggs) {
      if (!e.hatched) e.startedMs -= (e.durationMs * part).round();
    }
    _save();
  }

  /// Starts from the opening again, with an empty Home.
  void reset() {
    eggs.clear();
    _latest = 0;
    introDone = false;
    orion = 'Orion';
    _save();
  }

  void replayIntro() {
    introDone = false;
    _save();
  }
}
