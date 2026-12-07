import 'dart:async';
import 'dart:math';
import 'i18n.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';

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

/// Things the pet can do. Each one is a short "acting" clip built from
/// squash/stretch/rotation of the art plus small overlay effects.
enum Act { hop, curl, wave, stretch, spin, look, pet }

/// The pet at a given stage: floats, and (when [interactive]) reacts to touch and
/// now and then does something on its own — looks around, stretches, curls up for a nap.
class LumiView extends StatefulWidget {
  final int stage;
  final double size;
  final bool float;
  final String? kind; // null = the child's chosen creature
  final bool interactive;
  const LumiView({super.key, required this.stage, this.size = 160, this.float = true, this.kind, this.interactive = false});
  @override
  State<LumiView> createState() => _LumiViewState();
}

class _LumiViewState extends State<LumiView> with TickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: Duration(milliseconds: 2800));
  late final AnimationController _a = AnimationController(vsync: this, duration: Duration(milliseconds: 900));
  Act _act = Act.hop;
  int _taps = 0;
  Timer? _idle;
  final _rng = Random();

  static const _dur = {
    Act.hop: 900,
    Act.curl: 3600,
    Act.wave: 1500,
    Act.stretch: 1100,
    Act.spin: 1000,
    Act.look: 1800,
    Act.pet: 1600,
  };

  String get _kind => widget.kind ?? app.petKind;

  Future<void> _buzz(int n, int gapMs, {bool strong = false}) async {
    for (var i = 0; i < n; i++) {
      if (!mounted) return;
      strong ? HapticFeedback.mediumImpact() : HapticFeedback.selectionClick();
      await Future.delayed(Duration(milliseconds: gapMs));
    }
  }

  void _play(Act a, {bool user = true}) {
    if (_a.isAnimating && !user) return;
    setState(() => _act = a);
    _a.duration = Duration(milliseconds: _dur[a]!);
    _a.forward(from: 0);
    if (!user) return; // idle acting is silent
    switch (a) {
      case Act.hop:
        HapticFeedback.lightImpact();
        Sfx.pet(widget.kind);
      case Act.curl:
        Sfx.play(_kind == 'kot' ? 'purr' : (_kind == 'smok' ? 'dragon' : 'lumi'), volume: .45);
        _buzz(3, 900);
      case Act.wave:
        Sfx.play(_kind == 'kot' ? 'mrrp' : (_kind == 'lis' ? 'fox' : 'lumi'), volume: .55);
        _buzz(3, 220);
      case Act.stretch:
        Sfx.pop();
        HapticFeedback.lightImpact();
      case Act.spin:
        Sfx.whoosh();
        _buzz(2, 300, strong: true);
      case Act.look:
        HapticFeedback.selectionClick();
      case Act.pet:
        Sfx.play(_kind == 'kot' ? 'purr' : 'sparkle', volume: .5);
        _buzz(6, 220);
    }
  }

  void _tap() {
    _taps++;
    final options = [Act.hop, Act.wave, Act.stretch, Act.spin, Act.look];
    _play(_taps == 1 ? Act.wave : options[_rng.nextInt(options.length)]);
    if (_taps == 1 || _taps % 4 == 0) Sfx.say(Sfx.greet());
    _scheduleIdle();
  }

  void _scheduleIdle() {
    _idle?.cancel();
    if (!widget.interactive) return;
    _idle = Timer(Duration(milliseconds: 7000 + _rng.nextInt(6000)), () {
      if (!mounted) return;
      final r = _rng.nextInt(10);
      _play(r < 3 ? Act.look : r < 5 ? Act.stretch : r < 7 ? Act.wave : r < 9 ? Act.curl : Act.hop, user: false);
      _scheduleIdle();
    });
  }

  @override
  void initState() {
    super.initState();
    if (widget.float) _c.repeat();
    _scheduleIdle();
  }

  @override
  void dispose() {
    _idle?.cancel();
    _c.dispose();
    _a.dispose();
    super.dispose();
  }

  /// Body transform for the current act at time t (0..1).
  Widget _actBody(Widget child, double t, double s) {
    double ease(double x) => Curves.easeInOut.transform(x.clamp(0.0, 1.0));
    switch (_act) {
      case Act.hop:
        final jump = t < .15 ? 0.0 : sin(((t - .15) / .55).clamp(0.0, 1.0) * pi);
        final squash = t < .15 ? t / .15 : (t > .7 && t < .85 ? 1 - (t - .7) / .15 : 0.0);
        final wig = t > .7 ? sin((t - .7) * 40) * .08 * (1 - t) / .3 : 0.0;
        return Transform.translate(
          offset: Offset(0, -s * .22 * jump),
          child: Transform.rotate(
            angle: wig,
            child: Transform.scale(
                scaleX: 1 + .12 * squash - .05 * jump, scaleY: 1 - .12 * squash + .08 * jump, alignment: Alignment.bottomCenter, child: child),
          ),
        );
      case Act.curl:
        // curl into a ball → breathe slowly → uncurl with a little stretch
        final down = t < .18 ? ease(t / .18) : (t > .82 ? 1 - ease((t - .82) / .18) : 1.0);
        final breathe = (t > .18 && t < .82) ? sin((t - .18) / .64 * 4 * pi) * .025 : 0.0;
        return Transform.translate(
          offset: Offset(0, s * .07 * down),
          child: Transform.rotate(
            angle: .18 * down,
            child: Transform.scale(
              scaleX: 1 + .14 * down + breathe,
              scaleY: 1 - .24 * down - breathe,
              alignment: Alignment.bottomCenter,
              child: child,
            ),
          ),
        );
      case Act.wave:
        // lean to one side and raise a paw: rocking waves
        final lean = t < .15 ? ease(t / .15) : (t > .85 ? 1 - ease((t - .85) / .15) : 1.0);
        final rock = sin(t * 6 * pi) * .07 * lean;
        return Transform.rotate(
          angle: -.12 * lean + rock,
          alignment: Alignment.bottomCenter,
          child: Transform.translate(offset: Offset(-s * .03 * lean, -s * .03 * lean), child: child),
        );
      case Act.stretch:
        final st = t < .35 ? ease(t / .35) : (1 - Curves.elasticOut.transform((t - .35) / .65));
        return Transform.scale(scaleX: 1 - .12 * st, scaleY: 1 + .2 * st, alignment: Alignment.bottomCenter, child: child);
      case Act.spin:
        final jump = sin(t * pi);
        return Transform.translate(
          offset: Offset(0, -s * .18 * jump),
          child: Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, .0012)
              ..rotateY(Curves.easeInOutCubic.transform(t) * 2 * pi),
            child: child,
          ),
        );
      case Act.look:
        // glance one way, then the other
        final side = t < .45 ? 1.0 : -1.0;
        final tilt = sin(t * 2 * pi) * .1;
        return Transform.rotate(
          angle: tilt,
          alignment: Alignment.bottomCenter,
          child: Transform(alignment: Alignment.center, transform: Matrix4.diagonal3Values(side, 1, 1), child: child),
        );
      case Act.pet:
        final w = sin(t * 10 * pi) * .06 * (1 - t);
        final sq = sin(t * 5 * pi).abs() * .06;
        return Transform.rotate(
          angle: w,
          alignment: Alignment.bottomCenter,
          child: Transform.scale(scaleX: 1 + sq, scaleY: 1 - sq, alignment: Alignment.bottomCenter, child: child),
        );
    }
  }

  List<Widget> _overlay(double t, double s) {
    final fade = (t < .1 ? t / .1 : (t > .85 ? (1 - t) / .15 : 1.0)).clamp(0.0, 1.0);
    Widget at(double x, double y, String e, double size, {double op = 1}) => Positioned(
          left: x,
          top: y,
          child: IgnorePointer(child: Opacity(opacity: (op * fade).clamp(0.0, 1.0), child: Text(e, style: TextStyle(fontSize: size)))),
        );
    switch (_act) {
      case Act.curl:
        return [
          for (var i = 0; i < 3; i++)
            () {
              final p = ((t * 2.2 + i / 3) % 1.0);
              return at(s * (.62 + .1 * i + .05 * sin(p * 6)), s * (.35 - .3 * p), 'z', s * (.08 + .03 * i), op: 1 - p);
            }(),
        ];
      case Act.wave:
        return [at(s * .72, s * (.18 - .06 * sin(t * 6 * pi).abs()), '🐾', s * .14), at(s * .08, s * .12, '👋', s * .1, op: .9)];
      case Act.spin:
        return [for (var i = 0; i < 5; i++) at(s * (.5 + .45 * cos(i * 1.25 + t * 6)), s * (.45 + .4 * sin(i * 1.25 + t * 6)), '✦', s * .08)];
      case Act.pet:
        return [
          for (var i = 0; i < 5; i++)
            () {
              final p = ((t * 1.4 + i / 5) % 1.0);
              return at(s * (.2 + .15 * i), s * (.3 - .35 * p), ['💜', '💛', '💖', '✨', '💗'][i], s * .1, op: 1 - p);
            }(),
        ];
      case Act.hop:
        return [for (var i = 0; i < 3; i++) at(s * (.25 + i * .22), s * (.1 - .25 * t) + i * 6, ['💜', '✨', '💛'][i], s * .1, op: 1 - t)];
      case Act.stretch:
        return [at(s * .44, s * (.02 - .05 * t), '✨', s * .1, op: 1 - t)];
      case Act.look:
        return [at(t < .45 ? s * .02 : s * .82, s * .22, '?', s * .12, op: .8)];
    }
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
            Transform.translate(offset: Offset(0, (_a.isAnimating && _act == Act.curl) ? 0 : -s * .03 * (t + 1)), child: child),
          ]);
        },
        child: AnimatedBuilder(
          animation: _a,
          builder: (_, child) {
            final t = _a.value;
            if (!_a.isAnimating) return child!;
            return Stack(clipBehavior: Clip.none, alignment: Alignment.center, children: [
              _actBody(child!, t, s),
              ..._overlay(t, s),
            ]);
          },
          child: Image.asset(petAsset(widget.stage, widget.kind), width: s, height: s, fit: BoxFit.contain, filterQuality: FilterQuality.medium),
        ),
      ),
    );
    if (!widget.interactive) return v;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _tap,
      onDoubleTap: () {
        _play(Act.curl);
        _scheduleIdle();
      },
      onLongPress: () {
        _play(Act.pet);
        _scheduleIdle();
      },
      onHorizontalDragEnd: (_) {
        _play(Act.pet);
        _scheduleIdle();
      },
      child: Semantics(label: tr('Dotknij, przytrzymaj albo pogłaszcz zwierzątko'), child: v),
    );
  }
}

/// Full-screen evolution celebration: old stage → flash → new stage.
class EvolutionScreen extends StatefulWidget {
  final int from, to;
  const EvolutionScreen({super.key, required this.from, required this.to});
  @override
  State<EvolutionScreen> createState() => _EvolutionScreenState();
}

/// Rendered evolution films: '<kind>:<from stage>' → asset.
const petEvolutionVideos = {'kot:2': 'assets/vid/evo_kot_2.mp4'};

class _EvolutionScreenState extends State<EvolutionScreen> with SingleTickerProviderStateMixin {
  VideoPlayerController? _v;
  bool _vDone = false;
  late final AnimationController _c = AnimationController(vsync: this, duration: Duration(milliseconds: 3200))
    ..addStatusListener((s) {
      if (s == AnimationStatus.completed) {
        HapticFeedback.heavyImpact();
        Sfx.pet();
        Future.delayed(Duration(milliseconds: 700), () => Sfx.say(tr('Hurra! Patrz na mnie!')));
      }
    });

  @override
  void initState() {
    super.initState();
    Sfx.evolve();
    final src = petEvolutionVideos['${app.petKind}:${widget.from}'];
    if (src == null) {
      _c.forward();
      return;
    }
    final v = VideoPlayerController.asset(src);
    _v = v;
    v.setVolume(0); // muted, so browsers allow autoplay; sound comes from Sfx
    v.initialize().then((_) {
      if (!mounted) return;
      setState(() {});
      v.play();
    }).catchError((_) {
      if (mounted) setState(() => _v = null);
      _c.forward();
    });
    v.addListener(() {
      final val = v.value;
      if (!_vDone && val.isInitialized && val.position >= val.duration - Duration(milliseconds: 120)) {
        _vDone = true;
        Sfx.sparkle();
        _c.forward(from: .55);
        if (mounted) setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _v?.dispose();
    _c.dispose();
    super.dispose();
  }

  Widget _filmWidget() => EvoFilmView(_v!, fallback: petAsset(widget.from));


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
                Text(done ? tr('Przemiana!') : tr('{0} się zmienia…', [app.petName]),
                    textAlign: TextAlign.center, style: baloo(38, color: Colors.white)),
                SizedBox(height: 18),
                _v != null
                    ? _filmWidget()
                    : SizedBox(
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
                SizedBox(height: 14),
                Opacity(
                  opacity: ((t - .7) / .3).clamp(0.0, 1.0).toDouble(),
                  child: Column(children: [
                    Text('${app.petName}: ${petNames[widget.to]}', textAlign: TextAlign.center, style: baloo(32, color: C.coin)),
                    SizedBox(height: 6),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 30),
                      child: Text(
                          widget.to >= 5
                              ? tr('{0} ma teraz kosmiczną formę — tak jak Ty jesteś mistrzynią!', [app.petName])
                              : tr('Rozwiązuj dalej zadania na planetach, a {0} będzie rosnąć!', [app.petName]),
                          textAlign: TextAlign.center,
                          style: nunito(18, color: Colors.white)),
                    ),
                  ]),
                ),
                SizedBox(height: 28),
                Opacity(
                  opacity: done ? 1 : 0,
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 30),
                    child: Btn(tr('Super!'), done ? () => Navigator.of(context).pop() : null, expand: true),
                  ),
                ),
              ]),
              if (flash > 0 && _v == null) Positioned.fill(child: IgnorePointer(child: ColoredBox(color: Colors.white.withValues(alpha: flash)))),
              if (t > .55) Positioned.fill(child: ConfettiBurst(count: 90)),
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
      ..shader = RadialGradient(colors: [Color(0xFFFFE9A6).withValues(alpha: .55), Colors.transparent])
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
            constraints: BoxConstraints(maxWidth: 560),
            child: ListView(padding: EdgeInsets.fromLTRB(18, 12, 18, 30), children: [
              Row(children: [
                CloseBtn(onTap: () => Navigator.of(context).pop()),
                Spacer(),
              ]),
              Center(child: Hero(tag: 'lumi', child: LumiView(stage: st, size: 280, interactive: true))),
              Text(app.petName, textAlign: TextAlign.center, style: baloo(40, color: Colors.white)),
              Text('${mySpecies.type} · ${petNames[st]}',
                  textAlign: TextAlign.center, style: nunito(16, weight: FontWeight.w800, color: C.coin)),
              SizedBox(height: 8),
              Center(
                child: SizedBox(
                  width: 260,
                  child: Btn(tr('Zmień zwierzątko lub imię'), () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => PetPickerScreen())),
                      kind: BtnKind.secondary, expand: true),
                ),
              ),
              SizedBox(height: 6),
              Text(
                  st < 5
                      ? tr('Do następnej przemiany: ukończ {0} {1}', [next - done, plt(next - done, tr('planetę|planety|planet'))])
                      : tr('{0} ma już najwyższą formę!', [app.petName]),
                  textAlign: TextAlign.center,
                  style: nunito(17, weight: FontWeight.w700, color: Colors.white70)),
              SizedBox(height: 10),
              if (st < 5)
                ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(
                    value: ((done - (st == 0 ? 0 : petNext[st - 1])) / (next - (st == 0 ? 0 : petNext[st - 1])))
                        .clamp(0.0, 1.0)
                        .toDouble(),
                    minHeight: 14,
                    backgroundColor: Colors.white.withValues(alpha: .15),
                    valueColor: AlwaysStoppedAnimation(C.gem),
                  ),
                ),
              SizedBox(height: 20),
              Btn(tr('✨ Zobacz całą przemianę'), () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => JourneyScreen())),
                  kind: BtnKind.success, expand: true),
              SizedBox(height: 16),
              Text(tr('Przemiany'), style: baloo(24, color: Colors.white)),
              SizedBox(height: 10),
              GridView.count(
                crossAxisCount: 3,
                shrinkWrap: true,
                physics: NeverScrollableScrollPhysics(),
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: .8,
                children: [
                  for (var i = 0; i < 6; i++)
                    Container(
                      padding: EdgeInsets.all(8),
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
                                  colorFilter: ColorFilter.mode(Color(0xFF0B1326), BlendMode.srcATop),
                                  child: Opacity(opacity: .8, child: Image.asset(petAsset(i))),
                                ),
                        ),
                        Text(i <= st ? petNames[i] : '?',
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: nunito(12, weight: FontWeight.w800, color: Colors.white)),
                        Text(i == 0 ? 'start' : tr('po {0} plan.', [petNext[i - 1]]),
                            style: nunito(11, color: Colors.white60)),
                      ]),
                    ),
                ],
              ),
              SizedBox(height: 20),
              Center(
                child: TextButton(
                  onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => ParentScreen())),
                  child: Text(tr('Dla rodzica'),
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
  late final AnimationController _step = AnimationController(vsync: this, duration: Duration(milliseconds: 1300));
  late final AnimationController _spin = AnimationController(vsync: this, duration: Duration(seconds: 12))..repeat();
  int _from = 0, _to = 0;
  bool _playing = true;
  final int _reached = petStage(app.planetsDone);
  VideoPlayerController? _film; // rendered evolution film for the current step, if any

  @override
  void initState() {
    super.initState();
    _step.addStatusListener((s) {
      if (s == AnimationStatus.completed && _playing && mounted && _film == null) {
        Future.delayed(Duration(milliseconds: 1100), () {
          if (mounted && _playing && !_step.isAnimating) _next();
        });
      }
    });
    Future.delayed(Duration(milliseconds: 700), () {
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
    _film?.dispose();
    _film = null;
    final src = petEvolutionVideos['${app.petKind}:${_from}'];
    if (src != null && i == _from + 1 && i <= _reached) {
      final v = VideoPlayerController.asset(src);
      _film = v;
      _step.value = 1;
      Sfx.evolve();
      v.setVolume(0);
      var ended = false;
      v.addListener(() {
        final val = v.value;
        if (!ended && val.isInitialized && val.position >= val.duration - Duration(milliseconds: 120)) {
          ended = true;
          Sfx.sparkle();
          HapticFeedback.mediumImpact();
          Future.delayed(Duration(milliseconds: 1400), () {
            if (mounted && _playing && _film == v) _next();
          });
        }
      });
      v.initialize().then((_) {
        if (!mounted || _film != v) return;
        setState(() {});
        v.play();
      }).catchError((_) {
        if (mounted && _film == v) {
          setState(() => _film = null);
          _step.forward(from: 0);
        }
      });
      return;
    }
    if (i <= _reached) {
      HapticFeedback.mediumImpact();
      Future.delayed(Duration(milliseconds: 450), Sfx.sparkle);
    }
    _step.forward(from: 0);
  }

  @override
  void dispose() {
    _film?.dispose();
    _step.dispose();
    _spin.dispose();
    super.dispose();
  }

  Widget _creature(int st, double size) {
    final img = LumiView(stage: st, size: size, float: false);
    if (st <= _reached) return img;
    return ColorFiltered(
      colorFilter: ColorFilter.mode(Color(0xFF1B1446), BlendMode.srcATop),
      child: Opacity(opacity: .9, child: img),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sp = mySpecies;
    return Scaffold(
      body: Stack(children: [
        Positioned.fill(child: ThemeParticles(fx: Fx.stars, count: 30, opacity: .7)),
        SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: 560),
              child: Column(children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(16, 10, 16, 0),
                  child: Row(children: [
                    CloseBtn(onTap: () => Navigator.of(context).pop(), label: '‹'),
                    SizedBox(width: 12),
                    Expanded(child: Text(tr('Przemiana: {0}', [app.petName]), maxLines: 1, overflow: TextOverflow.ellipsis, style: baloo(28, color: Colors.white))),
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
                          child: CustomPaint(size: Size(420, 420), painter: _RaysPainter(_spin.value * 2 * pi)),
                        ),
                        Container(
                          width: 300,
                          height: 300,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: RadialGradient(colors: [sp.color.withValues(alpha: .35 + .4 * shrink), sp.color.withValues(alpha: 0)]),
                          ),
                        ),
                        if (_film != null)
                          EvoFilmView(_film!, fallback: petAsset(_from))
                        else if (!showNew)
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
                                      ? tr('Start przygody')
                                      : lit
                                          ? tr('Po {0} {1}', [petNext[_to - 1], plt(petNext[_to - 1], 'planecie|planetach|planetach')])
                                          : tr('Ukończ {0} {1}, żeby to zobaczyć', [petNext[_to - 1], plt(petNext[_to - 1], tr('planetę|planety|planet'))]),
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
                  padding: EdgeInsets.symmetric(horizontal: 12),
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
                                duration: Duration(milliseconds: 250),
                                width: i == _to ? 64 : 52,
                                height: i == _to ? 64 : 52,
                                padding: EdgeInsets.all(3),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Color(0xFF1B1446),
                                  border: Border.all(color: i == _to ? C.coin : (i <= _reached ? sp.color : Colors.white24), width: 3),
                                  boxShadow: i == _to ? [BoxShadow(color: C.coin.withValues(alpha: .6), blurRadius: 12)] : null,
                                ),
                                child: ClipOval(child: i <= _reached ? Image.asset(petAsset(i)) : Center(child: Text('🔒', style: TextStyle(fontSize: 18)))),
                              ),
                              SizedBox(height: 2),
                              Text('${i + 1}', style: nunito(12, weight: FontWeight.w900, color: i == _to ? C.coin : Colors.white60)),
                            ]),
                          ),
                      ]),
                    ]),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(24, 4, 24, 18),
                  child: Btn(_playing ? tr('Pauza') : tr('Odtwórz od początku ▶'), () {
                    if (_playing) {
                      setState(() => _playing = false);
                    } else {
                      setState(() {
                        _playing = true;
                        _from = 0;
                        _to = 0;
                      });
                      _step.value = 1;
                      Future.delayed(Duration(milliseconds: 500), () {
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

/// A rendered evolution film in a glowing rounded frame.
class EvoFilmView extends StatelessWidget {
  final VideoPlayerController v;
  final String fallback;
  final double size;
  const EvoFilmView(this.v, {super.key, required this.fallback, this.size = 320});
  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
        valueListenable: v,
        builder: (_, val, __) => Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(size * .15),
            border: Border.all(color: C.coin.withValues(alpha: .8), width: 3),
            boxShadow: [BoxShadow(color: C.gem.withValues(alpha: .7), blurRadius: 40, spreadRadius: 4)],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(size * .15 - 3),
            child: val.isInitialized
                ? FittedBox(fit: BoxFit.cover, child: SizedBox(width: val.size.width, height: val.size.height, child: VideoPlayer(v)))
                : Image.asset(fallback, fit: BoxFit.contain),
          ),
        ),
      );
}
