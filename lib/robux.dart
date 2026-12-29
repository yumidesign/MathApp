import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'effects.dart';
import 'i18n.dart';
import 'parent.dart';
import 'sound.dart';
import 'state.dart';
import 'theme.dart';
import 'widgets.dart';

/// Rarity tier by price — drives the card colours like in real game shops.
(List<Color>, Color, String) _tier(int cost) {
  if (cost < 500) return ([Color(0xFF5CC8FF), Color(0xFF2A7FE0)], Color(0xFFBFE8FF), tr('Zwykła'));
  if (cost < 1500) return ([Color(0xFFB08CFF), Color(0xFF6B45E0)], Color(0xFFE2D6FF), tr('Rzadka'));
  if (cost < 5000) return ([Color(0xFFFFA94D), Color(0xFFE2541B)], Color(0xFFFFE0C2), tr('Epicka'));
  return ([Color(0xFFFFE066), Color(0xFFE0A000)], Color(0xFFFFF6C8), tr('Legendarna'));
}

/// Opens the parent panel (PIN-protected inside).
void openParent(BuildContext context) {
  Sfx.tap();
  HapticFeedback.selectionClick();
  Navigator.of(context).push(MaterialPageRoute(builder: (_) => ParentScreen()));
}

/// Shield button with a red badge for requests waiting for approval.
class ParentShield extends StatelessWidget {
  final bool label;
  const ParentShield({super.key, this.label = true});
  @override
  Widget build(BuildContext context) {
    final n = app.pending.length;
    return Semantics(
      button: true,
      label: tr('Panel rodzica'),
      child: GestureDetector(
        onTap: () => openParent(context),
        child: Stack(clipBehavior: Clip.none, children: [
          Container(
            padding: EdgeInsets.symmetric(horizontal: label ? 12 : 9, vertical: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(99),
              gradient: LinearGradient(colors: [Color(0xFF3B4C78), Color(0xFF26345A)]),
              border: Border.all(color: Colors.white24, width: 1.5),
              boxShadow: [BoxShadow(color: Colors.black38, blurRadius: 8, offset: Offset(0, 3))],
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Text('🛡️', style: TextStyle(fontSize: 18)),
              if (label) ...[
                SizedBox(width: 6),
                Text(tr('Rodzic'), style: nunito(15, weight: FontWeight.w900, color: Colors.white)),
              ],
            ]),
          ),
          if (n > 0)
            Positioned(
              right: -4,
              top: -6,
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: C.red,
                  borderRadius: BorderRadius.circular(99),
                  border: Border.all(color: Colors.white, width: 2),
                ),
                child: Text('$n', style: nunito(12, weight: FontWeight.w900, color: Colors.white)),
              ),
            ),
        ]),
      ),
    );
  }
}

/// Rewards shop styled like an in-game store: rarity cards, illustrations,
/// a featured "next reward" banner and category tabs.
class RobuxScreen extends StatefulWidget {
  /// Reward tapped on the home track: if the child can afford it, the exchange dialog opens right away.
  final Offer? focus;
  const RobuxScreen({super.key, this.focus});
  @override
  State<RobuxScreen> createState() => _RobuxScreenState();
}

class _RobuxScreenState extends State<RobuxScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _t = AnimationController(vsync: this, duration: Duration(seconds: 4))..repeat();
  String _tab = 'all';

  @override
  void initState() {
    super.initState();
    final f = widget.focus;
    if (f != null && f.cost <= app.bal) {
      Future.delayed(Duration(milliseconds: 560), () {
        if (mounted) _ask(f);
      });
    }
  }

  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  Future<void> _ask(Offer o) async {
    Sfx.pop();
    HapticFeedback.lightImpact();
    Offer? after;
    if (o.robux > 0) {
      for (final x in app.offers) {
        if (x.robux > o.robux) {
          after = x;
          break;
        }
      }
    }
    final (g, _, rar) = _tier(o.cost);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        child: Panel(
          padding: EdgeInsets.all(22),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            _Showcase(o: o, size: 170, anim: _t, colors: g),
            Text(rar.toUpperCase(), style: nunito(13, weight: FontWeight.w900, color: g.last)),
            Text(tr('Wymienić na: {0}?', [o.title]), textAlign: TextAlign.center, style: baloo(26)),
            SizedBox(height: 8),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              CoinIcon(size: 28),
              SizedBox(width: 6),
              Text(tr('−{0} pkt', [o.cost]), style: baloo(28, color: C.bad)),
            ]),
            SizedBox(height: 6),
            Text(tr('Zostanie Ci {0} pkt. Rodzic dostanie prośbę i potwierdzi nagrodę.', [app.bal - o.cost]),
                textAlign: TextAlign.center, style: nunito(15, color: C.muted)),
            if (after != null) ...[
              SizedBox(height: 12),
              Panel(
                color: C.okBg,
                padding: EdgeInsets.all(12),
                child: Text(
                    tr('💡 Albo zbieraj dalej: jeszcze {0} pkt i dostaniesz {1} Robux', [after.cost - app.bal, after.robux]) +
                        (after.bonus > 0 ? tr(' (o {0}% taniej!)', [after.bonus]) : ''),
                    textAlign: TextAlign.center,
                    style: nunito(15, weight: FontWeight.w800, color: C.ok)),
              ),
            ],
            SizedBox(height: 16),
            Btn(tr('Tak, wymieniam!'), () => Navigator.of(ctx).pop(true), kind: BtnKind.success, expand: true),
            SizedBox(height: 10),
            Btn(tr('Zbieram dalej'), () => Navigator.of(ctx).pop(false), kind: BtnKind.secondary, expand: true),
          ]),
        ),
      ),
    );
    if (ok != true || !mounted) return;
    if (app.requestOffer(o)) {
      HapticFeedback.heavyImpact();
      Sfx.coin();
      Future.delayed(Duration(milliseconds: 250), Sfx.sparkle);
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (ctx) => Dialog(
          backgroundColor: Colors.transparent,
          child: Stack(alignment: Alignment.center, children: [
            Panel(
              padding: EdgeInsets.all(22),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                _Showcase(o: o, size: 150, anim: _t, colors: g),
                Text(tr('Prośba wysłana!'), style: baloo(30), textAlign: TextAlign.center),
                SizedBox(height: 6),
                Text(tr('„{0}” czeka na rodzica. Pokaż telefon — rodzic potwierdzi w swoim panelu.', [o.title]),
                    textAlign: TextAlign.center, style: nunito(15, color: C.muted)),
                SizedBox(height: 16),
                Btn(tr('Pokaż rodzicowi 🛡️'), () {
                  Navigator.of(ctx).pop();
                  openParent(context);
                }, expand: true),
                SizedBox(height: 10),
                Btn(tr('Super!'), () => Navigator.of(ctx).pop(), kind: BtnKind.secondary, expand: true),
              ]),
            ),
            Positioned.fill(child: IgnorePointer(child: ConfettiBurst(count: 70))),
          ]),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final all = app.offers;
        final shown = _tab == 'all' ? all : all.where((o) => o.kind == _tab).toList();
        final next = app.nextOffer;
        final tabs = [
          ('all', tr('Wszystko')),
          if (all.any((o) => o.kind == 'robux')) ('robux', '💎 Robux'),
          if (all.any((o) => o.kind == 'zl')) ('zl', tr('🪙 Kieszonkowe')),
          if (all.any((o) => o.kind == 'reward')) ('reward', tr('🎁 Nagrody')),
        ];
        return Scaffold(
          body: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF2B1F5C), Color(0xFF1B2A4A), Color(0xFF13203B)],
              ),
            ),
            child: SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: 560),
                  child: CustomScrollView(slivers: [
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(14, 8, 14, 0),
                      sliver: SliverList(
                        delegate: SliverChildListDelegate([
                          Row(children: [
                            CloseBtn(onTap: () => Navigator.of(context).pop(), label: '‹'),
                            Spacer(),
                            Hero(tag: 'balance', child: Material(type: MaterialType.transparency, child: _BalancePill())),
                            SizedBox(width: 8),
                            ParentShield(),
                          ]),
                          SizedBox(height: 4),
                          _Header(anim: _t),
                          if (next != null) _Featured(o: next, anim: _t, onTap: () => _ask(next)),
                          SizedBox(height: 12),
                          SizedBox(
                            height: 42,
                            child: ListView(scrollDirection: Axis.horizontal, children: [
                              for (final (id, label) in tabs)
                                Padding(
                                  padding: EdgeInsets.only(right: 8),
                                  child: _Chip(
                                    label: label,
                                    on: _tab == id,
                                    onTap: () {
                                      Sfx.tap();
                                      HapticFeedback.selectionClick();
                                      setState(() => _tab = id);
                                    },
                                  ),
                                ),
                            ]),
                          ),
                          if (_tab == 'robux')
                            Padding(
                              padding: EdgeInsets.only(top: 8),
                              child: Text(tr('Im dłużej zbierasz, tym taniej wychodzą większe pakiety!'),
                                  style: nunito(13, weight: FontWeight.w700, color: Colors.white70)),
                            ),
                          SizedBox(height: 12),
                          if (all.isEmpty)
                            Padding(
                              padding: EdgeInsets.all(20),
                              child: Text(tr('Rodzic jeszcze nie dodał nagród.'),
                                  textAlign: TextAlign.center, style: nunito(16, color: Colors.white70)),
                            ),
                        ]),
                      ),
                    ),
                    SliverPadding(
                      padding: EdgeInsets.symmetric(horizontal: 14),
                      sliver: SliverGrid(
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          mainAxisSpacing: 12,
                          crossAxisSpacing: 12,
                          childAspectRatio: .66,
                        ),
                        delegate: SliverChildBuilderDelegate(
                          (_, i) => _ItemCard(o: shown[i], anim: _t, phase: i * .17, onTap: () => _ask(shown[i])),
                          childCount: shown.length,
                        ),
                      ),
                    ),
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(14, 18, 14, 30),
                      sliver: SliverList(delegate: SliverChildListDelegate(_orders())),
                    ),
                  ]),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  List<Widget> _orders() => [
        if (app.pending.isNotEmpty || app.log.isNotEmpty) Text(tr('Twoje zamówienia'), style: baloo(24, color: Colors.white)),
        SizedBox(height: 6),
        for (final r in app.pending)
          Container(
            margin: EdgeInsets.only(bottom: 8),
            padding: EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: .1),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: C.coin.withValues(alpha: .6), width: 1.5),
            ),
            child: Row(children: [
              Text('⏳', style: TextStyle(fontSize: 24)),
              SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(AppState.rewardLabel(r), style: nunito(16, weight: FontWeight.w900, color: Colors.white)),
                  Text('${tr('Czeka na rodzica')} · ${tr('{0} pkt', [r['pts']])} · ${r['d']}',
                      style: nunito(13, weight: FontWeight.w700, color: Colors.white60)),
                ]),
              ),
              TextButton(
                onPressed: () => openParent(context),
                child: Text(tr('Rodzic ›'), style: nunito(14, weight: FontWeight.w900, color: C.coin)),
              ),
            ]),
          ),
        for (final r in app.log.reversed.take(8))
          Padding(
            padding: EdgeInsets.symmetric(vertical: 3),
            child: Text('✅ ${AppState.rewardLabel(r)} · ${r['d']}', style: nunito(14, color: Colors.white70)),
          ),
      ];
}

class _BalancePill extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
        padding: EdgeInsets.fromLTRB(6, 4, 14, 4),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(99),
          gradient: LinearGradient(colors: [Color(0xFFFFF0A8), Color(0xFFFFC928)]),
          border: Border.all(color: Color(0xFFFFF8D6), width: 2),
          boxShadow: [BoxShadow(color: C.coin.withValues(alpha: .5), blurRadius: 12)],
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Image.asset('assets/img/shop_starcoin.webp', width: 30, height: 30),
          SizedBox(width: 4),
          Text('${app.bal}', style: baloo(22, color: Color(0xFF7A4A00))),
        ]),
      );
}

class _Header extends StatelessWidget {
  final Animation<double> anim;
  const _Header({required this.anim});
  @override
  Widget build(BuildContext context) => SizedBox(
        height: 150,
        child: Stack(alignment: Alignment.center, children: [
          AnimatedBuilder(
            animation: anim,
            builder: (_, __) => CustomPaint(size: Size(320, 150), painter: _Rays(anim.value, Color(0xFFFFD86B), .18)),
          ),
          Positioned(top: 0, child: Image.asset('assets/img/shop_stall.webp', height: 112)),
          Positioned(
            bottom: 2,
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 22, vertical: 6),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                gradient: LinearGradient(colors: [Color(0xFFFF6B8B), Color(0xFFD9365E)]),
                border: Border.all(color: Color(0xFFFFC2D0), width: 2),
                boxShadow: [BoxShadow(color: Colors.black45, blurRadius: 10, offset: Offset(0, 4))],
              ),
              child: Text(tr('Sklep nagród'), style: baloo(24, color: Colors.white)),
            ),
          ),
        ]),
      );
}

class _Featured extends StatelessWidget {
  final Offer o;
  final Animation<double> anim;
  final VoidCallback onTap;
  const _Featured({required this.o, required this.anim, required this.onTap});
  @override
  Widget build(BuildContext context) {
    final (g, _, _) = _tier(o.cost);
    final prog = (app.bal / o.cost).clamp(0.0, 1.0).toDouble();
    final missing = o.cost - app.bal;
    final days = (missing / 150).ceil();
    return Container(
      margin: EdgeInsets.only(top: 12),
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [g.first, g.last]),
        border: Border.all(color: Colors.white.withValues(alpha: .7), width: 2),
        boxShadow: [BoxShadow(color: g.last.withValues(alpha: .55), blurRadius: 22, offset: Offset(0, 6))],
      ),
      child: Row(children: [
        _Showcase(o: o, size: 104, anim: anim, colors: [Colors.white, g.last]),
        SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(tr('⭐ NAJBLIŻSZA NAGRODA'), style: nunito(12, weight: FontWeight.w900, color: Colors.white70)),
            Text(o.title, style: baloo(22, color: Colors.white), maxLines: 2),
            SizedBox(height: 6),
            _Bar(prog),
            SizedBox(height: 4),
            Text(tr('Brakuje {0} pkt · to około {1} {2} nauki', [missing, days, plt(days, 'dzień|dni|dni')]),
                style: nunito(13, weight: FontWeight.w800, color: Colors.white)),
          ]),
        ),
      ]),
    );
  }
}

class _Bar extends StatelessWidget {
  final double v;
  const _Bar(this.v);
  @override
  Widget build(BuildContext context) => Container(
        height: 12,
        decoration: BoxDecoration(color: Colors.black26, borderRadius: BorderRadius.circular(99)),
        child: FractionallySizedBox(
          alignment: Alignment.centerLeft,
          widthFactor: max(v, .04),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(99),
              gradient: LinearGradient(colors: [Color(0xFFFFF3A0), C.coin]),
            ),
          ),
        ),
      );
}

class _Chip extends StatelessWidget {
  final String label;
  final bool on;
  final VoidCallback onTap;
  const _Chip({required this.label, required this.on, required this.onTap});
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: Duration(milliseconds: 180),
          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(99),
            color: on ? C.coin : Colors.white.withValues(alpha: .1),
            border: Border.all(color: on ? Color(0xFFFFF0A8) : Colors.white24, width: 1.5),
          ),
          child: Text(label, style: nunito(15, weight: FontWeight.w900, color: on ? Color(0xFF5A3600) : Colors.white)),
        ),
      );
}

/// Illustration on a rotating glow — the "item on a pedestal" look.
class _Showcase extends StatelessWidget {
  final Offer o;
  final double size;
  final Animation<double> anim;
  final List<Color> colors;
  final double phase;
  const _Showcase({required this.o, required this.size, required this.anim, required this.colors, this.phase = 0});
  @override
  Widget build(BuildContext context) => SizedBox(
        width: size,
        height: size,
        child: AnimatedBuilder(
          animation: anim,
          builder: (_, child) {
            final bob = sin((anim.value + phase) * 2 * pi);
            return Stack(alignment: Alignment.center, children: [
              CustomPaint(size: Size(size, size), painter: _Rays(anim.value + phase, colors.first, .35)),
              Transform.translate(offset: Offset(0, -size * .03 * bob), child: child),
            ]);
          },
          child: Stack(clipBehavior: Clip.none, children: [
            Image.asset(o.asset, width: size * .82, height: size * .82, fit: BoxFit.contain),
            if (o.custom)
              Positioned(
                right: 0,
                top: 0,
                child: Container(
                  padding: EdgeInsets.all(4),
                  decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, boxShadow: e1),
                  child: Text(o.emoji, style: TextStyle(fontSize: size * .16)),
                ),
              ),
          ]),
        ),
      );
}

class _ItemCard extends StatefulWidget {
  final Offer o;
  final Animation<double> anim;
  final double phase;
  final VoidCallback onTap;
  const _ItemCard({required this.o, required this.anim, required this.phase, required this.onTap});
  @override
  State<_ItemCard> createState() => _ItemCardState();
}

class _ItemCardState extends State<_ItemCard> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final o = widget.o;
    final (g, light, rar) = _tier(o.cost);
    final can = app.bal >= o.cost;
    final prog = (app.bal / o.cost).clamp(0.0, 1.0).toDouble();
    return GestureDetector(
      onTapDown: (_) => setState(() => _down = true),
      onTapCancel: () => setState(() => _down = false),
      onTapUp: (_) => setState(() => _down = false),
      onTap: () {
        if (can) {
          widget.onTap();
        } else {
          HapticFeedback.selectionClick();
          Sfx.tap();
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(
              content: Text(tr('Do „{0}” brakuje {1} pkt', [o.title, o.cost - app.bal])),
              behavior: SnackBarBehavior.floating,
            ));
        }
      },
      child: AnimatedScale(
        scale: _down ? .95 : 1,
        duration: Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [g.first, g.last]),
            border: Border.all(color: light, width: 2.5),
            boxShadow: [
              BoxShadow(color: g.last.withValues(alpha: can ? .7 : .35), blurRadius: can ? 18 : 8, offset: Offset(0, 5)),
            ],
          ),
          child: Stack(children: [
            Column(children: [
              SizedBox(height: 22),
              Expanded(
                child: Center(
                  child: LayoutBuilder(
                    builder: (_, c) => _Showcase(
                      o: o,
                      size: min(c.maxWidth, c.maxHeight),
                      anim: widget.anim,
                      colors: [light, g.last],
                      phase: widget.phase,
                    ),
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 8),
                child: Text(o.title,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: nunito(15, weight: FontWeight.w900, color: Colors.white, height: 1.1)),
              ),
              SizedBox(height: 8),
              Padding(
                padding: EdgeInsets.fromLTRB(8, 0, 8, 8),
                child: can ? _price(o, true) : Column(children: [_price(o, false), SizedBox(height: 5), _Bar(prog)]),
              ),
            ]),
            Positioned(
              left: 0,
              top: 0,
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: .22),
                  borderRadius: BorderRadius.only(topLeft: Radius.circular(20), bottomRight: Radius.circular(14)),
                ),
                child: Text(rar.toUpperCase(), style: nunito(10, weight: FontWeight.w900, color: Colors.white)),
              ),
            ),
            if (o.bonus > 0)
              Positioned(
                right: -2,
                top: 6,
                child: Transform.rotate(
                  angle: .2,
                  child: Container(
                    padding: EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: C.red,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.white, width: 1.5),
                    ),
                    child: Text('−${o.bonus}%', style: nunito(13, weight: FontWeight.w900, color: Colors.white)),
                  ),
                ),
              ),
          ]),
        ),
      ),
    );
  }

  Widget _price(Offer o, bool can) => Container(
        height: 38,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: can ? [Color(0xFF4BE38A), Color(0xFF1F9D55)] : [Color(0xFF55627A), Color(0xFF3A455A)],
          ),
          border: Border.all(color: can ? Color(0xFFB8FFD3) : Colors.white24, width: 1.5),
          boxShadow: [BoxShadow(color: Colors.black26, offset: Offset(0, 3))],
        ),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          if (!can) ...[Text('🔒', style: TextStyle(fontSize: 13)), SizedBox(width: 4)],
          Image.asset('assets/img/shop_starcoin.webp', width: 22, height: 22),
          SizedBox(width: 4),
          Text('${o.cost}', style: baloo(19, color: Colors.white)),
        ]),
      );
}

/// Soft rotating light rays behind an item.
class _Rays extends CustomPainter {
  final double t, alpha;
  final Color c;
  _Rays(this.t, this.c, this.alpha);
  @override
  void paint(Canvas canvas, Size s) {
    final o = Offset(s.width / 2, s.height / 2);
    final r = min(s.width, s.height) * .5;
    canvas.drawCircle(
      o,
      r * .8,
      Paint()
        ..shader = RadialGradient(colors: [c.withValues(alpha: alpha * 1.6), c.withValues(alpha: 0)]).createShader(Rect.fromCircle(center: o, radius: r * .8)),
    );
    final p = Paint()
      ..shader = RadialGradient(colors: [c.withValues(alpha: alpha), c.withValues(alpha: 0)]).createShader(Rect.fromCircle(center: o, radius: r));
    const n = 10;
    for (var i = 0; i < n; i++) {
      final a = t * 2 * pi / 3 + i * 2 * pi / n;
      final path = Path()
        ..moveTo(o.dx, o.dy)
        ..lineTo(o.dx + r * cos(a - .12), o.dy + r * sin(a - .12))
        ..lineTo(o.dx + r * cos(a + .12), o.dy + r * sin(a + .12))
        ..close();
      canvas.drawPath(path, p);
    }
  }

  @override
  bool shouldRepaint(_Rays old) => old.t != t;
}
