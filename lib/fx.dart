import 'dart:math';
import 'i18n.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'life.dart';
import 'sound.dart';
import 'theme.dart';
import 'widgets.dart';
import 'world.dart';

// ============================================================================
// Theme effects: ambient particles, one-shot bursts, warp transition,
// unlock scene. Motion personality: Playful (ease-out-back, 10–20% overshoot).
// ============================================================================

/// Particle style for a planet.
enum Fx { stars, leaves, butterflies, bubbles, snow, bats, xmas, spring, gold }

Fx fxFor(int planetId) => switch (planetId) {
      11 => Fx.leaves,
      12 => Fx.butterflies,
      13 || 19 => Fx.bubbles,
      14 => Fx.snow,
      15 => Fx.bats,
      16 => Fx.xmas,
      17 => Fx.spring,
      18 => Fx.gold,
      _ => Fx.stars,
    };

List<String> _glyphs(Fx f) => switch (f) {
      Fx.leaves => ['🍃', '🍂', '🌿'],
      Fx.butterflies => ['🦋', '🌼', '🐝'],
      Fx.bubbles => ['○'],
      Fx.snow => ['❄', '✦'],
      Fx.bats => ['🦇', '✦'],
      Fx.xmas => ['❄', '⭐', '✦'],
      Fx.spring => ['🌸', '🌷', '🥚'],
      Fx.gold => ['✦', '👑', '✧'],
      Fx.stars => ['✦', '✧'],
    };

/// Falling (or rising for bubbles/stars) motion of ambient particles.
int _dir(Fx f) => (f == Fx.bubbles || f == Fx.stars || f == Fx.gold) ? -1 : 1;

Color _tint(Fx f) => switch (f) {
      Fx.bubbles => Color(0xFFBFEFFF),
      Fx.snow || Fx.xmas => Colors.white,
      Fx.bats => Color(0xFFD9B8FF),
      Fx.gold || Fx.stars => Color(0xFFFFE07A),
      _ => Colors.white,
    };

final Map<String, TextPainter> _tpCache = {};
TextPainter _tp(String g, double size, Color c) {
  final k = '${g}|${size.round()}|${c.toARGB32()}';
  return _tpCache.putIfAbsent(
      k,
      () => TextPainter(
            text: TextSpan(text: g, style: TextStyle(fontSize: size, color: c, height: 1)),
            textDirection: TextDirection.ltr,
          )..layout());
}

class _P {
  final double x, speed, size, phase, sway;
  final String g;
  _P(this.x, this.speed, this.size, this.phase, this.sway, this.g);
}

/// Endless soft particles over a region (planet screen, lesson, unlock scene).
class ThemeParticles extends StatefulWidget {
  final Fx fx;
  final int count;
  final double opacity;
  const ThemeParticles({super.key, required this.fx, this.count = 22, this.opacity = .85});
  @override
  State<ThemeParticles> createState() => _ThemeParticlesState();
}

class _ThemeParticlesState extends State<ThemeParticles> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: Duration(seconds: 14))..repeat();
  late List<_P> _ps = _make();

  List<_P> _make() {
    final r = Random(widget.fx.index * 31 + 7);
    final g = _glyphs(widget.fx);
    return [
      for (var i = 0; i < widget.count; i++)
        _P(r.nextDouble(), .5 + r.nextDouble(), 12 + r.nextDouble() * 14, r.nextDouble(), 10 + r.nextDouble() * 26, g[r.nextInt(g.length)])
    ];
  }

  @override
  void didUpdateWidget(ThemeParticles old) {
    super.didUpdateWidget(old);
    if (old.fx != widget.fx || old.count != widget.count) _ps = _make();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: RepaintBoundary(
          child: AnimatedBuilder(
            animation: _c,
            builder: (_, __) => CustomPaint(painter: _AmbientPainter(_ps, _c.value, widget.fx, widget.opacity), size: Size.infinite),
          ),
        ),
      );
}

class _AmbientPainter extends CustomPainter {
  final List<_P> ps;
  final double t, op;
  final Fx fx;
  _AmbientPainter(this.ps, this.t, this.fx, this.op);
  @override
  void paint(Canvas c, Size s) {
    final dir = _dir(fx);
    for (final p in ps) {
      final prog = (t * p.speed * 2 + p.phase) % 1.0;
      final y = dir > 0 ? -30 + prog * (s.height + 60) : s.height + 30 - prog * (s.height + 60);
      final x = p.x * s.width + sin((prog * 4 + p.phase) * pi) * p.sway;
      // fade in at the start, out at the end
      final a = (min(prog, 1 - prog) * 6).clamp(0.0, 1.0) * op;
      if (fx == Fx.bubbles) {
        final r = p.size * .45;
        c.drawCircle(Offset(x, y), r, Paint()..color = Color(0x33BFEFFF).withValues(alpha: .25 * a));
        c.drawCircle(Offset(x, y), r, Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4
          ..color = Colors.white.withValues(alpha: .7 * a));
        c.drawCircle(Offset(x - r * .35, y - r * .35), r * .22, Paint()..color = Colors.white.withValues(alpha: .8 * a));
        continue;
      }
      final tp = _tp(p.g, p.size, _tint(fx));
      c.save();
      c.translate(x, y);
      c.rotate(sin((prog * 3 + p.phase) * pi) * (fx == Fx.leaves || fx == Fx.spring ? .9 : .25));
      c.saveLayer(null, Paint()..color = Colors.white.withValues(alpha: a));
      tp.paint(c, Offset(-tp.width / 2, -tp.height / 2));
      c.restore();
      c.restore();
    }
  }

  @override
  bool shouldRepaint(_AmbientPainter o) => o.t != t;
}

/// One-shot radial burst of themed particles. [t] runs 0 → 1.
class BurstPainter extends CustomPainter {
  final double t;
  final Fx fx;
  final int count;
  final int seed;
  BurstPainter(this.t, this.fx, {this.count = 14, this.seed = 1});
  @override
  void paint(Canvas c, Size s) {
    if (t <= 0 || t >= 1) return;
    final r = Random(seed);
    final g = _glyphs(fx);
    final ctr = s.center(Offset.zero);
    final e = Curves.easeOutCubic.transform(t);
    final a = (1 - t).clamp(0.0, 1.0);
    for (var i = 0; i < count; i++) {
      final ang = i / count * 2 * pi + r.nextDouble() * .4;
      final dist = s.shortestSide * (.35 + r.nextDouble() * .35) * e;
      final p = ctr + Offset(cos(ang), sin(ang)) * dist + Offset(0, 30 * t * t * _dir(fx).toDouble());
      if (fx == Fx.bubbles) {
        c.drawCircle(p, 5 + r.nextDouble() * 6, Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = Colors.white.withValues(alpha: a));
        continue;
      }
      final tp = _tp(g[i % g.length], 14 + r.nextDouble() * 10, _tint(fx));
      c.saveLayer(null, Paint()..color = Colors.white.withValues(alpha: a));
      tp.paint(c, p - Offset(tp.width / 2, tp.height / 2));
      c.restore();
    }
    // soft ring
    c.drawCircle(ctr, s.shortestSide * .5 * e, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3 * (1 - t)
      ..color = _tint(fx).withValues(alpha: .5 * a));
  }

  @override
  bool shouldRepaint(BurstPainter o) => o.t != t;
}

// ---------------------------------------------------------------------------
// Warp transition into a planet: circular reveal from the tapped planet with
// star streaks rushing outward (hyperspace).  ~750 ms in, 400 ms out.
// ---------------------------------------------------------------------------
class WarpRoute<T> extends PageRouteBuilder<T> {
  WarpRoute({required Widget page, required Offset origin, required Color glow})
      : super(
          transitionDuration: Duration(milliseconds: 780),
          reverseTransitionDuration: Duration(milliseconds: 420),
          pageBuilder: (_, __, ___) => page,
          transitionsBuilder: (context, a, _, child) {
            final size = MediaQuery.sizeOf(context);
            final maxR = sqrt(size.width * size.width + size.height * size.height);
            final reveal = CurvedAnimation(parent: a, curve: Interval(.25, 1, curve: Curves.easeInOutCubic));
            return AnimatedBuilder(
              animation: a,
              builder: (_, __) => Stack(children: [
                ClipPath(
                  clipper: _CircleClip(origin, maxR * reveal.value),
                  child: Transform.scale(scale: 1.15 - .15 * reveal.value, alignment: Alignment(origin.dx / size.width * 2 - 1, origin.dy / size.height * 2 - 1), child: child),
                ),
                if (a.value < 1)
                  IgnorePointer(
                    child: CustomPaint(size: size, painter: _WarpPainter(origin, a.value, glow)),
                  ),
              ]),
            );
          },
        );
}

class _CircleClip extends CustomClipper<Path> {
  final Offset o;
  final double r;
  _CircleClip(this.o, this.r);
  @override
  Path getClip(Size s) => Path()..addOval(Rect.fromCircle(center: o, radius: max(r, .01)));
  @override
  bool shouldReclip(_CircleClip old) => old.r != r || old.o != o;
}

class _WarpPainter extends CustomPainter {
  final Offset o;
  final double t;
  final Color glow;
  _WarpPainter(this.o, this.t, this.glow);
  @override
  void paint(Canvas c, Size s) {
    final r = Random(5);
    final a = t < .7 ? 1.0 : (1 - (t - .7) / .3);
    final maxD = s.longestSide;
    for (var i = 0; i < 70; i++) {
      final ang = r.nextDouble() * 2 * pi;
      final start = r.nextDouble() * .3;
      final p = Curves.easeIn.transform(((t - start) / (1 - start)).clamp(0.0, 1.0));
      if (p <= 0) continue;
      final d1 = maxD * p * (.6 + r.nextDouble() * .6);
      final d0 = d1 * (.55 - .3 * p);
      final dir = Offset(cos(ang), sin(ang));
      c.drawLine(o + dir * d0, o + dir * d1, Paint()
        ..strokeWidth = 1.5 + r.nextDouble() * 2.5
        ..strokeCap = StrokeCap.round
        ..color = (i.isEven ? Colors.white : glow).withValues(alpha: .85 * a));
    }
    // flash at the core
    final f = t < .35 ? t / .35 : max(0.0, 1 - (t - .35) / .3);
    c.drawCircle(o, 40 + 160 * t, Paint()
      ..shader = RadialGradient(colors: [Colors.white.withValues(alpha: .9 * f), glow.withValues(alpha: .4 * f), glow.withValues(alpha: 0)])
          .createShader(Rect.fromCircle(center: o, radius: 40 + 160 * t)));
  }

  @override
  bool shouldRepaint(_WarpPainter old) => old.t != t;
}

// ---------------------------------------------------------------------------
// Unlock scene for a theme planet: dim → rays build (anticipation) → planet
// flies in with spin and ease-out-back → name stamps in → themed particles.
// ---------------------------------------------------------------------------
class UnlockScene extends StatefulWidget {
  final Planet planet;
  final VoidCallback onGo;
  const UnlockScene({super.key, required this.planet, required this.onGo});
  @override
  State<UnlockScene> createState() => _UnlockSceneState();
}

class _UnlockSceneState extends State<UnlockScene> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: Duration(milliseconds: 2600))..forward();

  @override
  void initState() {
    super.initState();
    Sfx.unlock();
    Future.delayed(Duration(milliseconds: 900), () => HapticFeedback.heavyImpact());
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.planet;
    final fx = fxFor(p.id);
    return Material(
      color: Colors.transparent,
      child: AnimatedBuilder(
        animation: _c,
        builder: (_, __) {
          final t = _c.value;
          final dim = (t / .2).clamp(0.0, 1.0);
          final fly = Curves.easeOutBack.transform(((t - .25) / .4).clamp(0.0, 1.0));
          final txt = Curves.easeOutBack.transform(((t - .6) / .25).clamp(0.0, 1.0));
          final btn = ((t - .8) / .2).clamp(0.0, 1.0);
          return Stack(alignment: Alignment.center, children: [
            Positioned.fill(child: ColoredBox(color: Color(0xFF050A1C).withValues(alpha: .86 * dim))),
            Positioned.fill(
              child: Opacity(
                opacity: (t / .35).clamp(0.0, 1.0) * .8,
                child: CustomPaint(painter: _Rays(t * 2.2, p.glow)),
              ),
            ),
            if (t > .5) Positioned.fill(child: Opacity(opacity: ((t - .5) / .3).clamp(0.0, 1.0), child: ThemeParticles(fx: fx, count: 30))),
            Column(mainAxisSize: MainAxisSize.min, children: [
              Opacity(
                opacity: txt,
                child: Text(tr('Nowa planeta!'), style: baloo(26, color: C.coin)),
              ),
              SizedBox(height: 6),
              SizedBox(
                width: 280,
                height: 280,
                child: Stack(alignment: Alignment.center, children: [
                  Container(
                    width: 280,
                    height: 280,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(colors: [p.glow.withValues(alpha: .6 * fly), p.glow.withValues(alpha: 0)]),
                    ),
                  ),
                  Transform.translate(
                    offset: Offset(0, 260 * (1 - fly)),
                    child: Transform.rotate(
                      angle: (1 - fly) * -1.2,
                      child: Transform.scale(
                        scale: .2 + .8 * fly,
                        child: OverflowBox(
                          maxWidth: 345,
                          maxHeight: 345,
                          child: PlanetLife(
                            planetId: p.id,
                            size: 230,
                            delay: Duration(milliseconds: 1500),
                            child: Image.asset(p.asset, width: 230, height: 230, filterQuality: FilterQuality.medium),
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (t > .62)
                    Positioned.fill(child: CustomPaint(painter: BurstPainter(((t - .62) / .38).clamp(0.0, 1.0), fx, count: 18, seed: p.id))),
                ]),
              ),
              Transform.scale(
                scale: .6 + .4 * txt,
                child: Opacity(
                  opacity: txt.clamp(0.0, 1.0),
                  child: Text(p.name, textAlign: TextAlign.center, style: baloo(38, color: Colors.white)),
                ),
              ),
              SizedBox(height: 4),
              Opacity(
                opacity: txt.clamp(0.0, 1.0),
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 34),
                  child: Text(p.about, textAlign: TextAlign.center, style: nunito(16, color: Colors.white70)),
                ),
              ),
              SizedBox(height: 22),
              Opacity(
                opacity: btn,
                child: IgnorePointer(
                  ignoring: t < .9,
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 40),
                    child: Column(children: [
                      Btn(tr('Leć tam! 🚀'), widget.onGo, kind: BtnKind.success, expand: true),
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: Text(tr('Później'), style: nunito(16, weight: FontWeight.w800, color: Colors.white70)),
                      ),
                    ]),
                  ),
                ),
              ),
            ]),
          ]);
        },
      ),
    );
  }
}

class _Rays extends CustomPainter {
  final double a;
  final Color glow;
  _Rays(this.a, this.glow);
  @override
  void paint(Canvas c, Size s) {
    final o = Offset(s.width / 2, s.height * .42);
    final r = s.longestSide;
    final p = Paint()
      ..shader = RadialGradient(colors: [glow.withValues(alpha: .5), Colors.transparent]).createShader(Rect.fromCircle(center: o, radius: r * .6));
    for (var i = 0; i < 16; i++) {
      final a0 = a + i * 2 * pi / 16;
      c.drawPath(
          Path()
            ..moveTo(o.dx, o.dy)
            ..lineTo(o.dx + r * cos(a0 - .08), o.dy + r * sin(a0 - .08))
            ..lineTo(o.dx + r * cos(a0 + .08), o.dy + r * sin(a0 + .08))
            ..close(),
          p);
    }
  }

  @override
  bool shouldRepaint(_Rays o) => o.a != a;
}
