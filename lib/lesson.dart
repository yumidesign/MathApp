import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'avatar.dart';
import 'detective.dart';
import 'questions.dart';
import 'state.dart';
import 'theme.dart';
import 'widgets.dart';

const _praise = ['Brawo!', 'Super!', 'Świetnie!', 'Dokładnie tak!', 'Ekstra!', 'Mistrzowsko!'];

class LessonScreen extends StatefulWidget {
  final Lesson lesson;
  const LessonScreen({super.key, required this.lesson});
  @override
  State<LessonScreen> createState() => _LessonScreenState();
}

class _LessonScreenState extends State<LessonScreen> {
  late final List<Stage> stages = List.of(widget.lesson.stages);
  int si = 0, qi = 0, earned = 0, ok = 0, bad = 0, popId = 0, lastPts = 0;
  String val = '';
  bool done = false, correct = false, showIntro = true, review = false, finished = false;
  final wrong = <Q>[];
  final t0 = DateTime.now();
  Timer? _auto;
  final _focus = FocusNode();
  String praise = _praise.first;
  late final Case? kase = widget.lesson.extra ? null : Case.random();
  bool showCase = false, caseDone = false, caseSolved = false;
  int gemsEarned = 0, xpEarned = 0;
  late final int levelBefore = app.level;
  List<(String, String, String)> newBadges = [];

  bool get extra => widget.lesson.extra;
  Stage? get stage => si < stages.length ? stages[si] : null;
  Q get q => stage!.qs[qi];

  @override
  void dispose() {
    _auto?.cancel();
    _focus.dispose();
    super.dispose();
  }

  void onKey(String k) {
    if (finished || stage == null) return;
    if (done) {
      if (k == 'ok') next();
      return;
    }
    setState(() {
      if (k == 'del') {
        if (val.isNotEmpty) val = val.substring(0, val.length - 1);
      } else if (k == 'ok') {
        if (val.isNotEmpty) check();
      } else if (val.length < 4) {
        val += k;
      }
    });
  }

  void check() {
    final question = q;
    correct = int.tryParse(val) == question.ans;
    done = true;
    app.record(question.key, correct, updateBox: !review);
    int pts;
    if (review) {
      pts = correct ? 5 : 0;
    } else if (extra) {
      pts = correct ? 5 : -1;
    } else {
      pts = correct ? app.plus : -app.minus;
    }
    if (correct) {
      ok++;
      praise = pick(_praise);
      final g = review ? 0 : 1, x = review ? 5 : 10;
      app.gems += g;
      app.xp += x;
      gemsEarned += g;
      xpEarned += x;
    } else {
      bad++;
      if (!review) wrong.add(question);
    }
    if (pts != 0) {
      app.addPts(pts);
      earned += pts;
      lastPts = pts;
      popId++;
    } else {
      app.save();
    }
    if (correct) {
      _auto?.cancel();
      _auto = Timer(const Duration(milliseconds: 900), () {
        if (mounted && done && !finished && stage != null && identical(q, question)) next();
      });
    }
  }

  void next() {
    _auto?.cancel();
    setState(() {
      done = false;
      val = '';
      qi++;
      if (qi >= stage!.qs.length) {
        si++;
        qi = 0;
        showIntro = true;
      }
      if (stage == null) _reviewOrEnd();
    });
  }

  void _reviewOrEnd() {
    if (!review && !extra && wrong.isNotEmpty) {
      review = true;
      stages.add(Stage('Poprawiamy błędy', shuffled(wrong).take(8).toList(),
          tip: 'Teraz jeszcze raz zadania, w których była pomyłka. Za każdą dobrą odpowiedź +5 pkt, za błąd nic nie tracisz.'));
      return;
    }
    if (kase != null && !caseDone) {
      showCase = true;
      return;
    }
    _finish();
  }

  void _caseDone(bool solved) {
    setState(() {
      caseDone = true;
      showCase = false;
      caseSolved = solved;
      if (solved) {
        app.casesSolved++;
        app.gems += 10;
        gemsEarned += 10;
        app.xp += 30;
        xpEarned += 30;
        app.addPts(30);
        earned += 30;
      }
      _finish();
    });
  }

  void _finish() {
    finished = true;
    final d = app.day();
    if (!extra && !d.lesson) {
      d.lesson = true;
      app.addPts(20);
      earned += 20;
    }
    d.min += DateTime.now().difference(t0).inMinutes;
    app.save();
    newBadges = app.checkBadges();
  }

  KeyEventResult _onHardwareKey(FocusNode _, KeyEvent e) {
    if (e is! KeyDownEvent) return KeyEventResult.ignored;
    final ch = e.character;
    if (ch != null && RegExp(r'^[0-9]$').hasMatch(ch)) {
      onKey(ch);
    } else if (e.logicalKey == LogicalKeyboardKey.backspace) {
      onKey('del');
    } else if (e.logicalKey == LogicalKeyboardKey.enter || e.logicalKey == LogicalKeyboardKey.numpadEnter) {
      onKey('ok');
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Focus(
          focusNode: _focus,
          autofocus: true,
          onKeyEvent: _onHardwareKey,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Stack(alignment: Alignment.center, children: [
                ListView(padding: const EdgeInsets.fromLTRB(18, 12, 18, 34), children: [
                  if (finished)
                    _result()
                  else if (showCase)
                    CaseBoard(kase: kase!, onDone: _caseDone)
                  else ...[
                    _header(),
                    if (kase != null && si >= 1) ...[const SizedBox(height: 10), _clueBanner()],
                    const SizedBox(height: 10),
                    _body(),
                  ],
                ]),
                if (popId > 0 && !finished && !showCase)
                  IgnorePointer(child: PointsPop(lastPts, key: ValueKey(popId))),
                if (popId > 0 && lastPts > 0 && done && correct && !finished && !showCase)
                  Positioned.fill(child: ConfettiBurst(key: ValueKey('c$popId'), count: 24)),
                if (finished) const Positioned.fill(child: ConfettiBurst(count: 70)),
              ]),
            ),
          ),
        ),
      ),
    );
  }

  Widget _clueBanner() {
    final n = si.clamp(1, 4).toInt();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(color: C.gold, borderRadius: BorderRadius.circular(16)),
      child: Row(children: [
        Text('🔍', style: baloo(26)),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${kase!.title} · wskazówka $n z 4', style: nunito(13, weight: FontWeight.w700)),
            Text(kase!.clues[n - 1], style: nunito(17, weight: FontWeight.w800)),
          ]),
        ),
      ]),
    );
  }

  Widget _header() {
    final n = stages.length + (extra || review ? 0 : 1);
    final s = stage!;
    final showingIntro = showIntro && (s.introTable > 0 || s.tip != null);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        GestureDetector(
          onTap: () => Navigator.of(context).pop(),
          child: Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: C.card, borderRadius: BorderRadius.circular(12)),
            child: Text('✕', style: nunito(18, weight: FontWeight.w800)),
          ),
        ),
        const SizedBox(width: 10),
        for (var i = 0; i < n; i++)
          Expanded(
            child: Container(
              height: 10,
              margin: EdgeInsets.only(left: i == 0 ? 0 : 6),
              decoration: BoxDecoration(
                color: i < si ? C.ok : (i == si ? C.sky : C.line),
                borderRadius: BorderRadius.circular(9),
              ),
            ),
          ),
      ]),
      const SizedBox(height: 10),
      Text(showingIntro ? s.name : '${s.name} · ${qi + 1}/${s.qs.length}',
          style: nunito(14, weight: FontWeight.w800, color: C.sky)),
    ]);
  }

  Widget _body() {
    final s = stage!;
    if (showIntro && (s.introTable > 0 || s.tip != null)) return _intro(s);
    final question = q;
    final slotColor = !done ? C.sky : (correct ? C.ok : C.bad);
    final slot = Container(
      constraints: const BoxConstraints(minWidth: 80),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: slotColor, width: 6))),
      child: Text(val.isEmpty ? '?' : val, textAlign: TextAlign.center, style: baloo(60, color: slotColor)),
    );
    final eqStyle = baloo(question.story != null ? 34 : 60);
    return Panel(
      padding: const EdgeInsets.fromLTRB(14, 26, 14, 18),
      child: Column(children: [
        if (question.story != null) ...[
          Text(question.story!, style: nunito(20, weight: FontWeight.w600)),
          const SizedBox(height: 14),
        ],
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text(question.pre, style: eqStyle),
            const SizedBox(width: 12),
            slot,
            if (question.post.isNotEmpty) ...[const SizedBox(width: 12), Text(question.post, style: eqStyle)],
          ]),
        ),
        if (done) ...[const SizedBox(height: 14), _feedback(question)],
        const SizedBox(height: 16),
        Keypad(onKey: onKey, goLabel: done ? 'Dalej' : 'OK'),
      ]),
    );
  }

  Widget _feedback(Q question) {
    if (correct) {
      return Panel(color: C.okBg, padding: const EdgeInsets.all(14), child: Text(praise, style: baloo(28, color: C.ok)));
    }
    return Panel(
      color: C.badBg,
      padding: const EdgeInsets.all(14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Prawie! Poprawnie: ${question.ans}', style: baloo(26, color: C.bad)),
        const SizedBox(height: 6),
        Text(question.expl, style: nunito(17)),
        if (question.gridRows > 0) ...[const SizedBox(height: 10), DotGrid(question.gridRows, question.gridCols)],
      ]),
    );
  }

  Widget _intro(Stage s) {
    final t = s.introTable;
    return Panel(
      child: Column(children: [
        if (t > 0) ...[
          Text('Nowa tabliczka: przez $t', textAlign: TextAlign.center, style: baloo(28)),
          const SizedBox(height: 12),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 6,
            crossAxisSpacing: 10,
            childAspectRatio: 4.2,
            children: [
              for (var k = 1; k <= 10; k++)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(color: C.bg, borderRadius: BorderRadius.circular(10)),
                  child: Row(children: [
                    Expanded(child: Text('$t × $k =', style: nunito(17))),
                    Text('${t * k}', style: nunito(17, weight: FontWeight.w800)),
                  ]),
                ),
            ],
          ),
          const SizedBox(height: 12),
          DotGrid(t, 4, bg: C.bg),
          const SizedBox(height: 6),
          Text('$t × 4 = $t ${pl(t, ['rząd', 'rzędy', 'rzędów'])} po 4 = ${t * 4}',
              style: nunito(14, weight: FontWeight.w700, color: C.muted)),
          const SizedBox(height: 10),
          Panel(color: C.bg, padding: const EdgeInsets.all(12), child: Text('💡 ${tips[t] ?? ''}', style: nunito(17))),
        ] else ...[
          Text(s.name, style: baloo(28)),
          const SizedBox(height: 12),
          Panel(color: C.bg, padding: const EdgeInsets.all(12), child: Text('💡 ${s.tip}', style: nunito(18))),
          const SizedBox(height: 12),
          const DotGrid(3, 4, bg: C.bg),
        ],
        const SizedBox(height: 16),
        Btn('Rozumiem, zaczynamy!', () {
          if (t > 0) app.introduce(t);
          setState(() => showIntro = false);
        }, expand: true),
      ]),
    );
  }

  Widget _result() {
    final total = ok + bad;
    final acc = total == 0 ? 0 : (ok * 100 / total).round();
    final mins = DateTime.now().difference(t0).inMinutes;
    final need = app.ratePts - app.bal;
    return Panel(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 30),
      child: Column(children: [
        Text(acc >= 85 ? 'Fantastycznie!' : (acc >= 60 ? 'Dobra robota!' : 'Dzielnie walczysz!'),
            textAlign: TextAlign.center, style: baloo(42)),
        const SizedBox(height: 8),
        Text('$ok dobrych odpowiedzi z $total', textAlign: TextAlign.center, style: nunito(17, color: C.muted)),
        const SizedBox(height: 14),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          const CoinIcon(size: 52),
          const SizedBox(width: 10),
          Text('${earned > 0 ? '+' : ''}$earned', style: baloo(64, color: C.coinDark)),
        ]),
        const SizedBox(height: 14),
        Row(children: [
          for (final (a, b) in [('$acc%', 'celność'), ('$mins min', 'czas'), ('🔥 ${app.streak()}', 'dni z rzędu')])
            Expanded(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 4),
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(color: C.bg, borderRadius: BorderRadius.circular(14)),
                child: Column(children: [
                  Text(a, style: baloo(24)),
                  Text(b, style: nunito(13, weight: FontWeight.w700, color: C.muted)),
                ]),
              ),
            ),
        ]),
        const SizedBox(height: 10),
        Text('+$gemsEarned 💎 · +$xpEarned XP', style: nunito(18, weight: FontWeight.w800, color: C.gem)),
        if (app.level > levelBefore) ...[
          const SizedBox(height: 10),
          Panel(
              color: C.okBg,
              padding: const EdgeInsets.all(12),
              child: Text('🎉 Nowy poziom: ${app.level}!',
                  textAlign: TextAlign.center, style: baloo(28, color: C.ok))),
        ],
        for (final b in newBadges) ...[
          const SizedBox(height: 8),
          Panel(
              color: C.bg,
              padding: const EdgeInsets.all(12),
              child: Text('${b.$2} Nowa odznaka: ${b.$3}', textAlign: TextAlign.center, style: nunito(17, weight: FontWeight.w800))),
        ],
        if (app.chestReady) ...[
          const SizedBox(height: 8),
          Text('🎁 Skrzynia czeka na ciebie w menu!', style: nunito(16, weight: FontWeight.w800, color: C.coinDark)),
        ],
        const SizedBox(height: 14),
        Text(
            need > 0
                ? 'Masz już ${app.bal} pkt. Do ${app.rateRobux} Robux brakuje $need.'
                : 'Masz już ${app.bal} pkt — wystarczy na ${app.rateRobux} Robux! 🎉',
            textAlign: TextAlign.center,
            style: nunito(17, weight: FontWeight.w800)),
        const SizedBox(height: 18),
        Btn('Wróć do skarbonki', () => Navigator.of(context).pop(), expand: true),
      ]),
    );
  }
}
