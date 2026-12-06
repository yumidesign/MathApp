import 'dart:math';
import 'i18n.dart';

import 'package:flutter/material.dart';

import 'state.dart';
import 'theme.dart';
import 'widgets.dart';

List<String> get _dayNames => switch (app.lang) {
      'uk' => ['понеділок', 'вівторок', 'середа', 'четвер', "п'ятниця", 'субота', 'неділя'],
      'ru' => ['понедельник', 'вторник', 'среда', 'четверг', 'пятница', 'суббота', 'воскресенье'],
      'en' => ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'],
      _ => ['poniedziałek', 'wtorek', 'środa', 'czwartek', 'piątek', 'sobota', 'niedziela'],
    };
List<String> get _dayShort => switch (app.lang) {
      'uk' => ['Пн', 'Вт', 'Ср', 'Чт', 'Пт', 'Сб', 'Нд'],
      'ru' => ['Пн', 'Вт', 'Ср', 'Чт', 'Пт', 'Сб', 'Вс'],
      'en' => ['Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa', 'Su'],
      _ => ['Pn', 'Wt', 'Śr', 'Cz', 'Pt', 'So', 'Nd'],
    };
List<String> get _monthsGen => switch (app.lang) {
      'uk' => ['січня', 'лютого', 'березня', 'квітня', 'травня', 'червня', 'липня', 'серпня', 'вересня', 'жовтня', 'листопада', 'грудня'],
      'ru' => ['января', 'февраля', 'марта', 'апреля', 'мая', 'июня', 'июля', 'августа', 'сентября', 'октября', 'ноября', 'декабря'],
      'en' => ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'],
      _ => ['stycznia', 'lutego', 'marca', 'kwietnia', 'maja', 'czerwca', 'lipca', 'sierpnia', 'września', 'października', 'listopada', 'grudnia'],
    };

String todayLabel() {
  final d = DateTime.now();
  final n = _dayNames[d.weekday - 1];
  return app.lang == 'en' ? '${n}, ${_monthsGen[d.month - 1]} ${d.day}' : '${n[0].toUpperCase()}${n.substring(1)}, ${d.day} ${_monthsGen[d.month - 1]}';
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
      duration: Duration(milliseconds: 900),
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
      ..shader = SweepGradient(colors: [C.coin, Color(0xFF5BE39A), C.coin], transform: GradientRotation(-pi / 2))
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
            SizedBox(height: 2),
            AnimatedContainer(
              duration: Duration(milliseconds: 300),
              width: sz,
              height: sz,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: did ? RadialGradient(colors: [Color(0xFFFFE08A), Color(0xFFFF8A3D)]) : null,
                color: did ? null : Colors.white.withValues(alpha: i > todayIdx ? .05 : .12),
                border: Border.all(color: isToday ? C.coin : Colors.transparent, width: 2),
                boxShadow: did ? [BoxShadow(color: Color(0xFFFF8A3D).withValues(alpha: .5), blurRadius: 8)] : null,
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
        margin: EdgeInsets.fromLTRB(14, 0, 14, 4),
        padding: EdgeInsets.fromLTRB(12, 8, 12, 8),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: .09),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.white24),
        ),
        child: Row(children: [
          GoalRing(size: 50),
          SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(
                  child: Text(todayLabel(),
                      maxLines: 1, overflow: TextOverflow.ellipsis, style: nunito(14, weight: FontWeight.w900, color: Colors.white)),
                ),
                Text(st > 0 ? '🔥 ${st}' : '🔥 0', style: nunito(14, weight: FontWeight.w900, color: C.coin)),
              ]),
              SizedBox(height: 4),
              WeekStrip(),
              if (next != null) ...[
                SizedBox(height: 3),
                Text(tr('Seria {0} dni → +{1} pkt', [next.$1, next.$2]), style: nunito(11, weight: FontWeight.w800, color: Colors.white60)),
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
            constraints: BoxConstraints(maxWidth: 560),
            child: ListView(padding: EdgeInsets.fromLTRB(16, 10, 16, 30), children: [
              Row(children: [
                CloseBtn(onTap: () => Navigator.of(context).pop(), label: '‹'),
                SizedBox(width: 12),
                Expanded(child: Text(tr('Mój dzień'), style: baloo(32, color: Colors.white))),
              ]),
              SizedBox(height: 6),
              Text(todayLabel(), style: nunito(18, weight: FontWeight.w900, color: C.coin)),
              SizedBox(height: 12),
              Panel(
                child: Row(children: [
                  GoalRing(size: 86),
                  SizedBox(width: 14),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(tr('Cel dnia: {0} misje', [AppState.dailyGoal]), style: baloo(24)),
                      Text(
                          goalDone
                              ? tr('Zrobione! Dostałaś +{0} pkt 🎉', [AppState.goalBonus])
                              : tr('Za zrobienie celu: +{0} pkt', [AppState.goalBonus]),
                          style: nunito(15, weight: FontWeight.w700, color: goalDone ? C.ok : C.muted)),
                    ]),
                  ),
                ]),
              ),
              SizedBox(height: 12),
              Text(tr('Dziś zrobiłaś'), style: baloo(24, color: Colors.white)),
              SizedBox(height: 6),
              Row(children: [
                Expanded(child: _stat('🚀', '${d?.st ?? 0}', 'misji')),
                SizedBox(width: 8),
                Expanded(child: _stat('✅', '${d?.ok ?? 0}', 'dobrze')),
                SizedBox(width: 8),
                Expanded(child: _stat('🪙', '${max(0, d?.pts ?? 0)}', 'pkt')),
              ]),
              SizedBox(height: 16),
              Text(tr('Ten tydzień'), style: baloo(24, color: Colors.white)),
              SizedBox(height: 8),
              WeekStrip(large: true),
              SizedBox(height: 18),
              Text(tr('Seria: {0} {1} z rzędu 🔥', [st, plt(st, tr('dzień|dni|dni'))]), style: baloo(24, color: Colors.white)),
              Text(tr('Zrób choć jedną misję każdego dnia, a dostaniesz nagrody!'), style: nunito(14, color: Colors.white70)),
              SizedBox(height: 10),
              for (final r in AppState.streakRewards) _reward(r, st),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _stat(String icon, String v, String l) => Panel(
        padding: EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        child: Column(children: [
          Text(icon, style: TextStyle(fontSize: 24)),
          Text(v, style: baloo(26)),
          Text(l, style: nunito(12, weight: FontWeight.w700, color: C.muted)),
        ]),
      );

  Widget _reward((int, int) r, int st) {
    final got = app.streakClaimed.contains(r.$1);
    final prog = (st / r.$1).clamp(0.0, 1.0).toDouble();
    return Padding(
      padding: EdgeInsets.only(bottom: 8),
      child: Container(
        padding: EdgeInsets.all(12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: got ? LinearGradient(colors: [Color(0xFFFFF4C2), Color(0xFFFFD45C)]) : null,
          color: got ? null : C.card,
        ),
        child: Row(children: [
          Text(got ? '🏆' : '🎁', style: TextStyle(fontSize: 30)),
          SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(tr('{0} dni z rzędu', [r.$1]), style: nunito(17, weight: FontWeight.w900)),
              if (!got) ...[
                SizedBox(height: 4),
                ClipRRect(
                  borderRadius: BorderRadius.circular(9),
                  child: LinearProgressIndicator(
                    value: prog,
                    minHeight: 8,
                    backgroundColor: C.line,
                    valueColor: AlwaysStoppedAnimation(Color(0xFFFF8A3D)),
                  ),
                ),
              ] else
                Text(tr('Odebrane!'), style: nunito(14, weight: FontWeight.w800, color: C.ok)),
            ]),
          ),
          SizedBox(width: 10),
          Text('+${r.$2}', style: baloo(24, color: C.coinDark)),
        ]),
      ),
    );
  }
}
