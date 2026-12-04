import 'package:flutter/material.dart';

import 'lesson.dart';
import 'parent.dart';
import 'questions.dart';
import 'state.dart';
import 'theme.dart';
import 'widgets.dart';

class AppScaffold extends StatelessWidget {
  final List<Widget> children;
  final Widget? top;
  const AppScaffold({super.key, required this.children, this.top});
  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 34),
                children: [if (top != null) top!, ...children],
              ),
            ),
          ),
        ),
      );
}

class TopBar extends StatelessWidget {
  const TopBar({super.key});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Row(children: [
          Expanded(child: Text('Tabliczka × Robuxy', style: nunito(17, weight: FontWeight.w800))),
          BalancePill(app.bal),
        ]),
      );
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  void _start(BuildContext context, Lesson l) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => LessonScreen(lesson: l)));

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final d = app.days[today()];
        final done = d?.lesson ?? false;
        final need = (app.ratePts - app.bal).clamp(0, 1 << 30);
        final fill = app.bal / app.ratePts;
        final cur = app.current();
        final streak = app.streak();
        final mon = mondayOf(DateTime.now());
        const wd = ['Pn', 'Wt', 'Śr', 'Cz', 'Pt', 'So', 'Nd'];
        return AppScaffold(top: const TopBar(), children: [
          // ---------- hero ----------
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(color: C.sky, borderRadius: BorderRadius.circular(26)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Center(child: CoinJar(fill, width: 130)),
              const SizedBox(height: 10),
              Text('Cześć${app.name.isNotEmpty ? ', ${app.name}' : ''}!', style: baloo(44, color: Colors.white)),
              const SizedBox(height: 6),
              Text(done ? 'Dzisiejsza lekcja zrobiona. Jesteś super!' : 'Dzisiejsza lekcja czeka: około 20 minut.',
                  style: nunito(17, color: Colors.white)),
              const SizedBox(height: 14),
              done
                  ? Btn('Trening dodatkowy', () => _start(context, buildExtra()))
                  : Btn('Zacznij lekcję', () => _start(context, buildLesson())),
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(color: Colors.white.withValues(alpha: .22), borderRadius: BorderRadius.circular(14)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(
                      need > 0
                          ? 'Do ${app.rateRobux} Robux brakuje $need pkt'
                          : 'Masz dość punktów na ${app.rateRobux} Robux! Pokaż mamie 🎉',
                      style: nunito(16, weight: FontWeight.w800, color: Colors.white)),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: LinearProgressIndicator(
                      value: fill.clamp(0, 1).toDouble(),
                      minHeight: 14,
                      backgroundColor: Colors.black.withValues(alpha: .18),
                      valueColor: const AlwaysStoppedAnimation(C.coin),
                    ),
                  ),
                ]),
              ),
            ]),
          ),
          const SizedBox(height: 14),
          // ---------- week ----------
          Panel(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Ten tydzień', style: baloo(26)),
              const SizedBox(height: 4),
              Text('${app.weekPts()} pkt w tym tygodniu${streak > 1 ? ' · $streak dni z rzędu 🔥' : ''}',
                  style: nunito(14, weight: FontWeight.w700, color: C.muted)),
              const SizedBox(height: 10),
              Row(children: [
                for (var i = 0; i < 7; i++)
                  _dayChip(i, ymd(mon.add(Duration(days: i))), wd[i]),
              ]),
            ]),
          ),
          const SizedBox(height: 14),
          // ---------- tables ----------
          Panel(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Tabliczka mnożenia', style: baloo(26)),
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
          const SizedBox(height: 14),
          Text(
              'Za dobrą odpowiedź: +${app.plus} pkt. Za błąd: −${app.minus} pkt — więc nie zgaduj, tylko pomyśl! Za całą lekcję: +20 pkt.',
              style: nunito(14, color: C.muted)),
          const SizedBox(height: 20),
          Center(
            child: TextButton(
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ParentScreen())),
              child: Text('Dla rodzica',
                  style: nunito(15, color: C.muted).copyWith(decoration: TextDecoration.underline)),
            ),
          ),
        ]);
      },
    );
  }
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
