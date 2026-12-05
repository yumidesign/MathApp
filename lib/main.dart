import 'package:flutter/material.dart';

import 'home.dart';
import 'onboarding.dart';
import 'state.dart';
import 'theme.dart';
import 'widgets.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await app.load();
  runApp(const TabliczkaApp());
}

class TabliczkaApp extends StatelessWidget {
  const TabliczkaApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Tabliczka',
        debugShowCheckedModeBanner: false,
        theme: appTheme(),
        builder: (context, child) => SpaceBackground(child: child ?? const SizedBox.shrink()),
        home: app.onboarded ? const HomeScreen() : const OnboardingScreen(),
      );
}
