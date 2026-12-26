import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'i18n.dart';
import 'sound.dart';
import 'theme.dart';
import 'widgets.dart';

// ---------------------------------------------------------------------------
// Animated theory: every rule is shown as a small "experiment" — water poured
// between bottles, flour bags on a balance, a ribbon cut into parts, a pizza
// cut into slices. Scenes are painted on a 320×240 logical canvas.
// ---------------------------------------------------------------------------

const _w = 320.0, _h = 240.0;
double _wave = 0; // 0..1 looping phase for water surfaces
const _water = Color(0xFF39A7F0), _waterLight = Color(0xFF9EE0FF);

double _seg(double t, double a, double b) => ((t - a) / (b - a)).clamp(0.0, 1.0);
double _ease(double x) => Curves.easeInOut.transform(x.clamp(0.0, 1.0));

/// ½, ¼, ¾ as glyphs (the fonts have them), other fractions as "k/n".
String fracStr(int k, int n) {
  if (k == 1 && n == 2) return '½';
  if (k == 1 && n == 4) return '¼';
  if (k == 3 && n == 4) return '¾';
  return '$k/$n';
}

String fracName(int k, int n) {
  const den = {2: 'druga', 3: 'trzecia', 4: 'czwarta', 5: 'piąta', 6: 'szósta', 8: 'ósma', 10: 'dziesiąta'};
  const denPl = {2: 'drugie', 3: 'trzecie', 4: 'czwarte', 5: 'piąte', 6: 'szóste', 8: 'ósme', 10: 'dziesiąte'};
  const num = {1: 'jedna', 2: 'dwie', 3: 'trzy', 4: 'cztery', 5: 'pięć', 6: 'sześć', 7: 'siedem'};
  if (k == 1 && n == 2) return 'jedna druga (połowa)';
  if (k == 1 && n == 4) return 'jedna czwarta (ćwierć)';
  if (k == n) return 'całość';
  return '${num[k] ?? '$k'} ${k == 1 ? den[n] : denPl[n] ?? ''}';
}

void _label(Canvas c, String s, Offset center, double size,
    {Color color = C.onLight, Color? bg, FontWeight weight = FontWeight.w900, String family = 'Nunito'}) {
  final tp = TextPainter(
    text: TextSpan(text: s, style: TextStyle(fontFamily: family, fontSize: size, fontWeight: weight, color: color)),
    textDirection: TextDirection.ltr,
  )..layout();
  final o = center - Offset(tp.width / 2, tp.height / 2);
  if (bg != null) {
    c.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(o.dx - 6, o.dy - 1, tp.width + 12, tp.height + 2), Radius.circular(99)),
      Paint()..color = bg,
    );
  }
  tp.paint(c, o);
}

/// Stacked school-style fraction k over n.
void _frac(Canvas c, int k, int n, Offset center, double size, {Color color = C.onLight}) {
  _label(c, '$k', center - Offset(0, size * .62), size, color: color, family: 'Baloo2');
  c.drawLine(center - Offset(size * .45, 0), center + Offset(size * .45, 0), Paint()
    ..color = color
    ..strokeWidth = size * .09
    ..strokeCap = StrokeCap.round);
  _label(c, '$n', center + Offset(0, size * .62), size, color: color, family: 'Baloo2');
}

/// Glass vessel. [r] is the body; a bottle also gets a neck above [r].
void _vessel(Canvas c, Rect r, double level, double t,
    {bool neck = false, List<String> marks = const [], String? label, bool glow = false}) {
  final rad = Radius.circular(r.width * .16);
  final body = RRect.fromRectAndCorners(r, bottomLeft: rad, bottomRight: rad, topLeft: Radius.circular(6), topRight: Radius.circular(6));
  final neckR = Rect.fromLTWH(r.center.dx - r.width * .19, r.top - r.height * .2, r.width * .38, r.height * .2 + 4);
  if (glow) {
    c.drawRRect(body.inflate(6), Paint()
      ..color = C.coin.withValues(alpha: .5)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, 8));
  }
  // glass
  c.drawRRect(body, Paint()..color = Colors.white.withValues(alpha: .55));
  if (neck) c.drawRRect(RRect.fromRectAndRadius(neckR, Radius.circular(4)), Paint()..color = Colors.white.withValues(alpha: .55));
  // water
  if (level > 0.001) {
    c.save();
    c.clipRRect(body);
    final top = r.bottom - r.height * level.clamp(0.0, 1.0);
    final wave = Path()..moveTo(r.left, r.bottom);
    for (var x = r.left; x <= r.right + 1; x += 4) {
      wave.lineTo(x, top + sin(x * .09 + _wave * 2 * pi * 4 + t * 0) * 2.2);
    }
    wave
      ..lineTo(r.right, r.bottom)
      ..close();
    c.drawPath(
        wave,
        Paint()
          ..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [_waterLight, _water])
              .createShader(Rect.fromLTRB(r.left, top, r.right, r.bottom)));
    c.restore();
  }
  // marks: equal parts of the body, labelled from the bottom
  for (var i = 1; i <= marks.length; i++) {
    final y = r.bottom - r.height * i / marks.length;
    c.drawLine(Offset(r.right - r.width * .28, y), Offset(r.right - 2, y), Paint()
      ..color = C.onLight.withValues(alpha: .7)
      ..strokeWidth = 2);
    _label(c, marks[i - 1], Offset(r.right + 16, y), 11, color: Colors.white);
  }
  // outline + shine
  final line = Paint()
    ..color = Colors.white
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.5;
  c.drawRRect(body, line);
  if (neck) c.drawRRect(RRect.fromRectAndRadius(neckR, Radius.circular(4)), line);
  c.drawLine(Offset(r.left + 7, r.top + 10), Offset(r.left + 7, r.bottom - 14), Paint()
    ..color = Colors.white.withValues(alpha: .7)
    ..strokeWidth = 3
    ..strokeCap = StrokeCap.round);
  if (label != null) _label(c, label, Offset(r.center.dx, r.bottom - r.height * .28), 13, bg: Colors.white);
}

// ---------------------------------------------------------------------------
// Scenes
// ---------------------------------------------------------------------------

abstract class Scene {
  double get seconds;

  /// Sound cues: (time 0..1, sound name).
  List<(double, String)> get cues => const [];
  void paint(Canvas c, double t);
}

/// Water poured from a bottle into one jar several times (refilled each time),
/// or from a jug into several cups.
class PourScene extends Scene {
  final double src, fill; // source capacity, litres per pour
  final List<double> dsts; // target capacities
  final int times;
  final bool refill;
  final String srcLabel;
  final List<String> dstLabels;
  final List<String> marks; // marks on the (single) target
  final (int, int)? result;
  PourScene({
    required this.src,
    required this.fill,
    required this.dsts,
    this.times = 1,
    this.refill = true,
    required this.srcLabel,
    required this.dstLabels,
    this.marks = const [],
    this.result,
  });

  static const _lead = .5, _cycle = 1.9, _tail = .8;
  @override
  double get seconds => _lead + times * _cycle + _tail;
  @override
  List<(double, String)> get cues => [for (var i = 0; i < times; i++) ((_lead + i * _cycle + _cycle * .3) / seconds, 'pour')];

  Size _size(double cap) {
    final mx = [src, ...dsts].reduce(max);
    final k = sqrt(cap / mx);
    return Size(28 + 70 * k, 46 + 100 * k);
  }

  @override
  void paint(Canvas c, double t) {
    final T = t * seconds;
    final multi = dsts.length > 1;
    // targets
    final rects = <Rect>[];
    for (var j = 0; j < dsts.length; j++) {
      var s = _size(dsts[j]);
      if (multi) {
        final f = min(1.0, (160 / dsts.length - 6) / s.width);
        s = Size(s.width * f, s.height * f);
      }
      final cx = multi ? 150 + (j + .5) * (160 / dsts.length) : 228.0;
      rects.add(Rect.fromLTWH(cx - s.width / 2, 228 - s.height, s.width, s.height));
    }
    final ss = _size(src);
    // which pour, and where in it
    final raw = (T - _lead) / _cycle;
    final i = raw < 0 ? 0 : min(raw.floor(), times - 1);
    final u = raw < 0 ? 0.0 : (raw >= times ? 1.0 : raw - i);
    final move = u < .5 ? _ease(_seg(u, 0, .2)) : 1 - _ease(_seg(u, .88, 1));
    final tilt = u < .5 ? _ease(_seg(u, .2, .3)) : 1 - _ease(_seg(u, .75, .88));
    final p = _seg(u, .3, .75);
    final target = multi ? i : 0;

    // fill levels
    for (var j = 0; j < dsts.length; j++) {
      final pours = multi ? (j < i ? 1.0 : (j == i ? p : 0.0)) : i + p;
      final lvl = fill * pours / dsts[j];
      final done = t > .97;
      _vessel(c, rects[j], lvl, T,
          marks: multi ? const [] : marks, label: dstLabels.length > j ? dstLabels[j] : null, glow: done && !multi);
    }
    double srcLvl;
    if (refill) {
      srcLvl = (fill * (1 - p)) / src;
      if (i < times - 1 && u > .88) srcLvl = fill / src * _seg(u, .88, 1);
    } else {
      srcLvl = (fill * (times - i - p)) / src;
    }
    // source position: mouth moves from rest to above the target's left edge
    final rest = Offset(64, 228 - ss.height - ss.height * .2);
    final tg = rects[target];
    final over = Offset(tg.left + 10, tg.top - 22);
    final mouth = Offset.lerp(rest, over, move)!;
    final ang = tilt * 1.95; // ~112°
    c.save();
    c.translate(mouth.dx, mouth.dy);
    c.rotate(ang);
    final body = Rect.fromLTWH(-ss.width / 2, ss.height * .2, ss.width, ss.height);
    _vessel(c, body, srcLvl, T, neck: true, label: srcLabel);
    c.restore();
    // stream
    if (u > .3 && u < .76 && tilt > .9) {
      final waterTop = tg.bottom - tg.height * min(1.0, fill * (multi ? p : i + p) / dsts[target]);
      final from = mouth + Offset(4, 2);
      final to = Offset(from.dx + 10, waterTop);
      final path = Path()
        ..moveTo(from.dx, from.dy)
        ..quadraticBezierTo(from.dx + 14, from.dy + 6, to.dx, to.dy);
      c.drawPath(path, Paint()
        ..color = _water
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..strokeCap = StrokeCap.round);
      for (var d = 0; d < 4; d++) {
        final a = ((T * 3 + d / 4) % 1.0);
        c.drawCircle(Offset(to.dx + cos(d * 2.0) * 10 * a, to.dy - 6 * sin(a * pi)), 2.4 * (1 - a), Paint()..color = _waterLight);
      }
    }
    if (result != null && t > .9) {
      final a = _seg(t, .9, 1);
      final (k, n) = result!;
      c.save();
      c.translate(tg.center.dx, tg.top - 28);
      c.scale(.6 + .4 * Curves.elasticOut.transform(a));
      c.drawCircle(Offset.zero, 25, Paint()..color = C.coin);
      _frac(c, k, n, Offset.zero, 18, color: Color(0xFF5A3600));
      c.restore();
    }
  }
}

/// Several vessels filling side by side (bottles 1 l, ½ l, ¼ l …).
class VesselsScene extends Scene {
  final List<double> caps;
  final List<String> labels;
  VesselsScene(this.caps, this.labels);
  @override
  double get seconds => 1 + caps.length * .8;
  @override
  List<(double, String)> get cues => [(.05, 'pour')];
  @override
  void paint(Canvas c, double t) {
    final T = t * seconds;
    final mx = caps.reduce(max);
    final step = _w / caps.length;
    for (var i = 0; i < caps.length; i++) {
      final k = sqrt(caps[i] / mx);
      final s = Size(30 + 54 * k, 50 + 110 * k);
      final r = Rect.fromLTWH(step * (i + .5) - s.width / 2, 228 - s.height, s.width, s.height);
      final lvl = _ease(_seg(T, .3 + i * .6, 1.1 + i * .6)) * .92;
      _vessel(c, r, lvl, T, neck: true, label: labels[i]);
    }
  }
}

/// Balance scale: left pan loaded first, right items fall in one by one.
class ScaleScene extends Scene {
  final List<(double, String, String)> left, right; // (kg, label, kind: bag | weight | emoji)
  ScaleScene(this.left, this.right);
  @override
  double get seconds => 1.6 + right.length * .8 + 1.0;
  double _land(int j) => 1.0 + .8 * j + .45;
  @override
  List<(double, String)> get cues => [(.45 / seconds, 'thud'), for (var j = 0; j < right.length; j++) (_land(j) / seconds, 'thud')];

  double _resp(double tau) => tau <= 0 ? 0 : 1 - exp(-3.5 * tau) * cos(8 * tau);

  @override
  void paint(Canvas c, double t) {
    final T = t * seconds;
    final L = left.fold(0.0, (a, e) => a + e.$1);
    final total = max(L, right.fold(0.0, (a, e) => a + e.$1));
    double target(double r, double l) => ((r - l) / total).clamp(-1.0, 1.0) * .22;
    // events: left lands at .45, each right item at _land(j)
    var ang = target(0, L) * _resp(T - .45);
    var r = 0.0;
    for (var j = 0; j < right.length; j++) {
      final before = target(r, L);
      r += right[j].$1;
      ang += (target(r, L) - before) * _resp(T - _land(j));
    }
    const piv = Offset(160, 70);
    // stand
    final metal = Paint()..color = Color(0xFF8D6BD8);
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(154, 70, 12, 150), Radius.circular(6)), metal);
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(110, 218, 100, 14), Radius.circular(7)), metal);
    // beam
    final dir = Offset(cos(ang), sin(ang));
    final le = piv - dir * 100, re = piv + dir * 100;
    c.drawLine(le, re, Paint()
      ..color = Color(0xFFB79CFF)
      ..strokeWidth = 8
      ..strokeCap = StrokeCap.round);
    c.drawCircle(piv, 9, Paint()..color = C.coin);
    _pan(c, le, left, T, true);
    _pan(c, re, right, T, false);
    if (t > .92 && (ang.abs() < .02)) {
      _label(c, '=', piv + Offset(0, -40), 34, color: C.coin, family: 'Baloo2');
    }
  }

  void _pan(Canvas c, Offset end, List<(double, String, String)> items, double T, bool isLeft) {
    final plate = end + Offset(0, 78);
    final str = Paint()
      ..color = Colors.white70
      ..strokeWidth = 2;
    c.drawLine(end, plate + Offset(-48, 0), str);
    c.drawLine(end, plate + Offset(48, 0), str);
    c.drawPath(
        Path()
          ..moveTo(plate.dx - 58, plate.dy)
          ..quadraticBezierTo(plate.dx, plate.dy + 22, plate.dx + 58, plate.dy)
          ..close(),
        Paint()..color = Color(0xFFFFD45C));
    // layout items on the plate in rows
    final sizes = [for (final it in items) 30 + 26 * sqrt(it.$1.clamp(.05, 2.0))];
    var x = 0.0, row = 0, rowH = 0.0, yBase = plate.dy;
    final pos = <Offset>[];
    final rowStart = <int>[0];
    for (var j = 0; j < items.length; j++) {
      if (x + sizes[j] > 112 && x > 0) {
        row++;
        yBase -= rowH;
        x = 0;
        rowH = 0;
        rowStart.add(j);
      }
      pos.add(Offset(x + sizes[j] / 2, yBase));
      x += sizes[j];
      rowH = max(rowH, sizes[j] * 1.05);
    }
    // centre each row
    for (var rI = 0; rI < rowStart.length; rI++) {
      final a = rowStart[rI], b = rI + 1 < rowStart.length ? rowStart[rI + 1] : items.length;
      final wRow = pos[b - 1].dx + sizes[b - 1] / 2;
      for (var j = a; j < b; j++) {
        pos[j] = Offset(plate.dx - wRow / 2 + pos[j].dx, pos[j].dy);
      }
    }
    for (var j = 0; j < items.length; j++) {
      final start = isLeft ? 0.0 : 1.0 + .8 * j;
      final d = _seg(T, start, start + .45);
      if (d <= 0) continue;
      final fallY = (1 - Curves.easeIn.transform(d)) * -180;
      _item(c, items[j], pos[j] + Offset(0, fallY), sizes[j]);
    }
  }

  void _item(Canvas c, (double, String, String) it, Offset bottom, double s) {
    final (_, label, kind) = it;
    final r = Rect.fromLTWH(bottom.dx - s / 2 + 1, bottom.dy - s * 1.05, s - 2, s * 1.05);
    if (kind == 'weight') {
      final path = Path()
        ..moveTo(r.left + 4, r.bottom)
        ..lineTo(r.left + s * .14, r.top + s * .25)
        ..lineTo(r.right - s * .14, r.top + s * .25)
        ..lineTo(r.right - 4, r.bottom)
        ..close();
      c.drawPath(path, Paint()..shader = LinearGradient(colors: [Color(0xFFB8C2D6), Color(0xFF6B7891)]).createShader(r));
      c.drawCircle(Offset(r.center.dx, r.top + s * .16), s * .12, Paint()
        ..color = Color(0xFF6B7891)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4);
      _label(c, label, Offset(r.center.dx, r.top + s * .65), s * .22, color: Colors.white);
    } else if (kind.startsWith('emoji')) {
      _label(c, kind.substring(5), Offset(r.center.dx, r.center.dy), s * .7);
      _label(c, label, Offset(r.center.dx, r.bottom - 6), 11, bg: Colors.white);
    } else {
      final path = Path()
        ..moveTo(r.left + 3, r.bottom)
        ..lineTo(r.left + 6, r.top + s * .18)
        ..lineTo(r.right - 6, r.top + s * .18)
        ..lineTo(r.right - 3, r.bottom)
        ..close();
      c.drawPath(path, Paint()..shader = LinearGradient(colors: [Color(0xFFFFF6E2), Color(0xFFE9D3A6)]).createShader(r));
      c.drawRect(Rect.fromLTWH(r.left + 6, r.top, r.width - 12, s * .2), Paint()..color = Color(0xFFD9BE86));
      c.drawCircle(Offset(r.center.dx, r.top + s * .45), s * .13, Paint()..color = Color(0xFFFFC928));
      _label(c, '🌾', Offset(r.center.dx, r.top + s * .45), s * .16);
      _label(c, label, Offset(r.center.dx, r.top + s * .78), s * .2, color: Color(0xFF6B4A12));
    }
  }
}

/// A ribbon on a ruler, cut into [pieces] (lengths in [unit]).
class RibbonScene extends Scene {
  final int total;
  final List<int> pieces;
  final String unit;
  final int highlight; // index of the piece to glow, -1 none
  final int every; // ruler label step
  RibbonScene(this.total, this.pieces, {this.unit = 'cm', this.highlight = -1, int? every}) : every = every ?? (total ~/ 10);
  @override
  double get seconds => 2.2 + pieces.length * .45;
  @override
  List<(double, String)> get cues => [
        for (var i = 1; i < pieces.length; i++) ((1.0 + i * .4) / seconds, 'snip'),
      ];

  @override
  void paint(Canvas c, double t) {
    final T = t * seconds;
    const x0 = 22.0, x1 = 298.0;
    final k = (x1 - x0) / total;
    // ruler
    final ruler = Rect.fromLTWH(x0 - 8, 170, x1 - x0 + 16, 44);
    c.drawRRect(RRect.fromRectAndRadius(ruler, Radius.circular(8)), Paint()..color = Color(0xFFFFE27A));
    for (var v = 0; v <= total; v++) {
      final big = v % every == 0;
      final half = every % 2 == 0 && v % (every ~/ 2) == 0;
      if (!big && !half && total > 20) continue;
      final x = x0 + v * k;
      c.drawLine(Offset(x, 170), Offset(x, 170 + (big ? 16 : 9)), Paint()
        ..color = C.onLight
        ..strokeWidth = big ? 2 : 1);
      if (big) _label(c, '$v', Offset(x, 198), 11);
    }
    _label(c, unit, Offset(x1 - 2, 207), 9, color: C.muted);
    // ribbon
    final unroll = _ease(_seg(T, 0, .8));
    final gapT = _ease(_seg(T, 1.0 + pieces.length * .4, 1.6 + pieces.length * .4));
    final labelsT = _seg(T, 1.5 + pieces.length * .4, 2.0 + pieces.length * .4);
    var acc = 0;
    final n = pieces.length;
    for (var i = 0; i < n; i++) {
      final a = x0 + acc * k, b = x0 + (acc + pieces[i]) * k;
      acc += pieces[i];
      final shift = (i - (n - 1) / 2) * 10 * gapT;
      final lift = (i == highlight) ? -14 * gapT : 0.0;
      final right = min(b, x0 + (x1 - x0) * unroll);
      if (right <= a) continue;
      final r = Rect.fromLTRB(a + shift + (i > 0 ? 1.5 * gapT : 0), 118 + lift, right + shift - (i < n - 1 ? 1.5 * gapT : 0), 146 + lift);
      final glow = i == highlight && gapT > .5;
      if (glow) {
        c.drawRRect(RRect.fromRectAndRadius(r.inflate(5), Radius.circular(8)), Paint()
          ..color = C.coin.withValues(alpha: .6)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, 6));
      }
      c.drawRRect(
          RRect.fromRectAndRadius(r, Radius.circular(4)),
          Paint()
            ..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [
              i.isEven ? Color(0xFFFF8FB8) : Color(0xFFC18CFF),
              i.isEven ? Color(0xFFE0507F) : Color(0xFF8F55E8),
            ]).createShader(r));
      // stitching
      for (var x = r.left + 4; x < r.right - 4; x += 8) {
        c.drawLine(Offset(x, r.top + 4), Offset(x + 4, r.top + 4), Paint()
          ..color = Colors.white70
          ..strokeWidth = 1.2);
      }
      if (labelsT > 0 && n > 1) {
        _label(c, '${pieces[i]} $unit', Offset(r.center.dx, r.top - 16), pieces.length > 5 ? 10 : 13,
            color: C.onLight.withValues(alpha: labelsT), bg: Colors.white.withValues(alpha: labelsT));
      }
    }
    if (n == 1 && unroll >= 1) {
      _label(c, '${pieces[0]} $unit', Offset((x0 + x1) / 2, 100), 16, bg: Colors.white);
    }
    // dashed cut lines + scissors
    acc = 0;
    for (var i = 0; i < n - 1; i++) {
      acc += pieces[i];
      final x = x0 + acc * k;
      final ct = _seg(T, .9 + i * .4, 1.2 + i * .4);
      if (ct <= 0 || gapT > .3) continue;
      for (var y = 108.0; y < 108 + 46 * ct; y += 6) {
        c.drawLine(Offset(x, y), Offset(x, y + 3), Paint()
          ..color = C.onLight
          ..strokeWidth = 2);
      }
      if (ct < 1) _label(c, '✂️', Offset(x + 2, 108 + 46 * ct), 22);
    }
  }
}

/// A pizza or chocolate bar cut into [n] equal parts, [k] of them highlighted.
/// shape 'compare': two bars, ½-style comparison of 1/n vs 1/k.
class FracScene extends Scene {
  final String shape;
  final int n, k;
  FracScene(this.shape, this.n, this.k);
  @override
  double get seconds => 3.4;
  @override
  List<(double, String)> get cues => [(.3, 'snip'), (.68, 'pop')];

  @override
  void paint(Canvas c, double t) {
    if (shape == 'compare') return _compare(c, t);
    final appear = Curves.easeOutBack.transform(_seg(t, 0, .2));
    final cut = _seg(t, .25, .6);
    final pop = _ease(_seg(t, .62, .8));
    final lab = _seg(t, .75, .95);
    if (shape == 'pizza') {
      const ctr = Offset(112, 124);
      const R = 88.0;
      c.save();
      c.translate(ctr.dx, ctr.dy);
      c.scale(appear);
      for (var i = 0; i < n; i++) {
        final a0 = -pi / 2 + i * 2 * pi / n, a1 = a0 + 2 * pi / n;
        final on = i < k;
        final mid = (a0 + a1) / 2;
        final off = on ? Offset(cos(mid), sin(mid)) * 12 * pop : Offset.zero;
        final rect = Rect.fromCircle(center: off, radius: R);
        final path = Path()
          ..moveTo(off.dx, off.dy)
          ..arcTo(rect, a0, 2 * pi / n, false)
          ..close();
        c.drawPath(path, Paint()..color = Color(0xFFE8A33D)); // crust
        final inner = Path()
          ..moveTo(off.dx, off.dy)
          ..arcTo(Rect.fromCircle(center: off, radius: R - 9), a0, 2 * pi / n, false)
          ..close();
        c.drawPath(inner, Paint()..color = on && pop > 0 ? Color.lerp(Color(0xFFFFC75A), Color(0xFFFF6B5A), pop)! : Color(0xFFFFC75A));
        // toppings
        for (var j = 0; j < 3; j++) {
          final aa = a0 + (j + .5) * (a1 - a0) / 3;
          final rr = R * (.35 + .25 * (j % 2));
          c.drawCircle(off + Offset(cos(aa), sin(aa)) * rr, 6, Paint()..color = Color(0xFFD7263D));
        }
      }
      // cut lines drawn progressively
      for (var i = 0; i < n; i++) {
        final a = -pi / 2 + i * 2 * pi / n;
        final lt = _seg(cut, i / n, (i + 1) / n);
        if (lt <= 0 || pop > 0) continue;
        c.drawLine(Offset.zero, Offset(cos(a), sin(a)) * R * lt, Paint()
          ..color = Colors.white
          ..strokeWidth = 3);
      }
      c.restore();
    } else {
      final r = Rect.fromLTWH(18, 84, 196, 84);
      c.save();
      c.translate(r.center.dx, r.center.dy);
      c.scale(appear);
      c.translate(-r.center.dx, -r.center.dy);
      final w = r.width / n;
      for (var i = 0; i < n; i++) {
        final on = i < k;
        final pr = Rect.fromLTWH(r.left + i * w, r.top - (on ? 16 * pop : 0), w, r.height).deflate(cut > .99 ? 1.5 : 0);
        c.drawRRect(RRect.fromRectAndRadius(pr, Radius.circular(6)),
            Paint()..color = on && pop > 0 ? Color.lerp(Color(0xFF7B4A2A), Color(0xFFFF8A3D), pop)! : Color(0xFF7B4A2A));
        c.drawRRect(RRect.fromRectAndRadius(pr.deflate(7), Radius.circular(4)), Paint()..color = Colors.white.withValues(alpha: .12));
      }
      for (var i = 1; i < n; i++) {
        final lt = _seg(cut, (i - 1) / (n - 1), i / (n - 1));
        if (lt <= 0 || cut >= 1) continue;
        final x = r.left + i * w;
        c.drawLine(Offset(x, r.top), Offset(x, r.top + r.height * lt), Paint()
          ..color = Colors.white
          ..strokeWidth = 3);
      }
      c.restore();
    }
    if (lab > 0) {
      c.save();
      c.translate(270, 112);
      c.scale(.5 + .5 * Curves.elasticOut.transform(lab));
      c.drawCircle(Offset.zero, 38, Paint()..color = Colors.white);
      _frac(c, k, n, Offset.zero, 26, color: Color(0xFFE0507F));
      c.restore();
    }
  }

  void _compare(Canvas c, double t) {
    final cut = _seg(t, .1, .5);
    final pop = _ease(_seg(t, .55, .75));
    final lab = _seg(t, .75, .95);
    for (var row = 0; row < 2; row++) {
      final parts = row == 0 ? n : k;
      final r = Rect.fromLTWH(14, 40.0 + row * 96, 210, 60);
      final w = r.width / parts;
      for (var i = 0; i < parts; i++) {
        final on = i == 0;
        final pr = Rect.fromLTWH(r.left + i * w, r.top - (on ? 10 * pop : 0), w, r.height).deflate(cut >= 1 ? 1.5 : 0);
        c.drawRRect(
            RRect.fromRectAndRadius(pr, Radius.circular(6)),
            Paint()
              ..color = on && pop > 0
                  ? Color.lerp(Color(0xFF7B4A2A), row == 0 ? Color(0xFFFF8A3D) : Color(0xFF39A7F0), pop)!
                  : Color(0xFF7B4A2A));
      }
      if (lab > 0) {
        c.drawCircle(Offset(268, r.center.dy), 28 * lab, Paint()..color = Colors.white);
        _frac(c, 1, parts, Offset(268, r.center.dy), 20 * lab, color: row == 0 ? Color(0xFFE2541B) : Color(0xFF1E6FB8));
      }
    }
    if (lab > .5) _label(c, n < k ? '>' : '<', Offset(268, 118), 30, color: C.coin, family: 'Baloo2');
  }
}

/// [total] candies shared equally onto [n] plates; plate 0 glows: 1/n of total.
class GroupScene extends Scene {
  final int total, n;
  GroupScene(this.total, this.n);
  @override
  double get seconds => 3.8;
  @override
  List<(double, String)> get cues => [(.25, 'whoosh'), (.85, 'pop')];
  @override
  void paint(Canvas c, double t) {
    final per = total ~/ n;
    final pw = min(70.0, 290 / n);
    final glow = _seg(t, .82, 1);
    for (var p = 0; p < n; p++) {
      final cx = 15 + pw * (p + .5) + (290 - pw * n) / 2;
      final plate = Rect.fromCenter(center: Offset(cx, 206), width: pw - 8, height: 22);
      if (p == 0 && glow > 0) {
        c.drawOval(plate.inflate(8), Paint()
          ..color = C.coin.withValues(alpha: .7 * glow)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, 8));
      }
      c.drawOval(plate, Paint()..color = Colors.white);
      c.drawOval(plate.deflate(5), Paint()..color = Color(0xFFE6F4FF));
    }
    const colors = [Color(0xFFFF5A8A), Color(0xFFFFC928), Color(0xFF5BD67A), Color(0xFF7C5CFF), Color(0xFF39A7F0)];
    for (var i = 0; i < total; i++) {
      final plateI = i % n, slot = i ~/ n;
      final cx = 15 + pw * (plateI + .5) + (290 - pw * n) / 2;
      final per2 = min(per, 3);
      final col = slot % per2, row = slot ~/ per2;
      final to = Offset(cx + (col - (per2 - 1) / 2) * 15, 196 - row * 15);
      final from = Offset(160 + ((i % 6) - 2.5) * 22 + (i.isEven ? 3 : -3), 52 + (i ~/ 6) * 22.0);
      final m = Curves.easeInOutBack.transform(_seg(t, .15 + i * .5 / total, .35 + i * .5 / total));
      final pos = Offset.lerp(from, to, m)!;
      c.drawCircle(pos, 8, Paint()..color = colors[i % colors.length]);
      c.drawCircle(pos + Offset(-2.5, -2.5), 2.5, Paint()..color = Colors.white70);
    }
    if (glow > 0) {
      final cx = 15 + pw * .5 + (290 - pw * n) / 2;
      _label(c, '$per', Offset(cx, 160 - (per / min(per, 3)).ceil() * 15), 22 * glow + 1, color: C.onLight, bg: C.coin);
    }
  }
}

/// Steps for word problems: cards pop in one after another.
class StepsScene extends Scene {
  final List<(String, String)> steps; // emoji, text
  StepsScene(this.steps);
  @override
  double get seconds => 1 + steps.length * .7;
  @override
  List<(double, String)> get cues => [for (var i = 0; i < steps.length; i++) ((.3 + i * .7) / seconds, 'pop')];
  @override
  void paint(Canvas c, double t) {
    final T = t * seconds;
    for (var i = 0; i < steps.length; i++) {
      final a = Curves.easeOutBack.transform(_seg(T, .3 + i * .7, .8 + i * .7));
      if (a <= 0) continue;
      final col = i % 2, row = i ~/ 2;
      final r = Rect.fromLTWH(12 + col * 152.0, 14 + row * 110.0, 144, 100);
      c.save();
      c.translate(r.center.dx, r.center.dy);
      c.scale(a);
      c.translate(-r.center.dx, -r.center.dy);
      c.drawRRect(RRect.fromRectAndRadius(r, Radius.circular(18)), Paint()..color = Colors.white);
      c.drawCircle(r.topLeft + Offset(18, 18), 13, Paint()..color = C.gem);
      _label(c, '${i + 1}', r.topLeft + Offset(18, 18), 14, color: Colors.white);
      _label(c, steps[i].$1, Offset(r.center.dx, r.top + 36), 30);
      final tp = TextPainter(
        text: TextSpan(text: steps[i].$2, style: TextStyle(fontFamily: 'Nunito', fontSize: 13, fontWeight: FontWeight.w800, color: C.onLight)),
        textDirection: TextDirection.ltr,
        textAlign: TextAlign.center,
      )..layout(maxWidth: r.width - 14);
      tp.paint(c, Offset(r.center.dx - tp.width / 2, r.top + 58));
      c.restore();
    }
  }
}

// ---------------------------------------------------------------------------
// Widgets
// ---------------------------------------------------------------------------

class _ScenePainter extends CustomPainter {
  final Scene scene;
  final double t, wave;
  _ScenePainter(this.scene, this.t, [this.wave = 0]);
  @override
  void paint(Canvas c, Size s) {
    _wave = wave;
    final k = min(s.width / _w, s.height / _h);
    c.save();
    c.translate((s.width - _w * k) / 2, (s.height - _h * k) / 2);
    c.scale(k);
    scene.paint(c, t);
    c.restore();
  }

  @override
  bool shouldRepaint(_ScenePainter o) => o.t != t || o.wave != wave || o.scene != scene;
}

/// Static picture of a scene (its last frame) — used inside questions.
class SceneView extends StatelessWidget {
  final Scene scene;
  final double height;
  const SceneView(this.scene, {super.key, this.height = 150});
  @override
  Widget build(BuildContext context) => Container(
        height: height,
        width: height * _w / _h,
        decoration: BoxDecoration(color: Color(0xFF243B6B), borderRadius: BorderRadius.circular(18)),
        child: CustomPaint(painter: _ScenePainter(scene, 1)),
      );
}

/// Plays a scene with its sounds; tap to replay.
class AnimatedSceneView extends StatefulWidget {
  final Scene scene;
  final bool active;
  final double height;
  const AnimatedSceneView(this.scene, {super.key, this.active = true, this.height = 230});
  @override
  State<AnimatedSceneView> createState() => AnimatedSceneViewState();
}

class AnimatedSceneViewState extends State<AnimatedSceneView> with TickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: Duration(milliseconds: (widget.scene.seconds * 1000).round()));
  late final AnimationController _idle = AnimationController(vsync: this, duration: Duration(seconds: 3))..repeat();
  final _fired = <int>{};

  @override
  void initState() {
    super.initState();
    _c.addListener(_cue);
    if (widget.active) Future.delayed(Duration(milliseconds: 250), () => mounted ? replay() : null);
  }

  @override
  void didUpdateWidget(AnimatedSceneView old) {
    super.didUpdateWidget(old);
    if (widget.active && !old.active) replay();
    if (!widget.active && old.active) _c.stop();
  }

  void _cue() {
    final cues = widget.scene.cues;
    for (var i = 0; i < cues.length; i++) {
      if (!_fired.contains(i) && _c.value >= cues[i].$1) {
        _fired.add(i);
        switch (cues[i].$2) {
          case 'pour':
            Sfx.pour();
            HapticFeedback.lightImpact();
          case 'thud':
            Sfx.thud();
            HapticFeedback.mediumImpact();
          case 'snip':
            Sfx.snip();
            HapticFeedback.selectionClick();
          case 'whoosh':
            Sfx.whoosh();
          default:
            Sfx.pop();
            HapticFeedback.lightImpact();
        }
      }
    }
  }

  void replay() {
    _fired.clear();
    _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    _idle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: replay,
        child: Container(
          height: widget.height,
          decoration: BoxDecoration(
            gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF2E4A80), Color(0xFF1B2A4A)]),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: Colors.white24, width: 1.5),
          ),
          child: AnimatedBuilder(
            animation: Listenable.merge([_c, _idle]),
            // the idle controller keeps the water surface moving after the scene ends
            builder: (_, __) => CustomPaint(
              size: Size.infinite,
              painter: _ScenePainter(widget.scene, _c.value, _idle.value),
            ),
          ),
        ),
      );
}

// ---------------------------------------------------------------------------
// Topics
// ---------------------------------------------------------------------------

class TheoryStep {
  final String text, formula;
  final Scene Function() scene;
  TheoryStep(this.formula, this.text, this.scene);
}

class Topic {
  final String id, emoji, title;
  final List<TheoryStep> steps;
  Topic(this.id, this.emoji, this.title, this.steps);
}

final topics = <String, Topic>{
  'frac': Topic('frac', '🍕', 'Ułamki — części całości', [
    TheoryStep('½ = połowa', 'Całą pizzę dzielimy na 2 RÓWNE części. Jedna z nich to jedna druga — ½, czyli połowa.',
        () => FracScene('pizza', 2, 1)),
    TheoryStep('¼ = ćwierć', 'Teraz dzielimy na 4 równe części. Jedna część to jedna czwarta — ¼. Mówimy też: ćwierć.',
        () => FracScene('pizza', 4, 1)),
    TheoryStep('1/3', 'Na 3 równe części: jeden kawałek to jedna trzecia. Dolna liczba mówi, na ile części dzielimy całość.',
        () => FracScene('pizza', 3, 1)),
    TheoryStep('¾', 'Czekolada ma 4 równe kawałki. Bierzemy 3 z nich: to trzy czwarte — ¾. Górna liczba mówi, ile części bierzemy.',
        () => FracScene('bar', 4, 3)),
    TheoryStep('½ > ¼', 'Im na więcej części dzielimy, tym mniejszy jest jeden kawałek. Połowa czekolady jest większa niż ćwierć.',
        () => FracScene('compare', 2, 4)),
    TheoryStep('¼ z 12 = 3', 'Żeby znaleźć ¼ z 12 cukierków, dzielimy je na 4 równe talerzyki: 12 : 4 = 3. Na jednym talerzyku są 3.',
        () => GroupScene(12, 4)),
    TheoryStep('½ z 10 = 5', 'Połowa z 10 to 10 : 2 = 5. Połowę znajdujemy, dzieląc przez 2.', () => GroupScene(10, 2)),
  ]),
  'cap': Topic('cap', '🧃', 'Pojemność — litry', [
    TheoryStep('1 l · ½ l · ¼ l',
        'Pojemność mówi, ile płynu zmieści naczynie. Mierzymy ją w litrach (l). Tu są butelki: litrowa, półlitrowa i ćwierćlitrowa.',
        () => VesselsScene([1, .5, .25], ['1 l', '½ l', '¼ l'])),
    TheoryStep('½ l + ½ l = 1 l', 'Przelewamy dwie butelki po ½ l do butelki litrowej. Jest pełna! Dwie połówki to cały litr.',
        () => PourScene(src: .5, fill: .5, dsts: [1], times: 2, srcLabel: '½ l', dstLabels: ['1 l'], marks: ['½ l', '1 l'])),
    TheoryStep('4 × ¼ l = 1 l', 'Ćwierćlitrową butelkę trzeba przelać aż 4 razy, żeby napełnić litr.',
        () => PourScene(src: .25, fill: .25, dsts: [1], times: 4, srcLabel: '¼ l', dstLabels: ['1 l'], marks: ['¼', '½', '¾', '1 l'])),
    TheoryStep('1 l to 1/3 z 3 l',
        'Wlewamy 1 l wody do słoja 3 l. Woda zajmuje 1 z 3 równych części słoja — to jedna trzecia.',
        () => PourScene(src: 1, fill: 1, dsts: [3], srcLabel: '1 l', dstLabels: ['3 l'], marks: ['1 l', '2 l', '3 l'], result: (1, 3))),
    TheoryStep('3 × 1 l = 3 l', 'Żeby napełnić cały słój 3 l, przelewamy butelkę litrową 3 razy: 3 × 1 l = 3 l.',
        () => PourScene(src: 1, fill: 1, dsts: [3], times: 3, srcLabel: '1 l', dstLabels: ['3 l'], marks: ['1 l', '2 l', '3 l'])),
    TheoryStep('1 l = 4 szklanki po ¼ l', 'Z dzbanka 1 l nalewamy szklanki po ¼ l. Wystarczy na 4 szklanki: 1 l : ¼ l = 4.',
        () => PourScene(src: 1, fill: .25, dsts: [.25, .25, .25, .25], times: 4, refill: false, srcLabel: '1 l', dstLabels: ['¼', '¼', '¼', '¼'])),
    TheoryStep('1 l = 1000 ml', 'Małe ilości mierzymy w mililitrach (ml). 1 l = 1000 ml, ½ l = 500 ml, ¼ l = 250 ml.',
        () => VesselsScene([1, .5, .25], ['1000 ml', '500 ml', '250 ml'])),
  ]),
  'mass': Topic('mass', '⚖️', 'Masa — kilogramy', [
    TheoryStep('1 kg = ½ kg + ½ kg', 'Na lewej szalce mąka 1 kg. Na prawą kładziemy torebki po ½ kg. Przy dwóch waga jest w równowadze!',
        () => ScaleScene([(1, '1 kg', 'bag')], [(.5, '½ kg', 'bag'), (.5, '½ kg', 'bag')])),
    TheoryStep('1 kg = 4 × ¼ kg', 'Torebek po ¼ kg potrzeba aż 4, żeby zrównoważyć 1 kg.',
        () => ScaleScene([(1, '1 kg', 'bag')], [(.25, '¼ kg', 'bag'), (.25, '¼ kg', 'bag'), (.25, '¼ kg', 'bag'), (.25, '¼ kg', 'bag')])),
    TheoryStep('½ kg = 2 × ¼ kg', 'Pół kilograma to tyle, co dwie ćwiartki: ¼ kg + ¼ kg = ½ kg.',
        () => ScaleScene([(.5, '½ kg', 'bag')], [(.25, '¼ kg', 'bag'), (.25, '¼ kg', 'bag')])),
    TheoryStep('1 kg = 100 dag', 'Lżejsze rzeczy ważymy w dekagramach (dag). 1 kg = 100 dag, więc ½ kg = 50 dag, a ¼ kg = 25 dag.',
        () => ScaleScene([(1, '1 kg', 'bag')], [(.5, '50 dag', 'weight'), (.25, '25 dag', 'weight'), (.25, '25 dag', 'weight')])),
    TheoryStep('1 kg = 1000 g', 'Najmniejsze masy podajemy w gramach (g). 1 kg = 1000 g, a 1 dag = 10 g.',
        () => ScaleScene([(1, '1 kg', 'bag')], [(.5, '500 g', 'weight'), (.5, '500 g', 'weight')])),
    TheoryStep('1 kg = 1 kg', 'Co jest cięższe: 1 kg piórek czy 1 kg żelaza? Waży tyle samo! Piórek jest po prostu dużo więcej.',
        () => ScaleScene([(1, '1 kg', 'emoji🪶')], [(1, '1 kg', 'emoji🔩')])),
  ]),
  'len': Topic('len', '📏', 'Długość — metry', [
    TheoryStep('1 m = 100 cm', 'Metrowa tasiemka leży na linijce. 1 metr (1 m) to 100 centymetrów (100 cm).', () => RibbonScene(100, [100])),
    TheoryStep('½ m = 50 cm', 'Przecinamy metr na 2 równe części: 100 : 2 = 50. Pół metra to 50 cm.', () => RibbonScene(100, [50, 50], highlight: 0)),
    TheoryStep('¼ m = 25 cm',
        'Dzielimy tasiemkę na 4 równe kawałki: 100 : 4 = 25. Każdy kawałek ma 25 cm — to ¼ metra.',
        () => RibbonScene(100, [25, 25, 25, 25], highlight: 0)),
    TheoryStep('4 × 25 cm = 1 m', 'Sprawdzamy mnożeniem: 4 × 25 cm = 100 cm = 1 m. Wszystkie kawałki razem to znowu cały metr.',
        () => RibbonScene(100, [25, 25, 25, 25])),
    TheoryStep('100 : 5 = 20 cm', 'Na 5 równych części? 100 : 5 = 20. Każdy kawałek ma 20 cm.', () => RibbonScene(100, [20, 20, 20, 20, 20], highlight: 0)),
    TheoryStep('200 − 50 = 150 cm',
        'Ola ma 2 m tasiemki, czyli 200 cm. Odcina 50 cm. Zostaje 200 − 50 = 150 cm, czyli 1 m 50 cm.',
        () => RibbonScene(200, [50, 150], highlight: 1, every: 50)),
    TheoryStep('1 cm = 10 mm', 'Jeden centymetr dzieli się na 10 milimetrów (mm). A 1 km = 1000 m.', () => RibbonScene(10, [10], unit: 'mm', every: 1)),
  ]),
  'word': Topic('word', '🧠', 'Zadania z treścią', [
    TheoryStep('4 kroki', 'Tak rozwiązujemy każde zadanie z treścią — powoli, krok po kroku.',
        () => StepsScene([
              ('📖', 'Czytam zadanie dwa razy'),
              ('🔍', 'Szukam liczb i jednostek'),
              ('🧮', 'Wybieram działanie'),
              ('✅', 'Odpowiadam z jednostką'),
            ])),
    TheoryStep('10 l : 2 l = 5', 'Wiadro ma 10 l. Ile butelek po 2 l trzeba wlać, żeby je napełnić? Liczymy: 10 : 2 = 5 butelek.',
        () => PourScene(src: 2, fill: 2, dsts: [10], times: 5, srcLabel: '2 l', dstLabels: ['10 l'], marks: ['2', '4', '6', '8', '10 l'])),
    TheoryStep('2 × ½ kg = 1 kg', 'Mama kupiła 2 torebki mąki po ½ kg. Ile to razem? ½ kg + ½ kg = 1 kg.',
        () => ScaleScene([(1, '1 kg', 'weight')], [(.5, '½ kg', 'bag'), (.5, '½ kg', 'bag')])),
    TheoryStep('100 : 4 = 25 cm', 'Tasiemkę 1 m dzielimy na 4 kokardki. Najpierw zamieniamy: 1 m = 100 cm. Potem dzielimy: 100 : 4 = 25 cm.',
        () => RibbonScene(100, [25, 25, 25, 25], highlight: 0)),
    TheoryStep('Sprawdzam: 3 × 4 = 12', 'Wynik dzielenia zawsze sprawdzamy mnożeniem: 12 : 4 = 3, bo 3 × 4 = 12.', () => GroupScene(12, 4)),
  ]),
};

Future<void> showTheory(BuildContext context, String id, {int step = 0}) {
  Sfx.whoosh();
  return Navigator.of(context).push(MaterialPageRoute(builder: (_) => TheoryScreen(topic: topics[id]!, start: step)));
}

class TheoryScreen extends StatefulWidget {
  final Topic topic;
  final int start;
  const TheoryScreen({super.key, required this.topic, this.start = 0});
  @override
  State<TheoryScreen> createState() => _TheoryScreenState();
}

class _TheoryScreenState extends State<TheoryScreen> {
  late final PageController _pc = PageController(initialPage: widget.start);
  late int _i = widget.start;
  final _keys = <int, GlobalKey<AnimatedSceneViewState>>{};
  late final _scenes = [for (final s in widget.topic.steps) s.scene()];

  @override
  void dispose() {
    Sfx.stopReading();
    _pc.dispose();
    super.dispose();
  }

  void _go(int d) {
    final n = _i + d;
    if (n < 0) return;
    if (n >= widget.topic.steps.length) {
      Sfx.correct();
      Navigator.of(context).pop();
      return;
    }
    Sfx.tap();
    _pc.animateToPage(n, duration: Duration(milliseconds: 350), curve: Curves.easeOutCubic);
  }

  @override
  Widget build(BuildContext context) {
    final steps = widget.topic.steps;
    final last = _i == steps.length - 1;
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF2B1F5C), Color(0xFF13203B)]),
        ),
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: 560),
              child: Column(children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(14, 8, 14, 4),
                  child: Row(children: [
                    CloseBtn(onTap: () => Navigator.of(context).pop(), label: '✕'),
                    SizedBox(width: 10),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(tr('🎬 Teoria'), style: nunito(13, weight: FontWeight.w900, color: C.coin)),
                        Text('${widget.topic.emoji} ${widget.topic.title}',
                            maxLines: 1, overflow: TextOverflow.ellipsis, style: baloo(22, color: Colors.white)),
                      ]),
                    ),
                    IconButton(
                      tooltip: tr('Przeczytaj na głos'),
                      onPressed: () => Sfx.read(steps[_i].text),
                      icon: Text('🔊', style: TextStyle(fontSize: 24)),
                    ),
                  ]),
                ),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  child: Row(children: [
                    for (var j = 0; j < steps.length; j++)
                      Expanded(
                        child: AnimatedContainer(
                          duration: Duration(milliseconds: 250),
                          height: 8,
                          margin: EdgeInsets.only(left: j == 0 ? 0 : 5),
                          decoration: BoxDecoration(
                            color: j < _i ? C.ok : (j == _i ? C.coin : Colors.white24),
                            borderRadius: BorderRadius.circular(9),
                          ),
                        ),
                      ),
                  ]),
                ),
                Expanded(
                  child: PageView.builder(
                    controller: _pc,
                    itemCount: steps.length,
                    onPageChanged: (v) {
                      Sfx.stopReading();
                      HapticFeedback.selectionClick();
                      setState(() => _i = v);
                    },
                    itemBuilder: (_, j) {
                      final s = steps[j];
                      final key = _keys.putIfAbsent(j, () => GlobalKey<AnimatedSceneViewState>());
                      return ListView(padding: EdgeInsets.fromLTRB(14, 6, 14, 10), children: [
                        AnimatedSceneView(_scenes[j], key: key, active: j == _i, height: 250),
                        SizedBox(height: 4),
                        Text(tr('Dotknij obrazka, żeby zobaczyć jeszcze raz'),
                            textAlign: TextAlign.center, style: nunito(12, weight: FontWeight.w700, color: Colors.white54)),
                        SizedBox(height: 10),
                        Panel(
                          padding: EdgeInsets.all(16),
                          child: Column(children: [
                            FittedBox(fit: BoxFit.scaleDown, child: Text(s.formula, style: baloo(34, color: C.gemDark))),
                            SizedBox(height: 8),
                            Text(s.text, textAlign: TextAlign.center, style: nunito(18, weight: FontWeight.w700)),
                          ]),
                        ),
                      ]);
                    },
                  ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(14, 4, 14, 14),
                  child: Row(children: [
                    if (_i > 0) ...[
                      SizedBox(width: 64, child: Btn('‹', () => _go(-1), kind: BtnKind.secondary, expand: true)),
                      SizedBox(width: 10),
                    ],
                    SizedBox(width: 64, child: Btn('🔁', () => _keys[_i]?.currentState?.replay(), kind: BtnKind.secondary, expand: true)),
                    SizedBox(width: 10),
                    Expanded(child: Btn(last ? tr('Rozumiem! ✓') : tr('Dalej ›'), () => _go(1), kind: last ? BtnKind.success : BtnKind.primary, expand: true)),
                  ]),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

/// Picture for a question: `frac:pizza:n:k`, `frac:bar:n:k`, `jug:capMl:fillMl:parts`, `ribbon:total:a,b,c`.
Scene? sceneFromSpec(String spec) {
  final p = spec.split(':');
  switch (p[0]) {
    case 'frac':
      return FracScene(p[1], int.parse(p[2]), int.parse(p[3]));
    case 'jug':
      final cap = int.parse(p[1]) / 1000, fill = int.parse(p[2]) / 1000, parts = int.parse(p[3]);
      return _JugScene(cap, fill, parts);
    case 'ribbon':
      return RibbonScene(int.parse(p[1]), [for (final x in p[2].split(',')) int.parse(x)]);
  }
  return null;
}

class _JugScene extends Scene {
  final double cap, fill;
  final int parts;
  _JugScene(this.cap, this.fill, this.parts);
  @override
  double get seconds => 1;
  @override
  void paint(Canvas c, double t) {
    final r = Rect.fromLTWH(110, 50, 100, 176);
    _vessel(c, r, fill / cap, 0, marks: [for (var i = 1; i <= parts; i++) ''], label: '${_fmt(cap)} l');
  }

  String _fmt(double v) => v == v.roundToDouble() ? '${v.round()}' : (v == .5 ? '½' : (v == .25 ? '¼' : '$v'));
}

/// Is this a fraction/measure picture spec (used as an answer option)?
bool isTheorySpec(String s) => s.startsWith('frac:') || s.startsWith('jug:') || s.startsWith('ribbon:');
