import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import 'state.dart';
import 'theme.dart';
import 'widgets.dart';

final _r = Random();
const _rounds = 5;
const _dailyGemCap = 20;

class _Card {
  final String text;
  final bool wrong;
  final String fix;
  _Card(this.text, this.wrong, [this.fix = '']);
}

List<_Card> _round() {
  final pool = app.intro.isEmpty ? [2, 10, 5] : app.intro;
  final seen = <String>{};
  final cards = <_Card>[];
  while (cards.length < 6) {
    final t = pool[_r.nextInt(pool.length)], k = 1 + _r.nextInt(10);
    final div = _r.nextInt(3) == 0;
    final txt = div ? '${t * k} : $t = $k' : '$t × $k = ${t * k}';
    if (seen.add(txt)) cards.add(_Card(txt, false));
  }
  final i = _r.nextInt(6);
  final parts = cards[i].text.split(' = ');
  final right = int.parse(parts[1]);
  final deltas = [-1, 1, -2, 2, 10, -10, 5].where((d) => right + d > 0).toList();
  final wrongVal = right + deltas[_r.nextInt(deltas.length)];
  cards[i] = _Card('${parts[0]} = $wrongVal', true, '${parts[0]} = $right, nie $wrongVal');
  return cards;
}

class AnomalyScreen extends StatefulWidget {
  const AnomalyScreen({super.key});
  @override
  State<AnomalyScreen> createState() => _AnomalyScreenState();
}

class _AnomalyScreenState extends State<AnomalyScreen> {
  int round = 1, found = 0, gemsWon = 0;
  List<_Card> cards = _round();
  int? tapped;
  bool over = false;
  double timeLeft = 1;
  Timer? _t;

  int get gemsToday => app.anomalyGems[today()] ?? 0;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  void _startTimer() {
    _t?.cancel();
    timeLeft = 1;
    _t = Timer.periodic(const Duration(milliseconds: 100), (_) {
      if (!mounted) return;
      setState(() {
        timeLeft -= 0.1 / 25; // 25 s per round
        if (timeLeft <= 0) {
          timeLeft = 0;
          _t?.cancel();
          tapped ??= -1;
        }
      });
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  void _tap(int i) {
    if (tapped != null) return;
    _t?.cancel();
    setState(() {
      tapped = i;
      if (cards[i].wrong) {
        found++;
        if (gemsToday < _dailyGemCap) {
          app.gems += 2;
          app.anomalyGems[today()] = gemsToday + 2;
          gemsWon += 2;
        }
        app.xp += 5;
        app.save();
      }
    });
  }

  void _next() {
    if (round >= _rounds) {
      setState(() => over = true);
      if (found == _rounds) {
        app.anomalyPerfect++;
        app.save();
      }
      app.checkBadges();
      return;
    }
    setState(() {
      round++;
      cards = _round();
      tapped = null;
    });
    _startTimer();
  }

  @override
  Widget build(BuildContext context) {
    final wrongIdx = cards.indexWhere((c) => c.wrong);
    final ok = tapped != null && tapped! >= 0 && cards[tapped!].wrong;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 30), children: [
              Row(children: [
                Expanded(child: Text('👀 Anomalie', style: baloo(40, color: Colors.white))),
                CloseBtn(onTap: () => Navigator.of(context).pop()),
              ]),
              const SizedBox(height: 6),
              if (over) ...[
                Panel(
                  padding: const EdgeInsets.all(22),
                  child: Column(children: [
                    Text(found == _rounds ? 'Bystre oko! 5 z 5!' : 'Znaleziono $found z $_rounds', style: baloo(32), textAlign: TextAlign.center),
                    const SizedBox(height: 8),
                    Text(gemsWon > 0 ? '+$gemsWon 💎' : 'Dzisiejszy limit kryształów z Anomalii już zebrany.',
                        textAlign: TextAlign.center, style: nunito(18, weight: FontWeight.w800, color: C.gem)),
                    const SizedBox(height: 16),
                    Btn('Zagraj jeszcze raz', () {
                      setState(() {
                        round = 1;
                        found = 0;
                        gemsWon = 0;
                        over = false;
                        cards = _round();
                        tapped = null;
                      });
                      _startTimer();
                    }, expand: true),
                    const SizedBox(height: 10),
                    Btn('Wróć', () => Navigator.of(context).pop(), kind: BtnKind.secondary, expand: true),
                  ]),
                ),
              ] else ...[
                Text('Jedno działanie jest złe. Znajdź anomalię! Runda $round z $_rounds',
                    style: nunito(17, color: Colors.white)),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(
                    value: timeLeft,
                    minHeight: 12,
                    backgroundColor: Colors.white.withValues(alpha: .15),
                    valueColor: const AlwaysStoppedAnimation(C.gem),
                  ),
                ),
                const SizedBox(height: 14),
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 1.85,
                  children: [
                    for (var i = 0; i < cards.length; i++)
                      GestureDetector(
                        onTap: () => _tap(i),
                        child: Container(
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: tapped != null && i == wrongIdx ? C.badBg : (tapped == i ? C.line : C.card),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: tapped != null && i == wrongIdx ? C.bad : Colors.transparent, width: 4),
                            boxShadow: const [BoxShadow(color: Colors.black38, offset: Offset(0, 5))],
                          ),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 8),
                              child: Text(cards[i].text,
                                  style: baloo(30, color: tapped != null && i == wrongIdx ? C.bad : C.ink)),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                if (tapped != null) ...[
                  const SizedBox(height: 14),
                  Panel(
                    color: ok ? C.okBg : C.badBg,
                    padding: const EdgeInsets.all(14),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(
                          ok
                              ? 'Mam cię! ${cards[wrongIdx].fix}.'
                              : (tapped == -1 ? 'Czas minął! ' : 'To działanie jest dobre. ') +
                                  'Anomalia: ${cards[wrongIdx].fix}.',
                          style: nunito(17, weight: FontWeight.w800, color: ok ? C.ok : C.bad)),
                      if (ok && gemsToday <= _dailyGemCap)
                        Text('+2 💎 · +5 XP', style: nunito(15, weight: FontWeight.w700)),
                    ]),
                  ),
                  const SizedBox(height: 12),
                  Btn(round >= _rounds ? 'Zobacz wynik' : 'Następna runda', _next, kind: BtnKind.success, expand: true),
                ],
              ],
            ]),
          ),
        ),
      ),
    );
  }
}
