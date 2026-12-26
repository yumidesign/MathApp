import 'dart:math';
import 'dart:async';
import 'i18n.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'cards.dart';
import 'lost_worlds/home_screen.dart' show kPreviewTools;
import 'lost_worlds/worlds.dart' show orionFace;
import 'effects.dart';
import 'fx.dart';
import 'progress.dart';
import 'questions.dart';
import 'sound.dart';
import 'theory.dart';
import 'stickers.dart';
import 'state.dart';
import 'theme.dart';
import 'visuals.dart';
import 'widgets.dart';
import 'world.dart';

List<String> get _praise => [tr('Brawo!'), tr('Super!'), tr('Świetnie!'), tr('Dokładnie tak!'), tr('Ekstra!'), tr('Mistrzowsko!')];

class LessonScreen extends StatefulWidget {
  final Lesson lesson;
  final bool skipIntro; // preview only
  const LessonScreen({super.key, required this.lesson, this.skipIntro = false});
  @override
  State<LessonScreen> createState() => _LessonScreenState();
}

class _LessonScreenState extends State<LessonScreen> {
  late final List<Stage> stages = List.of(widget.lesson.stages);
  late final bool _skip = widget.skipIntro;
  int si = 0, qi = 0, earned = 0, ok = 0, bad = 0, popId = 0, lastPts = 0, shakeId = 0;
  String val = '';
  bool done = false, correct = false, showIntro = true, review = false, finished = false;
  final wrong = <Q>[];
  final t0 = DateTime.now();
  final int _rank0 = app.rank; // to celebrate a new rank on the result screen
  Timer? _auto;
  final _focus = FocusNode();
  String praise = _praise.first;
  int firstOk = 0, firstBad = 0, gotStars = 0;
  bool stationPassed = false, planetFinished = false;
  List<(String, String, String)> newBadges = [];
  List<String> dailyRewards = [];
  (StickerPack, int)? newSticker;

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
    if (q.isChoice) {
      final i = int.tryParse(k);
      if (i != null && i >= 1 && i <= q.choices!.length) choose(i - 1);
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

  void choose(int i) {
    if (done || finished) return;
    HapticFeedback.selectionClick();
    setState(() {
      val = '${i}';
      check();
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
      HapticFeedback.mediumImpact();
      Sfx.correct();
      ok++;
      praise = pick(_praise);
      if (!review) firstOk++;
    } else {
      HapticFeedback.heavyImpact();
      Sfx.wrong();
      shakeId++;
      bad++;
      if (!review) firstBad++;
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
      _auto = Timer(Duration(milliseconds: question.isChoice ? 1300 : 900), () {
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
      stages.add(Stage(tr('Poprawiamy błędy'), shuffled(wrong).take(8).toList(),
          tip: tr('Teraz jeszcze raz zadania, w których była pomyłka. Za każdą dobrą odpowiedź +5 pkt, za błąd nic nie tracisz.')));
      return;
    }
    _finish();
  }

  int get firstAcc => firstOk + firstBad == 0 ? 0 : (firstOk * 100 / (firstOk + firstBad)).round();

  /// Developer mode: finish the station at once with a perfect score.
  void _devSkip() {
    if (finished) return;
    HapticFeedback.mediumImpact();
    setState(() {
      firstOk = max(firstOk, 1);
      firstBad = 0;
      review = true; // no "fix mistakes" round
      _finish();
    });
  }

  void _finish() {
    finished = true;
    final d = app.day();
    final l = widget.lesson;
    final stBefore = app.stickersHave;
    if (l.station > 0) {
      final (st, ok2, first, planetFin) = app.completeStation(l.planet, l.station, firstAcc,
          pass: passPercent(l.station), newStars: starsFor(firstAcc));
      gotStars = st;
      stationPassed = ok2;
      planetFinished = planetFin;
      if (first) {
        app.addPts(20);
        earned += 20;
      }
      if (planetFin) {
        app.addPts(50);
        earned += 50;
      }
    }
    d.min += DateTime.now().difference(t0).inMinutes;
    app.save();
    if (stationPassed) {
      dailyRewards = app.claimDaily();
      for (final r in dailyRewards) {
        final m = RegExp(r'\+(\d+)').firstMatch(r);
        if (m != null) earned += int.parse(m.group(1)!);
      }
    }
    newSticker = app.awardSticker(before: stBefore);
    newBadges = app.checkBadges();
    Future.delayed(Duration(milliseconds: 600), Sfx.coin);
    if (newSticker != null) {
      final (sp, si) = newSticker!;
      Future.delayed(Duration(milliseconds: 1500), () {
        if (mounted) {
          app.stickersSeen.add('${sp.id}${si}');
          app.save();
          showSticker(context, sp, si, isNew: true);
        }
      });
    }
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
              constraints: BoxConstraints(maxWidth: 560),
              child: Stack(alignment: Alignment.center, children: [
                if (widget.lesson.planet > 10) Positioned.fill(child: ThemeParticles(fx: fxFor(widget.lesson.planet), count: 14, opacity: .5)),
                ListView(padding: EdgeInsets.fromLTRB(18, 12, 18, 34), children: [
                  if (finished)
                    _result()
                  else ...[
                    _header(),
                    SizedBox(height: 10),
                    _body(),
                    // Orion keeps company while the child thinks
                    if (!done && !showIntro) ...[SizedBox(height: 14), Image.asset(orionFace(widget.lesson.station == 5 ? 'brave' : 'curious'), height: 130, excludeFromSemantics: true)],
                  ],
                ]),
                if (popId > 0 && !finished)
                  IgnorePointer(child: PointsPop(lastPts, key: ValueKey(popId))),
                if (popId > 0 && lastPts > 0 && done && correct && !finished)
                  Positioned.fill(child: ConfettiBurst(key: ValueKey('c${popId}'), count: 24)),
                if (finished && (stationPassed || widget.lesson.station == 0)) Positioned.fill(child: ConfettiBurst(count: 70)),
              ]),
            ),
          ),
        ),
      ),
    );
  }

  Widget _header() {
    final n = stages.length + (extra || review ? 0 : 1);
    final s = stage!;
    final showingIntro = showIntro && s.hasIntro && !_skip;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        GestureDetector(
          onTap: () => Navigator.of(context).pop(),
          child: Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(shape: BoxShape.circle, color: C.bg, border: Border.all(color: Color(0xFF9A63E8), width: 1.5)),
            child: Icon(Icons.close_rounded, color: C.ink, size: 24, semanticLabel: tr('Zamknij')),
          ),
        ),
        if (app.dev || kPreviewTools) ...[
          SizedBox(width: 8),
          GestureDetector(
            onTap: _devSkip,
            child: Container(
              height: 44,
              padding: EdgeInsets.symmetric(horizontal: 10),
              alignment: Alignment.center,
              decoration: BoxDecoration(color: C.card, borderRadius: BorderRadius.circular(99), border: Border.all(color: C.line)),
              child: Text('Demo ⏭', style: nunito(13, weight: FontWeight.w800)),
            ),
          ),
        ],
        SizedBox(width: 10),
        for (var i = 0; i < n; i++)
          Expanded(
            child: Container(
              height: 10,
              margin: EdgeInsets.only(left: i == 0 ? 0 : 6),
              decoration: BoxDecoration(
                color: i < si ? C.sky : (i == si ? C.gemDark : C.line),
                borderRadius: BorderRadius.circular(9),
              ),
            ),
          ),
      ]),
      SizedBox(height: 10),
      Row(children: [
        Expanded(
          child: Text(showingIntro ? s.name : '${s.name} · ${qi + 1}/${s.qs.length}',
              style: nunito(14, weight: FontWeight.w800, color: C.sky)),
        ),
        if (widget.lesson.station == 5 && !review) _hearts(),
        if (!showingIntro && (q.theory ?? s.theory) != null)
          Padding(
            padding: EdgeInsets.only(left: 6),
            child: GestureDetector(
              onTap: () => showTheory(context, q.theory ?? s.theory!, step: q.theory != null ? q.theoryStep : 0),
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(color: C.coin, borderRadius: BorderRadius.circular(99)),
                child: Text(tr('🎬 Teoria'), style: nunito(14, weight: FontWeight.w900, color: Color(0xFF5A3600))),
              ),
            ),
          ),
        if (s.passage != null && !showingIntro)
          GestureDetector(
            onTap: () => _showPassage(s),
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(color: C.card, borderRadius: BorderRadius.circular(99)),
              child: Text(tr('📖 Tekst'), style: nunito(14, weight: FontWeight.w800)),
            ),
          ),
      ]),
    ]);
  }

  Widget _body() {
    final s = stage!;
    if (showIntro && s.hasIntro && !_skip) return _intro(s);
    if (q.isChoice) return _choiceBody(q);
    final question = q;
    final slotColor = !done ? C.sky : (correct ? C.ok : C.bad);
    final slot = Container(
      constraints: BoxConstraints(minWidth: 80),
      padding: EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: slotColor, width: 6))),
      child: Text(val.isEmpty ? '?' : val, textAlign: TextAlign.center, style: baloo(60, color: slotColor)),
    );
    final eqStyle = baloo(question.story != null ? 34 : 60);
    return Panel(
      padding: EdgeInsets.fromLTRB(14, 26, 14, 18),
      child: Column(children: [
        if (question.story != null) ...[
          Text(question.story!, style: nunito(20, weight: FontWeight.w600)),
          SizedBox(height: 14),
        ],
        if (question.visual != null) ...[taskVisual(question.visual!), SizedBox(height: 12)],
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text(question.pre, style: eqStyle),
            SizedBox(width: 12),
            Shake(trigger: shakeId, child: slot),
            if (question.post.isNotEmpty) ...[SizedBox(width: 12), Text(question.post, style: eqStyle)],
          ]),
        ),
        if (done) ...[SizedBox(height: 14), _feedback(question)],
        SizedBox(height: 16),
        Keypad(onKey: onKey, goLabel: done ? tr('Dalej') : tr('OK')),
      ]),
    );
  }

  Widget _feedback(Q question) {
    if (correct) {
      return _orionSays('happy', C.okBg, Text(praise, style: baloo(28, color: C.ok)));
    }
    return _orionSays(
      'curious',
      C.badBg,
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(tr('Prawie! Poprawnie: {0}', [question.ansText]), style: baloo(26, color: C.bad)),
        SizedBox(height: 6),
        Text(question.expl, style: nunito(17)),
        if (question.gridRows > 0) ...[SizedBox(height: 10), DotGrid(question.gridRows, question.gridCols)],
        if (question.theory != null) ...[
          SizedBox(height: 10),
          Btn(tr('🎬 Zobacz na animacji'), () => showTheory(context, question.theory!, step: question.theoryStep),
              kind: BtnKind.secondary, expand: true),
        ],
      ]),
    );
  }

  /// Orion reacts next to the answer; the bubble holds the app's own words.
  Widget _orionSays(String mood, Color color, Widget text) => Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Image.asset(orionFace(mood), width: 78, excludeFromSemantics: true),
        SizedBox(width: 6),
        Expanded(child: Panel(color: color, padding: EdgeInsets.all(14), child: text)),
      ]);

  /// Boss only: how many mistakes are still allowed, shown as hearts.
  Widget _hearts() {
    final n = widget.lesson.stages.first.qs.length, all = bossHearts(n), left = max(0, all - firstBad);
    return Semantics(
      label: tr('Serca: {0} z {1}', [left, all]),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        for (var i = 0; i < all; i++)
          AnimatedScale(
            scale: i < left ? 1 : .8,
            duration: Duration(milliseconds: 250),
            child: Padding(
              padding: EdgeInsets.only(left: 4),
              child: Icon(i < left ? Icons.favorite_rounded : Icons.heart_broken_rounded, size: 26, color: i < left ? Color(0xFFFF7FA8) : C.line),
            ),
          ),
      ]),
    );
  }

  Widget _intro(Stage s) {
    final t = s.introTable;
    return Panel(
      child: Column(children: [
        if (t > 0) ...[
          Text(tr('Nowa tabliczka: przez {0}', [t]), textAlign: TextAlign.center, style: baloo(28)),
          SizedBox(height: 12),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: NeverScrollableScrollPhysics(),
            mainAxisSpacing: 6,
            crossAxisSpacing: 10,
            childAspectRatio: 4.2,
            children: [
              for (var k = 1; k <= 10; k++)
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(color: C.bg, borderRadius: BorderRadius.circular(10)),
                  child: Row(children: [
                    Expanded(child: Text('${t} × ${k} =', style: nunito(17))),
                    Text('${t * k}', style: nunito(17, weight: FontWeight.w800)),
                  ]),
                ),
            ],
          ),
          SizedBox(height: 12),
          DotGrid(t, 4, bg: C.bg),
          SizedBox(height: 6),
          Text(tr('{0} × 4 = {1} {2} po 4 = {3}', [t, t, plt(t, tr('rząd|rzędy|rzędów')), t * 4]),
              style: nunito(14, weight: FontWeight.w700, color: C.muted)),
          SizedBox(height: 10),
          Panel(color: C.bg, padding: EdgeInsets.all(12), child: Text('💡 ${tips[t] ?? ''}', style: nunito(17))),
        ] else if (s.cards.isNotEmpty && s.passage != null) ...[
          Text('🏰 ${s.name}', textAlign: TextAlign.center, style: baloo(28)),
          SizedBox(height: 4),
          Text(tr('Przesuwaj karty palcem. Potem pytania!'), textAlign: TextAlign.center, style: nunito(14, color: C.muted)),
          SizedBox(height: 10),
          FactCards(cards: s.cards),
        ] else if (s.passage != null) ...[
          Text('📖 ${s.passageTitle ?? s.name}', textAlign: TextAlign.center, style: baloo(28)),
          SizedBox(height: 4),
          Text(tr('Przeczytaj uważnie. Potem odpowiesz na pytania — tekst możesz otworzyć jeszcze raz.'),
              textAlign: TextAlign.center, style: nunito(14, color: C.muted)),
          SizedBox(height: 12),
          Panel(color: C.bg, padding: EdgeInsets.all(16), child: Text(s.passage!, style: nunito(19, weight: FontWeight.w600).copyWith(height: 1.45))),
          if (s.tip != null) ...[
            SizedBox(height: 10),
            Panel(color: C.bg, padding: EdgeInsets.all(12), child: Text('💡 ${s.tip}', style: nunito(16))),
          ],
        ] else if (s.theory != null) ...[
          Text('${topics[s.theory]!.emoji} ${s.name}', textAlign: TextAlign.center, style: baloo(28)),
          SizedBox(height: 10),
          AnimatedSceneView(topics[s.theory]!.steps.first.scene(), height: 200),
          SizedBox(height: 10),
          if (s.tip != null) Panel(color: C.bg, padding: EdgeInsets.all(12), child: Text('💡 ${s.tip}', style: nunito(17))),
          SizedBox(height: 12),
          Btn(tr('🎬 Obejrzyj całą teorię'), () => showTheory(context, s.theory!), kind: BtnKind.secondary, expand: true),
          SizedBox(height: 6),
          Text(tr('Teorię możesz otworzyć w każdej chwili przyciskiem 🎬 u góry.'),
              textAlign: TextAlign.center, style: nunito(13, color: C.muted)),
        ] else ...[
          Text(s.name, style: baloo(28)),
          SizedBox(height: 12),
          Panel(color: C.bg, padding: EdgeInsets.all(12), child: Text('💡 ${s.tip}', style: nunito(18))),
          SizedBox(height: 12),
          DotGrid(3, 4, bg: C.bg),
        ],
        SizedBox(height: 16),
        Btn(s.cards.isNotEmpty ? tr('Znam karty! Pytania') : s.passage != null ? tr('Przeczytałam! Pytania') : tr('Rozumiem, zaczynamy!'), () {
          if (t > 0) app.introduce(t);
          setState(() => showIntro = false);
        }, expand: true),
      ]),
    );
  }

  void _showPassage(Stage s) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: C.card,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: .8,
        maxChildSize: .95,
        builder: (ctx, sc) => ListView(controller: sc, padding: EdgeInsets.fromLTRB(20, 16, 20, 30), children: [
          Center(child: Container(width: 44, height: 5, decoration: BoxDecoration(color: C.line, borderRadius: BorderRadius.circular(9)))),
          SizedBox(height: 12),
          Text('📖 ${s.passageTitle ?? s.name}', style: baloo(26)),
          SizedBox(height: 10),
          Text(s.passage!, style: nunito(19, weight: FontWeight.w600).copyWith(height: 1.45)),
          SizedBox(height: 16),
          Btn(tr('Wracam do pytań'), () => Navigator.of(ctx).pop(), expand: true),
        ]),
      ),
    );
  }

  Widget _choiceBody(Q question) {
    final pics = question.choices!.every(isVisualSpec);
    Widget option(int i) {
      final txt = question.choices![i];
      final picked = done && val == '${i}';
      final isRight = i == question.ans;
      final candy = !done
          ? Candy.porcelain
          : isRight
              ? Candy.green
              : (picked ? Candy.wrong : Candy.porcelain);
      final label = Text('${'abcd'[i]}.', style: nunito(16, weight: FontWeight.w900, color: candy.text.withValues(alpha: .7)));
      return Tactile(
        candy: candy,
        onTap: done ? null : () => choose(i),
        radius: 18,
        lip: 5,
        selection: true,
        semanticLabel: tr('Odpowiedź {0}', ['abcd'[i]]),
        padding: EdgeInsets.symmetric(horizontal: pics ? 6 : 14, vertical: pics ? 8 : 14),
        child: pics
            ? Column(mainAxisSize: MainAxisSize.min, children: [label, SizedBox(height: 4), taskVisual(txt, size: 84)])
            : Row(children: [
                label,
                SizedBox(width: 10),
                Expanded(child: Text(txt, style: nunito(txt.length <= 2 ? 30 : 19, weight: FontWeight.w800, color: candy.text))),
              ]),
      );
    }

    final n = question.choices!.length;
    return Panel(
      padding: EdgeInsets.fromLTRB(14, 22, 14, 18),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Shake(
          trigger: shakeId,
          child: Text(question.story ?? '', style: nunito(21, weight: FontWeight.w700).copyWith(height: 1.35)),
        ),
        if (question.visual != null) ...[SizedBox(height: 12), Center(child: taskVisual(question.visual!))],
        SizedBox(height: 16),
        if (pics)
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            for (var i = 0; i < n; i++) ...[
              if (i > 0) SizedBox(width: 8),
              Expanded(child: option(i)),
            ],
          ])
        else if (question.choices!.every((c) => c.length <= 2))
          Row(children: [
            for (var i = 0; i < n; i++) ...[
              if (i > 0) SizedBox(width: 10),
              Expanded(child: option(i)),
            ],
          ])
        else
          for (var i = 0; i < n; i++) Padding(padding: EdgeInsets.only(bottom: 10), child: option(i)),
        if (done) ...[
          SizedBox(height: 8),
          _feedback(question),
          SizedBox(height: 12),
          Btn(tr('Dalej'), next, expand: true),
        ],
      ]),
    );
  }

  Widget _result() {
    final l = widget.lesson;
    final mins = DateTime.now().difference(t0).inMinutes;
    final title = l.station == 0
        ? tr('Trening skończony!')
        : stationPassed
            ? (gotStars == 3 ? tr('Fantastycznie!') : tr('Stacja zaliczona!'))
            : tr('Prawie!');
    return Panel(
      padding: EdgeInsets.symmetric(horizontal: 18, vertical: 26),
      child: Column(children: [
        Image.asset(orionFace(l.station == 0 || stationPassed ? 'happy' : 'brave'), height: 120, excludeFromSemantics: true),
        SizedBox(height: 4),
        Text(title, textAlign: TextAlign.center, style: baloo(38)),
        if (l.station > 0) ...[
          SizedBox(height: 10),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            for (var i = 0; i < 3; i++)
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: Duration(milliseconds: 500 + i * 250),
                curve: Curves.elasticOut,
                builder: (_, v, __) => Transform.scale(
                  scale: i < gotStars ? v : 1,
                  child: Padding(
                    padding: EdgeInsets.only(bottom: i == 1 ? 14 : 0, left: 4, right: 4),
                    child: Text('★',
                        style: TextStyle(
                          fontSize: i == 1 ? 64 : 50,
                          color: i < gotStars ? C.coin : C.line,
                          shadows: i < gotStars ? [Shadow(color: Color(0x88E09A00), blurRadius: 12)] : null,
                        )),
                  ),
                ),
              ),
          ]),
          Text(
              stationPassed
                  ? tr('Celność: {0}%', [firstAcc])
                  : tr('Celność: {0}%. Potrzebujesz {1}% — spróbuj jeszcze raz, dasz radę!', [firstAcc, passPercent(l.station)]),
              textAlign: TextAlign.center,
              style: nunito(17, weight: FontWeight.w700, color: stationPassed ? C.muted : C.bad)),
        ],
        SizedBox(height: 14),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          CoinIcon(size: 52),
          SizedBox(width: 10),
          Text('${earned > 0 ? '+' : ''}${earned}', style: baloo(64, color: C.coinDark)),
        ]),
        SizedBox(height: 6),
        Text(tr('{0} dobrych odpowiedzi · {1} min · 🔥 {2} dni', [ok, mins, app.streak()]), style: nunito(15, color: C.muted)),
        if (planetFinished) ...[
          SizedBox(height: 12),
          Panel(
              color: C.okBg,
              padding: EdgeInsets.all(12),
              child: Text(
                  l.planet >= 10 ? tr('🏆 Złote Królestwo uratowane!') : tr('🪐 Planeta uratowana! +50 pkt. Następna już czeka!'),
                  textAlign: TextAlign.center,
                  style: nunito(18, weight: FontWeight.w800, color: C.ok))),
        ],
        if (newSticker != null) ...[
          SizedBox(height: 10),
          GestureDetector(
            onTap: () => showSticker(context, newSticker!.$1, newSticker!.$2),
            child: Container(
              padding: EdgeInsets.all(10),
              decoration: BoxDecoration(color: newSticker!.$1.color.withValues(alpha: .15), borderRadius: BorderRadius.circular(16)),
              child: Row(children: [
                Image.asset(newSticker!.$1.asset(newSticker!.$2), width: 60, height: 60),
                SizedBox(width: 10),
                Expanded(
                  child: Text(tr('Nowa naklejka: {0}', [newSticker!.$1.items[newSticker!.$2].$1]),
                      style: nunito(16, weight: FontWeight.w900)),
                ),
              ]),
            ),
          ),
        ],
        for (final r in dailyRewards) ...[
          SizedBox(height: 8),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: Duration(milliseconds: 700),
            curve: Curves.easeOutBack,
            builder: (_, v, child) => Transform.scale(scale: .5 + .5 * v, child: child),
            child: Container(
              padding: EdgeInsets.all(12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                gradient: LinearGradient(colors: [Color(0xFFFFE08A), Color(0xFFFF9A4D)]),
              ),
              child: Text(r, textAlign: TextAlign.center, style: nunito(18, weight: FontWeight.w900, color: C.onLight)),
            ),
          ),
        ],
        for (final b in newBadges) ...[
          SizedBox(height: 8),
          Panel(
              color: C.bg,
              padding: EdgeInsets.all(12),
              child: Text(tr('{0} Nowa odznaka: {1}', [b.$2, b.$3]),
                  textAlign: TextAlign.center, style: nunito(17, weight: FontWeight.w800))),
        ],
        if (app.rank > _rank0) ...[
          SizedBox(height: 8),
          Panel(
              color: C.bg,
              padding: EdgeInsets.all(12),
              child: Text(tr('⭐ Nowy poziom {0}: {1}!', [app.rank, AppState.rankName(app.rank)]),
                  textAlign: TextAlign.center, style: nunito(18, weight: FontWeight.w900, color: C.gem))),
        ],
        SizedBox(height: 12),
        _ShopNudge(),
        SizedBox(height: 18),
        Btn(stationPassed || l.station == 0 ? tr('Dalej') : tr('Wróć na szlak'), () => Navigator.of(context).pop(true), expand: true),
      ]),
    );
  }
}

/// Result screen: balance, progress to the next reward and a way into the shop.
class _ShopNudge extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final can = app.affordable.length;
    final next = app.nextOffer;
    return GestureDetector(
      onTap: () => openShop(context),
      child: Container(
        padding: EdgeInsets.fromLTRB(12, 10, 12, 10),
        decoration: BoxDecoration(
          color: C.bg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: C.coin, width: 1.5),
        ),
        child: Column(children: [
          Row(children: [
            CoinIcon(size: 26),
            SizedBox(width: 6),
            Expanded(child: Text(tr('Masz {0} pkt', [app.bal]), style: nunito(16, weight: FontWeight.w900))),
            Text(tr('Sklep ›'), style: nunito(15, weight: FontWeight.w900, color: C.coinDark)),
          ]),
          if (next != null) ...[
            SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                value: app.robuxProgress,
                minHeight: 8,
                backgroundColor: C.line,
                valueColor: AlwaysStoppedAnimation(C.coin),
              ),
            ),
          ],
          SizedBox(height: 6),
          Text(can > 0 ? tr('🎁 Nagrody do odebrania: {0}!', [can]) + (next == null ? '' : ' ') + (next == null ? '' : tr('Do „{0}” brakuje {1} pkt', [next.title, next.cost - app.bal])) : app.motivation(),
              textAlign: TextAlign.center, style: nunito(14, weight: FontWeight.w800, color: C.muted)),
        ]),
      ),
    );
  }
}
