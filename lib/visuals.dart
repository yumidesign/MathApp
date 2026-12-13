import 'dart:math';

import 'package:flutter/material.dart';

import 'theme.dart';
import 'stories.dart';
import 'theory.dart';

/// Draws a task picture from a spec: `clock:H:M`, `thermo:T`, `rect:A:B`.
Widget taskVisual(String spec, {double size = 96}) {
  final p = spec.split(':');
  switch (p[0]) {
    case 'clock':
      return ClockFace(int.parse(p[1]), int.parse(p[2]), size: size);
    case 'thermo':
      return Thermometer(int.parse(p[1]), height: size * 1.9);
    case 'rect':
      return RectFigure(int.parse(p[1]), int.parse(p[2]));
    case 'story':
      return storyVisual(spec);
    case 'frac':
    case 'jug':
    case 'ribbon':
      final sc = sceneFromSpec(spec);
      if (sc != null) return FittedBox(fit: BoxFit.scaleDown, child: SceneView(sc, height: size * 1.6));
  }
  return const SizedBox.shrink();
}

bool isVisualSpec(String s) => s.startsWith('story:') || s.startsWith('clock:') || s.startsWith('thermo:') || s.startsWith('rect:') || isTheorySpec(s);

class ClockFace extends StatelessWidget {
  final int h, m;
  final double size;
  const ClockFace(this.h, this.m, {super.key, this.size = 96});
  @override
  Widget build(BuildContext context) => SizedBox(width: size, height: size, child: CustomPaint(painter: _ClockPainter(h, m)));
}

class _ClockPainter extends CustomPainter {
  final int h, m;
  _ClockPainter(this.h, this.m);
  @override
  void paint(Canvas c, Size s) {
    final ctr = s.center(Offset.zero);
    final r = s.width / 2 - 2;
    c.drawCircle(ctr, r, Paint()..color = Colors.white);
    c.drawCircle(ctr, r, Paint()
      ..color = C.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3);
    for (var i = 0; i < 60; i++) {
      final a = i * pi / 30;
      final big = i % 5 == 0;
      final p1 = ctr + Offset(sin(a), -cos(a)) * (r - (big ? 9 : 5));
      final p2 = ctr + Offset(sin(a), -cos(a)) * (r - 2);
      c.drawLine(p1, p2, Paint()
        ..color = C.ink.withValues(alpha: big ? 1 : .4)
        ..strokeWidth = big ? 2.2 : 1);
    }
    for (var n = 1; n <= 12; n++) {
      final a = n * pi / 6;
      final tp = TextPainter(
        text: TextSpan(text: '${n}', style: TextStyle(fontSize: r * .26, fontWeight: FontWeight.w800, color: C.ink)),
        textDirection: TextDirection.ltr,
      )..layout();
      final pos = ctr + Offset(sin(a), -cos(a)) * (r * .7);
      tp.paint(c, pos - Offset(tp.width / 2, tp.height / 2));
    }
    final ha = ((h % 12) + m / 60) * pi / 6;
    final ma = m * pi / 30;
    c.drawLine(ctr, ctr + Offset(sin(ha), -cos(ha)) * r * .48, Paint()
      ..color = C.ink
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round);
    c.drawLine(ctr, ctr + Offset(sin(ma), -cos(ma)) * r * .8, Paint()
      ..color = C.sky
      ..strokeWidth = 3.4
      ..strokeCap = StrokeCap.round);
    c.drawCircle(ctr, 4.5, Paint()..color = C.red);
  }

  @override
  bool shouldRepaint(_ClockPainter o) => o.h != h || o.m != m;
}

/// Thermometer from −30 to +30 °C.
class Thermometer extends StatelessWidget {
  final int t;
  final double height;
  const Thermometer(this.t, {super.key, this.height = 180});
  @override
  Widget build(BuildContext context) =>
      SizedBox(width: height * .42, height: height, child: CustomPaint(painter: _ThermoPainter(t)));
}

class _ThermoPainter extends CustomPainter {
  final int t;
  _ThermoPainter(this.t);
  @override
  void paint(Canvas c, Size s) {
    final cx = s.width / 2;
    final top = s.height * .05, bottom = s.height * .8;
    final bulbR = s.width * .17;
    final tubeW = s.width * .16;
    double yOf(num v) => bottom - (v + 30) / 60 * (bottom - top);
    final body = RRect.fromRectAndRadius(Rect.fromLTRB(cx - tubeW, top - 4, cx + tubeW, bottom + 4), Radius.circular(tubeW));
    c.drawRRect(body, Paint()..color = Colors.white);
    c.drawRRect(body, Paint()
      ..color = C.ink.withValues(alpha: .5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5);
    final col = t < 0 ? C.sky : C.red;
    c.drawRect(Rect.fromLTRB(cx - tubeW * .45, yOf(t), cx + tubeW * .45, bottom + bulbR), Paint()..color = col);
    c.drawCircle(Offset(cx, bottom + bulbR * 1.2), bulbR, Paint()..color = col);
    for (var v = -30; v <= 30; v += 5) {
      final y = yOf(v);
      final big = v % 10 == 0;
      c.drawLine(Offset(cx + tubeW, y), Offset(cx + tubeW + (big ? 9 : 5), y), Paint()
        ..color = C.ink
        ..strokeWidth = big ? 1.8 : 1);
      if (big) {
        final tp = TextPainter(
          text: TextSpan(
              text: v == 0 ? '0' : '${v}',
              style: TextStyle(fontSize: s.width * .14, fontWeight: v == 0 ? FontWeight.w900 : FontWeight.w600, color: C.ink)),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(c, Offset(cx - tubeW - 3 - tp.width, y - tp.height / 2));
      }
    }
    // zero line accent
    c.drawLine(Offset(cx - tubeW, yOf(0)), Offset(cx + tubeW, yOf(0)), Paint()
      ..color = C.ink.withValues(alpha: .35)
      ..strokeWidth = 1);
  }

  @override
  bool shouldRepaint(_ThermoPainter o) => o.t != t;
}

class RectFigure extends StatelessWidget {
  final int a, b;
  const RectFigure(this.a, this.b, {super.key});
  @override
  Widget build(BuildContext context) {
    final w = 60.0 + a * 16, h = 40.0 + b * 12;
    return SizedBox(
      width: w + 60,
      height: h + 50,
      child: Stack(children: [
        Positioned(
          left: 30,
          top: 10,
          child: Container(
            width: w,
            height: h,
            decoration: BoxDecoration(
              color: C.ok.withValues(alpha: .15),
              border: Border.all(color: C.ok, width: 3),
            ),
            alignment: Alignment.center,
            child: const Text('🌱', style: TextStyle(fontSize: 26)),
          ),
        ),
        Positioned(left: 30, width: w, top: h + 16, child: Text('${a} m', textAlign: TextAlign.center, style: nunito(17, weight: FontWeight.w800))),
        Positioned(left: w + 36, top: 10, height: h, child: Center(child: Text('${b} m', style: nunito(17, weight: FontWeight.w800)))),
      ]),
    );
  }
}
