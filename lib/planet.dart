import 'dart:math';
import 'i18n.dart';

import 'package:flutter/material.dart';
import 'life.dart';
import 'measures.dart';
import 'theory.dart';
import 'package:flutter/services.dart';

import 'fx.dart';
import 'lesson.dart';
import 'pet.dart';
import 'questions.dart';
import 'state.dart';
import 'theme.dart';
import 'widgets.dart';
import 'world.dart';

/// One planet: big planet art, description and its 5 stations.
class PlanetScreen extends StatefulWidget {
  final Planet planet;
  const PlanetScreen({super.key, required this.planet});
  @override
  State<PlanetScreen> createState() => _PlanetScreenState();
}

class _PlanetScreenState extends State<PlanetScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: Duration(seconds: 6))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _open(Lesson l) async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => LessonScreen(lesson: l)));
    if (!mounted) return;
    await maybeEvolve(context);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.planet;
    final stage = petStage(app.planetsDone);
    return Scaffold(
      body: Stack(children: [
        Positioned.fill(child: ThemeParticles(fx: fxFor(p.id), count: p.isTheme ? 26 : 16, opacity: p.isTheme ? .9 : .6)),
        SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: 560),
            child: ListView(padding: EdgeInsets.fromLTRB(16, 10, 16, 30), children: [
              Row(children: [
                CloseBtn(onTap: () => Navigator.of(context).pop(), label: '‹'),
                Spacer(),
                BalancePill(app.bal),
              ]),
              // ---------- planet ----------
              SizedBox(
                height: p.isTheme ? 300 : 250,
                child: AnimatedBuilder(
                  animation: _c,
                  builder: (_, child) {
                    final t = _c.value * 2 * pi;
                    return Stack(clipBehavior: Clip.none, alignment: Alignment.center, children: [
                      Container(
                        width: 260,
                        height: 260,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(colors: [p.glow.withValues(alpha: .45), p.glow.withValues(alpha: 0)]),
                        ),
                      ),
                      Transform.translate(offset: Offset(0, 5 * sin(t)), child: child),
                      Positioned(
                        right: 6,
                        bottom: 4 + 4 * sin(t + 1.5),
                        child: LumiView(stage: stage, size: 96, float: false, interactive: true),
                      ),
                    ]);
                  },
                  child: Hero(
                    tag: 'planet-${p.id}',
                    // the life layer is drawn only after the flight, so the Hero stays a plain image
                    flightShuttleBuilder: (_, __, ___, ____, _____) => Image.asset(p.asset, width: 220, height: 220),
                    child: p.isTheme
                        ? OverflowBox(
                            maxWidth: 330,
                            maxHeight: 330,
                            child: PlanetLife(
                              planetId: p.id,
                              size: 220,
                              delay: Duration(milliseconds: 450),
                              child: Image.asset(p.asset, width: 220, height: 220, filterQuality: FilterQuality.medium),
                            ),
                          )
                        : Image.asset(p.asset, width: 220, height: 220, filterQuality: FilterQuality.medium,
                            errorBuilder: (_, __, ___) => Text(themeEmoji(p.id), style: TextStyle(fontSize: 120))),
                  ),
                ),
              ),
              Text(p.name, textAlign: TextAlign.center, style: baloo(32, color: Colors.white)),
              SizedBox(height: 4),
              Text(p.about, textAlign: TextAlign.center, style: nunito(16, color: Colors.white70)),
              if (p.isTheme && app.lang != 'pl') ...[
                SizedBox(height: 8),
                Text('🇵🇱 ${tr('Zadania na tej planecie są po polsku — jak w polskiej szkole.')}',
                    textAlign: TextAlign.center, style: nunito(14, weight: FontWeight.w800, color: C.coin)),
              ],
              SizedBox(height: 6),
              Text('★ ${app.planetStars(p.id)}/15', textAlign: TextAlign.center, style: nunito(16, weight: FontWeight.w900, color: C.coin)),
              SizedBox(height: 14),
              if (p.isLab) ...[
                Text(tr('🎬 Teoria z animacjami'), style: baloo(22, color: Colors.white)),
                SizedBox(height: 4),
                Text(tr('Obejrzyj doświadczenia: przelewanie wody, ważenie mąki, cięcie tasiemki.'),
                    style: nunito(14, color: Colors.white70)),
                SizedBox(height: 8),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final id in labTopics)
                    GestureDetector(
                      onTap: () => showTheory(context, id),
                      child: Container(
                        padding: EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          color: Colors.white.withValues(alpha: .12),
                          border: Border.all(color: p.glow.withValues(alpha: .7), width: 1.5),
                        ),
                        child: Text('${topics[id]!.emoji} ${topics[id]!.title.split(' — ').first}',
                            style: nunito(15, weight: FontWeight.w900, color: Colors.white)),
                      ),
                    ),
                ]),
                SizedBox(height: 10),
                Text(tr('Pierwsze 4 misje możesz robić w dowolnej kolejności. Boss otworzy się po wszystkich.'),
                    style: nunito(13, weight: FontWeight.w700, color: C.coin)),
                SizedBox(height: 12),
              ],
              // ---------- stations ----------
              for (var s = 1; s <= 5; s++) _station(p, s),
              SizedBox(height: 10),
              if (!p.isTheme) ...[
                Btn(tr('Trening dodatkowy'), () => _open(buildExtra()), kind: BtnKind.secondary, expand: true),
                SizedBox(height: 6),
                Text(tr('Trening: +5 pkt za dobrą odpowiedź, bez gwiazdek.'),
                    textAlign: TextAlign.center, style: nunito(13, color: Colors.white54)),
              ],
            ]),
          ),
        ),
      ),
      ]),
    );
  }

  Widget _station(Planet p, int s) {
    final unlocked = app.stationUnlocked(p.id, s);
    final stars = app.starsAt(p.id, s);
    final passed = stars > 0;
    final isNext = unlocked && !passed;
    final boss = s == 5;
    return Padding(
      padding: EdgeInsets.only(bottom: 4),
      child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
        // node + connector
        SizedBox(
          width: 86,
          height: 92,
          child: Stack(alignment: Alignment.center, children: [
            if (s < 5)
              Positioned(
                top: 60,
                bottom: -10,
                child: Container(width: 6, decoration: BoxDecoration(
                  color: passed ? C.coin.withValues(alpha: .8) : Colors.white.withValues(alpha: .15),
                  borderRadius: BorderRadius.circular(3),
                )),
              ),
            Positioned(
              top: 0,
              child: SizedBox(
                width: boss ? 76 : 66,
                child: Tactile(
                  candy: !unlocked
                      ? Candy.porcelain
                      : passed
                          ? Candy.gold
                          : (boss ? Candy.red : Candy.purple),
                  onTap: unlocked
                      ? () {
                          HapticFeedback.lightImpact();
                          _open(buildStation(p, s));
                        }
                      : null,
                  radius: 40,
                  lip: 6,
                  semanticLabel: tr('Stacja {0}: {1}', [s, p.stationName(s)]),
                  child: SizedBox(
                    height: boss ? 70 : 60,
                    child: Center(
                      child: Text(unlocked ? p.stationIcon(s) : '🔒', style: TextStyle(fontSize: boss ? 32 : 26)),
                    ),
                  ),
                ),
              ),
            ),
          ]),
        ),
        SizedBox(width: 10),
        Expanded(
          child: Opacity(
            opacity: unlocked ? 1 : .5,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(boss ? tr('Boss planety') : p.stationName(s), style: baloo(24, color: Colors.white)),
              Text(
                  passed
                      ? tr('Zaliczone · możesz poprawić gwiazdki')
                      : isNext
                          ? (boss ? tr('Potrzebujesz 80%, żeby polecieć dalej') : (p.isLab ? tr('Animowana teoria + 8 zadań') : p.isTheme && s == 1 ? tr('Najpierw przeczytaj tekst') : tr('Następna misja · około 8 minut')))
                          : tr('Zablokowane'),
                  style: nunito(14, weight: FontWeight.w700, color: isNext ? C.coin : Colors.white60)),
              SizedBox(height: 2),
              Text(List.generate(3, (i) => i < stars ? '★' : '☆').join(' '),
                  style: TextStyle(fontSize: 18, color: stars > 0 ? C.coin : Colors.white38, letterSpacing: 2)),
            ]),
          ),
        ),
      ]),
    );
  }
}
