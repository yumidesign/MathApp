import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'effects.dart';
import 'fx.dart';
import 'questions.dart';
import 'sound.dart';
import 'parent.dart';
import 'pet_picker.dart';
import 'state.dart';
import 'theme.dart';
import 'widgets.dart';
import 'world.dart';

/// Lumi at a given stage, gently floating, with a soft glow under it.
class LumiView extends StatefulWidget {
  final int stage;
  final double size;
  final bool float;
  final String? kind; // null = the child's chosen creature
  final bool interactive; // tap → the pet jumps, makes its sound, sometimes says hello
  const LumiView({super.key, required this.stage, this.size = 160, this.float = true, this.kind, this.interactive = false});
  @override
  State<LumiView> createState() => _LumiViewState();
}

class _LumiViewState extends State<LumiView> with TickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2800));
  late final AnimationController _hop = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));
  int _taps = 0;

  void _poke() {
    _taps++;
    HapticFeedback.lightImpact();
    Sfx.pet(widget.kind);
    _hop.forward(from: 0);
    if (_taps == 1 || _taps % 4 == 0) Sfx.say(Sfx.greet());
  }

  @override
  void initState() {
    super.initState();
    if (widget.float) _c.repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    _hop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.size;
    final v = SizedBox(
      width: s,
      height: s,
      child: AnimatedBuilder(
        animation: _c,
        builder: (_, child) {
          final t = sin(_c.value * 2 * pi);
          return Stack(alignment: Alignment.center, children: [
            Positioned(
              bottom: s * .02,
              child: Container(
                width: s * (.55 - .05 * t),
                height: s * .08,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(s),
                  boxShadow: [BoxShadow(color: C.gem.withValues(alpha: .55), blurRadius: s * .12, spreadRadius: s * .01)],
                ),
              ),
            ),
            Transform.translate(offset: Offset(0, -s * .03 * (t + 1)), child: child),
          ]);
        },
        child: AnimatedBuilder(
          animation: _hop,
          builder: (_, child) {
            final h = _hop.value;
            if (h == 0 || h == 1) return child!;
            // anticipation squash → jump with stretch → land squash → wiggle
            final jump = h < .15 ? 0.0 : sin(((h - .15) / .55).clamp(0.0, 1.0) * pi);
            final squash = h < .15 ? h / .15 : (h > .7 && h < .85 ? 1 - (h - .7) / .15 : 0.0);
            final wig = h > .7 ? sin((h - .7) * 40) * .08 * (1 - h) / .3 : 0.0;
            return Stack(clipBehavior: Clip.none, alignment: Alignment.center, children: [
              Transform.translate(
                offset: Offset(0, -s * .22 * jump),
                child: Transform.rotate(
                  angle: wig,
                  child: Transform.scale(scaleX: 1 + .12 * squash - .05 * jump, scaleY: 1 - .12 * squash + .08 * jump, alignment: Alignment.bottomCenter, child: child),
                ),
              ),
              for (var i = 0; i < 3; i++)
                Positioned(
                  top: s * (.1 - .25 * h) + i * 6,
                  left: s * (.25 + i * .22),
                  child: Opacity(
                    opacity: (1 - h).clamp(0.0, 1.0),
                    child: Text(['💜', '✨', '💛'][i], style: TextStyle(fontSize: s * .1)),
                  ),
                ),
            ]);
          },
          child: Image.asset(petAsset(widget.stage, widget.kind), width: s, height: s, fit: BoxFit.contain, filterQuality: FilterQuality.medium),
        ),
      ),
    );
    return widget.interactive ? GestureDetector(behavior: HitTestBehavior.opaque, onTap: _poke, child: v) : v;
  }
}

/// Full-screen evolution celebration: old stage → flash → new stage.
class EvolutionScreen extends StatefulWidget {
  final int from, to;
  const EvolutionScreen({super.key, required this.from, required this.to});
  @override
  State<EvolutionScreen> createState() => _EvolutionScreenState();
}

class _EvolutionScreenState extends State<EvolutionScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 3200))
    ..forward()
    ..addStatusListener((s) {
      if (s == AnimationStatus.completed) {
        HapticFeedback.heavyImpact();
        Sfx.pet();
        Future.delayed(const Duration(milliseconds: 700), () => Sfx.say('Hurra! Patrz na mnie!'));
      }
    });

  @override
  void initState() {
    super.initState();
    Sfx.evolve();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black.withValues(alpha: .55),
      body: SafeArea(
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) {
            final t = _c.value;
            // 0–.45 old stage shakes and glows, .45–.6 white flash, .6–1 new stage pops in
            final shake = t < .45 ? sin(t * 90) * 6 * (t / .45) : 0.0;
            final flash = t < .45 ? 0.0 : (t < .55 ? (t - .45) / .1 : max(0.0, 1 - (t - .55) / .2));
            final pop = t < .55 ? 0.0 : Curves.elasticOut.transform(((t - .55) / .45).clamp(0.0, 1.0).toDouble());
            final done = t >= 1;
            return Stack(alignment: Alignment.center, children: [
              // rotating light rays
              Positioned.fill(
                child: Opacity(
                  opacity: (t * 1.5).clamp(0.0, .6).toDouble(),
                  child: CustomPaint(painter: _RaysPainter(t * 2 * pi * .6)),
                ),
              ),
              Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Text(done ? 'Przemiana!' : '${app.petName} się zmienia…',
                    textAlign: TextAlign.center, style: baloo(38, color: Colors.white)),
                const SizedBox(height: 18),
                SizedBox(
                  width: 300,
                  height: 300,
                  child: t < .55
                      ? Transform.translate(
                          offset: Offset(shake, 0),
                          child: ColorFiltered(
                            colorFilter: ColorFilter.mode(Colors.white.withValues(alpha: (t / .45).clamp(0.0, 1.0).toDouble() * .7), BlendMode.srcATop),
                            child: LumiView(stage: widget.from, size: 300, float: false),
                          ),
                        )
                      : Transform.scale(scale: .4 + .6 * pop, child: LumiView(stage: widget.to, size: 300)),
                ),
                const SizedBox(height: 14),
                Opacity(
                  opacity: ((t - .7) / .3).clamp(0.0, 1.0).toDouble(),
                  child: Column(children: [
                    Text('${app.petName}: ${petNames[widget.to]}', textAlign: TextAlign.center, style: baloo(32, color: C.coin)),
                    const SizedBox(height: 6),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 30),
                      child: Text(
                          widget.to >= 5
                              ? '${app.petName} ma teraz kosmiczną formę — tak jak Ty jesteś mistrzynią!'
                              : 'Rozwiązuj dalej zadania na planetach, a ${app.petName} będzie rosnąć!',
                          textAlign: TextAlign.center,
                          style: nunito(18, color: Colors.white)),
                    ),
                  ]),
                ),
                const SizedBox(height: 28),
                Opacity(
                  opacity: done ? 1 : 0,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 30),
                    child: Btn('Super!', done ? () => Navigator.of(context).pop() : null, expand: true),
                  ),
                ),
              ]),
              if (flash > 0) Positioned.fill(child: IgnorePointer(child: ColoredBox(color: Colors.white.withValues(alpha: flash)))),
              if (t > .55) const Positioned.fill(child: ConfettiBurst(count: 90)),
            ]);
          },
        ),
      ),
    );
  }
}

class _RaysPainter extends CustomPainter {
  final double a;
  _RaysPainter(this.a);
  @override
  void paint(Canvas c, Size s) {
    final o = Offset(s.width / 2, s.height * .45);
    final r = s.longestSide;
    final p = Paint()
      ..shader = RadialGradient(colors: [const Color(0xFFFFE9A6).withValues(alpha: .55), Colors.transparent])
          .createShader(Rect.fromCircle(center: o, radius: r * .7));
    for (var i = 0; i < 14; i++) {
      final a0 = a + i * 2 * pi / 14;
      final path = Path()
        ..moveTo(o.dx, o.dy)
        ..lineTo(o.dx + r * cos(a0 - .09), o.dy + r * sin(a0 - .09))
        ..lineTo(o.dx + r * cos(a0 + .09), o.dy + r * sin(a0 + .09))
        ..close();
      c.drawPath(path, p);
    }
  }

  @override
  bool shouldRepaint(covariant _RaysPainter old) => old.a != a;
}

/// Shows the evolution scene if Lumi has grown since last time. Call after a lesson.
Future<void> maybeEvolve(BuildContext context) async {
  final now = petStage(app.planetsDone);
  if (now <= app.petSeen) return;
  final from = app.petSeen;
  await Navigator.of(context).push(PageRouteBuilder(
    opaque: false,
    pageBuilder: (_, __, ___) => EvolutionScreen(from: from, to: now),
    transitionsBuilder: (_, a, __, child) => FadeTransition(opacity: a, child: child),
  ));
  app.petSeen = now;
  app.save();
}

/// Lumi's page: current stage and the road to the next one.
class LumiScreen extends StatelessWidget {
  const LumiScreen({super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: app, builder: (context, _) => _build(context));

  Widget _build(BuildContext context) {
    final done = app.planetsDone;
    final st = petStage(done);
    final next = st < 5 ? petNext[st] : 10;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(padding: const EdgeInsets.fromLTRB(18, 12, 18, 30), children: [
              Row(children: [
                CloseBtn(onTap: () => Navigator.of(context).pop()),
                const Spacer(),
              ]),
              Center(child: Hero(tag: 'lumi', child: LumiView(stage: st, size: 280, interactive: true))),
              Text(app.petName, textAlign: TextAlign.center, style: baloo(40, color: Colors.white)),
              Text('${mySpecies.type} · ${petNames[st]}',
                  textAlign: TextAlign.center, style: nunito(16, weight: FontWeight.w800, color: C.coin)),
              const SizedBox(height: 8),
              Center(
                child: SizedBox(
                  width: 260,
                  child: Btn('Zmień zwierzątko lub imię', () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PetPickerScreen())),
                      kind: BtnKind.secondary, expand: true),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                  st < 5
                      ? 'Do następnej przemiany: ukończ ${next - done} ${next - done == 1 ? 'planetę' : 'planety'}'
                      : '${app.petName} ma już najwyższą formę!',
                  textAlign: TextAlign.center,
                  style: nunito(17, weight: FontWeight.w700, color: Colors.white70)),
              const SizedBox(height: 10),
              if (st < 5)
                ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(
                    value: ((done - (st == 0 ? 0 : petNext[st - 1])) / (next - (st == 0 ? 0 : petNext[st - 1])))
                        .clamp(0.0, 1.0)
                        .toDouble(),
                    minHeight: 14,
                    backgroundColor: Colors.white.withValues(alpha: .15),
                    valueColor: const AlwaysStoppedAnimation(C.gem),
                  ),
                ),
              const SizedBox(height: 20),
              Btn('✨ Zobacz całą przemianę', () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const JourneyScreen())),
                  kind: BtnKind.success, expand: true),
              const SizedBox(height: 16),
              Text('Przemiany', style: baloo(24, color: Colors.white)),
              const SizedBox(height: 10),
              GridView.count(
                crossAxisCount: 3,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: .8,
                children: [
                  for (var i = 0; i < 6; i++)
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: i == st ? .18 : .08),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: i == st ? C.coin : Colors.transparent, width: 2),
                      ),
                      child: Column(children: [
                        Expanded(
                          child: i <= st
                              ? Image.asset(petAsset(i))
                              : ColorFiltered(
                                  colorFilter: const ColorFilter.mode(Color(0xFF0B1326), BlendMode.srcATop),
                                  child: Opacity(opacity: .8, child: Image.asset(petAsset(i))),
                                ),
                        ),
                        Text(i <= st ? petNames[i] : '?',
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: nunito(12, weight: FontWeight.w800, color: Colors.white)),
                        Text(i == 0 ? 'start' : 'po ${petNext[i - 1]} plan.',
                            style: nunito(11, color: Colors.white60)),
                      ]),
                    ),
                ],
              ),
              const SizedBox(height: 20),
              Center(
                child: TextButton(
                  onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ParentScreen())),
                  child: Text('Dla rodzica',
                      style: nunito(14, color: Colors.white54).copyWith(decoration: TextDecoration.underline)),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

/// "Cała przemiana": plays the creature's whole evolution, stage by stage.
/// Each step: anticipation (shrink + glow) → flash → new form pops (ease-out-back) with a star burst.
class JourneyScreen extends StatefulWidget {
  const JourneyScreen({super.key});
  @override
  State<JourneyScreen> createState() => _JourneyScreenState();
}

class _JourneyScreenState extends State<JourneyScreen> with TickerProviderStateMixin {
  late final AnimationController _step = AnimationController(vsync: this, duration: const Duration(milliseconds: 1300));
  late final AnimationController _spin = AnimationController(vsync: this, duration: const Duration(seconds: 12))..repeat();
  int _from = 0, _to = 0;
  bool _playing = true;
  final int _reached = petStage(app.planetsDone);

  @override
  void initState() {
    super.initState();
    _step.addStatusListener((s) {
      if (s == AnimationStatus.completed && _playing && mounted) {
        Future.delayed(const Duration(milliseconds: 1100), () {
          if (mounted && _playing && !_step.isAnimating) _next();
        });
      }
    });
    Future.delayed(const Duration(milliseconds: 700), () {
      if (mounted) _next();
    });
  }

  void _next() {
    if (_to >= 5) {
      setState(() => _playing = false);
      return;
    }
    _goTo(_to + 1);
  }

  void _goTo(int i) {
    setState(() {
      _from = _to;
      _to = i;
    });
    if (i <= _reached) {
      HapticFeedback.mediumImpact();
      Future.delayed(const Duration(milliseconds: 450), Sfx.sparkle);
    }
    _step.forward(from: 0);
  }

  @override
  void dispose() {
    _step.dispose();
    _spin.dispose();
    super.dispose();
  }

  Widget _creature(int st, double size) {
    final img = LumiView(stage: st, size: size, float: false);
    if (st <= _reached) return img;
    return ColorFiltered(
      colorFilter: const ColorFilter.mode(Color(0xFF1B1446), BlendMode.srcATop),
      child: Opacity(opacity: .9, child: img),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sp = mySpecies;
    return Scaffold(
      body: Stack(children: [
        const Positioned.fill(child: ThemeParticles(fx: Fx.stars, count: 30, opacity: .7)),
        SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Column(children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                  child: Row(children: [
                    CloseBtn(onTap: () => Navigator.of(context).pop(), label: '‹'),
                    const SizedBox(width: 12),
                    Expanded(child: Text('Przemiana: ${app.petName}', maxLines: 1, overflow: TextOverflow.ellipsis, style: baloo(28, color: Colors.white))),
                  ]),
                ),
                Expanded(
                  child: AnimatedBuilder(
                    animation: Listenable.merge([_step, _spin]),
                    builder: (_, __) {
                      final t = _step.isAnimating || _step.isCompleted ? _step.value : 1.0;
                      // 0–.35 anticipation, .35–.45 flash, .45–1 pop
                      final shrink = t < .35 ? Curves.easeIn.transform(t / .35) : 0.0;
                      final flash = t < .35 ? 0.0 : (t < .45 ? (t - .35) / .1 : max(0.0, 1 - (t - .45) / .25));
                      final pop = t < .45 ? 0.0 : Curves.easeOutBack.transform(((t - .45) / .55).clamp(0.0, 1.0));
                      final showNew = t >= .4 || _from == _to;
                      final lit = _to <= _reached;
                      return Stack(alignment: Alignment.center, children: [
                        Opacity(
                          opacity: lit ? .55 : .2,
                          child: CustomPaint(size: const Size(420, 420), painter: _RaysPainter(_spin.value * 2 * pi)),
                        ),
                        Container(
                          width: 300,
                          height: 300,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: RadialGradient(colors: [sp.color.withValues(alpha: .35 + .4 * shrink), sp.color.withValues(alpha: 0)]),
                          ),
                        ),
                        if (!showNew)
                          Transform.scale(
                            scale: 1 - .12 * shrink,
                            child: Transform.translate(offset: Offset(sin(t * 80) * 5 * shrink, 0), child: _creature(_from, 290)),
                          )
                        else
                          Transform.scale(scale: _from == _to ? 1 : .35 + .65 * pop, child: _creature(_to, 290)),
                        if (t > .45 && t < 1 && lit)
                          Positioned.fill(child: CustomPaint(painter: BurstPainter((t - .45) / .55, Fx.stars, count: 16, seed: _to))),
                        if (flash > 0) Positioned.fill(child: IgnorePointer(child: ColoredBox(color: Colors.white.withValues(alpha: flash * .9)))),
                        Positioned(
                          bottom: 6,
                          child: Opacity(
                            opacity: showNew ? pop.clamp(0.0, 1.0) : 1,
                            child: Column(children: [
                              Text(lit ? petNames[_to] : '???', style: baloo(32, color: lit ? C.coin : Colors.white38)),
                              Text(
                                  _to == 0
                                      ? 'Start przygody'
                                      : lit
                                          ? 'Po ${petNext[_to - 1]} ${pl(petNext[_to - 1], ['planecie', 'planetach', 'planetach'])}'
                                          : 'Ukończ ${petNext[_to - 1]} ${pl(petNext[_to - 1], ['planetę', 'planety', 'planet'])}, żeby to zobaczyć',
                                  style: nunito(15, weight: FontWeight.w700, color: Colors.white70)),
                            ]),
                          ),
                        ),
                      ]);
                    },
                  ),
                ),
                // ---------- timeline ----------
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: SizedBox(
                    height: 92,
                    child: Stack(children: [
                      Positioned(
                        left: 30,
                        right: 30,
                        top: 34,
                        child: Container(height: 4, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(4))),
                      ),
                      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                        for (var i = 0; i < 6; i++)
                          GestureDetector(
                            onTap: () {
                              setState(() => _playing = false);
                              if (i != _to) _goTo(i);
                            },
                            child: Column(children: [
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 250),
                                width: i == _to ? 64 : 52,
                                height: i == _to ? 64 : 52,
                                padding: const EdgeInsets.all(3),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: const Color(0xFF1B1446),
                                  border: Border.all(color: i == _to ? C.coin : (i <= _reached ? sp.color : Colors.white24), width: 3),
                                  boxShadow: i == _to ? [BoxShadow(color: C.coin.withValues(alpha: .6), blurRadius: 12)] : null,
                                ),
                                child: ClipOval(child: i <= _reached ? Image.asset(petAsset(i)) : const Center(child: Text('🔒', style: TextStyle(fontSize: 18)))),
                              ),
                              const SizedBox(height: 2),
                              Text('${i + 1}', style: nunito(12, weight: FontWeight.w900, color: i == _to ? C.coin : Colors.white60)),
                            ]),
                          ),
                      ]),
                    ]),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 4, 24, 18),
                  child: Btn(_playing ? 'Pauza' : 'Odtwórz od początku ▶', () {
                    if (_playing) {
                      setState(() => _playing = false);
                    } else {
                      setState(() {
                        _playing = true;
                        _from = 0;
                        _to = 0;
                      });
                      _step.value = 1;
                      Future.delayed(const Duration(milliseconds: 500), () {
                        if (mounted) _next();
                      });
                    }
                  }, kind: _playing ? BtnKind.secondary : BtnKind.success, expand: true),
                ),
              ]),
            ),
          ),
        ),
      ]),
    );
  }
}
