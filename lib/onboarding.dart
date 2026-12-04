import 'package:flutter/material.dart';

import 'avatar.dart';
import 'home.dart';
import 'state.dart';
import 'theme.dart';
import 'widgets.dart';

/// Skin, hair and shirt pickers — used in onboarding and in the wardrobe "Ja" tab.
class HeroEditor extends StatelessWidget {
  final VoidCallback onChanged;
  const HeroEditor({super.key, required this.onChanged});

  Widget _swatches(String label, List<Color> colors, String key) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: nunito(15, weight: FontWeight.w800, color: Colors.white)),
          const SizedBox(height: 8),
          Wrap(spacing: 10, runSpacing: 10, children: [
            for (var i = 0; i < colors.length; i++)
              Semantics(
                button: true,
                selected: app.wear[key] == '$i',
                label: '$label ${i + 1}',
                child: GestureDetector(
                  onTap: () {
                    app.wear[key] = '$i';
                    app.save();
                    onChanged();
                  },
                  child: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: colors[i],
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: app.wear[key] == '$i' ? Colors.white : Colors.transparent, width: 4),
                      boxShadow: const [BoxShadow(color: Colors.black38, offset: Offset(0, 4))],
                    ),
                  ),
                ),
              ),
          ]),
        ],
      );

  @override
  Widget build(BuildContext context) {
    const freeShirts = ['blue', 'red', 'green'];
    final ownedShirts = [for (final s in shirtColors.keys) if (freeShirts.contains(s) || app.owned.contains(s)) s];
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _swatches('Kolor skóry', skinTones, 'skin'),
      const SizedBox(height: 16),
      _swatches('Kolor włosów', hairColors, 'hairc'),
      const SizedBox(height: 16),
      Text('Koszulka', style: nunito(15, weight: FontWeight.w800, color: Colors.white)),
      const SizedBox(height: 8),
      Wrap(spacing: 10, runSpacing: 10, children: [
        for (final s in ownedShirts)
          GestureDetector(
            onTap: () {
              if (!app.owned.contains(s)) app.owned.add(s);
              app.equip('shirt', s);
              onChanged();
            },
            child: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: shirtColors[s],
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: app.wear['shirt'] == s ? Colors.white : Colors.transparent, width: 4),
                boxShadow: const [BoxShadow(color: Colors.black38, offset: Offset(0, 4))],
              ),
              child: s == 'star' ? const Center(child: Text('⭐')) : null,
            ),
          ),
      ]),
    ]);
  }
}

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});
  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  int step = 0;
  late final nameC = TextEditingController(text: app.name);
  static const steps = 5;

  @override
  void dispose() {
    nameC.dispose();
    super.dispose();
  }

  void _next() {
    if (step == 1) {
      final n = nameC.text.trim();
      app.name = n.length > 20 ? n.substring(0, 20) : n;
      app.save();
    }
    if (step < steps - 1) {
      setState(() => step++);
      return;
    }
    app.onboarded = true;
    app.save();
    Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const HomeScreen()));
  }

  Widget _dots() => Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        for (var i = 0; i < steps; i++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            width: i == step ? 26 : 10,
            height: 10,
            margin: const EdgeInsets.symmetric(horizontal: 4),
            decoration: BoxDecoration(
              color: i == step ? C.gold : Colors.white.withValues(alpha: .3),
              borderRadius: BorderRadius.circular(9),
            ),
          ),
      ]);

  Widget _rule(String emoji, String title, String text, Color color) => Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: C.card,
          borderRadius: BorderRadius.circular(18),
          boxShadow: const [BoxShadow(color: Colors.black38, offset: Offset(0, 5))],
        ),
        child: Row(children: [
          Container(
            width: 52,
            height: 52,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(14)),
            child: Text(emoji, style: const TextStyle(fontSize: 28)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: nunito(17, weight: FontWeight.w800)),
              Text(text, style: nunito(15, color: C.muted)),
            ]),
          ),
        ]),
      );

  Widget _page() {
    final name = app.name.isEmpty ? '' : ', ${app.name}';
    switch (step) {
      case 0:
        return Column(children: [
          AvatarStage(look: myLook, bg: 'sky', height: 300),
          const SizedBox(height: 18),
          Text('Witaj w Tabliczce!', textAlign: TextAlign.center, style: baloo(40, color: Colors.white)),
          const SizedBox(height: 8),
          Text('Tu mnożenie i dzielenie to gra: rozwiązujesz zagadki, zbierasz kryształy i ubierasz swojego bohatera.',
              textAlign: TextAlign.center, style: nunito(18, color: Colors.white)),
        ]);
      case 1:
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Jak masz na imię?', style: baloo(40, color: Colors.white)),
          const SizedBox(height: 14),
          TextField(
            controller: nameC,
            autofocus: true,
            textCapitalization: TextCapitalization.words,
            style: nunito(22, weight: FontWeight.w800),
            onSubmitted: (_) => _next(),
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'Twoje imię',
              filled: true,
              fillColor: C.card,
              contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
            ),
          ),
          const SizedBox(height: 10),
          Text('Imię zobaczysz na swojej scenie. Możesz je pominąć.', style: nunito(15, color: Colors.white70)),
        ]);
      case 2:
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Stwórz bohatera$name!', style: baloo(36, color: Colors.white)),
          const SizedBox(height: 12),
          AvatarStage(look: myLook, bg: 'sky', height: 230),
          const SizedBox(height: 16),
          HeroEditor(onChanged: () => setState(() {})),
        ]);
      case 3:
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Jak to działa?', style: baloo(40, color: Colors.white)),
          const SizedBox(height: 14),
          _rule('🔍', 'Codzienne śledztwo', 'Około 20 minut zadań. Za każdy etap dostajesz wskazówkę i na końcu łapiesz sprawcę.',
              C.gold),
          _rule('🪙', 'Punkty → Robux', 'Dobra odpowiedź +${app.plus} pkt, błąd −${app.minus} pkt. Za punkty mama kupuje Robux.',
              C.coin),
          _rule('💎', 'Kryształy → Szafa', 'Za dobre odpowiedzi, skrzynie i Anomalie. Kupujesz za nie ubrania i dodatki.', C.gem),
          _rule('🎁', 'Skrzynia i odznaki', 'Po każdej lekcji otwierasz skrzynię. Za serie dni zdobywasz odznaki.', C.xp),
        ]);
      default:
        return Column(children: [
          SizedBox(
            height: 300,
            child: Stack(alignment: Alignment.center, children: [
              AvatarStage(look: myLook, bg: 'sunset', height: 300),
              const Positioned.fill(child: ConfettiBurst(count: 60)),
            ]),
          ),
          const SizedBox(height: 18),
          Text('Gotowe$name!', textAlign: TextAlign.center, style: baloo(42, color: Colors.white)),
          const SizedBox(height: 8),
          Text('Na start dostajesz 20 💎. Pierwsza sprawa już czeka!',
              textAlign: TextAlign.center, style: nunito(18, color: Colors.white)),
        ]);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                child: Row(children: [
                  if (step > 0)
                    CloseBtn(onTap: () => setState(() => step--), label: '‹')
                  else
                    const SizedBox(width: 44, height: 44),
                  Expanded(child: _dots()),
                  const SizedBox(width: 44),
                ]),
              ),
              Expanded(
                child: ListView(padding: const EdgeInsets.fromLTRB(18, 18, 18, 18), children: [
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 250),
                    child: KeyedSubtree(key: ValueKey(step), child: _page()),
                  ),
                ]),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 0, 18, 20),
                child: Btn(
                  switch (step) {
                    0 => 'Zaczynamy!',
                    1 => nameC.text.trim().isEmpty ? 'Pomiń' : 'Dalej',
                    4 => 'Do gry!',
                    _ => 'Dalej',
                  },
                  () {
                    if (step == steps - 1 && !app.onboarded) {
                      app.gems += 20;
                    }
                    _next();
                  },
                  expand: true,
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
