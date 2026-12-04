import 'dart:math' as math;

import 'package:flutter/material.dart';

// ---------------------------------------------------------------------------
// Confetti
// ---------------------------------------------------------------------------

class ConfettiBurst extends StatefulWidget {
  final int count;
  const ConfettiBurst({super.key, this.count = 36});
  @override
  State<ConfettiBurst> createState() => _ConfettiBurstState();
}

class _ConfettiBurstState extends State<ConfettiBurst> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1300))
    ..forward();
  late final List<List<double>> _p = _make();

  List<List<double>> _make() {
    final r = math.Random();
    return List.generate(
        widget.count, (_) => [r.nextDouble() * 2 - 1, -(r.nextDouble() * 1.2 + .6), r.nextDouble(), r.nextDouble()]);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: AnimatedBuilder(
          animation: _c,
          builder: (_, __) => CustomPaint(size: Size.infinite, painter: _ConfettiPainter(_p, _c.value)),
        ),
      );
}

class _ConfettiPainter extends CustomPainter {
  final List<List<double>> p;
  final double t;
  _ConfettiPainter(this.p, this.t);
  static const _cols = [
    Color(0xFFFF5A3C),
    Color(0xFFFFC928),
    Color(0xFF2AA7F5),
    Color(0xFF34C759),
    Color(0xFF7C5CFF),
    Color(0xFFFF7AB6)
  ];
  @override
  void paint(Canvas c, Size s) {
    if (t >= 1) return;
    final o = Offset(s.width / 2, s.height * .45);
    for (var i = 0; i < p.length; i++) {
      final q = p[i];
      final x = o.dx + q[0] * 260 * t;
      final y = o.dy + q[1] * 420 * t + 620 * t * t;
      c.save();
      c.translate(x, y);
      c.rotate(q[2] * 6 + t * 8);
      c.drawRect(const Rect.fromLTWH(-5, -3, 10, 6),
          Paint()..color = _cols[i % _cols.length].withValues(alpha: (1 - t).clamp(0.0, 1.0).toDouble()));
      c.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter old) => old.t != t;
}

// ---------------------------------------------------------------------------
// Treasure chest
// ---------------------------------------------------------------------------

class ChestArt extends StatelessWidget {
  final double open; // 0 closed … 1 open
  final double size;
  const ChestArt({super.key, this.open = 0, this.size = 120});
  @override
  Widget build(BuildContext context) => CustomPaint(size: Size(size, size), painter: _ChestPainter(open));
}

class _ChestPainter extends CustomPainter {
  final double open;
  _ChestPainter(this.open);
  @override
  void paint(Canvas c, Size s) {
    c.scale(s.width / 120);
    const wood = Color(0xFF9C6B43), woodD = Color(0xFF7A4E2D), gold = Color(0xFFFFC928), goldD = Color(0xFFE09A00);
    c.drawOval(Rect.fromCenter(center: const Offset(60, 112), width: 100, height: 10), Paint()..color = Colors.black26);
    if (open > 0) {
      c.drawCircle(
          const Offset(60, 52), 30 + 26 * open, Paint()..color = const Color(0xFFFFF3A6).withValues(alpha: .55 * open));
      for (final (x, col) in [(44.0, const Color(0xFF7C5CFF)), (60.0, gold), (76.0, const Color(0xFF2AA7F5))]) {
        c.drawRRect(
            RRect.fromRectAndRadius(
                Rect.fromCenter(center: Offset(x, 58 - 22 * open), width: 12, height: 12), const Radius.circular(3)),
            Paint()..color = col);
      }
    }
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(14, 56, 92, 52), const Radius.circular(8)), Paint()..color = wood);
    for (final y in [70.0, 86.0]) {
      c.drawRect(Rect.fromLTWH(18, y, 84, 3), Paint()..color = woodD);
    }
    c.drawRect(const Rect.fromLTWH(14, 56, 92, 8), Paint()..color = goldD);
    for (final x in [22.0, 90.0]) {
      c.drawRect(Rect.fromLTWH(x, 56, 8, 52), Paint()..color = gold);
    }
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(52, 62, 16, 18), const Radius.circular(4)), Paint()..color = gold);
    c.drawRect(const Rect.fromLTWH(58, 68, 4, 7), Paint()..color = woodD);
    c.save();
    c.translate(60, 56);
    c.translate(0, -18 * open);
    c.rotate(-0.5 * open);
    final lid = RRect.fromRectAndCorners(const Rect.fromLTWH(-48, -26, 96, 28),
        topLeft: const Radius.circular(22), topRight: const Radius.circular(22));
    c.drawRRect(lid, Paint()..color = wood);
    c.drawRect(const Rect.fromLTWH(-38, -26, 8, 28), Paint()..color = gold);
    c.drawRect(const Rect.fromLTWH(30, -26, 8, 28), Paint()..color = gold);
    c.drawRect(const Rect.fromLTWH(-48, -4, 96, 6), Paint()..color = goldD);
    c.restore();
  }

  @override
  bool shouldRepaint(covariant _ChestPainter old) => old.open != open;
}
