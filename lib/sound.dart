import 'dart:math';
import 'i18n.dart';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_tts/flutter_tts.dart';

import 'state.dart';

/// Short sound effects (synthesized WAVs in assets/sfx) and a tiny bit of pet speech.
/// Kept deliberately minimal: speech only on special moments (hello, hatching, evolving, petting).
class Sfx {
  static final _rng = Random();
  static final List<AudioPlayer> _pool = [];
  static int _next = 0;
  static FlutterTts? _tts;
  static DateTime _lastSpeak = DateTime(2000);

  static AudioPlayer _player() {
    if (_pool.length < 6) {
      final p = AudioPlayer()..setReleaseMode(ReleaseMode.stop);
      _pool.add(p);
      return p;
    }
    return _pool[_next++ % _pool.length];
  }

  static Future<void> play(String name, {double volume = .7}) async {
    if (!app.sound) return;
    try {
      final p = _player();
      await p.stop();
      await p.play(AssetSource('sfx/${name}.wav'), volume: volume);
    } catch (_) {}
  }

  static void tap() => play('tap', volume: .35);
  static void pop() => play('pop', volume: .5);
  static void correct() => play('correct', volume: .55);
  static void wrong() => play('wrong', volume: .45);
  static void coin() => play('coin', volume: .55);
  static void sparkle() => play('sparkle', volume: .5);
  static void evolve() => play('evolve', volume: .6);
  static void whoosh() => play('whoosh', volume: .45);
  static void unlock() => play('unlock', volume: .55);
  static void pour() => play('pour', volume: .5);
  static void thud() => play('thud', volume: .55);
  static void snip() => play('snip', volume: .5);

  /// Reads a theory step aloud in Polish (lessons are in Polish), no pet voice.
  static Future<void> read(String text) async {
    if (!app.sound) return;
    try {
      final t = _tts ??= FlutterTts();
      await t.stop();
      await t.setLanguage('pl-PL');
      await t.setSpeechRate(.45);
      await t.setPitch(1.1);
      await t.setVolume(.95);
      await t.speak(text);
    } catch (_) {}
  }

  static Future<void> stopReading() async {
    try {
      await _tts?.stop();
    } catch (_) {}
  }

  /// The creature's own sound: the cat purrs or chirps, the dragon growls, the fox yips, Lumi trills.
  static void pet([String? kind]) {
    final k = kind ?? app.petKind;
    final s = switch (k) {
      'kot' => _rng.nextBool() ? 'purr' : 'mrrp',
      'smok' => 'dragon',
      'lis' => 'fox',
      _ => 'lumi',
    };
    play(s, volume: .6);
  }

  /// The pet says a short line in Polish (text-to-speech), at most once every few seconds.
  static Future<void> say(String text) async {
    if (!app.sound || !app.voice) return;
    if (DateTime.now().difference(_lastSpeak).inMilliseconds < 3500) return;
    _lastSpeak = DateTime.now();
    try {
      final t = _tts ??= FlutterTts();
      await t.setLanguage(const {'pl': 'pl-PL', 'uk': 'uk-UA', 'ru': 'ru-RU', 'en': 'en-US'}[app.lang] ?? 'pl-PL');
      await t.setSpeechRate(.48);
      await t.setPitch(app.petKind == 'smok' ? 1.0 : 1.45);
      await t.setVolume(.9);
      await t.speak(text);
    } catch (_) {}
  }

  static String greet() {
    final n = app.name.isEmpty ? '' : ', ${app.name}';
    final lines = [
      tr('Cześć{0}!', [n]),
      tr('Hej{0}! Lecimy na planetę?', [n]),
      tr('Ale fajnie, że jesteś{0}!', [n]),
      tr('Policzymy coś razem?'),
      tr('Jestem {0}!', [app.petName]),
    ];
    return lines[_rng.nextInt(lines.length)];
  }
}
