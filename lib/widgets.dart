import 'dart:math';
import 'i18n.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'progress.dart' show openShop;
import 'sound.dart';
import 'theme.dart';

// ============================================================================
// Materials — see docs/DESIGN.md ("Skarbiec", hyper-real tactile)
// ============================================================================

class Candy {
  final List<Color> body;
  final Color lip, text;
  const Candy(this.body, this.lip, this.text);
  static const red = Candy([Color(0xFFFF8466), Color(0xFFFF4E31), Color(0xFFE5381C)], Color(0xFFA9260F), Colors.white);
  static const green = Candy([Color(0xFF5BE39A), Color(0xFF25BD6A), Color(0xFF179654)], Color(0xFF0F6B3A), Colors.white);
  static const purple = Candy([Color(0xFFA48CFF), Color(0xFF7C5CFF), Color(0xFF5C3EE0)], Color(0xFF3F2AA3), Colors.white);
  static const gold = Candy([Color(0xFFFFE68A), Color(0xFFFFC928), Color(0xFFE8A200)], Color(0xFFA26C00), C.ink);
  static const porcelain = Candy([Color(0xFFFFFFFF), Color(0xFFF3F6FB), Color(0xFFE3EAF4)], Color(0xFFAEBCD0), C.ink);
}

const e1 = [
  BoxShadow(color: Color(0x1F000000), offset: Offset(0, 1), blurRadius: 2),
  BoxShadow(color: Color(0x59050B1A), offset: Offset(0, 8), blurRadius: 18),
];
const e2 = [
  BoxShadow(color: Color(0x24000000), offset: Offset(0, 2), blurRadius: 4),
  BoxShadow(color: Color(0x73050B1A), offset: Offset(0, 16), blurRadius: 32),
];

/// Pressable physical surface: sinks on its lip, springs back, shows a ripple.
class Tactile extends StatefulWidget {
  final Candy candy;
  final double radius, lip;
  final VoidCallback? onTap;
  final Widget child;
  final EdgeInsets padding;
  final bool selection; // selectionClick haptic (keys) vs lightImpact (buttons)
  final String? semanticLabel;
  Tactile({
    super.key,
    required this.candy,
    required this.child,
    this.onTap,
    this.radius = 18,
    this.lip = 6,
    this.padding = EdgeInsets.zero,
    this.selection = false,
    this.semanticLabel,
  });
  @override
  State<Tactile> createState() => _TactileState();
}

class _TactileState extends State<Tactile> with TickerProviderStateMixin {
  late final AnimationController _press = AnimationController(
      vsync: this, duration: Duration(milliseconds: 70), reverseDuration: Duration(milliseconds: 260));
  late final AnimationController _ripple = AnimationController(vsync: this, duration: Duration(milliseconds: 420));
  Offset _at = Offset.zero;

  @override
  void dispose() {
    _press.dispose();
    _ripple.dispose();
    super.dispose();
  }

  bool get _enabled => widget.onTap != null;

  void _down(TapDownDetails d) {
    if (!_enabled) return;
    _at = d.localPosition;
    _press.forward();
    _ripple.forward(from: 0);
    widget.selection ? HapticFeedback.selectionClick() : HapticFeedback.lightImpact();
  }

  void _up() => _press.reverse();

  @override
  Widget build(BuildContext context) {
    final c = widget.candy;
    final r = BorderRadius.circular(widget.radius);
    return Semantics(
      button: true,
      enabled: _enabled,
      label: widget.semanticLabel,
      child: MouseRegion(
        cursor: _enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: _down,
          onTapUp: (_) {
            _up();
            if (widget.onTap != null) Sfx.tap();
            widget.onTap?.call();
          },
          onTapCancel: _up,
          child: AnimatedBuilder(
            animation: Listenable.merge([_press, _ripple]),
            builder: (context, child) {
              final p = _press.status == AnimationStatus.reverse
                  ? Curves.easeOutBack.transform(_press.value.clamp(0.0, 1.0)).clamp(0.0, 1.2).toDouble()
                  : Curves.easeOut.transform(_press.value);
              final lip = (widget.lip - (widget.lip - 1) * p).clamp(0.0, widget.lip).toDouble();
              return Opacity(
                opacity: _enabled ? 1 : .55,
                child: Padding(
                  padding: EdgeInsets.only(top: widget.lip - lip, bottom: lip),
                  child: Transform.scale(
                    scale: 1 - .03 * p,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: r,
                        gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: c.body),
                        boxShadow: [
                          BoxShadow(color: c.lip, offset: Offset(0, lip)),
                          BoxShadow(
                              color: Colors.black.withValues(alpha: .28 * (1 - .5 * p)),
                              offset: Offset(0, lip + 6 - 4 * p),
                              blurRadius: max(2, 16 - 8 * p)),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: r,
                        child: Stack(children: [
                          Positioned(
                            left: 6,
                            right: 6,
                            top: 3,
                            height: 18,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(max(4, widget.radius - 4)),
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [Colors.white.withValues(alpha: .55), Colors.white.withValues(alpha: 0)],
                                ),
                              ),
                            ),
                          ),
                          if (_ripple.isAnimating)
                            Positioned.fill(
                              child: CustomPaint(painter: _RipplePainter(_at, Curves.easeOut.transform(_ripple.value))),
                            ),
                          Padding(padding: widget.padding, child: child),
                        ]),
                      ),
                    ),
                  ),
                ),
              );
            },
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

class _RipplePainter extends CustomPainter {
  final Offset at;
  final double t;
  _RipplePainter(this.at, this.t);
  @override
  void paint(Canvas c, Size s) {
    c.drawCircle(at, s.longestSide * 1.2 * t, Paint()..color = Colors.white.withValues(alpha: .35 * (1 - t)));
  }

  @override
  bool shouldRepaint(covariant _RipplePainter old) => old.t != t;
}

// ============================================================================
// Buttons, cards, keypad
// ============================================================================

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
    final candy = switch (kind) {
      BtnKind.primary => Candy.red,
      BtnKind.success => Candy.green,
      BtnKind.secondary => Candy.porcelain,
    };
    final text = Text(
      label,
      textAlign: TextAlign.center,
      style: nunito(18, weight: FontWeight.w800, color: candy.text).copyWith(
        shadows: candy.text == Colors.white ? [Shadow(color: candy.lip, offset: Offset(0, 1.5))] : null,
      ),
    );
    final b = Tactile(
      candy: candy,
      onTap: onTap,
      radius: 18,
      lip: 6,
      semanticLabel: label,
      padding: EdgeInsets.symmetric(horizontal: 22, vertical: 15),
      child: expand ? Center(child: text) : text,
    );
    return expand ? SizedBox(width: double.infinity, child: b) : IntrinsicWidth(child: b);
  }
}

/// Porcelain card.
class Panel extends StatelessWidget {
  final Widget child;
  final Color color;
  final EdgeInsets padding;
  const Panel({super.key, required this.child, this.color = C.card, this.padding = const EdgeInsets.all(18)});
  @override
  Widget build(BuildContext context) {
    final white = color == C.card;
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: white ? [Color(0xFFFFFFFF), Color(0xFFEEF3FA)] : [Color.lerp(color, Colors.white, .3)!, color],
        ),
        boxShadow: e1,
      ),
      child: child,
    );
  }
}

/// 4×3 number pad of physical keys. Keys: '0'-'9', 'del', 'ok'.
class Keypad extends StatelessWidget {
  final void Function(String key) onKey;
  final String goLabel;
  const Keypad({super.key, required this.onKey, this.goLabel = 'OK'});

  Widget _key(String k) {
    final go = k == 'ok';
    final label = go ? goLabel : (k == 'del' ? '⌫' : k);
    return Expanded(
      child: Padding(
        padding: EdgeInsets.fromLTRB(5, 3, 5, 5),
        child: Tactile(
          candy: go ? Candy.green : Candy.porcelain,
          onTap: () => onKey(k),
          radius: 18,
          lip: 5,
          selection: true,
          semanticLabel: k == 'del' ? tr('Usuń') : label,
          child: SizedBox(
            height: 58,
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(label,
                    style: baloo(go && label.length > 2 ? 24 : 32, color: go ? Colors.white : C.ink).copyWith(
                      shadows: [Shadow(color: go ? Candy.green.lip : Colors.white, offset: Offset(0, 1.5))],
                    )),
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
      constraints: BoxConstraints(maxWidth: 380),
      child: Column(children: [for (final r in rows) Row(children: [for (final k in r) _key(k)])]),
    );
  }
}

class CloseBtn extends StatelessWidget {
  final VoidCallback onTap;
  final String label;
  const CloseBtn({super.key, required this.onTap, this.label = '✕'});
  @override
  Widget build(BuildContext context) => SizedBox(
        width: 46,
        child: Tactile(
          candy: Candy.porcelain,
          onTap: onTap,
          radius: 14,
          lip: 4,
          semanticLabel: label == '✕' ? tr('Zamknij') : tr('Wstecz'),
          child: SizedBox(
            height: 42,
            child: Center(child: Text(label, style: nunito(label == '✕' ? 18 : 28, weight: FontWeight.w800, height: 1))),
          ),
        ),
      );
}

// ============================================================================
// Gold coin
// ============================================================================

class CoinIcon extends StatelessWidget {
  final double size;
  const CoinIcon({super.key, this.size = 26});
  @override
  Widget build(BuildContext context) => CustomPaint(size: Size.square(size), painter: CoinPainter());
}

class CoinPainter extends CustomPainter {
  const CoinPainter();
  @override
  void paint(Canvas c, Size s) {
    final r = s.width / 2;
    final o = Offset(r, r);
    c.drawCircle(
        o + Offset(0, r * .12),
        r * .98,
        Paint()
          ..color = Colors.black.withValues(alpha: .25)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * .12));
    c.drawCircle(o + Offset(0, r * .08), r * .96, Paint()..color = Color(0xFFB87800));
    c.drawCircle(
        o,
        r * .94,
        Paint()
          ..shader = RadialGradient(
            center: Alignment(-.35, -.4),
            colors: [Color(0xFFFFF3B0), Color(0xFFFFD23F), Color(0xFFE09A00)],
            stops: [0, .55, 1],
          ).createShader(Rect.fromCircle(center: o, radius: r)));
    c.drawCircle(
        o,
        r * .68,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = r * .1
          ..color = Color(0xFFC98A00));
    c.drawCircle(
        o + Offset(-r * .02, -r * .03),
        r * .68,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = r * .05
          ..color = Color(0xFFFFF0A0));
    final p = Path();
    for (var i = 0; i < 10; i++) {
      final rr = (i.isEven ? .42 : .18) * r;
      final a = -pi / 2 + i * pi / 5;
      final pt = o + Offset(rr * cos(a), rr * sin(a));
      i == 0 ? p.moveTo(pt.dx, pt.dy) : p.lineTo(pt.dx, pt.dy);
    }
    p.close();
    c.drawPath(p.shift(Offset(r * .03, r * .04)), Paint()..color = Color(0xFFB87800));
    c.drawPath(p, Paint()..color = Color(0xFFFFF6C9));
    c.drawArc(
        Rect.fromCircle(center: o, radius: r * .8),
        pi * 1.05,
        pi * .45,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = r * .12
          ..color = Colors.white.withValues(alpha: .7));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Coin balance. Tapping it opens the rewards shop; with [hero] the pill flies into the shop's pill.
class BalancePill extends StatelessWidget {
  final int points;
  final bool hero;
  const BalancePill(this.points, {super.key, this.hero = false});
  @override
  Widget build(BuildContext context) {
    final pill = Semantics(
      button: true,
      label: tr('Sklep z nagrodami'),
      child: GestureDetector(onTap: () => openShop(context), child: _pill()),
    );
    return hero ? Hero(tag: 'balance', child: Material(type: MaterialType.transparency, child: pill)) : pill;
  }

  Widget _pill() => Container(
        padding: EdgeInsets.fromLTRB(5, 5, 10, 5),
        decoration: BoxDecoration(
          gradient: LinearGradient(
              begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.white, Color(0xFFE9EFF7)]),
          borderRadius: BorderRadius.circular(99),
          boxShadow: e1,
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          CoinIcon(size: 28),
          SizedBox(width: 6),
          Text('${points}', style: nunito(17, weight: FontWeight.w800)),
          SizedBox(width: 4),
          Text('›', style: nunito(17, weight: FontWeight.w900, color: C.coinDark)),
        ]),
      );
}

/// rows × cols glossy beads — shows what a multiplication means.
class DotGrid extends StatelessWidget {
  final int rows, cols;
  final Color bg;
  const DotGrid(this.rows, this.cols, {super.key, this.bg = C.card});
  @override
  Widget build(BuildContext context) {
    if (rows <= 0 || cols <= 0 || rows > 10 || cols > 10) return SizedBox.shrink();
    return Container(
      padding: EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [BoxShadow(color: Color(0x14000000), offset: Offset(0, 1), blurRadius: 3)],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var r = 0; r < rows; r++)
            Padding(
              padding: EdgeInsets.only(top: r == 0 ? 0 : 5),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                for (var c = 0; c < cols; c++)
                  Container(
                    width: 15,
                    height: 15,
                    margin: EdgeInsets.only(left: c == 0 ? 0 : 5),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        center: Alignment(-.4, -.45),
                        colors: r.isEven
                            ? [Color(0xFFFFF3B0), Color(0xFFFFC928), Color(0xFFD89200)]
                            : [Color(0xFFBFE9FF), Color(0xFF2AA7F5), Color(0xFF1677B8)],
                      ),
                      boxShadow: [BoxShadow(color: Color(0x33000000), offset: Offset(0, 1.5), blurRadius: 1.5)],
                    ),
                  ),
              ]),
            ),
        ],
      ),
    );
  }
}

// ============================================================================
// Glass coin jar
// ============================================================================

class CoinJar extends StatelessWidget {
  final double fill;
  final double width;
  const CoinJar(this.fill, {super.key, this.width = 150});
  @override
  Widget build(BuildContext context) => Semantics(
        label: tr('Skarbonka wypełniona w {0}%', [(fill * 100).round()]),
        child: CustomPaint(size: Size(width, width * 1.1), painter: _JarPainter(fill.clamp(0, 1).toDouble())),
      );
}

class _JarPainter extends CustomPainter {
  final double f;
  _JarPainter(this.f);

  void _coin(Canvas c, double x, double y, double w) {
    final h = w * .34;
    final face = Rect.fromCenter(center: Offset(x, y), width: w, height: h);
    c.drawOval(face.shift(Offset(0, h * .32)), Paint()..color = Color(0xFFA86C00));
    c.drawOval(
        face,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFFFF3B0), Color(0xFFFFD23F), Color(0xFFE6A000)],
          ).createShader(face));
    c.drawOval(
        face.deflate(w * .14),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4
          ..color = Color(0xFFC98A00));
  }

  @override
  void paint(Canvas c, Size s) {
    c.scale(s.width / 200, s.height / 220);
    final body = Path()
      ..moveTo(40, 50)
      ..lineTo(160, 50)
      ..quadraticBezierTo(176, 50, 176, 68)
      ..lineTo(176, 184)
      ..quadraticBezierTo(176, 210, 150, 210)
      ..lineTo(50, 210)
      ..quadraticBezierTo(24, 210, 24, 184)
      ..lineTo(24, 68)
      ..quadraticBezierTo(24, 50, 40, 50)
      ..close();
    c.drawOval(
        Rect.fromCenter(center: Offset(100, 212), width: 170, height: 16),
        Paint()
          ..color = Colors.black.withValues(alpha: .35)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, 6));
    c.drawPath(
        body,
        Paint()
          ..shader = LinearGradient(
            colors: [
              Colors.white.withValues(alpha: .26),
              Colors.white.withValues(alpha: .08),
              Colors.white.withValues(alpha: .18)
            ],
            stops: [0, .6, 1],
          ).createShader(Rect.fromLTWH(24, 50, 152, 160)));
    c.save();
    c.clipPath(body);
    final h = 150 * f;
    final n = (h / 13).floor();
    final rnd = Random(3);
    for (var i = 0; i < n; i++) {
      final y = 200 - i * 13.0;
      for (var k = 0; k < 3; k++) {
        _coin(c, 50 + k * 50 + rnd.nextDouble() * 18 - 9, y - rnd.nextDouble() * 4, 44 + rnd.nextDouble() * 6);
      }
    }
    c.drawRect(Rect.fromLTWH(20, 40, 170, 180), Paint()..color = Color(0xFFBFE6FF).withValues(alpha: .10));
    c.restore();
    c.drawPath(
        body,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4
          ..color = Colors.white.withValues(alpha: .85));
    c.drawPath(
        Path()
          ..moveTo(44, 74)
          ..quadraticBezierTo(38, 120, 44, 186),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = 8
          ..color = Colors.white.withValues(alpha: .65));
    c.drawPath(
        Path()
          ..moveTo(58, 70)
          ..quadraticBezierTo(54, 90, 56, 110),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = 3
          ..color = Colors.white.withValues(alpha: .5));
    c.drawPath(
        Path()
          ..moveTo(166, 80)
          ..quadraticBezierTo(170, 130, 164, 190),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6
          ..color = Colors.black.withValues(alpha: .10));
    final lid = RRect.fromRectAndRadius(Rect.fromLTWH(48, 26, 104, 28), Radius.circular(9));
    c.drawRRect(lid.shift(Offset(0, 4)), Paint()..color = Color(0xFFA9260F));
    c.drawRRect(
        lid,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFFF8466), Color(0xFFFF4E31), Color(0xFFE5381C)],
          ).createShader(lid.outerRect));
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(56, 29, 88, 8), Radius.circular(4)),
        Paint()..color = Colors.white.withValues(alpha: .45));
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(80, 38, 40, 7), Radius.circular(3.5)),
        Paint()..color = Color(0xFF7A1A08));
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
        duration: Duration(milliseconds: 900),
        curve: Curves.easeOut,
        builder: (_, v, __) => Opacity(
          opacity: 1 - v,
          child: Transform.translate(
            offset: Offset(0, -90 * v),
            child: Transform.scale(
              scale: .8 + .4 * Curves.elasticOut.transform(min(1.0, v * 2)),
              child: Text(points > 0 ? '+${points}' : '−${points.abs()}',
                  style: baloo(48, color: points > 0 ? C.coin : C.bad).copyWith(shadows: [
                    Shadow(color: Color(0xAA000000), offset: Offset(0, 3), blurRadius: 6),
                  ])),
            ),
          ),
        ),
      );
}

/// Horizontal shake for wrong answers; change [trigger] to replay.
class Shake extends StatelessWidget {
  final int trigger;
  final Widget child;
  const Shake({super.key, required this.trigger, required this.child});
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        key: ValueKey(trigger),
        tween: Tween(begin: trigger == 0 ? 1.0 : 0.0, end: 1.0),
        duration: Duration(milliseconds: 360),
        builder: (_, v, c) => Transform.translate(offset: Offset(sin(v * pi * 6) * 8 * (1 - v), 0), child: c),
        child: child,
      );
}

/// Deep space photo background with a gentle dark veil.
class SpaceBackground extends StatelessWidget {
  final Widget child;
  const SpaceBackground({super.key, required this.child});
  @override
  Widget build(BuildContext context) => Stack(fit: StackFit.expand, children: [
        ColoredBox(color: Color(0xFF070D1E)),
        Image.asset('assets/img/space_bg.webp', fit: BoxFit.cover),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0x33070D1E), Color(0x00070D1E), Color(0x66070D1E)],
            ),
          ),
        ),
        child,
      ]);
}

/// Deep velvet tray with a soft spotlight — the app background.
class Velvet extends StatelessWidget {
  final Widget child;
  const Velvet({super.key, required this.child});
  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0, -.75),
            radius: 1.3,
            colors: [Color(0xFF2B3F6B), Color(0xFF16223F), Color(0xFF0B1326)],
            stops: [0, .55, 1],
          ),
        ),
        child: CustomPaint(painter: _GrainPainter(), child: child),
      );
}

class _GrainPainter extends CustomPainter {
  _GrainPainter();
  @override
  void paint(Canvas c, Size s) {
    final r = Random(11);
    final p = Paint()..color = Colors.white.withValues(alpha: .025);
    final n = (s.width * s.height / 900).clamp(0, 2500).toInt();
    for (var i = 0; i < n; i++) {
      c.drawRect(Rect.fromLTWH(r.nextDouble() * s.width, r.nextDouble() * s.height, 1.2, 1.2), p);
    }
    c.drawRect(
        Offset.zero & s,
        Paint()
          ..shader = RadialGradient(
            center: Alignment(0, -1),
            radius: .9,
            colors: [Colors.white.withValues(alpha: .10), Colors.white.withValues(alpha: 0)],
          ).createShader(Offset.zero & s));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
