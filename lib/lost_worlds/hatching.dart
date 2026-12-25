import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'egg_view.dart';
import 'tokens.dart';
import 'worlds.dart';

double _seg(double t, double a, double b) => ((t - a) / (b - a)).clamp(0.0, 1.0).toDouble();

/// Loads the piece (crystal, leaf or petal) that flies out when an egg opens.
Future<ui.Image> loadPiece(Biome b) async {
  final data = await rootBundle.load(b.art('piece'));
  final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
  return (await codec.getNextFrame()).image;
}

/// Moments of the hatching scene, as parts of [OT.hatch].
abstract final class HatchBeat {
  static const knocks = [.14, .27, .39]; // the creature knocks from inside
  static const swell = .47; // light fills the shell
  static const open = .56; // the shell opens
  static const leap = .82; // the baby jumps out
}

/// The 7-second hatching scene, played in place on the planet. [t] runs 0..1.
/// One strong effect per planet: crystals burst, sunny leaves swirl, or a flower opens.
class HatchScene extends StatelessWidget {
  final Biome biome;
  final double t;
  final ui.Image? piece;
  const HatchScene({super.key, required this.biome, required this.t, this.piece});

  @override
  Widget build(BuildContext context) {
    final open = t >= HatchBeat.open;
    // knocks: a quick tilt that dies away
    var angle = 0.0, lift = 0.0, glow = 0.0;
    for (var i = 0; i < 3; i++) {
      final k = _seg(t, HatchBeat.knocks[i], HatchBeat.knocks[i] + .085);
      if (k > 0 && k < 1) {
        final power = (1 - k) * (.6 + .4 * i);
        angle += sin(k * 5 * pi) * .11 * power * (i.isOdd ? -1 : 1);
        lift += sin(min(1, k * 2) * pi) * 5 * power;
        glow += power * .5;
      }
    }
    final swell = Curves.easeInCubic.transform(_seg(t, HatchBeat.swell, HatchBeat.open));
    final after = _seg(t, HatchBeat.open, HatchBeat.open + .12);
    final halo = open ? 1 - Curves.easeOutCubic.transform(_seg(t, HatchBeat.open, HatchBeat.open + .16)) : swell;
    // opening: overshoot, then settle
    final pop = open ? 1 + sin(after * pi * 2) * .09 * (1 - after) : 1 + swell * .06;
    // leap: the baby arcs out while the shell fades
    final leap = _seg(t, HatchBeat.leap, HatchBeat.leap + .11);
    final land = _seg(t, HatchBeat.leap + .11, 1);
    final squash = leap > 0 && leap < 1 ? .06 * sin(leap * pi) : -.07 * sin(land * pi) * (1 - land);
    // the newborn looks around before the leap
    final look = open ? sin(_seg(t, HatchBeat.open + .1, HatchBeat.leap) * 4 * pi) * .035 : 0.0;

    return LayoutBuilder(builder: (context, box) {
      final s = box.maxWidth;
      return Stack(clipBehavior: Clip.none, fit: StackFit.expand, children: [
        // light behind the shell
        Positioned.fill(
          left: -s * .7, right: -s * .7, top: -s * .7, bottom: -s * .7,
          child: Opacity(
            opacity: (halo * .95 + (open ? .3 : 0) * (1 - land)).clamp(0.0, 1.0).toDouble(),
            child: DecoratedBox(
                decoration: BoxDecoration(
                    gradient: RadialGradient(colors: [
              Colors.white.withValues(alpha: .95), biome.light.withValues(alpha: .55), biome.light.withValues(alpha: 0),
            ], stops: const [.08, .32, .82], radius: .5))),
          ),
        ),
        if (piece != null && open) Positioned.fill(child: CustomPaint(painter: _Pieces(biome.style, t, piece!, front: false))),
        if (!open)
          Transform.translate(
            offset: Offset(0, -lift),
            child: Transform(
              alignment: const Alignment(0, .86),
              transform: Matrix4.identity()
                ..rotateZ(angle)
                ..scaleByDouble(pop, pop, 1, 1),
              child: Stack(fit: StackFit.expand, children: [
                EggView(biome: biome, progress: 1, idle: .45, glow: glow),
                Art(biome.art('light'), opacity: swell),
              ]),
            ),
          )
        else ...[
          if (leap < 1)
            Opacity(
              opacity: 1 - Curves.easeIn.transform(leap),
              child: Transform(
                alignment: const Alignment(0, .9),
                transform: Matrix4.identity()
                  ..rotateZ(look)
                  ..scaleByDouble(pop, 2 - pop, 1, 1),
                child: Art(biome.art('1')),
              ),
            ),
          if (leap > 0)
            Opacity(
              opacity: Curves.easeOut.transform(min(1, leap * 2.2)),
              child: Transform.translate(
                offset: Offset(0, -s * .3 * sin(leap * pi)),
                child: Transform(
                  alignment: const Alignment(0, 1),
                  transform: Matrix4.identity()..scaleByDouble((.8 + .2 * leap) * (1 - squash), (.8 + .2 * leap) * (1 + squash), 1, 1),
                  child: Art(biome.art('2')),
                ),
              ),
            ),
        ],
        if (piece != null && open) Positioned.fill(child: CustomPaint(painter: _Pieces(biome.style, t, piece!, front: true))),
      ]);
    });
  }
}

class _Pieces extends CustomPainter {
  final HatchStyle style;
  final double t;
  final ui.Image img;
  final bool front;
  _Pieces(this.style, this.t, this.img, {required this.front});

  @override
  void paint(Canvas c, Size s) {
    final r = Random(5);
    final o = Offset(s.width * .5, s.height * .58);
    final src = Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble());
    void draw(Offset p, double size, double rot, double flip, double alpha) {
      if (alpha <= .01) return;
      c.save();
      c.translate(p.dx, p.dy);
      c.rotate(rot);
      c.scale(flip.abs() < .15 ? .15 : flip, 1);
      c.drawImageRect(img, src, Rect.fromCenter(center: Offset.zero, width: size, height: size),
          Paint()
            ..filterQuality = FilterQuality.medium
            ..color = Colors.white.withValues(alpha: alpha.clamp(0.0, 1.0).toDouble()));
      c.restore();
    }

    switch (style) {
      case HatchStyle.crystal: // sharp burst that falls back under gravity
        final k = _seg(t, HatchBeat.open, HatchBeat.open + .24);
        for (var i = 0; i < 18; i++) {
          final a = -pi / 2 + (i / 17 - .5) * 3.5 + (r.nextDouble() - .5) * .3, v = .75 + r.nextDouble() * .75, size = s.width * (.09 + r.nextDouble() * .1);
          if (i.isEven != front) continue;
          final d = Curves.easeOutQuad.transform(k) * v * s.width * .8;
          draw(o + Offset(cos(a) * d, sin(a) * d + k * k * s.height * .75), size, a + pi / 2 + k * 2 * (i.isOdd ? 1 : -1), 1, (1 - _seg(k, .7, 1)));
        }
      case HatchStyle.sun: // leaves lifted by a warm spiral wind
        final k = _seg(t, HatchBeat.open, HatchBeat.leap + .08);
        for (var i = 0; i < 26; i++) {
          final ph = r.nextDouble() * .25, size = s.width * (.13 + r.nextDouble() * .1);
          final q = _seg(k, ph * .5, 1 - .25 + ph);
          final a = i * 2.4 + q * 5.2, rad = s.width * (.22 + .52 * Curves.easeOut.transform(q));
          if ((sin(a) > 0) != front) continue;
          draw(o + Offset(cos(a) * rad, sin(a) * rad * .32 + s.height * (.3 - 1.05 * q)), size, a * 1.3, cos(a * 2), min(1, q * 8) * (1 - _seg(q, .75, 1)));
        }
      case HatchStyle.blossom: // a flower of light opens around the shell, then lets its petals go
        final bloom = Curves.easeOutCubic.transform(_seg(t, HatchBeat.open - .01, HatchBeat.open + .12)), go = _seg(t, HatchBeat.open + .13, HatchBeat.leap + .12);
        for (var ring = 0; ring < 2; ring++) {
          final n = ring == 0 ? 10 : 7;
          for (var i = 0; i < n; i++) {
            final a = i * 2 * pi / n + ring * .3 + .1, drift = r.nextDouble();
            final low = sin(a) > .25;
            if (low != front) continue;
            final d = s.width * (ring == 0 ? .55 : .36) * bloom;
            final e = Curves.easeInOut.transform(go);
            draw(o + Offset(cos(a) * d * (1 + e * .5), sin(a) * d * .8 + e * s.height * (.25 * drift - .35)), s.width * (ring == 0 ? .35 : .26) * (.4 + .6 * bloom) * (1 - e * .35),
                a + pi / 2 + e * (drift - .5) * 3, 1 - e * .4 * drift, bloom * .92 * (1 - _seg(go, .45, 1)));
          }
        }
    }
  }

  @override
  bool shouldRepaint(_Pieces o) => o.t != t;
}
