import 'dart:math';

import 'package:flutter/material.dart';

import 'effects.dart';
import 'lesson.dart';
import 'parent.dart';
import 'questions.dart';
import 'state.dart';
import 'theme.dart';
import 'widgets.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  Future<void> _go(BuildContext context, Widget w) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => w));

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final done = app.days[today()]?.lesson ?? false;
        final need = max(0, app.ratePts - app.bal);
        final fill = (app.bal / app.ratePts).clamp(0.0, 1.0).toDouble();
        final lvl = app.level;
        final xpLo = app.xpFor(lvl), xpHi = app.xpFor(lvl + 1);
        final streak = app.streak();
        final cur = app.current();
        final mon = mondayOf(DateTime.now());
        const wd = ['Pn', 'Wt', 'Śr', 'Cz', 'Pt', 'So', 'Nd'];
        return Scaffold(
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 34), children: [
                  // ---------- currencies ----------
                  Row(children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(color: C.xp, borderRadius: BorderRadius.circular(99)),
                      child: Text('Poziom $lvl', style: nunito(16, weight: FontWeight.w800, color: Colors.white)),
                    ),
                    const Spacer(),
                    BalancePill(app.bal),
                  ]),
                  const SizedBox(height: 12),
                  // ---------- robux hero ----------
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                          begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [C.sky, C.gem]),
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text('Cześć${app.name.isEmpty ? '' : ', ${app.name}'}!', style: baloo(34, color: Colors.white)),
                            const SizedBox(height: 4),
                            Text('Masz', style: nunito(15, weight: FontWeight.w700, color: Colors.white70)),
                            Row(children: [
                              const CoinIcon(size: 34),
                              const SizedBox(width: 8),
                              Text('${app.bal} pkt', style: baloo(40, color: Colors.white)),
                            ]),
                          ]),
                        ),
                        CoinJar(fill, width: 118),
                      ]),
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        decoration: BoxDecoration(color: Colors.white.withValues(alpha: .2), borderRadius: BorderRadius.circular(14)),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(
                              need > 0
                                  ? 'Do ${app.rateRobux} Robux brakuje $need pkt'
                                  : 'Masz dość na ${app.rateRobux} Robux! Pokaż mamie 🎉',
                              style: nunito(16, weight: FontWeight.w800, color: Colors.white)),
                          const SizedBox(height: 6),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(99),
                            child: LinearProgressIndicator(
                              value: fill,
                              minHeight: 14,
                              backgroundColor: Colors.black26,
                              valueColor: const AlwaysStoppedAnimation(C.coin),
                            ),
                          ),
                        ]),
                      ),
                      const SizedBox(height: 10),
                      Row(children: [
                        Text('XP', style: nunito(13, weight: FontWeight.w800, color: Colors.white)),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(99),
                            child: LinearProgressIndicator(
                              value: ((app.xp - xpLo) / (xpHi - xpLo)).clamp(0.0, 1.0).toDouble(),
                              minHeight: 10,
                              backgroundColor: Colors.black26,
                              valueColor: const AlwaysStoppedAnimation(C.xp),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text('${app.xp - xpLo}/${xpHi - xpLo} do poziomu ${lvl + 1}',
                            style: nunito(13, weight: FontWeight.w700, color: Colors.white)),
                      ]),
                    ]),
                  ),
                  const SizedBox(height: 12),
                  // ---------- today's case ----------
                  Panel(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(done ? '✅ Lekcja na dziś zrobiona' : '📚 Lekcja na dziś', style: baloo(28)),
                      const SizedBox(height: 4),
                      Text(
                          done
                              ? 'Super! Możesz jeszcze poćwiczyć — za trening też są punkty.'
                              : 'Około 20 minut: rozgrzewka, tabliczka, dzielenie i zadania z treścią.',
                          style: nunito(16, color: C.muted)),
                      const SizedBox(height: 12),
                      done
                          ? Btn('Trening dodatkowy', () => _go(context, LessonScreen(lesson: buildExtra())), expand: true)
                          : Btn('Zacznij lekcję', () => _go(context, LessonScreen(lesson: buildLesson())), expand: true),
                    ]),
                  ),
                  const SizedBox(height: 12),
                  // ---------- chest ----------
                  GestureDetector(
                    onTap: app.chestReady ? () => _openChest(context) : null,
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                      decoration: BoxDecoration(
                        color: app.chestReady ? C.gold : Colors.white.withValues(alpha: .12),
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: app.chestReady ? const [BoxShadow(color: Colors.black38, offset: Offset(0, 5))] : null,
                      ),
                      child: Row(children: [
                        const ChestArt(size: 64),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text('Skrzynia z bonusem', style: nunito(18, weight: FontWeight.w800, color: app.chestReady ? C.ink : Colors.white)),
                            Text(
                                app.chestReady
                                    ? 'Otwórz teraz! W środku 10–40 pkt'
                                    : (app.chestDay == today() ? 'Otwarta. Jutro kolejna!' : 'Otworzysz po dzisiejszej lekcji'),
                                style: nunito(14, weight: FontWeight.w700, color: app.chestReady ? C.ink : Colors.white70)),
                          ]),
                        ),
                      ]),
                    ),
                  ),
                  const SizedBox(height: 12),
                  // ---------- week ----------
                  Panel(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Ten tydzień${streak > 1 ? ' · $streak dni z rzędu 🔥' : ''}', style: baloo(24)),
                      const SizedBox(height: 10),
                      Row(children: [
                        for (var i = 0; i < 7; i++) _dayChip(i, ymd(mon.add(Duration(days: i))), wd[i]),
                      ]),
                    ]),
                  ),
                  const SizedBox(height: 12),
                  // ---------- tables ----------
                  Panel(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Tabliczka mnożenia', style: baloo(24)),
                      const SizedBox(height: 4),
                      Text(cur > 0 ? 'Teraz ćwiczysz: przez $cur' : 'Wszystko opanowane — mistrzyni!',
                          style: nunito(14, weight: FontWeight.w700, color: C.muted)),
                      const SizedBox(height: 10),
                      GridView.count(
                        crossAxisCount: 3,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        mainAxisSpacing: 8,
                        crossAxisSpacing: 8,
                        childAspectRatio: 1.25,
                        children: [for (final t in tableOrder) _TableTile(t, current: t == cur)],
                      ),
                    ]),
                  ),
                  const SizedBox(height: 12),
                  // ---------- badges ----------
                  Text('Odznaki', style: baloo(24, color: Colors.white)),
                  const SizedBox(height: 8),
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    for (final b in AppState.badgeList)
                      Tooltip(
                        message: b.$3,
                        child: Container(
                          width: 62,
                          height: 62,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: app.badges.contains(b.$1) ? C.card : Colors.white.withValues(alpha: .12),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Opacity(
                            opacity: app.badges.contains(b.$1) ? 1 : .35,
                            child: Text(app.badges.contains(b.$1) ? b.$2 : '🔒', style: const TextStyle(fontSize: 28)),
                          ),
                        ),
                      ),
                  ]),
                  const SizedBox(height: 16),
                  Text(
                      'Dobra odpowiedź: +${app.plus} pkt i +10 XP. Błąd: −${app.minus} pkt — nie zgaduj, tylko pomyśl! Za całą lekcję +20 pkt.',
                      style: nunito(14, color: Colors.white70)),
                  const SizedBox(height: 16),
                  Center(
                    child: TextButton(
                      onPressed: () => _go(context, const ParentScreen()),
                      child: Text('Dla rodzica',
                          style: nunito(15, color: Colors.white70).copyWith(decoration: TextDecoration.underline)),
                    ),
                  ),
                ]),
              ),
            ),
          ),
        );
      },
    );
  }

  void _openChest(BuildContext context) {
    if (!app.chestReady) return;
    final n = 10 + Random().nextInt(31);
    app.addPts(n);
    final reward = '+$n pkt';
    app.xp += 20;
    app.chestDay = today();
    app.save();
    app.checkBadges();
    showDialog<void>(
      context: context,
      builder: (ctx) => _ChestDialog(reward: reward),
    );
  }
}

class _ChestDialog extends StatefulWidget {
  final String reward;
  const _ChestDialog({required this.reward});
  @override
  State<_ChestDialog> createState() => _ChestDialogState();
}

class _ChestDialogState extends State<_ChestDialog> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))
    ..forward();
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      child: AnimatedBuilder(
        animation: _c,
        builder: (_, __) {
          final t = _c.value;
          // shake for the first 45 %, then the lid opens
          final shake = t < .45 ? (t * 60).remainder(2) < 1 ? -4.0 : 4.0 : 0.0;
          final open = Curves.easeOutBack.transform(((t - .45) / .55).clamp(0.0, 1.0).toDouble());
          return Stack(alignment: Alignment.center, children: [
            Panel(
              padding: const EdgeInsets.all(24),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Transform.translate(offset: Offset(shake, 0), child: ChestArt(open: open, size: 150)),
                Text(t < .6 ? 'Otwieram…' : 'Skrzynia otwarta!', style: baloo(32), textAlign: TextAlign.center),
                const SizedBox(height: 8),
                Opacity(
                  opacity: ((t - .6) / .4).clamp(0.0, 1.0).toDouble(),
                  child: Column(children: [
                    Text(widget.reward,
                        textAlign: TextAlign.center, style: nunito(22, weight: FontWeight.w800, color: C.coinDark)),
                    Text('+20 XP', style: nunito(16, weight: FontWeight.w700, color: C.ok)),
                  ]),
                ),
                const SizedBox(height: 16),
                Btn('Super!', t < 1 ? null : () => Navigator.of(context).pop(), expand: true),
              ]),
            ),
            if (t > .6) const Positioned.fill(child: ConfettiBurst(count: 50)),
          ]);
        },
      ),
    );
  }
}

Widget _dayChip(int i, String key, String label) {
  final on = app.days[key]?.lesson ?? false;
  final isToday = key == today();
  return Expanded(
    child: Container(
      margin: EdgeInsets.only(left: i == 0 ? 0 : 5),
      padding: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        color: on ? C.okBg : C.bg,
        borderRadius: BorderRadius.circular(12),
        border: isToday ? Border.all(color: C.sky, width: 2) : null,
      ),
      child: Column(children: [
        Text(label, style: nunito(13, weight: FontWeight.w700, color: on ? C.ok : C.ink)),
        Text(on ? '✓' : '·', style: baloo(22, color: on ? C.ok : C.muted)),
      ]),
    ),
  );
}

class _TableTile extends StatelessWidget {
  final int t;
  final bool current;
  const _TableTile(this.t, {required this.current});
  @override
  Widget build(BuildContext context) {
    final m = app.mastery(t);
    final on = app.intro.contains(t);
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: C.bg,
        borderRadius: BorderRadius.circular(14),
        border: current ? Border.all(color: C.red, width: 3) : null,
      ),
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Text('×$t${m >= .8 ? ' ⭐' : ''}', style: baloo(24)),
        Text(on ? '${(m * 100).round()}%' : 'wkrótce', style: nunito(12, weight: FontWeight.w700, color: C.muted)),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(9),
          child: LinearProgressIndicator(
            value: m,
            minHeight: 6,
            backgroundColor: C.line,
            valueColor: const AlwaysStoppedAnimation(C.ok),
          ),
        ),
      ]),
    );
  }
}
