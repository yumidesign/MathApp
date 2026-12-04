import 'package:flutter/material.dart';

import 'effects.dart';
import 'home.dart';
import 'state.dart';
import 'theme.dart';
import 'widgets.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});
  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  int step = 0;
  late final nameC = TextEditingController(text: app.name);
  static const steps = 4;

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

  Widget _rule(Widget icon, String title, String text, Color color) => Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: C.card,
          borderRadius: BorderRadius.circular(18),
          boxShadow: const [BoxShadow(color: Colors.black38, offset: Offset(0, 5))],
        ),
        child: Row(children: [
          Container(
            width: 56,
            height: 56,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(14)),
            child: icon,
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

  Widget _hero(double jar) => Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 24),
        decoration: BoxDecoration(
          gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [C.sky, C.gem]),
          borderRadius: BorderRadius.circular(24),
        ),
        child: Center(child: CoinJar(.55, width: jar)),
      );

  Widget _page() {
    final name = app.name.isEmpty ? '' : ', ${app.name}';
    switch (step) {
      case 0:
        return Column(children: [
          _hero(190),
          const SizedBox(height: 18),
          Text('Witaj w Tabliczce!', textAlign: TextAlign.center, style: baloo(40, color: Colors.white)),
          const SizedBox(height: 8),
          Text('Ćwiczysz mnożenie i dzielenie, zbierasz punkty, a za punkty dostajesz prawdziwe Robuxy.',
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
          Text('Imię zobaczysz na ekranie głównym. Możesz je pominąć.', style: nunito(15, color: Colors.white70)),
        ]);
      case 2:
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Jak to działa$name?', style: baloo(36, color: Colors.white)),
          const SizedBox(height: 14),
          _rule(const Text('📚', style: TextStyle(fontSize: 28)), 'Codzienna lekcja',
              'Około 20 minut: tabliczka, dzielenie i zadania z treścią.', C.sky),
          _rule(const CoinIcon(size: 34), 'Punkty',
              'Dobra odpowiedź +${app.plus} pkt, błąd −${app.minus} pkt. Za całą lekcję +20 pkt. Nie zgaduj — pomyśl!', C.coin),
          _rule(const Text('🎮', style: TextStyle(fontSize: 28)), 'Robuxy',
              '${app.ratePts} pkt = ${app.rateRobux} Robux. Kiedy uzbierasz, pokaż mamie — ona kupi Robuxy.', C.gem),
          _rule(const ChestArt(size: 48), 'Skrzynia, poziomy, odznaki',
              'Po lekcji skrzynia z bonusem 10–40 pkt. Za naukę rośnie Twój poziom i zdobywasz odznaki.', C.gold),
        ]);
      default:
        return Column(children: [
          SizedBox(
            height: 260,
            child: Stack(alignment: Alignment.center, children: [
              _hero(170),
              const Positioned.fill(child: ConfettiBurst(count: 60)),
            ]),
          ),
          const SizedBox(height: 18),
          Text('Gotowe$name!', textAlign: TextAlign.center, style: baloo(42, color: Colors.white)),
          const SizedBox(height: 8),
          Text('Pierwsza lekcja już czeka. Powodzenia!', textAlign: TextAlign.center, style: nunito(18, color: Colors.white)),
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
                child: ListView(padding: const EdgeInsets.all(18), children: [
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
                    3 => 'Do lekcji!',
                    _ => 'Dalej',
                  },
                  _next,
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
