import 'dart:math';

import 'package:flutter/material.dart';

import 'theme.dart';

enum BtnKind { primary, secondary, success }

class Btn extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final BtnKind kind;
  final bool expand;
  final bool cyrillic;
  const Btn(this.label, this.onTap, {super.key, this.kind = BtnKind.primary, this.expand = false, this.cyrillic = false});

  @override
  Widget build(BuildContext context) {
    final (bg, shadow, fg) = switch (kind) {
      BtnKind.primary => (C.red, C.redDark, Colors.white),
      BtnKind.success => (C.ok, C.okDark, Colors.white),
      BtnKind.secondary => (C.card, C.line, C.ink),
    };
    final enabled = onTap != null;
    final child = Container(
      constraints: const BoxConstraints(minHeight: 52),
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
        border: kind == BtnKind.secondary ? Border.all(color: C.line, width: 2) : null,
        boxShadow: [BoxShadow(color: shadow, offset: const Offset(0, 4))],
      ),
      alignment: expand ? Alignment.center : null,
      child: Text(label, textAlign: TextAlign.center, style: nunito(18, weight: FontWeight.w800, color: fg)),
    );
    return Opacity(
      opacity: enabled ? 1 : .5,
      child: Semantics(
        button: true,
        child: GestureDetector(
          onTap: onTap,
          child: MouseRegion(
            cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
            child: expand ? SizedBox(width: double.infinity, child: child) : child,
          ),
        ),
      ),
    );
  }
}

class Panel extends StatelessWidget {
  final Widget child;
  final Color color;
  final EdgeInsets padding;
  const Panel({super.key, required this.child, this.color = C.card, this.padding = const EdgeInsets.all(18)});
  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: padding,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(22),
          boxShadow: const [BoxShadow(color: C.line, offset: Offset(0, 2))],
        ),
        child: child,
      );
}

/// 4×3 number pad. Keys: '0'-'9', 'del', 'ok'.
class Keypad extends StatelessWidget {
  final void Function(String key) onKey;
  final String goLabel;
  const Keypad({super.key, required this.onKey, this.goLabel = 'OK'});

  Widget _key(String k) {
    final go = k == 'ok';
    final label = go ? goLabel : (k == 'del' ? '⌫' : k);
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.all(5),
        child: Semantics(
          button: true,
          label: k == 'del' ? 'Usuń' : label,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => onKey(k),
            child: Container(
              height: 64,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: go ? C.ok : C.card,
                borderRadius: BorderRadius.circular(18),
                boxShadow: [BoxShadow(color: go ? C.okDark : C.line, offset: const Offset(0, 4))],
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(label, style: baloo(go && label.length > 2 ? 24 : 30, color: go ? Colors.white : C.ink)),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const rows = [
      ['1', '2', '3'],
      ['4', '5', '6'],
      ['7', '8', '9'],
      ['del', '0', 'ok'],
    ];
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 380),
      child: Column(children: [for (final r in rows) Row(children: [for (final k in r) _key(k)])]),
    );
  }
}

class CoinIcon extends StatelessWidget {
  final double size;
  const CoinIcon({super.key, this.size = 26});
  @override
  Widget build(BuildContext context) => CustomPaint(size: Size.square(size), painter: _CoinPainter());
}

class _CoinPainter extends CustomPainter {
  @override
  void paint(Canvas c, Size s) {
    final u = s.width / 26;
    c.drawCircle(Offset(13 * u, 13 * u), 12 * u, Paint()..color = C.coinDark);
    c.drawCircle(Offset(13 * u, 12 * u), 11 * u, Paint()..color = C.coin);
    c.drawCircle(
        Offset(13 * u, 12 * u),
        7.5 * u,
        Paint()
          ..color = C.coinDark
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2 * u);
    final p = Path();
    for (var i = 0; i < 10; i++) {
      final r = (i.isEven ? 4.6 : 2.0) * u;
      final a = -pi / 2 + i * pi / 5;
      final o = Offset(13 * u + r * cos(a), 12 * u + r * sin(a));
      i == 0 ? p.moveTo(o.dx, o.dy) : p.lineTo(o.dx, o.dy);
    }
    c.drawPath(p..close(), Paint()..color = const Color(0xFFFFF6C9));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class BalancePill extends StatelessWidget {
  final int points;
  const BalancePill(this.points, {super.key});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.fromLTRB(8, 6, 14, 6),
        decoration: BoxDecoration(color: C.card, borderRadius: BorderRadius.circular(99)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          const CoinIcon(),
          const SizedBox(width: 6),
          Text('$points', style: nunito(17, weight: FontWeight.w800)),
        ]),
      );
}

/// rows × cols dots — shows what a multiplication means.
class DotGrid extends StatelessWidget {
  final int rows, cols;
  final Color bg;
  const DotGrid(this.rows, this.cols, {super.key, this.bg = C.card});
  @override
  Widget build(BuildContext context) {
    if (rows <= 0 || cols <= 0 || rows > 10 || cols > 10) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(14)),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var r = 0; r < rows; r++)
            Padding(
              padding: EdgeInsets.only(top: r == 0 ? 0 : 5),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                for (var c = 0; c < cols; c++)
                  Container(
                    width: 14,
                    height: 14,
                    margin: EdgeInsets.only(left: c == 0 ? 0 : 5),
                    decoration: BoxDecoration(
                      color: r.isEven ? C.coin : C.sky,
                      shape: BoxShape.circle,
                    ),
                  ),
              ]),
            ),
        ],
      ),
    );
  }
}

/// Glass coin jar filled to [fill] (0..1).
class CoinJar extends StatelessWidget {
  final double fill;
  final double width;
  const CoinJar(this.fill, {super.key, this.width = 150});
  @override
  Widget build(BuildContext context) => Semantics(
        label: 'Skarbonka wypełniona w ${(fill * 100).round()}%',
        child: CustomPaint(size: Size(width, width * 1.1), painter: _JarPainter(fill.clamp(0, 1).toDouble())),
      );
}

class _JarPainter extends CustomPainter {
  final double f;
  _JarPainter(this.f);
  @override
  void paint(Canvas c, Size s) {
    c.scale(s.width / 200, s.height / 220);
    final body = Path()
      ..moveTo(40, 50)
      ..lineTo(160, 50)
      ..quadraticBezierTo(174, 50, 174, 66)
      ..lineTo(174, 186)
      ..quadraticBezierTo(174, 208, 152, 208)
      ..lineTo(48, 208)
      ..quadraticBezierTo(26, 208, 26, 186)
      ..lineTo(26, 66)
      ..quadraticBezierTo(26, 50, 40, 50)
      ..close();
    c.drawOval(Rect.fromCenter(center: const Offset(100, 212), width: 156, height: 14), Paint()..color = Colors.black26);
    c.drawPath(body, Paint()..color = Colors.white.withValues(alpha: .28));
    c.save();
    c.clipPath(body);
    final h = 150 * f;
    c.drawRect(Rect.fromLTWH(20, 208 - h, 170, h + 10), Paint()..color = const Color(0x99FFE07A));
    final n = (h / 16).floor();
    for (var i = 0; i < n; i++) {
      final y = 200 - i * 16.0;
      final x1 = 80.0 + ((i * 23) % 40) - 20, x2 = 120.0 + ((i * 17) % 30) - 15;
      for (final (x, w, dy) in [(x1, 32.0, 0.0), (x2, 28.0, -4.0)]) {
        c.drawOval(Rect.fromCenter(center: Offset(x, y + dy), width: w, height: 12), Paint()..color = C.coinDark);
        c.drawOval(Rect.fromCenter(center: Offset(x, y + dy - 2), width: w, height: 12), Paint()..color = C.coin);
      }
    }
    c.restore();
    c.drawPath(
        body,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4);
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(52, 30, 96, 22), const Radius.circular(8)), Paint()..color = C.red);
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(82, 36, 36, 6), const Radius.circular(3)), Paint()..color = C.redDark);
    final shine = Path()
      ..moveTo(50, 70)
      ..quadraticBezierTo(44, 110, 50, 180);
    c.drawPath(
        shine,
        Paint()
          ..color = Colors.white60
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6
          ..strokeCap = StrokeCap.round);
  }

  @override
  bool shouldRepaint(covariant _JarPainter old) => old.f != f;
}

/// Floating "+10" / "−2" after an answer.
class PointsPop extends StatelessWidget {
  final int points;
  const PointsPop(this.points, {super.key});
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 900),
        curve: Curves.easeOut,
        builder: (_, v, __) => Opacity(
          opacity: 1 - v,
          child: Transform.translate(
            offset: Offset(0, -90 * v),
            child: Text(points > 0 ? '+$points' : '−${points.abs()}',
                style: baloo(44, color: points > 0 ? C.coinDark : C.bad)),
          ),
        ),
      );
}


class GemChip extends StatelessWidget {
  final int gems;
  const GemChip(this.gems, {super.key});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.fromLTRB(10, 6, 14, 6),
        decoration: BoxDecoration(color: C.card, borderRadius: BorderRadius.circular(99)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          const Text('💎', style: TextStyle(fontSize: 18)),
          const SizedBox(width: 6),
          Text('$gems', style: nunito(17, weight: FontWeight.w800)),
        ]),
      );
}

class CloseBtn extends StatelessWidget {
  final VoidCallback onTap;
  final String label;
  const CloseBtn({super.key, required this.onTap, this.label = '✕'});
  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: label == '✕' ? 'Zamknij' : 'Wstecz',
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: C.card, borderRadius: BorderRadius.circular(12)),
            child: Text(label, style: nunito(label == '✕' ? 18 : 28, weight: FontWeight.w800)),
          ),
        ),
      );
}
