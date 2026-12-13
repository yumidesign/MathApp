import 'dart:async';
import 'dart:math';
import 'i18n.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'daily.dart';
import 'effects.dart';
import 'fx.dart';
import 'parent.dart';
import 'pet.dart';
import 'planet.dart';
import 'profile.dart';
import 'robux.dart';
import 'sound.dart';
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

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(vsync: this, duration: Duration(milliseconds: 1800))
    ..repeat();
  final _scroll = ScrollController();
  bool _precached = false;
  // ambient "planet comes alive" moment: every few seconds one planet bounces and bursts
  late final AnimationController _amb = AnimationController(vsync: this, duration: Duration(milliseconds: 1500));
  int _ambId = 0;
  Timer? _ambTimer;
  final _rng = Random();

  @override
  void initState() {
    super.initState();
    _ambTimer = Timer.periodic(Duration(milliseconds: 3800), (_) {
      if (!mounted || _amb.isAnimating) return;
      final ids = [
        for (var i = 1; i <= 10; i++) if (app.planetOpen(i)) i,
        for (final p in themePlanets) if (app.planetOpen(p.id)) p.id,
      ];
      if (ids.isEmpty) return;
      _ambId = ids[_rng.nextInt(ids.length)];
      _amb.forward(from: 0);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _showUnlocks());
  }

  /// Plays the unlock scene for each theme planet that opened since last time.
  Future<void> _showUnlocks() async {
    final fresh = app.freshUnlocks;
    if (fresh.isEmpty) return;
    // Developer mode opens everything at once: no celebration queue then.
    // Otherwise celebrate only the first new planet; the rest just glow on the map.
    if (app.dev || fresh.length > 1) {
      app.seenUnlocks.addAll(app.dev ? fresh : fresh.skip(1));
      app.save();
      if (app.dev) return;
    }
    for (final id in fresh.take(1)) {
      if (!mounted) return;
      final p = planetById(id);
      app.seenUnlocks.add(id);
      app.save();
      var go = false;
      await showGeneralDialog<void>(
        context: context,
        barrierDismissible: false,
        barrierColor: Colors.transparent,
        transitionDuration: Duration(milliseconds: 200),
        pageBuilder: (ctx, _, __) => UnlockScene(
          planet: p,
          onGo: () {
            go = true;
            Navigator.of(ctx).pop();
          },
        ),
      );
      if (go && mounted) {
        final sz = MediaQuery.sizeOf(context);
        await _warp(p, Offset(sz.width / 2, sz.height * .42));
        return;
      }
    }
  }

  Future<void> _warp(Planet p, Offset origin) async {
    HapticFeedback.mediumImpact();
    Sfx.whoosh();
    await Navigator.of(context).push(WarpRoute(page: PlanetScreen(planet: p), origin: origin, glow: p.glow));
    if (!mounted) return;
    await maybeEvolve(context);
    if (mounted) setState(() {});
    await _showUnlocks();
  }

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
    _ambTimer?.cancel();
    _amb.dispose();
    _pulse.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _go(Widget w) async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => w));
    if (!mounted) return;
    await maybeEvolve(context);
    if (mounted) setState(() {});
    await _showUnlocks();
  }

  /// The measures lab sits below the first planet (open from the start); theme planets branch off their parent.
  Offset _nodePos(Planet p, double w) {
    if (p.id == 19) {
      final c = _center(0, w);
      return Offset(w * .72, c.dy + 120);
    }
    return _branch(AppState.themeParent[p.id]!, w);
  }

  /// Theme planet branches off its parent math planet, on the other side of the path.
  Offset _branch(int parent, double w) {
    final c = _center(parent - 1, w);
    final x = c.dx < w / 2 ? w * .85 : w * .15;
    return Offset(x, c.dy - 36);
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
                padding: EdgeInsets.fromLTRB(14, 8, 14, 6),
                child: Row(children: [
                  GestureDetector(
                    onTap: () => _go(ProfileScreen()),
                    child: Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(colors: [Color(0xFF6B4FD8), Color(0xFF2B1F6B)]),
                        border: Border.all(color: C.coin, width: 2.5),
                        boxShadow: [BoxShadow(color: C.gem.withValues(alpha: .6), blurRadius: 14)],
                      ),
                      child: ClipOval(child: Image.asset(petAsset(stage), fit: BoxFit.cover)),
                    ),
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => _go(ProfileScreen()),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(app.name.isEmpty ? tr('Cześć!') : tr('Cześć, {0}!', [app.name]),
                          maxLines: 1, overflow: TextOverflow.ellipsis, style: baloo(24, color: Colors.white)),
                      Text(tr('Dziś: {0}/2 misje{1}', [min(app.todayStations, 2), app.streak() > 1 ? ' · 🔥 ${app.streak()}' : '']),
                          style: nunito(14, weight: FontWeight.w700, color: Colors.white70)),
                    ]),
                    ),
                  ),
                  BalancePill(app.bal),
                  SizedBox(width: 8),
                  ParentShield(label: false),
                ]),
              ),
              // ---------- robux goal + chest ----------
              Padding(
                padding: EdgeInsets.fromLTRB(14, 2, 14, 6),
                child: Row(children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () {
                        HapticFeedback.lightImpact();
                        _go(RobuxScreen());
                      },
                      child: Container(
                        padding: EdgeInsets.fromLTRB(10, 7, 10, 8),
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
                            SizedBox(width: 4),
                            Text(tr('Nagrody ›'), style: nunito(13, weight: FontWeight.w900, color: C.coin)),
                          ]),
                          SizedBox(height: 5),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(99),
                            child: LinearProgressIndicator(
                              value: app.robuxProgress,
                              minHeight: 10,
                              backgroundColor: Colors.white.withValues(alpha: .15),
                              valueColor: AlwaysStoppedAnimation(C.coin),
                            ),
                          ),
                        ]),
                      ),
                    ),
                  ),
                  SizedBox(width: 12),
                  _ChestButton(onOpen: () => _openChest(context)),
                ]),
              ),
              // ---------- today ----------
              DayCard(onTap: () => _go(DayScreen())),
              if (app.planetStars(19) < 12) _LabBanner(onTap: () => _go(PlanetScreen(planet: planetById(19)))),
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
                          animation: Listenable.merge([_pulse, _amb]),
                          builder: (context, _) => Stack(clipBehavior: Clip.none, children: [
                            Positioned.fill(
                              child: CustomPaint(
                                painter: _PathPainter([for (var i = 0; i < 10; i++) _center(i, w)], app.planetsDone, _pulse.value,
                                    branches: [
                                      for (final p in themePlanets)
                                        (_center(AppState.themeParent[p.id]! - 1, w), _nodePos(p, w), app.planetOpen(p.id))
                                    ]),
                              ),
                            ),
                            for (final p in themePlanets) ..._themeNode(p, w),
                            for (var i = 0; i < 10; i++) ..._planet(i, w, cur, stage),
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

  /// Ambient bounce for planet [id]: scale & wiggle with ease-out-back feel.
  (double, double) _ambXform(int id) {
    if (id != _ambId || !_amb.isAnimating) return (1, 0);
    final t = _amb.value;
    final up = t < .25 ? Curves.easeOut.transform(t / .25) : 1 - Curves.elasticOut.transform((t - .25) / .75);
    return (1 + .14 * up, sin(t * pi * 6) * .07 * (1 - t));
  }

  Widget _ambBurst(int id, double size) {
    if (id != _ambId || !_amb.isAnimating) return SizedBox.shrink();
    return IgnorePointer(
      child: SizedBox(
        width: size * 2,
        height: size * 2,
        child: CustomPaint(painter: BurstPainter(((_amb.value - .15) / .85).clamp(0.0, 1.0), fxFor(id), count: 12, seed: id * 7 + _rng.nextInt(1))),
      ),
    );
  }

  List<Widget> _themeNode(Planet p, double w) {
    final c = _nodePos(p, w);
    // look follows real progress; developer mode only lets a locked planet be opened
    final open = app.planetOpen(p.id);
    final canTap = app.planetUnlocked(p.id);
    final done = app.planetDone(p.id);
    const size = 88.0;
    final (sc, rot) = _ambXform(p.id);
    Widget img = Image.asset(p.asset, width: size, height: size, filterQuality: FilterQuality.medium);
    if (!open) {
      img = ColorFiltered(
        colorFilter: ColorFilter.matrix([.2, .2, .2, 0, 0, .2, .2, .25, 0, 0, .25, .25, .35, 0, 0, 0, 0, 0, .7, 0]),
        child: img,
      );
    }
    final pulse = sin(_pulse.value * 2 * pi);
    return [
      if (open)
        Positioned(
          left: c.dx - size * .8,
          top: c.dy - size * .8,
          child: IgnorePointer(
            child: Container(
              width: size * 1.6,
              height: size * 1.6,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(colors: [p.glow.withValues(alpha: (done ? .25 : .38) + .1 * pulse), p.glow.withValues(alpha: 0)]),
              ),
            ),
          ),
        ),
      Positioned(left: c.dx - size, top: c.dy - size, child: _ambBurst(p.id, size)),
      Positioned(
        left: c.dx - size / 2,
        top: c.dy - size / 2,
        child: GestureDetector(
          onTapUp: (d) {
            HapticFeedback.lightImpact();
            if (!canTap) {
              final parent = planets[AppState.themeParent[p.id]! - 1];
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                content: Text(tr('Ukończ planetę „{0}”, a otworzy się {1} {2}', [parent.name, p.name, themeEmoji(p.id)]), style: nunito(15, color: Colors.white)),
                backgroundColor: C.night,
                behavior: SnackBarBehavior.floating,
              ));
              return;
            }
            _warp(p, d.globalPosition);
          },
          child: Transform.rotate(
            angle: rot,
            child: Transform.scale(scale: sc, child: Hero(tag: 'planet-${p.id}', child: img)),
          ),
        ),
      ),
      if (done) Positioned(left: c.dx + size * .22, top: c.dy - size * .5, child: IgnorePointer(child: _DoneBadge(size: 24))),
      Positioned(
        left: c.dx - 70,
        top: c.dy + size / 2 - 6,
        width: 140,
        child: IgnorePointer(
          child: Column(children: [
            Text('${open ? '' : '🔒 '}${p.short}',
                textAlign: TextAlign.center,
                style: nunito(13, weight: FontWeight.w900, color: open ? Colors.white : Colors.white38)
                    .copyWith(shadows: [Shadow(color: Colors.black, blurRadius: 6)])),
            if (open) Text('★ ${app.planetStars(p.id)}/15', style: nunito(11, weight: FontWeight.w800, color: C.coin)),
          ]),
        ),
      ),
    ];
  }

  List<Widget> _planet(int i, double w, int cur, int stage) {
    final p = planets[i];
    final c = _center(i, w);
    final unlocked = app.planetOpen(p.id); // look follows real progress
    final canTap = app.planetUnlocked(p.id); // developer mode can still open it
    final done = app.planetDone(p.id);
    final isCur = p.id == cur && !done;
    final size = isCur ? 150.0 : 124.0;
    final pulse = sin(_pulse.value * 2 * pi);
    Widget img = Image.asset(p.asset, width: size, height: size, fit: BoxFit.contain, filterQuality: FilterQuality.medium);
    final (sc, rot) = _ambXform(p.id);
    if (!unlocked) {
      img = ColorFiltered(
        colorFilter: ColorFilter.matrix([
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
      Positioned(left: c.dx - size, top: c.dy - size, child: _ambBurst(p.id, size)),
      Positioned(
        left: c.dx - size / 2,
        top: c.dy - size / 2 + (isCur ? 4 * pulse : 0),
        child: GestureDetector(
          onTapUp: (d) {
            HapticFeedback.lightImpact();
            if (!canTap) {
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                content: Text(tr('Najpierw ukończ planetę „{0}”', [planets[i - 1].name]), style: nunito(15, color: Colors.white)),
                backgroundColor: C.night,
                behavior: SnackBarBehavior.floating,
              ));
              return;
            }
            _warp(p, d.globalPosition);
          },
          child: Transform.rotate(angle: rot, child: Transform.scale(scale: sc, child: Hero(tag: 'planet-${p.id}', child: img))),
        ),
      ),
      if (done) Positioned(left: c.dx + size * .24, top: c.dy - size * .48, child: IgnorePointer(child: _DoneBadge(size: 30))),
      Positioned(
        left: c.dx - 90,
        top: c.dy + size / 2 - 4,
        width: 180,
        child: IgnorePointer(
          child: Column(children: [
            Text('${p.id}. ${p.short}',
                textAlign: TextAlign.center,
                style: nunito(15, weight: FontWeight.w900, color: unlocked ? Colors.white : Colors.white38)
                    .copyWith(shadows: [Shadow(color: Colors.black, blurRadius: 6)])),
            if (unlocked)
              Text(isCur ? tr('★ {0}/15 · leć!', [stars]) : '★ ${stars}/15',
                  style: nunito(13, weight: FontWeight.w800, color: C.coin)),
            if (!unlocked) Text('🔒', style: TextStyle(fontSize: 16)),
          ]),
        ),
      ),
      if (isCur)
        Positioned(
          left: c.dx > w / 2 ? c.dx - size / 2 - 96 : c.dx + size / 2 - 4,
          top: c.dy - 74 + 6 * sin(_pulse.value * 2 * pi + 1),
          child: GestureDetector(
            onTap: () => _go(LumiScreen()),
            child: Image.asset(petAsset(stage), width: 100, height: 100),
          ),
        ),
    ];
  }

  void _openChest(BuildContext context) {
    if (!app.chestReady) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(app.chestDay == today() ? tr('Skrzynia już otwarta. Jutro kolejna!') : tr('Ukończ dziś misję, a skrzynia się otworzy!'),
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
  _ChestButton({required this.onOpen});
  @override
  State<_ChestButton> createState() => _ChestButtonState();
}

class _ChestButtonState extends State<_ChestButton> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: Duration(milliseconds: 1600))..repeat();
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
      label: tr('Skrzynia'),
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
  _ChestDialog({required this.reward});
  @override
  State<_ChestDialog> createState() => _ChestDialogState();
}

class _ChestDialogState extends State<_ChestDialog> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: Duration(milliseconds: 1600))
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
              padding: EdgeInsets.all(22),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Transform.translate(
                  offset: Offset(shake, 0),
                  child: Transform.scale(
                    scale: open ? .85 + .15 * pop : 1,
                    child: Image.asset(open ? 'assets/img/chest_open.webp' : 'assets/img/chest_closed.webp',
                        width: 200, height: 190, fit: BoxFit.contain),
                  ),
                ),
                Text(open ? tr('Skrzynia otwarta!') : tr('Otwieram…'), style: baloo(30), textAlign: TextAlign.center),
                SizedBox(height: 6),
                Opacity(
                  opacity: ((t - .55) / .3).clamp(0.0, 1.0).toDouble(),
                  child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    CoinIcon(size: 40),
                    SizedBox(width: 8),
                    Text(tr('+{0} pkt', [widget.reward]), style: baloo(40, color: C.coinDark)),
                  ]),
                ),
                SizedBox(height: 16),
                Btn(tr('Super!'), t < 1 ? null : () => Navigator.of(context).pop(), expand: true),
              ]),
            ),
            if (open) Positioned.fill(child: ConfettiBurst(count: 60)),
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
  final List<(Offset, Offset, bool)> branches;
  _PathPainter(this.pts, this.done, this.t, {this.branches = const []});
  @override
  void paint(Canvas c, Size s) {
    // dotted side branches to theme planets
    for (final (a, b, open) in branches) {
      final path = Path()
        ..moveTo(a.dx, a.dy)
        ..quadraticBezierTo((a.dx + b.dx) / 2, a.dy - 70, b.dx, b.dy);
      for (final m in path.computeMetrics()) {
        var d = open ? (t * 28) % 14 : 0.0;
        while (d < m.length) {
          final pos = m.getTangentForOffset(d)!.position;
          c.drawCircle(pos, open ? 3.2 : 2.2, Paint()..color = open ? Color(0xFFB8F2FF) : Colors.white.withValues(alpha: .18));
          d += 14;
        }
      }
    }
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
                  ..color = Color(0xFFFFC928).withValues(alpha: .25)
                  ..maskFilter = MaskFilter.blur(BlurStyle.normal, 4));
          }
          c.drawPath(
              seg,
              Paint()
                ..style = PaintingStyle.stroke
                ..strokeWidth = lit ? 4 : 3
                ..strokeCap = StrokeCap.round
                ..color = lit ? Color(0xFFFFE07A) : Colors.white.withValues(alpha: .22));
          d += dash + gap;
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _PathPainter old) => old.t != t || old.done != done;
}

/// Highlighted entry to the measures lab (fractions, litres, kilograms, metres).
class _LabBanner extends StatelessWidget {
  final VoidCallback onTap;
  const _LabBanner({required this.onTap});
  @override
  Widget build(BuildContext context) {
    final done = [for (var s = 1; s <= 5; s++) if (app.passed(19, s)) s].length;
    return Padding(
      padding: EdgeInsets.fromLTRB(14, 0, 14, 6),
      child: GestureDetector(
        onTap: () {
          HapticFeedback.lightImpact();
          onTap();
        },
        child: Container(
          padding: EdgeInsets.fromLTRB(10, 8, 12, 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: LinearGradient(colors: [Color(0xFF1FB89F), Color(0xFF2A7FE0)]),
            border: Border.all(color: Color(0xFFB8FFF1), width: 1.5),
            boxShadow: [BoxShadow(color: Color(0xFF3FE0C5).withValues(alpha: .4), blurRadius: 14)],
          ),
          child: Row(children: [
            Text('🧪', style: TextStyle(fontSize: 30)),
            SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(tr('Laboratorium Miar'), style: baloo(19, color: Colors.white)),
                Text(tr('Ułamki · litry · kilogramy · metry — {0}/5 misji', [done]),
                    maxLines: 1, overflow: TextOverflow.ellipsis, style: nunito(13, weight: FontWeight.w800, color: Colors.white)),
              ]),
            ),
            Text('›', style: baloo(28, color: Colors.white)),
          ]),
        ),
      ),
    );
  }
}

/// Green tick on a finished planet, so passed and not-yet-passed planets differ at a glance.
class _DoneBadge extends StatelessWidget {
  final double size;
  const _DoneBadge({required this.size});
  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: C.ok,
          border: Border.all(color: Colors.white, width: 2),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .35), blurRadius: 6, offset: Offset(0, 2))],
        ),
        child: Icon(Icons.check_rounded, size: size * .62, color: Colors.white),
      );
}
