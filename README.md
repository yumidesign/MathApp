# Tabliczka × Robuxy

Flutter app for a 9-year-old: daily 20-minute lessons in multiplication and division (UI in Polish). Points are exchanged for Robux by a parent; a daily bonus chest, levels (XP) and badges keep it motivating. Parent panel in Ukrainian.

- **Design:** Figma file "Tabliczka i Robuxy — iOS app" (tokens, components and 6 screens).
- **Build:** every push to `main` builds the web version with GitHub Actions and publishes it to GitHub Pages.
- **Install on iPhone:** open the Pages link in Safari → Share → "Add to Home Screen".
- **Data:** stored on the device (shared_preferences). Back up with the code in the parent panel; codes from the browser version are compatible.

Code: `lib/state.dart` (progress, points, mastery), `lib/questions.dart` (lesson generator, stories, tips), `lib/onboarding.dart`, `lib/home.dart`, `lib/lesson.dart`, `lib/parent.dart`, `lib/effects.dart` (confetti, chest), `lib/widgets.dart`, `lib/theme.dart` (Figma tokens).
