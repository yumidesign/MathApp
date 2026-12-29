import 'package:flutter/material.dart';
import 'i18n.dart';

import 'effects.dart';
import 'home.dart';
import 'lang_picker.dart';
import 'pet.dart';
import 'pet_picker.dart';
import 'world.dart';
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
    Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => HomeScreen()));
  }

  Widget _dots() => Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        for (var i = 0; i < steps; i++)
          AnimatedContainer(
            duration: Duration(milliseconds: 250),
            width: i == step ? 26 : 10,
            height: 10,
            margin: EdgeInsets.symmetric(horizontal: 4),
            decoration: BoxDecoration(
              color: i == step ? C.gold : Colors.white.withValues(alpha: .3),
              borderRadius: BorderRadius.circular(9),
            ),
          ),
      ]);

  Widget _rule(Widget icon, String title, String text, Color color) => Container(
        margin: EdgeInsets.only(bottom: 10),
        padding: EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: C.card,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [BoxShadow(color: Colors.black38, offset: Offset(0, 5))],
        ),
        child: Row(children: [
          Container(
            width: 56,
            height: 56,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(14)),
            child: icon,
          ),
          SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: nunito(17, weight: FontWeight.w800)),
              Text(text, style: nunito(15, color: C.muted)),
            ]),
          ),
        ]),
      );

  Widget _hero(double size) => Center(child: LumiView(stage: 0, size: size));

  Widget _page() {
    final name = app.name.isEmpty ? '' : ', ${app.name}';
    switch (step) {
      case 0:
        return Column(children: [
          if (kLanguageChoice) ...[const LanguagePicker(), SizedBox(height: 10)],
          _hero(230),
          SizedBox(height: 18),
          Text(tr('To jest kosmiczne jajko!'), textAlign: TextAlign.center, style: baloo(40, color: Colors.white)),
          SizedBox(height: 8),
          Text(tr('Lećmy razem przez kosmos! Na każdej planecie czekają zadania. Kiedy je rozwiążesz, z jajka wykluje się Twoje zwierzątko i będzie rosnąć, a Ty zbierzesz punkty na prawdziwe Robuxy.'),
              textAlign: TextAlign.center, style: nunito(18, color: Colors.white)),
        ]);
      case 1:
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(tr('Jak masz na imię?'), style: baloo(40, color: Colors.white)),
          SizedBox(height: 14),
          TextField(
            controller: nameC,
            autofocus: true,
            textCapitalization: TextCapitalization.words,
            style: nunito(22, weight: FontWeight.w800),
            onSubmitted: (_) => _next(),
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: tr('Twoje imię'),
              filled: true,
              fillColor: C.card,
              contentPadding: EdgeInsets.symmetric(horizontal: 18, vertical: 16),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
            ),
          ),
          SizedBox(height: 10),
          Text(tr('Imię zobaczysz na ekranie głównym. Możesz je pominąć.'), style: nunito(15, color: Colors.white70)),
        ]);
      case 2:
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(tr('Wybierz swoje zwierzątko'), style: baloo(36, color: Colors.white)),
          SizedBox(height: 8),
          PetPicker(),
        ]);
      case 3:
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(tr('Jak to działa{0}?', [name]), style: baloo(36, color: Colors.white)),
          SizedBox(height: 14),
          _rule(Text('🪐', style: TextStyle(fontSize: 28)), tr('10 planet'),
              tr('Każda planeta to nowa tabliczka i nowe zadania. Na planecie jest 5 misji, ostatnia to Boss.'), C.sky),
          _rule(Image.asset(petAsset(2), width: 44), tr('{0} rośnie', [app.petName]),
              tr('Z każdą ukończoną planetą Twoje zwierzątko się zmienia: z jajka w kosmiczną formę!'), C.gem),
          _rule(CoinIcon(size: 34), tr('Punkty'),
              tr('Dobra odpowiedź +{0} pkt, błąd −{1} pkt. Za całą lekcję +20 pkt. Nie zgaduj — pomyśl!', [app.plus, app.minus]), C.coin),
          _rule(Text('🎮', style: TextStyle(fontSize: 28)), tr('Robuxy'),
              tr('{0} pkt = {1} Robux. Możesz wymienić od razu albo zbierać dalej — większe pakiety są tańsze!', [app.packs.first.$3, app.packs.first.$1]), C.gem),
          _rule(Image.asset('assets/img/chest_closed.webp', width: 44), tr('Skrzynia i odznaki'),
              tr('Po misji otwierasz skrzynię z bonusem 10–40 pkt. Dwie misje dziennie to około 20 minut.'), C.gold),
        ]);
      default:
        return Column(children: [
          SizedBox(
            height: 260,
            child: Stack(alignment: Alignment.center, children: [
              _hero(220),
              Positioned.fill(child: ConfettiBurst(count: 60)),
            ]),
          ),
          SizedBox(height: 18),
          Text(tr('Gotowe{0}!', [name]), textAlign: TextAlign.center, style: baloo(42, color: Colors.white)),
          SizedBox(height: 8),
          Text(tr('Pierwsza planeta — Księżyc Dwójek — już czeka. Powodzenia!'),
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
            constraints: BoxConstraints(maxWidth: 560),
            child: Column(children: [
              Padding(
                padding: EdgeInsets.fromLTRB(16, 14, 16, 0),
                child: Row(children: [
                  if (step > 0)
                    CloseBtn(onTap: () => setState(() => step--), label: '‹')
                  else
                    SizedBox(width: 44, height: 44),
                  Expanded(child: _dots()),
                  SizedBox(width: 44),
                ]),
              ),
              Expanded(
                child: ListView(padding: EdgeInsets.all(18), children: [
                  AnimatedSwitcher(
                    duration: Duration(milliseconds: 250),
                    child: KeyedSubtree(key: ValueKey(step), child: _page()),
                  ),
                ]),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(18, 0, 18, 20),
                child: Btn(
                  switch (step) {
                    0 => tr('Zaczynamy!'),
                    1 => nameC.text.trim().isEmpty ? tr('Pomiń') : tr('Dalej'),
                    2 => tr('Wybrane!'),
                    4 => tr('Lecimy!'),
                    _ => tr('Dalej'),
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
