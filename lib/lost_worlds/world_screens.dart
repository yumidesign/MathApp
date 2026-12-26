import 'dart:math';

import 'package:flutter/material.dart';

import '../i18n.dart';
import '../lesson.dart';
import '../sound.dart';
import '../state.dart';
import '../world.dart';
import 'egg_view.dart' show Art;
import 'home_screen.dart';
import 'journey.dart';
import 'tokens.dart';
import 'ui.dart';
import 'worlds.dart';

/// Header of a full-screen place: back, title and the child's energy and stars.
class _Header extends StatelessWidget {
  final String title;
  final String? subtitle;
  final bool resources;
  const _Header(this.title, {this.subtitle, this.resources = true});
  @override
  Widget build(BuildContext context) => Positioned(
        left: OT.s16, right: OT.s16, top: MediaQuery.paddingOf(context).top + OT.s8,
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          OIcon(Icons.chevron_left_rounded, tr('Wróć'), onTap: () => Navigator.of(context).pop()),
          const SizedBox(width: OT.s8),
          Expanded(
            child: Column(crossAxisAlignment: resources ? CrossAxisAlignment.start : CrossAxisAlignment.center, children: [
              const SizedBox(height: OT.s8),
              FittedBox(fit: BoxFit.scaleDown, child: Text(title, style: resources ? OT.h2() : OT.h1())),
              if (subtitle != null) Text(subtitle!, textAlign: TextAlign.center, style: OT.body(OT.textMuted)),
            ]),
          ),
          if (resources) const ResourcePill() else const SizedBox(width: OT.target + OT.s8),
        ]),
      );
}

Widget _foot(BuildContext context, List<Widget> children) => Positioned(
      left: OT.s24, right: OT.s24, bottom: MediaQuery.paddingOf(context).bottom + OT.s24,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: children),
        ),
      ),
    );

/// Turns the colour of a picture by [degrees], keeping its light.
ColorFilter _hue(double degrees) {
  final a = degrees * pi / 180, c = cos(a), s = sin(a);
  const r = .213, g = .715, b = .072;
  return ColorFilter.matrix([
    r + c * (1 - r) - s * r, g - c * g - s * g, b - c * b + s * (1 - b), 0, 0,
    r - c * r + s * .143, g + c * (1 - g) + s * .140, b - c * b - s * .283, 0, 0,
    r - c * r - s * (1 - r), g - c * g + s * g, b + c * (1 - b) + s * b, 0, 0,
    0, 0, 0, 1, 0,
  ]);
}

/// A planet from the map: what it teaches and how far the child is.
class WorldScreen extends StatelessWidget {
  final World world;
  const WorldScreen({super.key, required this.world});
  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: app, builder: (context, _) => _build(context));

  Widget _build(BuildContext context) {
    Widget row(IconData i, String a, String b) => Padding(
          padding: const EdgeInsets.symmetric(vertical: OT.s8),
          child: Row(children: [
            Container(
              width: 44, height: 44,
              decoration: BoxDecoration(shape: BoxShape.circle, color: OT.elevated, border: Border.all(color: OT.line)),
              child: Icon(i, color: OT.text, size: 24),
            ),
            const SizedBox(width: OT.s16),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(a, style: OT.caption(OT.textMuted).copyWith(fontSize: 14)),
                Text(b, style: OT.label().copyWith(fontSize: 15, height: 1.3)),
              ]),
            ),
          ]),
        );
    final done = world.passed;
    return Scaffold(
      body: Stack(fit: StackFit.expand, children: [
        Plate(planetArt, aspect: 1960 / 944, alignment: const Alignment(0, .5), on: (r) => [
              // every planet has its own light; the sky around it stays the same
              if (world.hue != 0)
                Positioned.fromRect(
                  rect: r,
                  child: ShaderMask(
                    blendMode: BlendMode.dstIn,
                    shaderCallback: (b) => const RadialGradient(center: Alignment(-.02, -.22), radius: .62, colors: [Colors.white, Colors.white, Colors.transparent], stops: [0, .72, 1]).createShader(b),
                    child: ColorFiltered(colorFilter: _hue(world.hue), child: const Art(planetArt)),
                  ),
                ),
            ]),
        _Header(world.title, resources: false),
        _foot(context, [
          OCard(
            padding: const EdgeInsets.symmetric(horizontal: OT.s16, vertical: OT.s4),
            child: Column(children: [
              row(Icons.category_outlined, tr('Temat'), world.planet.about),
              const Divider(height: 1, color: OT.border),
              row(Icons.donut_large_rounded, tr('Twój postęp'), '${done * 20}%  ·  ★ ${app.planetStars(world.id)}/15'),
              const Divider(height: 1, color: OT.border),
              row(Icons.flag_outlined, tr('Wyzwania'), '$done / 5'),
            ]),
          ),
          const SizedBox(height: OT.s16),
          OButton(done == 0 ? tr('Lecimy!') : (done == 5 ? tr('Zagraj jeszcze raz') : tr('Kontynuuj')),
              onTap: () => Navigator.of(context).push(softRoute(context, PathScreen(world: world)))),
        ]),
      ]),
    );
  }
}

/// The path of a planet: its five missions climb from the child to the egg.
class PathScreen extends StatefulWidget {
  final World world;
  const PathScreen({super.key, required this.world});
  @override
  State<PathScreen> createState() => _PathScreenState();
}

class _PathScreenState extends State<PathScreen> with SingleTickerProviderStateMixin {
  // places of the missions in the picture, from the first to the boss
  static const _spots = [Offset(.767, .679), Offset(.525, .598), Offset(.249, .561), Offset(.439, .447), Offset(.624, .341)];
  late final _pulse = AnimationController(vsync: this, duration: OT.idle);

  World get w => widget.world;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    MediaQuery.disableAnimationsOf(context) ? _pulse.stop() : _pulse.repeat();
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  Future<void> _play(int s) async {
    if (!app.stationUnlocked(w.id, s)) return hint(context, tr('Najpierw ukończ misję {0}.', [s - 1]));
    final rescuedBefore = app.planetDone(w.id);
    final lesson = buildStation(w.planet, s);
    final nav = Navigator.of(context);
    if (s == 5) {
      final go = await nav.push<bool>(softRoute(context, GuardianScreen(world: w, questions: lesson.stages.first.qs.length)));
      if (go != true || !mounted) return;
    }
    await nav.push(softRoute<void>(context, LessonScreen(lesson: lesson, skipIntro: s == 5)));
    if (!mounted) return;
    setState(() {});
    if (rescuedBefore || !app.planetDone(w.id)) return;
    await nav.push(softRoute<void>(context, RescuedScreen(world: w)));
    if (!mounted) return;
    final stage = orionStageAt(app.planetsDone);
    if (stage > app.petSeen) {
      await nav.push(softRoute<void>(context, OrionGrowsScreen(from: app.petSeen, to: stage)));
      app.petSeen = stage;
      app.save();
    }
    syncEggs(home); // starts incubating as the child arrives at Home
    homeTab.value = eggOf(w.id) != null ? 0 : 1;
    nav.popUntil((r) => r.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final next = w.next;
    final stage = orionStages[orionStageAt(app.planetsDone)];
    return Scaffold(
      body: LayoutBuilder(builder: (context, box) {
        // the whole path is always visible, from the child's feet above the bar to the egg
        final pad = MediaQuery.paddingOf(context);
        final bar = pad.bottom + 88, width = min(box.maxWidth, box.maxHeight / 1.55), height = width * 1832 / 1020;
        final r = Rect.fromLTWH((box.maxWidth - width) / 2, min(pad.top + 36 + (box.maxHeight - bar - pad.top - 36 - height * .92).clamp(0, 60) / 2, box.maxHeight - bar - height * .92), width, height);
        return Stack(fit: StackFit.expand, children: [
          Positioned.fromRect(
            rect: r,
            child: ShaderMask(
              blendMode: BlendMode.dstIn,
              shaderCallback: (b) => LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: const [Colors.transparent, Colors.white, Colors.white, Colors.transparent], stops: const [0, .08, .86, .97]).createShader(b),
              child: const Art(pathArt),
            ),
          ),
          for (var s = 1; s <= 5; s++) _node(r, s, s == next),
          standing(r, const Offset(.45, .905), stage.width, stage.aspect, Image.asset(stage.art, fit: BoxFit.fill, semanticLabel: home.orion)),
          Positioned(
            left: r.left + r.width * .575, width: r.width * .40, top: r.top + r.height * .768,
            child: Press(
              onTap: () => _play(next ?? 1),
              child: next == null ? Bubble(tr('Planeta uratowana!'), tr('Wróć po gwiazdki.')) : Bubble(tr('Teraz: {0}', [w.planet.stationName(next)]), _what(next)),
            ),
          ),
          _Header(w.title),
          Positioned(
            left: OT.s16, right: OT.s16, bottom: MediaQuery.paddingOf(context).bottom + OT.s16,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Container(
                    height: 64,
                    padding: const EdgeInsets.fromLTRB(OT.s16, 0, OT.s8, 0),
                    decoration: BoxDecoration(color: OT.surface, borderRadius: BorderRadius.circular(OT.r28), border: Border.all(color: OT.line, width: 1.5)),
                    child: Row(children: [
                      Image.asset('assets/lost_worlds/star.webp', height: 30, excludeFromSemantics: true),
                      const SizedBox(width: OT.s12),
                      Expanded(child: OBar(w.passed / 5, height: 18)),
                      const SizedBox(width: OT.s12),
                      Text('${w.passed}/5', style: OT.label()),
                      const SizedBox(width: OT.s12),
                      Press(
                        label: tr('Graj'),
                        onTap: () => _play(next ?? 1),
                        child: Container(
                          width: 72, height: 48,
                          decoration: BoxDecoration(gradient: OT.button, borderRadius: BorderRadius.circular(OT.rFull), border: Border.all(color: OT.buttonEdge, width: 2)),
                          child: const Icon(Icons.play_arrow_rounded, color: OT.text, size: 30),
                        ),
                      ),
                    ]),
                  ),
                ]),
              ),
            ),
          ),
        ]);
      }),
    );
  }

  String _what(int s) => [
        tr('Zobacz, jak to działa.'),
        tr('Mnożenie i brakujące liczby.'),
        tr('To samo, tylko od tyłu.'),
        tr('Zadania z kosmosu.'),
        tr('Strażnik pilnuje drogi!'),
      ][s - 1];

  Widget _node(Rect r, int s, bool now) {
    final stars = app.starsAt(w.id, s), done = stars > 0, open = app.stationUnlocked(w.id, s);
    final at = _spots[s - 1], wide = r.width * .205, high = wide * .76;
    return Positioned(
      left: r.left + at.dx * r.width - wide / 2, top: r.top + at.dy * r.height - high / 2, width: wide, height: high + 22,
      child: Press(
        onTap: () => _play(s),
        label: '${w.planet.stationName(s)}, ${done ? tr('gwiazdki: {0}', [stars]) : open ? tr('otwarta') : tr('zamknięta')}',
        child: Column(children: [
          AnimatedBuilder(
            animation: _pulse,
            builder: (_, child) {
              final p = now ? .5 + .5 * sin(_pulse.value * 4 * pi) : 0.0;
              return Transform.scale(
                scale: 1 + .05 * p,
                child: Container(
                  width: wide, height: high, alignment: Alignment.center,
                  decoration: ShapeDecoration(
                    gradient: done
                        ? const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF7FB4F5), Color(0xFF3FC08A), Color(0xFF1F9A5F)])
                        : open
                            ? OT.button
                            : const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF4B3A9C), Color(0xFF2C2173)]),
                    shape: OvalBorder(side: BorderSide(color: now ? OT.reward : OT.buttonEdge, width: 3)),
                    shadows: [BoxShadow(color: (now ? OT.reward : OT.action).withValues(alpha: now ? .45 + .3 * p : .4), blurRadius: now ? 22 : 10)],
                  ),
                  child: child,
                ),
              );
            },
            child: done
                ? const Icon(Icons.check_rounded, color: OT.text, size: 34)
                : !open
                    ? const Icon(Icons.lock_rounded, color: OT.textMuted, size: 26)
                    : s == 5
                        ? const Icon(Icons.shield_rounded, color: OT.text, size: 30)
                        : Text('$s', style: OT.h1().copyWith(height: 1)),
          ),
          if (done)
            Transform.translate(
              offset: const Offset(0, -6),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                for (var i = 0; i < 3; i++) Icon(Icons.star_rounded, size: 20, color: i < stars ? OT.reward : OT.locked, shadows: const [Shadow(color: OT.space, blurRadius: 5)]),
              ]),
            ),
        ]),
      ),
    );
  }
}

/// Before the boss: who guards the egg and how many hearts the child has.
class GuardianScreen extends StatelessWidget {
  final World world;
  final int questions;
  const GuardianScreen({super.key, required this.world, required this.questions});
  @override
  Widget build(BuildContext context) => Scaffold(
        body: Stack(fit: StackFit.expand, children: [
          const Plate(guardianArt, aspect: 1832 / 936, alignment: Alignment(0, -.2)),
          _Header(tr('Kryształowy Strażnik'), subtitle: '${tr('Boss planety')} ${world.name}', resources: false),
          _foot(context, [
            Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Image.asset(orionFace('brave'), width: 92, semanticLabel: home.orion),
              const SizedBox(width: OT.s8),
              Expanded(
                child: Container(
                  height: 60,
                  decoration: BoxDecoration(color: OT.surface, borderRadius: BorderRadius.circular(OT.rFull), border: Border.all(color: OT.buttonEdge, width: 2)),
                  child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    for (var i = 0; i < bossHearts(questions); i++)
                      const Padding(padding: EdgeInsets.symmetric(horizontal: 4), child: Icon(Icons.favorite_rounded, color: Color(0xFFFF7FA8), size: 32)),
                  ]),
                ),
              ),
            ]),
            const SizedBox(height: OT.s16),
            Text(tr('Odpowiedz na {0} pytań i rozbij kryształową tarczę! Serca chronią cię przed pomyłkami.', [questions]), textAlign: TextAlign.center, style: OT.body().copyWith(fontSize: 17)),
            const SizedBox(height: OT.s16),
            OButton(tr('Zaczynamy!'), onTap: () => Navigator.of(context).pop(true)),
          ]),
        ]),
      );
}

/// The boss is beaten: the planet is free, and its egg if there is one.
class RescuedScreen extends StatefulWidget {
  final World world;
  const RescuedScreen({super.key, required this.world});
  @override
  State<RescuedScreen> createState() => _RescuedScreenState();
}

class _RescuedScreenState extends State<RescuedScreen> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400));
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_c.isAnimating || _c.value > 0) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _c.value = 1;
    } else {
      _c.forward();
      Sfx.unlock();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final egg = eggOf(widget.world.id);
    return Scaffold(
      body: LayoutBuilder(builder: (context, box) {
        final s = min(box.maxWidth * .92, box.maxHeight * .46);
        return Stack(fit: StackFit.expand, children: [
          Positioned(
            left: (box.maxWidth - s * 1.7) / 2, width: s * 1.7, top: box.maxHeight * .37 - s * .85, height: s * 1.7,
            child: FadeTransition(
                opacity: _c,
                child: DecoratedBox(
                    decoration: BoxDecoration(gradient: RadialGradient(colors: [(egg?.light ?? OT.highlight).withValues(alpha: .6), OT.action.withValues(alpha: .25), OT.action.withValues(alpha: 0)], stops: const [0, .45, 1], radius: .5)))),
          ),
          Positioned(
            left: (box.maxWidth - s) / 2, width: s, top: box.maxHeight * .37 - s / 2, height: s,
            child: ScaleTransition(
              scale: Tween(begin: .6, end: 1.0).animate(CurvedAnimation(parent: _c, curve: Curves.easeOutBack)),
              child: Image.asset(egg?.art('0') ?? orionFace('happy'), fit: BoxFit.contain, excludeFromSemantics: true),
            ),
          ),
          Positioned(
            left: OT.s24, right: OT.s24, top: MediaQuery.paddingOf(context).top + OT.s32,
            child: Text(egg != null ? tr('Jajko uratowane!') : tr('{0} uratowana!', [widget.world.name]), textAlign: TextAlign.center, style: OT.display().copyWith(fontSize: 32)),
          ),
          _foot(context, [
            Text(egg != null ? tr('Jajko jest wolne! Zabierzmy je do domu, żeby mogło bezpiecznie rosnąć i się wykluć.') : tr('Planeta znowu świeci. Droga do następnego świata jest otwarta!'),
                textAlign: TextAlign.center, style: OT.body().copyWith(fontSize: 18, height: 1.4)),
            const SizedBox(height: OT.s24),
            OButton(egg != null ? tr('Zabierz do domu') : tr('Lecimy dalej'), onTap: () => Navigator.of(context).pop()),
          ]),
        ]);
      }),
    );
  }
}

/// Orion reaches the next stage of the evolution sheet.
class OrionGrowsScreen extends StatefulWidget {
  final int from, to;
  const OrionGrowsScreen({super.key, required this.from, required this.to});
  @override
  State<OrionGrowsScreen> createState() => _OrionGrowsScreenState();
}

class _OrionGrowsScreenState extends State<OrionGrowsScreen> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 4200))..addListener(_sound);
  bool _rang = false;

  void _sound() {
    if (_rang || _c.value < .5) return;
    _rang = true;
    Sfx.unlock();
    Sfx.pet('kot');
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_c.isAnimating || _c.value > 0) return;
    MediaQuery.disableAnimationsOf(context) ? _c.value = 1 : _c.forward();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final a = orionStages[widget.from], b = orionStages[widget.to];
    return Scaffold(
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _c.value < 1 ? _c.animateTo(1, duration: OT.change) : null, // skip
        child: LayoutBuilder(builder: (context, box) {
          return AnimatedBuilder(
            animation: _c,
            builder: (context, _) {
              final t = _c.value, after = t >= .5;
              final glow = after ? 1 - Curves.easeOut.transform((t - .5) * 2) : Curves.easeInCubic.transform(t * 2);
              final o = after ? b : a;
              final width = min(box.maxWidth * (.62 + .3 * (o.width - .27) / .13), box.maxHeight * .46 / o.aspect);
              final pop = after ? .8 + .2 * Curves.easeOutBack.transform(((t - .5) / .25).clamp(0.0, 1.0)) : 1 + .06 * glow;
              return Stack(fit: StackFit.expand, children: [
                DecoratedBox(
                    decoration: BoxDecoration(gradient: RadialGradient(center: const Alignment(0, -.2), radius: .8, colors: [OT.highlight.withValues(alpha: .25 + .6 * glow), OT.action.withValues(alpha: 0)]))),
                Positioned(
                  left: (box.maxWidth - width) / 2, width: width, top: box.maxHeight * .62 - width * o.aspect, height: width * o.aspect,
                  child: Transform.scale(scale: pop, alignment: Alignment.bottomCenter, child: Image.asset(o.art, fit: BoxFit.fill, semanticLabel: home.orion)),
                ),
                IgnorePointer(child: ColoredBox(color: const Color(0xFFF3DEFF).withValues(alpha: (glow * 1.6 - .6).clamp(0.0, 1.0)))),
                if (after)
                  Opacity(
                    opacity: ((t - .7) / .3).clamp(0.0, 1.0),
                    child: Stack(children: [
                      _foot(context, [
                        Text(tr('{0} rośnie!', [home.orion]), textAlign: TextAlign.center, style: OT.display()),
                        Text(b.name, textAlign: TextAlign.center, style: OT.body(OT.highlight).copyWith(fontSize: 18)),
                        const SizedBox(height: OT.s24),
                        OButton(tr('Dalej'), onTap: () => Navigator.of(context).pop()),
                      ]),
                    ]),
                  ),
              ]);
            },
          );
        }),
      ),
    );
  }
}
