import 'package:flutter/material.dart';
import 'theory.dart';

import 'daily.dart';
import 'home.dart';
import 'lesson.dart';
import 'lost_worlds/home_screen.dart';
import 'lost_worlds/incubation.dart';
import 'lost_worlds/intro.dart';
import 'lost_worlds/worlds.dart';
import 'onboarding.dart';
import 'pet.dart';
import 'pet_picker.dart';
import 'robux.dart';
import 'planet.dart';
import 'progress.dart';
import 'parent.dart';
import 'profile.dart';
import 'settings.dart';
import 'state.dart';
import 'theme.dart';
import 'widgets.dart';
import 'world.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await app.load();
  await home.load();
  syncEggs(home);
  runApp(const TabliczkaApp());
}

/// `?preview=map|planet|lesson|evolve|lumi` opens a screen directly without saving
/// anything — used to check screens in a browser.
Widget _start() {
  final q = Uri.base.queryParameters;
  final p = ((int.tryParse(q['p'] ?? '') ?? 1).clamp(1, 19)).toInt();
  final st = ((int.tryParse(q['s'] ?? '') ?? 1).clamp(1, 5)).toInt();
  switch (q['preview']) {
    case 'map':
      return const HomeScreen();
    case 'planet':
      return PlanetScreen(planet: planetById(p));
    case 'lesson':
      return LessonScreen(lesson: buildStation(planetById(p), st), skipIntro: q['q'] == '1');
    case 'evolve':
      if (q['kind'] != null) app.petKind = q['kind']!; // in memory only
      final f = int.tryParse(q['from'] ?? '') ?? 1;
      return EvolutionScreen(from: f, to: f + 1);
    case 'lumi':
      return const LumiScreen();
    case 'journey':
      return const JourneyScreen();
    case 'day':
      return const DayScreen();
    case 'streak':
      return const StreakScene();
    case 'pets':
      return const PetPickerScreen();
    case 'settings':
      return SettingsScreen();
    case 'parent':
      return ParentScreen();
    case 'profile':
      return const ProfileScreen();
    case 'theory':
      return TheoryScreen(topic: topics[q['t'] ?? 'cap']!, start: int.tryParse(q['s'] ?? '') ?? 0);
    case 'robux':
      final b = int.tryParse(q['bal'] ?? '');
      if (b != null) app.bal = b; // in memory only, for viewing
      return const RobuxScreen();
  }
  if (q['preview'] == 'old') return app.onboarded ? const HomeScreen() : const OnboardingScreen();
  if (int.tryParse(q['done'] ?? '') case final n? when n > 0 && !_seeded) {
    _seeded = true; // the app rebuilds this on every change: seed once
    for (final id in AppState.journey.take(n)) {
      for (var i = 1; i <= 5; i++) {
        app.stars['$id:$i'] = 3; // in memory only
      }
    }
    app.petSeen = orionStageAt(app.planetsDone);
  }
  // `?done=3` starts with that many rescued planets and `?eggs=.1,.6,1` shows the crystal, star and sun
  // eggs at the given progress; both without saving
  if (q['eggs']?.split(',') case final at? when at.length == 3) {
    final s = HomeStore();
    for (final (i, id) in ['crystal', 'star', 'sun'].indexed) {
      s.place(id, biomeById(id).incubation, startAt: double.tryParse(at[i]) ?? 0);
    }
    s.finishIntro('');
    return Scaffold(resizeToAvoidBottomInset: false, body: LostWorldsApp(store: s));
  }
  // `?intro=welcome|film|story|birth` starts the opening at that step, without saving
  for (final step in IntroStep.values) {
    if (q['intro'] == step.name) return Scaffold(resizeToAvoidBottomInset: false, body: IntroFlow(start: step, onDone: (_) {}));
  }
  return Scaffold(resizeToAvoidBottomInset: false, body: LostWorldsApp(store: home));
}

bool _seeded = false;

class TabliczkaApp extends StatelessWidget {
  const TabliczkaApp({super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: app,
        builder: (context, _) => MaterialApp(
        key: ValueKey(app.lang),
        title: 'oomi',
        debugShowCheckedModeBanner: false,
        theme: appTheme(),
        builder: (context, child) => SpaceBackground(child: child ?? const SizedBox.shrink()),
        home: _start(),
      ),
      );
}
