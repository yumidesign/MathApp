import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'sound.dart';

// ---------------------------------------------------------------------------
// "Planet comes alive": plants, trees, mushrooms, crystals… sprout from the
// planet's surface one after another (stem grows, crown pops with a bounce,
// flowers open), then keep swaying. Items near the horizon grow from behind
// the planet (painted under the image) for a 3D depth effect.
// ---------------------------------------------------------------------------

class _Item {
  final String kind;
  final double ang; // radians on the planet rim, -pi/2 = top
  final double size; // relative height
  final double start; // 0..1 start time within the growth phase
  final Color color;
  final bool back; // grows behind the horizon
  final double phase;
  _Item(this.kind, this.ang, this.size, this.start, this.color, this.back, this.phase);
}

List<(String, int, List<Color>)> _mix(int id) => switch (id) {
      11 => [
          ('fir', 5, [Color(0xFF2E9E5B)]),
          ('oak', 3, [Color(0xFF5CC25A)]),
          ('mushroom', 3, [Color(0xFFE8463C)]),
          ('grass', 4, [Color(0xFF6BD36B)]),
        ],
      12 => [
          ('flower', 7, [Color(0xFFE8343C), Colors.white, Color(0xFFFFC928), Color(0xFFB06CFF)]),
          ('tulip', 3, [Color(0xFFFF5A8A), Color(0xFFFF8A3D)]),
          ('grass', 5, [Color(0xFF6BD36B)]),
        ],
      13 => [
          ('seaweed', 6, [Color(0xFF2BB673), Color(0xFF1E9E8C)]),
          ('coral', 4, [Color(0xFFFF7A9C), Color(0xFFFFA94D)]),
          ('crystal', 2, [Color(0xFFFFB13B)]), // amber
        ],
      14 => [
          ('snowfir', 6, [Color(0xFF2E8A6B)]),
          ('crystal', 4, [Color(0xFF9EE6FF)]),
        ],
      15 => [
          ('pumpkin', 4, [Color(0xFFFF8A1F)]),
          ('oak', 2, [Color(0xFF7A4FB8)]),
          ('mushroom', 3, [Color(0xFF9B5CFF)]),
        ],
      16 => [
          ('xmasfir', 4, [Color(0xFF2E9E5B)]),
          ('gift', 4, [Color(0xFFE8343C), Color(0xFF7C5CFF), Color(0xFF2AA7F5)]),
        ],
      17 => [
          ('tulip', 4, [Color(0xFFFF5A8A), Color(0xFFFFC928), Color(0xFFB06CFF)]),
          ('egg', 4, [Color(0xFF8FD3FF), Color(0xFFFFB3D1), Color(0xFFFFE27A), Color(0xFFB9F2A1)]),
          ('flower', 3, [Colors.white]),
        ],
      18 => [
          ('tower', 2, [Color(0xFFC0603A)]),
          ('oak', 4, [Color(0xFF4DB35A)]),
          ('flower', 3, [Color(0xFFE8343C)]),
        ],
      19 => [
          ('crystal', 6, [Color(0xFF5CE1E6), Color(0xFFB06CFF)]),
          ('grass', 3, [Color(0xFF6BD36B)]),
        ],
      _ => [
          ('crystal', 5, [Color(0xFFB06CFF), Color(0xFF5CE1E6)]),
        ],
    };

List<_Item> _items(int id) {
  final r = Random(id * 97 + 3);
  final list = <_Item>[];
  for (final (kind, n, colors) in _mix(id)) {
    for (var i = 0; i < n; i++) {
      list.add(_Item(kind, 0, 0, 0, colors[r.nextInt(colors.length)], false, r.nextDouble() * 6));
    }
  }
  list.shuffle(r);
  // spread over the upper rim, alternate front/back rows
  final n = list.length;
  return [
    for (var i = 0; i < n; i++)
      () {
        final it = list[i];
        final base = -pi / 2 + (i / (n - 1) - .5) * pi * 1.25 + (r.nextDouble() - .5) * .18;
        final back = i.isOdd && (base + pi / 2).abs() < 1.1;
        final big = switch (it.kind) { 'fir' || 'snowfir' || 'xmasfir' || 'oak' || 'tower' => 1.0, 'grass' => .45, _ => .62 };
        return _Item(it.kind, base, big * (.85 + r.nextDouble() * .35) * (back ? .8 : 1), (i / n) * .7, it.color, back, it.phase);
      }(),
  ];
}

/// Planet picture that comes alive with growing plants. Growth plays once
/// after [delay]; afterwards everything keeps gently swaying.
class PlanetLife extends StatefulWidget {
  final int planetId;
  final double size;
  final Widget child; // the planet image
  final Duration delay;
  final bool sound;
  const PlanetLife({super.key, required this.planetId, required this.size, required this.child, this.delay = Duration.zero, this.sound = true});
  @override
  State<PlanetLife> createState() => _PlanetLifeState();
}

class _PlanetLifeState extends State<PlanetLife> with TickerProviderStateMixin {
  late final AnimationController _grow = AnimationController(vsync: this, duration: Duration(milliseconds: 3400));
  late final AnimationController _idle = AnimationController(vsync: this, duration: Duration(seconds: 6))..repeat();
  late final List<_Item> _its = _items(widget.planetId);
  int _popped = 0;

  @override
  void initState() {
    super.initState();
    _grow.addListener(_cues);
    Future.delayed(widget.delay, () {
      if (mounted) _grow.forward();
    });
  }

  void _cues() {
    if (!widget.sound) return;
    // a soft pop + tick for every second item as its crown appears
    while (_popped < _its.length && _grow.value >= _its[_popped].start + .12) {
      if (_popped.isEven) {
        Sfx.pop();
        HapticFeedback.selectionClick();
      }
      _popped++;
      if (_popped == _its.length) Future.delayed(Duration(milliseconds: 300), Sfx.sparkle);
    }
  }

  @override
  void dispose() {
    _grow.dispose();
    _idle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.size;
    // drawing area is larger than the planet so trees can stick out
    final box = s * 1.5;
    return SizedBox(
      width: box,
      height: box,
      child: AnimatedBuilder(
        animation: Listenable.merge([_grow, _idle]),
        builder: (_, child) {
          final g = _grow.value;
          final punch = 1 + .05 * sin(min(1.0, g * 1.3) * pi);
          return Transform.scale(
            scale: punch,
            child: Stack(alignment: Alignment.center, children: [
              // glow that brightens as life appears
              Container(
                width: s * 1.25,
                height: s * 1.25,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(colors: [Color(0xFFFFF3B0).withValues(alpha: .35 * g), Colors.transparent]),
                ),
              ),
              CustomPaint(size: Size(box, box), painter: _LifePainter(_its, g, _idle.value, s, back: true)),
              child!,
              CustomPaint(size: Size(box, box), painter: _LifePainter(_its, g, _idle.value, s, back: false)),
            ]),
          );
        },
        child: SizedBox(width: s, height: s, child: widget.child),
      ),
    );
  }
}

class _LifePainter extends CustomPainter {
  final List<_Item> items;
  final double g, idle, planet;
  final bool back;
  _LifePainter(this.items, this.g, this.idle, this.planet, {required this.back});

  @override
  void paint(Canvas c, Size sz) {
    final ctr = Offset(sz.width / 2, sz.height / 2);
    final R = planet * .43; // visible radius of the planet art
    for (final it in items) {
      if (it.back != back) continue;
      final t = ((g - it.start) / .3).clamp(0.0, 1.0);
      if (t <= 0) continue;
      final rr = R - (back ? R * .1 : R * .02);
      final base = ctr + Offset(cos(it.ang), sin(it.ang)) * rr;
      final h = planet * .2 * it.size;
      final sway = sin(idle * 2 * pi + it.phase) * .05 * t;
      c.save();
      c.translate(base.dx, base.dy);
      c.rotate(it.ang + pi / 2 + sway);
      if (back) {
        // behind the horizon: slightly darker
        c.saveLayer(null, Paint()..colorFilter = ColorFilter.mode(Colors.black.withValues(alpha: .18), BlendMode.srcATop));
      }
      _draw(c, it, t, h);
      if (back) c.restore();
      c.restore();
    }
  }

  // easing helpers: stem grows first, crown bounces in afterwards
  double _stem(double t) => Curves.easeOutCubic.transform((t / .55).clamp(0.0, 1.0));
  double _pop(double t) => t < .35 ? 0 : Curves.elasticOut.transform(((t - .35) / .65).clamp(0.0, 1.0));

  void _shadow(Canvas c, double w) {
    c.drawOval(Rect.fromCenter(center: Offset(0, 1), width: w, height: w * .28), Paint()
      ..color = Colors.black.withValues(alpha: .25)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, 2));
  }

  Paint _grad(Rect r, Color c, {double light = .35, double dark = .3}) => Paint()
    ..shader = RadialGradient(
      center: Alignment(-.45, -.55),
      radius: 1.1,
      colors: [Color.lerp(c, Colors.white, light)!, c, Color.lerp(c, Colors.black, dark)!],
      stops: [0, .55, 1],
    ).createShader(r);

  void _draw(Canvas c, _Item it, double t, double h) {
    final st = _stem(t), pop = _pop(t);
    switch (it.kind) {
      case 'fir':
      case 'snowfir':
      case 'xmasfir':
        _shadow(c, h * .5);
        c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(-h * .05, -h * .25 * st, h * .1, h * .25 * st), Radius.circular(2)),
            Paint()..color = Color(0xFF7A4A2A));
        for (var k = 0; k < 3; k++) {
          final lt = _pop(((t - k * .08) / (1 - k * .08)).clamp(0.0, 1.0));
          if (lt <= 0) continue;
          final y0 = -h * (.2 + k * .25);
          final w = h * (.62 - k * .15) * lt;
          final top = y0 - h * .42 * lt;
          final path = Path()
            ..moveTo(-w / 2, y0)
            ..quadraticBezierTo(0, y0 + h * .06, w / 2, y0)
            ..lineTo(0, top)
            ..close();
          c.drawPath(path, _grad(Rect.fromLTRB(-w / 2, top, w / 2, y0), it.color));
          if (it.kind == 'snowfir') {
            c.drawPath(
                Path()
                  ..moveTo(-w * .22, top + (y0 - top) * .45)
                  ..lineTo(0, top)
                  ..lineTo(w * .22, top + (y0 - top) * .45)
                  ..quadraticBezierTo(0, top + (y0 - top) * .55, -w * .22, top + (y0 - top) * .45),
                Paint()..color = Colors.white);
          }
          if (it.kind == 'xmasfir' && lt > .8) {
            for (var b = 0; b < 3; b++) {
              final bx = (b - 1) * w * .28, by = y0 - h * .06;
              final on = sin(idle * 2 * pi * 3 + b * 2 + k) > 0;
              c.drawCircle(Offset(bx, by), h * .035, Paint()..color = [Color(0xFFFFD54F), Color(0xFFFF5A5A), Color(0xFF7FD4FF)][(b + k) % 3]);
              if (on) {
                c.drawCircle(Offset(bx, by), h * .07, Paint()
                  ..color = Color(0x88FFF3B0)
                  ..maskFilter = MaskFilter.blur(BlurStyle.normal, 4));
              }
            }
          }
        }
        if (it.kind == 'xmasfir' && pop > .9) {
          _star(c, Offset(0, -h * 1.05), h * .1, Color(0xFFFFD54F));
        }
      case 'oak':
        _shadow(c, h * .5);
        c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(-h * .06, -h * .5 * st, h * .12, h * .5 * st), Radius.circular(3)),
            Paint()..color = Color(0xFF8A5530));
        if (pop > 0) {
          for (final (dx, dy, rr) in [(-.2, -.55, .26), (.2, -.58, .25), (0, -.8, .3), (0, -.55, .24)]) {
            final o = Offset(h * dx, h * dy);
            final rad = h * rr * pop;
            c.drawCircle(o, rad, _grad(Rect.fromCircle(center: o, radius: rad), it.color));
          }
          // fruit / blossom dots
          if (pop > .8) {
            for (var k = 0; k < 4; k++) {
              c.drawCircle(Offset(h * (-.22 + k * .15), h * (-.62 - (k % 2) * .18)), h * .03,
                  Paint()..color = it.color.computeLuminance() < .2 ? Color(0xFFFFB13B) : Color(0xFFFF6B6B));
            }
          }
        }
      case 'mushroom':
        _shadow(c, h * .5);
        c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(-h * .09, -h * .45 * st, h * .18, h * .45 * st), Radius.circular(h * .08)),
            Paint()..color = Color(0xFFFFF4E0));
        if (pop > 0) {
          final cap = Rect.fromCenter(center: Offset(0, -h * .45), width: h * .6 * pop, height: h * .5 * pop);
          c.drawArc(cap, pi, pi, true, _grad(cap, it.color));
          for (var k = 0; k < 3; k++) {
            c.drawCircle(Offset(h * (-.15 + k * .15) * pop, -h * (.55 + (k % 2) * .06)), h * .045 * pop, Paint()..color = Colors.white);
          }
        }
      case 'flower':
        _stemLine(c, h, st);
        if (pop > 0) {
          final o = Offset(h * .04, -h);
          for (var k = 0; k < 6; k++) {
            final a = k * pi / 3 + idle * .5;
            final p = o + Offset(cos(a), sin(a)) * h * .13 * pop;
            c.drawCircle(p, h * .1 * pop, _grad(Rect.fromCircle(center: p, radius: h * .1), it.color, light: .45, dark: .15));
          }
          c.drawCircle(o, h * .08 * pop, Paint()..color = it.color == Color(0xFFE8343C) ? Color(0xFF2B1B14) : Color(0xFFFFC928));
        }
      case 'tulip':
        _stemLine(c, h, st);
        if (pop > 0) {
          final o = Offset(h * .04, -h);
          final w = h * .3 * pop;
          final path = Path()
            ..moveTo(o.dx - w / 2, o.dy - w * .7)
            ..lineTo(o.dx - w * .25, o.dy - w * .35)
            ..lineTo(o.dx, o.dy - w * .8)
            ..lineTo(o.dx + w * .25, o.dy - w * .35)
            ..lineTo(o.dx + w / 2, o.dy - w * .7)
            ..quadraticBezierTo(o.dx + w * .55, o.dy + w * .3, o.dx, o.dy + w * .25)
            ..quadraticBezierTo(o.dx - w * .55, o.dy + w * .3, o.dx - w / 2, o.dy - w * .7);
          c.drawPath(path, _grad(Rect.fromCircle(center: o, radius: w), it.color));
        }
      case 'grass':
        for (var k = -2; k <= 2; k++) {
          final tip = Offset(k * h * .12 + sin(idle * 2 * pi + k) * h * .05, -h * (.7 + (k.abs() == 1 ? .2 : 0)) * st);
          c.drawPath(
              Path()
                ..moveTo(k * h * .05 - h * .04, 0)
                ..quadraticBezierTo(k * h * .06, tip.dy * .5, tip.dx, tip.dy)
                ..quadraticBezierTo(k * h * .06 + h * .02, tip.dy * .5, k * h * .05 + h * .04, 0)
                ..close(),
              Paint()..color = Color.lerp(it.color, Colors.black, (k.abs()) * .08)!);
        }
      case 'seaweed':
        final p = Path()..moveTo(0, 0);
        for (var k = 1; k <= 8; k++) {
          final y = -h * 1.1 * st * k / 8;
          p.lineTo(sin(k * .9 + idle * 2 * pi + it.phase) * h * .1 * k / 8, y);
        }
        c.drawPath(p, Paint()
          ..color = it.color
          ..style = PaintingStyle.stroke
          ..strokeWidth = h * .1
          ..strokeCap = StrokeCap.round);
        if (pop > .5) {
          final b = (idle * 3 + it.phase) % 1.0;
          c.drawCircle(Offset(h * .1, -h * (1.1 + b * .6)), h * .04 * (1 - b), Paint()..color = Colors.white70);
        }
      case 'coral':
        final paint = Paint()
          ..color = it.color
          ..style = PaintingStyle.stroke
          ..strokeWidth = h * .09
          ..strokeCap = StrokeCap.round;
        void branch(Offset a, double ang, double len, int depth) {
          final b = a + Offset(sin(ang), -cos(ang)) * len * st;
          c.drawLine(a, b, paint);
          if (depth > 0 && pop > 0) {
            branch(b, ang - .5, len * .65 * pop, depth - 1);
            branch(b, ang + .5, len * .65 * pop, depth - 1);
          }
        }
        branch(Offset.zero, 0, h * .4, 2);
      case 'crystal':
        _shadow(c, h * .5);
        for (final (dx, hh, ww, a) in [(0.0, .9, .22, 0.0), (-.16, .6, .16, -.3), (.17, .55, .15, .32)]) {
          c.save();
          c.translate(h * dx, 0);
          c.rotate(a);
          final top = -h * hh * pop;
          final w = h * ww;
          final path = Path()
            ..moveTo(-w / 2, 0)
            ..lineTo(-w / 2, top + w * .5)
            ..lineTo(0, top)
            ..lineTo(w / 2, top + w * .5)
            ..lineTo(w / 2, 0)
            ..close();
          c.drawPath(path, Paint()
            ..shader = LinearGradient(colors: [Color.lerp(it.color, Colors.white, .6)!, it.color, Color.lerp(it.color, Colors.black, .25)!])
                .createShader(Rect.fromLTRB(-w / 2, top, w / 2, 0)));
          c.drawLine(Offset(0, top), Offset(0, 0), Paint()
            ..color = Colors.white.withValues(alpha: .5)
            ..strokeWidth = 1);
          c.restore();
        }
        if (pop > .9) {
          final tw = (sin(idle * 2 * pi * 2 + it.phase) + 1) / 2;
          _star(c, Offset(h * .05, -h * .95), h * .08 * tw, Colors.white);
        }
      case 'pumpkin':
        _shadow(c, h * .6);
        if (pop > 0) {
          final w = h * .62 * pop, hh = h * .45 * pop;
          for (final dx in [-.28, .28, 0.0]) {
            final r = Rect.fromCenter(center: Offset(w * dx, -hh / 2), width: w * .62, height: hh);
            c.drawOval(r, _grad(r, it.color));
          }
          c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(-h * .03, -hh - h * .1, h * .06, h * .12), Radius.circular(2)),
              Paint()..color = Color(0xFF3E7A2A));
          final glow = (sin(idle * 2 * pi * 2 + it.phase) + 1) / 2;
          final face = Paint()..color = Color.lerp(Color(0xFFFFE27A), Color(0xFFFFB13B), glow)!;
          c.drawPath(
              Path()
                ..moveTo(-w * .2, -hh * .62)
                ..lineTo(-w * .1, -hh * .62)
                ..lineTo(-w * .15, -hh * .78)
                ..close(),
              face);
          c.drawPath(
              Path()
                ..moveTo(w * .1, -hh * .62)
                ..lineTo(w * .2, -hh * .62)
                ..lineTo(w * .15, -hh * .78)
                ..close(),
              face);
          c.drawArc(Rect.fromCenter(center: Offset(0, -hh * .45), width: w * .4, height: hh * .3), 0, pi, true, face);
        }
      case 'gift':
        _shadow(c, h * .5);
        if (pop > 0) {
          final w = h * .45 * pop;
          final r = Rect.fromLTWH(-w / 2, -w, w, w);
          c.drawRRect(RRect.fromRectAndRadius(r, Radius.circular(4)), _grad(r, it.color));
          final rib = Paint()..color = Color(0xFFFFD54F);
          c.drawRect(Rect.fromLTWH(-w * .08, -w, w * .16, w), rib);
          c.drawRect(Rect.fromLTWH(-w / 2, -w * .58, w, w * .16), rib);
          c.drawCircle(Offset(-w * .14, -w * 1.05), w * .13, rib);
          c.drawCircle(Offset(w * .14, -w * 1.05), w * .13, rib);
        }
      case 'egg':
        _shadow(c, h * .4);
        if (pop > 0) {
          final r = Rect.fromCenter(center: Offset(0, -h * .28 * pop), width: h * .36 * pop, height: h * .5 * pop);
          c.drawOval(r, _grad(r, it.color, light: .5));
          c.save();
          c.clipPath(Path()..addOval(r));
          for (var k = 0; k < 3; k++) {
            final y = r.top + r.height * (.3 + k * .2);
            final zig = Path()..moveTo(r.left, y);
            for (var j = 0; j <= 6; j++) {
              zig.lineTo(r.left + j * r.width / 6, y + (j.isEven ? -3 : 3));
            }
            c.drawPath(zig, Paint()
              ..color = Colors.white.withValues(alpha: .8)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2);
          }
          c.restore();
        }
      case 'tower':
        _shadow(c, h * .6);
        final th = h * 1.0 * st;
        final w = h * .38;
        final r = Rect.fromLTWH(-w / 2, -th, w, th);
        c.drawRect(r, Paint()
          ..shader = LinearGradient(colors: [Color(0xFFE08A5E), it.color, Color(0xFF8A3E22)]).createShader(r));
        for (var k = 0; k < 3; k++) {
          c.drawRect(Rect.fromLTWH(-w / 2 + k * w * .38, -th - h * .08, w * .24, h * .08), Paint()..color = it.color);
        }
        if (th > h * .5) {
          c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(-w * .12, -th * .55, w * .24, h * .2), Radius.circular(w)),
              Paint()..color = Color(0xFF2B1B14));
        }
        if (pop > .5) {
          final fy = -th - h * .08;
          c.drawLine(Offset(0, fy), Offset(0, fy - h * .35 * pop), Paint()
            ..color = Color(0xFF5A3A22)
            ..strokeWidth = 2);
          final wave = sin(idle * 2 * pi * 2) * h * .03;
          c.drawRect(Rect.fromLTWH(0, fy - h * .35 * pop, h * .22 * pop, h * .06), Paint()..color = Colors.white);
          c.drawRect(Rect.fromLTWH(0, fy - h * .35 * pop + h * .06 + wave * .2, h * .22 * pop, h * .06), Paint()..color = Color(0xFFDC143C));
        }
    }
    // sparkle burst at the moment the crown appears
    if (t > .3 && t < .75) {
      final b = (t - .3) / .45;
      for (var k = 0; k < 5; k++) {
        final a = k * 2 * pi / 5 + it.phase;
        final p = Offset(cos(a), sin(a) - 2.2) * h * (.3 + .4 * b);
        _star(c, p, h * .06 * (1 - b), Color(0xFFFFF3B0));
      }
    }
  }

  void _stemLine(Canvas c, double h, double st) {
    c.drawPath(
        Path()
          ..moveTo(0, 0)
          ..quadraticBezierTo(-h * .08, -h * .5 * st, h * .04 * st, -h * st),
        Paint()
          ..color = Color(0xFF3FA34D)
          ..style = PaintingStyle.stroke
          ..strokeWidth = h * .06
          ..strokeCap = StrokeCap.round);
    if (st > .5) {
      final lf = (st - .5) * 2;
      c.drawOval(Rect.fromCenter(center: Offset(h * .1 * lf, -h * .4), width: h * .22 * lf, height: h * .09 * lf), Paint()..color = Color(0xFF4DB35A));
    }
  }

  void _star(Canvas c, Offset o, double r, Color col) {
    if (r <= .2) return;
    final p = Path();
    for (var k = 0; k < 8; k++) {
      final a = k * pi / 4;
      final rr = k.isEven ? r : r * .35;
      final pt = o + Offset(cos(a), sin(a)) * rr;
      k == 0 ? p.moveTo(pt.dx, pt.dy) : p.lineTo(pt.dx, pt.dy);
    }
    p.close();
    c.drawPath(p, Paint()..color = col);
  }

  @override
  bool shouldRepaint(_LifePainter o) => o.g != g || o.idle != idle;
}
