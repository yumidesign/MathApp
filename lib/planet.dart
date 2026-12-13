import 'dart:math';
import 'i18n.dart';

import 'package:flutter/material.dart';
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

/// Grey, still playable: a station the child has not passed yet.
const _slate = Candy([Color(0xFFB4BED3), Color(0xFF8E9AB4), Color(0xFF6F7B96)], Color(0xFF4A5470), Colors.white);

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
                height: 250,
                child: AnimatedBuilder(
                  animation: _c,
                  builder: (_, child) {
                    final t = _c.value * 2 * pi;
                    return Stack(alignment: Alignment.center, children: [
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
                  child: Hero(tag: 'planet-${p.id}', child: Image.asset(p.asset, width: 220, height: 220, filterQuality: FilterQuality.medium, errorBuilder: (_, __, ___) => Text(themeEmoji(p.id), style: TextStyle(fontSize: 120)))),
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
    // Look follows real progress; developer mode only lets locked stations be tapped.
    final open = app.stationOpen(p.id, s);
    final canTap = app.stationUnlocked(p.id, s);
    final stars = app.starsAt(p.id, s);
    final passed = stars > 0;
    final isNext = open && !passed;
    // only the first playable station gets the ring, so one thing calls for attention
    final firstNext = isNext && ![for (var x = 1; x < s; x++) x].any((x) => app.stationOpen(p.id, x) && !app.passed(p.id, x));
    final paused = app.resumeFor(p.id, s) != null && canTap;
    final boss = s == 5;
    final w = boss ? 76.0 : 66.0;
    // passed: gold · open but not passed: grey, playable · locked: dark with a lock
    final Widget node = passed || isNext
        ? Tactile(
            candy: passed ? Candy.gold : _slate,
            onTap: () => _tapStation(p, s),
            radius: 40,
            lip: 6,
            semanticLabel: tr('Stacja {0}: {1}', [s, p.stationName(s)]),
            child: SizedBox(
              height: boss ? 70 : 60,
              child: Center(child: Text(p.stationIcon(s), style: TextStyle(fontSize: boss ? 32 : 26))),
            ),
          )
        : GestureDetector(
            onTap: () => canTap ? _tapStation(p, s) : _lockedHint(p, s),
            child: Semantics(
              label: tr('Stacja {0}: {1}', [s, p.stationName(s)]),
              child: Container(
                height: (boss ? 70 : 60) + 6,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(40),
                  color: Colors.white.withValues(alpha: .06),
                  border: Border.all(color: Colors.white.withValues(alpha: .14), width: 1.5),
                ),
                child: Center(child: Text('🔒', style: TextStyle(fontSize: boss ? 26 : 22, color: Colors.white.withValues(alpha: .7)))),
              ),
            ),
          );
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
            // soft ring around the station to play next
            if (firstNext)
              Positioned(
                top: -5,
                child: AnimatedBuilder(
                  animation: _c,
                  builder: (_, __) => Container(
                    width: w + 10,
                    height: (boss ? 70 : 60) + 16,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(46),
                      border: Border.all(color: C.coin.withValues(alpha: .55 + .35 * sin(_c.value * 6 * pi)), width: 2.5),
                    ),
                  ),
                ),
              ),
            Positioned(top: 0, child: SizedBox(width: w, child: node)),
            if (passed)
              Positioned(
                top: -2,
                right: boss ? 2 : 6,
                child: Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: C.ok, border: Border.all(color: Colors.white, width: 2)),
                  child: Icon(Icons.check_rounded, size: 15, color: Colors.white),
                ),
              ),
          ]),
        ),
        SizedBox(width: 10),
        Expanded(
          child: Opacity(
            opacity: open ? 1 : .45,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(boss ? tr('Boss planety') : p.stationName(s), style: baloo(24, color: Colors.white)),
              Text(
                  passed
                      ? (paused ? tr('▶ Dokończ misję') : tr('Zaliczone · możesz poprawić gwiazdki'))
                      : paused
                          ? tr('▶ Dokończ misję')
                          : isNext
                              ? (boss ? tr('Potrzebujesz 80%, żeby polecieć dalej') : (p.isLab ? tr('Animowana teoria + 8 zadań') : p.isTheme && s == 1 ? tr('Najpierw przeczytaj tekst') : tr('Następna misja · około 8 minut')))
                              : tr('Zablokowane'),
                  style: nunito(14, weight: FontWeight.w700, color: isNext || paused ? C.coin : Colors.white60)),
              SizedBox(height: 2),
              Text(List.generate(3, (i) => i < stars ? '★' : '☆').join(' '),
                  style: TextStyle(fontSize: 18, color: stars > 0 ? C.coin : Colors.white38, letterSpacing: 2)),
            ]),
          ),
        ),
      ]),
    );
  }

  void _tapStation(Planet p, int s) {
    HapticFeedback.lightImpact();
    _open(buildStation(p, s));
  }

  void _lockedHint(Planet p, int s) {
    HapticFeedback.lightImpact();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(
          p.isLab && s == 5 ? tr('Najpierw zalicz 4 pierwsze misje') : tr('Najpierw zalicz poprzednią misję'),
          style: nunito(15, color: Colors.white)),
      backgroundColor: C.night,
      behavior: SnackBarBehavior.floating,
    ));
  }
}
