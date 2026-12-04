# Tabliczka × Robuxy — design spec v3 "Skarbiec" (hyper-real, tactile)

## Concept
A treasure desk you can touch. The screen is a deep navy velvet tray under a soft spotlight; on it lie
porcelain tiles (cards), candy-glass buttons with a real lip that travels down when pressed, a glass coin
jar with embossed gold coins, and a calculator-style keypad whose keys sink 4 px under the finger.
Tone: rich, calm and rewarding — every tap answers with depth, a light ripple and (in native builds) a haptic tick.

## Style reference
- Reward and progress patterns benchmarked on Mobbin: Duolingo "Go ahead, brag!" result screen
  (three stat tiles + one big CTA) — https://mobbin.com/screens/fe966528-929c-475b-b917-9b342e3868a5 ;
  Duolingo daily quests with chest at the end of each bar —
  https://mobbin.com/screens/d530dada-6595-4901-8541-1895451c7863 .
- Numeric entry: large centred value above a full-width 3×4 pad (Lightyear "Number of shares" —
  https://mobbin.com/screens/c3c4d8af-855c-4106-a2ba-0b4bc1a432ea ; WHOOP onboarding keypad —
  https://mobbin.com/screens/62ea4d74-af26-4065-a580-4534d8b3a907). We keep that layout but make keys physical.
- The aesthetic packs named in the ui-designer skill (ui-ux-pro-max, soft-skill, forui) are not installed in
  this workspace, so tokens below are authored directly for Flutter.

## Tokens
| Token | Value |
|---|---|
| velvet background | RadialGradient(center (0,-0.7), radius 1.3): #2B3F6B → #16223F → #0B1326 + 2.5 % white grain dots |
| spotlight | RadialGradient white α .10 → 0, radius 0.9, centred top |
| porcelain card | LinearGradient ↓ #FFFFFF → #EEF3FA; 1 px top inner highlight white; radius 22 |
| elevation e1 | (0,1) blur 2 #000 α.12 · (0,8) blur 18 #050B1A α.35 |
| elevation e2 | (0,2) blur 4 #000 α.14 · (0,16) blur 32 #050B1A α.45 |
| candy red | #FF8466 → #FF4E31 → #E5381C, lip #A9260F |
| candy green | #5BE39A → #25BD6A → #179654, lip #0F6B3A |
| candy purple | #A48CFF → #7C5CFF → #5C3EE0, lip #3F2AA3 |
| candy gold | #FFE68A → #FFC928 → #E8A200, lip #A26C00 |
| key porcelain | #FFFFFF → #E6ECF5, lip #AEBCD0 |
| gold coin | radial #FFF3B0 → #FFD23F → #E09A00, rim #B87800, emboss star #FFF6C9 |
| radii | 10 · 14 · 18 · 22 · 28 · pill |
| spacing | 4 · 8 · 12 · 16 · 20 · 24 · 32 |
| type | Display Baloo 2 800 40/42 · Title Baloo 2 800 26/28 · Number Baloo 2 800 64 · Body Nunito 600 17/24 · Label Nunito 800 14/18 · Cyrillic headings Nunito 900 |

## Materials (Flutter recipes)
- **Candy button**: Container with gradient above; lip = BoxShadow(offset (0,6), blur 0, lip colour);
  ambient = BoxShadow(offset (0,12), blur 18, black α.30). Specular: Positioned top 3 / left 8 / right 8,
  height 45 %, gradient white α.55 → α.0, radius r-4. Text white with Shadow(offset (0,1), lip colour).
- **Tactile key**: porcelain gradient, lip 5 px, ambient (0,8,14) α.22, specular band top 40 % α.7.
- **Glass jar**: body path filled white α.14; left vertical highlight stroke white α.65 width 6; right rim
  shade black α.10; coins inside are clipped embossed coins (ellipses with rim + top highlight);
  floor contact shadow ellipse black α.25 blur 6.
- **Gold coin**: three concentric fills (rim, face radial gradient, inner ring stroke) + emboss star + 30° specular arc.

## Touch
| Event | Visual | Timing | Haptic (native only) |
|---|---|---|---|
| press down | translateY +lip−1, lip 6→1, scale .97, ambient shadow halves | 70 ms easeOut | selectionClick (keys) / lightImpact (buttons) |
| release | spring back | 260 ms Curves.easeOutBack | — |
| ripple | white ring from touch point, radius 0→1.2×size, α .35→0 | 420 ms easeOut | — |
| correct | sparkle burst + confetti + "+10" pop | 900 ms | mediumImpact |
| wrong | answer slot shakes ±8 px ×3 | 360 ms | heavyImpact |
Note: iOS Safari / home-screen web apps expose no vibration API, so on the iPhone the visual feedback carries it;
the HapticFeedback calls fire in a future native (TestFlight) build.

## Screens
Unchanged structure (onboarding 4 steps, home, lesson, result, chest, parent); every Panel → porcelain card,
every Btn → candy button, keypad → tactile keys, scaffold → velvet + spotlight. Parent panel stays light
(porcelain background) for readability.

## Hand-off
Implement materials once in `widgets.dart` (Btn, Panel, Keypad, CoinIcon, CoinJar keep their APIs) plus a
`Velvet` background wrapper in `main.dart`, add `Shake` for wrong answers and haptics in lesson.
