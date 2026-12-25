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
  if (home.eggs.isEmpty) seedPrototype(home);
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
  // `?eggs=.1,.6,1` shows tetra, triomi and deca at the given progress, without saving
  if (q['eggs']?.split(',') case final at? when at.length == 3) {
    final s = HomeStore();
    for (final (i, id) in ['tetra', 'triomi', 'deca'].indexed) {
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
        // screens of the first concept bring their own animated sky
        builder: (context, child) => Uri.base.queryParameters.containsKey('preview')
            ? SpaceBackground(child: child ?? const SizedBox.shrink())
            : child ?? const SizedBox.shrink(),
        home: _start(),
      ),
      );
}
