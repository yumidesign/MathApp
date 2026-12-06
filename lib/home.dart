import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'effects.dart';
import 'parent.dart';
import 'pet.dart';
import 'planet.dart';
import 'profile.dart';
import 'robux.dart';
import 'questions.dart';
import 'state.dart';
import 'theme.dart';
import 'widgets.dart';
import 'world.dart';

const _rowH = 210.0;

/// Home = galaxy map. Planet 1 at the bottom, the path climbs up to the Star of Masters.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 1800))
    ..repeat();
  final _scroll = ScrollController();
  bool _precached = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_precached) {
      _precached = true;
      for (final p in planets) {
        precacheImage(AssetImage(p.asset), context);
      }
      for (var i = 0; i < 6; i++) {
        precacheImage(AssetImage(petAsset(i)), context);
      }
      WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToCurrent());
    }
  }

  void _scrollToCurrent() {
    if (!_scroll.hasClients) return;
    final target = max(0.0, (app.currentPlanet - 1) * _rowH - 120);
    _scroll.jumpTo(min(target, _scroll.position.maxScrollExtent));
  }

  @override
  void dispose() {
    _pulse.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _go(Widget w) async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => w));
    if (!mounted) return;
    await maybeEvolve(context);
    if (mounted) setState(() {});
  }

  Offset _center(int i, double w) {
    const xs = [.30, .70, .38, .72, .28, .66, .34, .74, .30, .52];
    return Offset(w * xs[i], (9 - i) * _rowH + _rowH / 2 + 60);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final cur = app.currentPlanet;
        final stage = petStage(app.planetsDone);
        return Scaffold(
          body: SafeArea(
            bottom: false,
            child: Column(children: [
              // ---------- top bar ----------
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 8, 14, 6),
                child: Row(children: [
                  GestureDetector(
                    onTap: () => _go(const ProfileScreen()),
                    child: Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const RadialGradient(colors: [Color(0xFF6B4FD8), Color(0xFF2B1F6B)]),
                        border: Border.all(color: C.coin, width: 2.5),
                        boxShadow: [BoxShadow(color: C.gem.withValues(alpha: .6), blurRadius: 14)],
                      ),
                      child: ClipOval(child: Image.asset(petAsset(stage), fit: BoxFit.cover)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => _go(const ProfileScreen()),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(app.name.isEmpty ? 'Cześć!' : 'Cześć, ${app.name}!',
                          maxLines: 1, overflow: TextOverflow.ellipsis, style: baloo(24, color: Colors.white)),
                      Text('Dziś: ${min(app.todayStations, 2)}/2 misje${app.streak() > 1 ? ' · 🔥 ${app.streak()}' : ''}',
                          style: nunito(14, weight: FontWeight.w700, color: Colors.white70)),
                    ]),
                    ),
                  ),
                  BalancePill(app.bal),
                ]),
              ),
              // ---------- robux goal + chest ----------
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 2, 14, 6),
                child: Row(children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () {
                        HapticFeedback.lightImpact();
                        _go(const RobuxScreen());
                      },
                      child: Container(
                        padding: const EdgeInsets.fromLTRB(10, 7, 10, 8),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: .10),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: C.coin.withValues(alpha: .5)),
                        ),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Row(children: [
                            Expanded(
                              child: Text(app.robuxHint(),
                                  maxLines: 2, overflow: TextOverflow.ellipsis,
                                  style: nunito(13, weight: FontWeight.w800, color: Colors.white)),
                            ),
                            const SizedBox(width: 4),
                            Text('Skarbiec ›', style: nunito(13, weight: FontWeight.w900, color: C.coin)),
                          ]),
                          const SizedBox(height: 5),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(99),
                            child: LinearProgressIndicator(
                              value: app.robuxProgress,
                              minHeight: 10,
                              backgroundColor: Colors.white.withValues(alpha: .15),
                              valueColor: const AlwaysStoppedAnimation(C.coin),
                            ),
                          ),
                        ]),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  _ChestButton(onOpen: () => _openChest(context)),
                ]),
              ),
              // ---------- theme planets ----------
              _themeStrip(),
              // ---------- map ----------
              Expanded(
                child: LayoutBuilder(builder: (context, box) {
                  final w = min(box.maxWidth, 560.0);
                  const h = 10 * _rowH + 200;
                  return SingleChildScrollView(
                    controller: _scroll,
                    reverse: true,
                    child: Center(
                      child: SizedBox(
                        width: w,
                        height: h,
                        child: AnimatedBuilder(
                          animation: _pulse,
                          builder: (context, _) => Stack(clipBehavior: Clip.none, children: [
                            Positioned.fill(
                              child: CustomPaint(
                                painter: _PathPainter([for (var i = 0; i < 10; i++) _center(i, w)], app.planetsDone, _pulse.value),
                              ),
                            ),
                            for (var i = 0; i < 10; i++) ..._planet(i, w, cur, stage),
                            Positioned(
                              left: 0,
                              right: 0,
                              top: 6,
                              child: Center(
                                child: TextButton(
                                  onPressed: () => _go(const ParentScreen()),
                                  child: Text('Dla rodzica',
                                      style: nunito(14, color: Colors.white54).copyWith(decoration: TextDecoration.underline)),
                                ),
                              ),
                            ),
                          ]),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ]),
          ),
        );
      },
    );
  }

  Widget _themeStrip() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 4),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Planety wiedzy', style: nunito(13, weight: FontWeight.w900, color: Colors.white70)),
        const SizedBox(height: 4),
        Row(children: [
          for (final p in themePlanets)
            Expanded(
              child: GestureDetector(
                onTap: () {
                  HapticFeedback.lightImpact();
                  if (!app.planetUnlocked(p.id)) {
                    final need = p.id - 11;
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                      content: Text('Otworzy się, gdy ukończysz $need ${pl(need, ['planetę', 'planety', 'planet'])} z tabliczką',
                          style: nunito(15, color: Colors.white)),
                      backgroundColor: C.night,
                      behavior: SnackBarBehavior.floating,
                    ));
                    return;
                  }
                  _go(PlanetScreen(planet: p));
                },
                child: Opacity(
                  opacity: app.planetUnlocked(p.id) ? 1 : .45,
                  child: Column(children: [
                    Stack(alignment: Alignment.center, children: [
                      Container(
                        width: 58,
                        height: 58,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(colors: [p.glow.withValues(alpha: .45), p.glow.withValues(alpha: 0)]),
                        ),
                      ),
                      Hero(
                        tag: 'planet-${p.id}',
                        child: Image.asset(p.asset, width: 52, height: 52,
                            errorBuilder: (_, __, ___) => Text(themeEmoji(p.id), style: const TextStyle(fontSize: 34))),
                      ),
                      if (!app.planetUnlocked(p.id)) const Text('🔒', style: TextStyle(fontSize: 18)),
                    ]),
                    Text(p.short,
                        style: nunito(13, weight: FontWeight.w900, color: Colors.white)
                            .copyWith(shadows: const [Shadow(color: Colors.black, blurRadius: 4)])),
                    if (app.planetUnlocked(p.id))
                      Text('★ ${app.planetStars(p.id)}/15', style: nunito(11, weight: FontWeight.w800, color: C.coin)),
                  ]),
                ),
              ),
            ),
        ]),
      ]),
    );
  }

  List<Widget> _planet(int i, double w, int cur, int stage) {
    final p = planets[i];
    final c = _center(i, w);
    final unlocked = app.planetUnlocked(p.id);
    final done = app.planetDone(p.id);
    final isCur = p.id == cur && !done;
    final size = isCur ? 150.0 : 124.0;
    final pulse = sin(_pulse.value * 2 * pi);
    Widget img = Image.asset(p.asset, width: size, height: size, fit: BoxFit.contain);
    if (!unlocked) {
      img = ColorFiltered(
        colorFilter: const ColorFilter.matrix([
          .25, .25, .25, 0, 0, //
          .25, .25, .3, 0, 0,
          .3, .3, .4, 0, 0,
          0, 0, 0, .75, 0,
        ]),
        child: img,
      );
    }
    final stars = app.planetStars(p.id);
    return [
      if (isCur || done)
        Positioned(
          left: c.dx - size * .8,
          top: c.dy - size * .8,
          child: IgnorePointer(
            child: Container(
              width: size * 1.6,
              height: size * 1.6,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(colors: [
                  p.glow.withValues(alpha: isCur ? .42 + .12 * pulse : .2),
                  p.glow.withValues(alpha: 0),
                ]),
              ),
            ),
          ),
        ),
      Positioned(
        left: c.dx - size / 2,
        top: c.dy - size / 2 + (isCur ? 4 * pulse : 0),
        child: GestureDetector(
          onTap: () {
            HapticFeedback.lightImpact();
            if (!unlocked) {
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                content: Text('Najpierw ukończ planetę „${planets[i - 1].name}”', style: nunito(15, color: Colors.white)),
                backgroundColor: C.night,
                behavior: SnackBarBehavior.floating,
              ));
              return;
            }
            _go(PlanetScreen(planet: p));
          },
          child: Hero(tag: 'planet-${p.id}', child: img),
        ),
      ),
      Positioned(
        left: c.dx - 90,
        top: c.dy + size / 2 - 4,
        width: 180,
        child: IgnorePointer(
          child: Column(children: [
            Text('${p.id}. ${p.short}',
                textAlign: TextAlign.center,
                style: nunito(15, weight: FontWeight.w900, color: unlocked ? Colors.white : Colors.white38)
                    .copyWith(shadows: const [Shadow(color: Colors.black, blurRadius: 6)])),
            if (unlocked)
              Text(isCur ? '★ $stars/15 · leć!' : '★ $stars/15',
                  style: nunito(13, weight: FontWeight.w800, color: C.coin)),
            if (!unlocked) const Text('🔒', style: TextStyle(fontSize: 16)),
          ]),
        ),
      ),
      if (isCur)
        Positioned(
          left: c.dx > w / 2 ? c.dx - size / 2 - 96 : c.dx + size / 2 - 4,
          top: c.dy - 74 + 6 * sin(_pulse.value * 2 * pi + 1),
          child: GestureDetector(
            onTap: () => _go(const LumiScreen()),
            child: Image.asset(petAsset(stage), width: 100, height: 100),
          ),
        ),
    ];
  }

  void _openChest(BuildContext context) {
    if (!app.chestReady) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(app.chestDay == today() ? 'Skrzynia już otwarta. Jutro kolejna!' : 'Ukończ dziś misję, a skrzynia się otworzy!',
            style: nunito(15, color: Colors.white)),
        backgroundColor: C.night,
        behavior: SnackBarBehavior.floating,
      ));
      return;
    }
    final n = 10 + Random().nextInt(31);
    app.addPts(n);
    app.chestDay = today();
    app.save();
    app.checkBadges();
    showDialog<void>(context: context, builder: (ctx) => _ChestDialog(reward: n));
  }
}

class _ChestButton extends StatefulWidget {
  final VoidCallback onOpen;
  const _ChestButton({required this.onOpen});
  @override
  State<_ChestButton> createState() => _ChestButtonState();
}

class _ChestButtonState extends State<_ChestButton> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600))..repeat();
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ready = app.chestReady;
    return Semantics(
      button: true,
      label: 'Skrzynia',
      child: GestureDetector(
        onTap: widget.onOpen,
        child: AnimatedBuilder(
          animation: _c,
          builder: (_, child) {
            final t = _c.value;
            final wob = ready && t < .25 ? sin(t * 4 * 2 * pi) * .08 : 0.0;
            return Transform.rotate(
              angle: wob,
              child: Container(
                decoration: ready
                    ? BoxDecoration(shape: BoxShape.circle, boxShadow: [
                        BoxShadow(color: C.coin.withValues(alpha: .35 + .25 * sin(t * 2 * pi)), blurRadius: 18),
                      ])
                    : null,
                child: Opacity(opacity: ready ? 1 : .5, child: child),
              ),
            );
          },
          child: Image.asset('assets/img/chest_closed.webp', width: 56, height: 56),
        ),
      ),
    );
  }
}

class _ChestDialog extends StatefulWidget {
  final int reward;
  const _ChestDialog({required this.reward});
  @override
  State<_ChestDialog> createState() => _ChestDialogState();
}

class _ChestDialogState extends State<_ChestDialog> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600))
    ..forward();
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      child: AnimatedBuilder(
        animation: _c,
        builder: (_, __) {
          final t = _c.value;
          final open = t > .5;
          final shake = !open ? sin(t * 70) * 6 * (t / .5) : 0.0;
          final pop = open ? Curves.elasticOut.transform(((t - .5) / .5).clamp(0.0, 1.0).toDouble()) : 1.0;
          return Stack(alignment: Alignment.center, children: [
            Panel(
              padding: const EdgeInsets.all(22),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Transform.translate(
                  offset: Offset(shake, 0),
                  child: Transform.scale(
                    scale: open ? .85 + .15 * pop : 1,
                    child: Image.asset(open ? 'assets/img/chest_open.webp' : 'assets/img/chest_closed.webp',
                        width: 200, height: 190, fit: BoxFit.contain),
                  ),
                ),
                Text(open ? 'Skrzynia otwarta!' : 'Otwieram…', style: baloo(30), textAlign: TextAlign.center),
                const SizedBox(height: 6),
                Opacity(
                  opacity: ((t - .55) / .3).clamp(0.0, 1.0).toDouble(),
                  child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    const CoinIcon(size: 40),
                    const SizedBox(width: 8),
                    Text('+${widget.reward} pkt', style: baloo(40, color: C.coinDark)),
                  ]),
                ),
                const SizedBox(height: 16),
                Btn('Super!', t < 1 ? null : () => Navigator.of(context).pop(), expand: true),
              ]),
            ),
            if (open) const Positioned.fill(child: ConfettiBurst(count: 60)),
          ]);
        },
      ),
    );
  }
}

class _PathPainter extends CustomPainter {
  final List<Offset> pts;
  final int done;
  final double t;
  _PathPainter(this.pts, this.done, this.t);
  @override
  void paint(Canvas c, Size s) {
    for (var i = 0; i < pts.length - 1; i++) {
      final a = pts[i], b = pts[i + 1];
      final ctrl = Offset((a.dx + b.dx) / 2 + (i.isEven ? 60 : -60), (a.dy + b.dy) / 2);
      final path = Path()
        ..moveTo(a.dx, a.dy)
        ..quadraticBezierTo(ctrl.dx, ctrl.dy, b.dx, b.dy);
      final lit = i < done;
      for (final m in path.computeMetrics()) {
        const dash = 10.0, gap = 9.0;
        var d = lit ? (t * (dash + gap) * 2) % (dash + gap) : 0.0;
        while (d < m.length) {
          final seg = m.extractPath(d, min(d + dash, m.length));
          if (lit) {
            c.drawPath(
                seg,
                Paint()
                  ..style = PaintingStyle.stroke
                  ..strokeWidth = 9
                  ..strokeCap = StrokeCap.round
                  ..color = const Color(0xFFFFC928).withValues(alpha: .25)
                  ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4));
          }
          c.drawPath(
              seg,
              Paint()
                ..style = PaintingStyle.stroke
                ..strokeWidth = lit ? 4 : 3
                ..strokeCap = StrokeCap.round
                ..color = lit ? const Color(0xFFFFE07A) : Colors.white.withValues(alpha: .22));
          d += dash + gap;
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _PathPainter old) => old.t != t || old.done != done;
}
