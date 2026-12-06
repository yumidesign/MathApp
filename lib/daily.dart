import 'dart:math';

import 'package:flutter/material.dart';

import 'state.dart';
import 'theme.dart';
import 'widgets.dart';

const _dayNames = ['poniedziałek', 'wtorek', 'środa', 'czwartek', 'piątek', 'sobota', 'niedziela'];
const _dayShort = ['Pn', 'Wt', 'Śr', 'Cz', 'Pt', 'So', 'Nd'];
const _monthsGen = [
  'stycznia', 'lutego', 'marca', 'kwietnia', 'maja', 'czerwca', //
  'lipca', 'sierpnia', 'września', 'października', 'listopada', 'grudnia'
];

String todayLabel() {
  final d = DateTime.now();
  final n = _dayNames[d.weekday - 1];
  return '${n[0].toUpperCase()}${n.substring(1)}, ${d.day} ${_monthsGen[d.month - 1]}';
}

/// Progress ring for today's goal (missions done / goal).
class GoalRing extends StatelessWidget {
  final double size;
  const GoalRing({super.key, this.size = 52});
  @override
  Widget build(BuildContext context) {
    final done = app.todayStations;
    final v = (done / AppState.dailyGoal).clamp(0.0, 1.0).toDouble();
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: v),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOutBack,
      builder: (_, x, __) => SizedBox(
        width: size,
        height: size,
        child: Stack(alignment: Alignment.center, children: [
          CustomPaint(size: Size.square(size), painter: _RingPainter(x)),
          Text(v >= 1 ? '✓' : '${min(done, AppState.dailyGoal)}/${AppState.dailyGoal}',
              style: baloo(v >= 1 ? 24 : 17, color: v >= 1 ? C.ok : Colors.white)),
        ]),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double v;
  _RingPainter(this.v);
  @override
  void paint(Canvas c, Size s) {
    final r = Rect.fromLTWH(4, 4, s.width - 8, s.height - 8);
    c.drawArc(r, 0, 2 * pi, false, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..color = Colors.white.withValues(alpha: .15));
    c.drawArc(r, -pi / 2, 2 * pi * v.clamp(0.0, 1.0), false, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round
      ..shader = const SweepGradient(colors: [C.coin, Color(0xFF5BE39A), C.coin], transform: GradientRotation(-pi / 2))
          .createShader(r));
  }

  @override
  bool shouldRepaint(_RingPainter o) => o.v != v;
}

/// Week strip Mon–Sun: 🔥 on days with a finished mission, today highlighted.
class WeekStrip extends StatelessWidget {
  final bool large;
  const WeekStrip({super.key, this.large = false});
  @override
  Widget build(BuildContext context) {
    final mon = mondayOf(DateTime.now());
    final todayIdx = DateTime.now().weekday - 1;
    final sz = large ? 40.0 : 30.0;
    return Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      for (var i = 0; i < 7; i++)
        () {
          final d = ymd(mon.add(Duration(days: i)));
          final did = app.days[d]?.lesson ?? false;
          final isToday = i == todayIdx;
          return Column(mainAxisSize: MainAxisSize.min, children: [
            Text(_dayShort[i], style: nunito(large ? 13 : 11, weight: FontWeight.w800, color: isToday ? C.coin : Colors.white60)),
            const SizedBox(height: 2),
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              width: sz,
              height: sz,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: did ? const RadialGradient(colors: [Color(0xFFFFE08A), Color(0xFFFF8A3D)]) : null,
                color: did ? null : Colors.white.withValues(alpha: i > todayIdx ? .05 : .12),
                border: Border.all(color: isToday ? C.coin : Colors.transparent, width: 2),
                boxShadow: did ? [BoxShadow(color: const Color(0xFFFF8A3D).withValues(alpha: .5), blurRadius: 8)] : null,
              ),
              child: Text(did ? '🔥' : (i < todayIdx ? '·' : ''), style: TextStyle(fontSize: large ? 20 : 15, color: Colors.white38)),
            ),
          ]);
        }(),
    ]);
  }
}

/// Compact "today" card on the map: date, week strip, goal ring, streak.
class DayCard extends StatelessWidget {
  final VoidCallback onTap;
  const DayCard({super.key, required this.onTap});
  @override
  Widget build(BuildContext context) {
    final st = app.streak();
    final next = app.nextStreakReward;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.fromLTRB(14, 0, 14, 4),
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: .09),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.white24),
        ),
        child: Row(children: [
          const GoalRing(size: 50),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(
                  child: Text(todayLabel(),
                      maxLines: 1, overflow: TextOverflow.ellipsis, style: nunito(14, weight: FontWeight.w900, color: Colors.white)),
                ),
                Text(st > 0 ? '🔥 $st' : '🔥 0', style: nunito(14, weight: FontWeight.w900, color: C.coin)),
              ]),
              const SizedBox(height: 4),
              const WeekStrip(),
              if (next != null) ...[
                const SizedBox(height: 3),
                Text('Seria ${next.$1} dni → +${next.$2} pkt', style: nunito(11, weight: FontWeight.w800, color: Colors.white60)),
              ],
            ]),
          ),
        ]),
      ),
    );
  }
}

/// Full "Mój dzień" screen: today's goal, what was done, streak rewards road.
class DayScreen extends StatelessWidget {
  const DayScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final d = app.days[today()];
    final st = app.streak();
    final goalDone = app.goalDay == today();
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(padding: const EdgeInsets.fromLTRB(16, 10, 16, 30), children: [
              Row(children: [
                CloseBtn(onTap: () => Navigator.of(context).pop(), label: '‹'),
                const SizedBox(width: 12),
                Expanded(child: Text('Mój dzień', style: baloo(32, color: Colors.white))),
              ]),
              const SizedBox(height: 6),
              Text(todayLabel(), style: nunito(18, weight: FontWeight.w900, color: C.coin)),
              const SizedBox(height: 12),
              Panel(
                child: Row(children: [
                  const GoalRing(size: 86),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Cel dnia: ${AppState.dailyGoal} misje', style: baloo(24)),
                      Text(
                          goalDone
                              ? 'Zrobione! Dostałaś +${AppState.goalBonus} pkt 🎉'
                              : 'Za zrobienie celu: +${AppState.goalBonus} pkt',
                          style: nunito(15, weight: FontWeight.w700, color: goalDone ? C.ok : C.muted)),
                    ]),
                  ),
                ]),
              ),
              const SizedBox(height: 12),
              Text('Dziś zrobiłaś', style: baloo(24, color: Colors.white)),
              const SizedBox(height: 6),
              Row(children: [
                Expanded(child: _stat('🚀', '${d?.st ?? 0}', 'misji')),
                const SizedBox(width: 8),
                Expanded(child: _stat('✅', '${d?.ok ?? 0}', 'dobrze')),
                const SizedBox(width: 8),
                Expanded(child: _stat('🪙', '${max(0, d?.pts ?? 0)}', 'pkt')),
              ]),
              const SizedBox(height: 16),
              Text('Ten tydzień', style: baloo(24, color: Colors.white)),
              const SizedBox(height: 8),
              const WeekStrip(large: true),
              const SizedBox(height: 18),
              Text('Seria: $st ${st == 1 ? 'dzień' : 'dni'} z rzędu 🔥', style: baloo(24, color: Colors.white)),
              Text('Zrób choć jedną misję każdego dnia, a dostaniesz nagrody!', style: nunito(14, color: Colors.white70)),
              const SizedBox(height: 10),
              for (final r in AppState.streakRewards) _reward(r, st),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _stat(String icon, String v, String l) => Panel(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        child: Column(children: [
          Text(icon, style: const TextStyle(fontSize: 24)),
          Text(v, style: baloo(26)),
          Text(l, style: nunito(12, weight: FontWeight.w700, color: C.muted)),
        ]),
      );

  Widget _reward((int, int) r, int st) {
    final got = app.streakClaimed.contains(r.$1);
    final prog = (st / r.$1).clamp(0.0, 1.0).toDouble();
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: got ? const LinearGradient(colors: [Color(0xFFFFF4C2), Color(0xFFFFD45C)]) : null,
          color: got ? null : C.card,
        ),
        child: Row(children: [
          Text(got ? '🏆' : '🎁', style: const TextStyle(fontSize: 30)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${r.$1} dni z rzędu', style: nunito(17, weight: FontWeight.w900)),
              if (!got) ...[
                const SizedBox(height: 4),
                ClipRRect(
                  borderRadius: BorderRadius.circular(9),
                  child: LinearProgressIndicator(
                    value: prog,
                    minHeight: 8,
                    backgroundColor: C.line,
                    valueColor: const AlwaysStoppedAnimation(Color(0xFFFF8A3D)),
                  ),
                ),
              ] else
                Text('Odebrane!', style: nunito(14, weight: FontWeight.w800, color: C.ok)),
            ]),
          ),
          const SizedBox(width: 10),
          Text('+${r.$2}', style: baloo(24, color: C.coinDark)),
        ]),
      ),
    );
  }
}
