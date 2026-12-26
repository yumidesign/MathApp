import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../i18n.dart';
import '../sound.dart';
import '../state.dart';
import 'egg_view.dart';
import 'friends.dart';
import 'hatching.dart';
import 'incubation.dart';
import 'intro.dart';
import 'journey.dart';
import 'name_sheet.dart';
import 'rewards.dart';
import 'tokens.dart';
import 'ui.dart';
import 'universe.dart';
import 'world_screens.dart';
import 'worlds.dart';

/// Preview buttons that move time forward. Switch off before the app reaches children.
const kPreviewTools = true;

final home = HomeStore();

/// Which tab is open; screens above the tabs can send the child back to one of them.
final homeTab = ValueNotifier(0);

/// Every rescued planet has its egg on Home, also if the app was closed right after the boss.
void syncEggs(HomeStore s) {
  for (final b in biomes) {
    if (app.planetDone(b.world)) s.place(b.id, b.incubation);
  }
}

/// The new concept from first launch on: the opening story, then the tabs.
class LostWorldsApp extends StatefulWidget {
  final HomeStore store;
  const LostWorldsApp({super.key, required this.store});
  @override
  State<LostWorldsApp> createState() => _LostWorldsAppState();
}

class _LostWorldsAppState extends State<LostWorldsApp> {
  bool _loaded = false;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loaded) return;
    _loaded = true;
    // the next screens open with their pictures already there
    for (final a in [universeArt, pathArt, planetArt, guardianArt, orionStages[orionStageAt(app.planetsDone)].art, orionFace('curious'), orionFace('happy'), orionFace('brave')]) {
      precacheImage(AssetImage(a), context);
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge([widget.store, homeTab, app]),
        builder: (context, _) => AnimatedSwitcher(
          duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : OT.sheet,
          child: !widget.store.introDone
              ? IntroFlow(key: const ValueKey('intro'), onDone: widget.store.finishIntro)
              : KeyedSubtree(
                  key: ValueKey(homeTab.value),
                  child: switch (homeTab.value) {
                    0 => HomePlanetScreen(store: widget.store, onTab: _go),
                    1 => UniverseScreen(onTab: _go),
                    2 => FriendsScreen(store: widget.store, onTab: _go),
                    _ => RewardsScreen(onTab: _go),
                  },
                ),
        ),
      );

  void _go(int i) => homeTab.value = i;
}

/// Home: the planet itself is the incubator. Eggs stand in their native biomes, each with its own
/// countdown; a ready egg waits for a tap, then the camera flies in and it hatches on the spot.
class HomePlanetScreen extends StatefulWidget {
  final HomeStore store;
  final ValueChanged<int>? onTab;
  const HomePlanetScreen({super.key, required this.store, this.onTab});
  @override
  State<HomePlanetScreen> createState() => _HomePlanetScreenState();
}

class _HomePlanetScreenState extends State<HomePlanetScreen> with TickerProviderStateMixin, WidgetsBindingObserver {
  late final _idle = AnimationController(vsync: this, duration: OT.idle);
  late final _camera = AnimationController(vsync: this, duration: OT.camera);
  late final _scene = AnimationController(vsync: this, duration: OT.hatch);
  Timer? _tick;
  Biome? _focus; // the egg the camera flies to
  bool _hatching = false, _naming = false;
  ui.Image? _piece;
  String? _tapped; // egg whose state name is shown for a moment
  Timer? _tapTimer;
  int _beat = 0;
  final _petted = ValueNotifier(0); // Orion hops when the child cares for it

  HomeStore get store => widget.store;
  bool get _calm => MediaQuery.disableAnimationsOf(context);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    store.addListener(_changed);
    _scene.addListener(_sounds);
    _startTick();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _calm ? _idle.stop() : _idle.repeat();
    precacheImage(const AssetImage(homeArt), context);
    for (final b in biomes) {
      for (final p in ['0', '1', '2', 'ice', 'light', 'crack1', 'crack2']) {
        precacheImage(AssetImage(b.art(p)), context);
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.resumed) _changed();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    store.removeListener(_changed);
    _tick?.cancel();
    _tapTimer?.cancel();
    _idle.dispose();
    _camera.dispose();
    _scene.dispose();
    _piece?.dispose();
    _petted.dispose();
    super.dispose();
  }

  void _changed() {
    if (!mounted) return;
    setState(() {});
    _startTick();
  }

  /// The clock only ticks while something is incubating.
  void _startTick() {
    if (!store.anyIncubating) return;
    _tick ??= Timer.periodic(const Duration(seconds: 1), (t) {
      if (!store.anyIncubating) {
        t.cancel();
        _tick = null;
      }
      if (mounted) setState(() {});
    });
  }

  void _tapEgg(Biome b) {
    if (_focus != null) return;
    final e = store.of(b.id)!;
    if (e.hatched) {
      Sfx.pet(b.sound);
      return;
    }
    if (e.state(store.now) == EggState.ready) {
      _hatch(b);
      return;
    }
    Sfx.tap();
    _tapTimer?.cancel();
    setState(() => _tapped = b.id);
    _tapTimer = Timer(const Duration(milliseconds: 2600), () {
      if (mounted) setState(() => _tapped = null);
    });
  }

  Future<void> _hatch(Biome b) async {
    Sfx.whoosh();
    HapticFeedback.lightImpact();
    setState(() => _focus = b);
    final calm = _calm;
    final piece = calm ? null : await loadPiece(b);
    if (!mounted) return;
    _piece?.dispose();
    _piece = piece;
    _beat = 0;
    if (calm) _camera.value = 1;
    await _camera.forward();
    if (!mounted) return;
    setState(() => _hatching = true);
    if (calm) {
      _scene.value = 1;
    } else {
      await _scene.forward(from: 0);
    }
    if (!mounted) return;
    store.hatch(b.id, defaultName: b.defaultName);
    setState(() {
      _hatching = false;
      _naming = true;
    });
  }

  void _skip() => _scene.animateTo(1, duration: const Duration(milliseconds: 250));

  void _sounds() {
    const at = [...HatchBeat.knocks, HatchBeat.open, HatchBeat.open + .1, HatchBeat.leap];
    while (_beat < at.length && _scene.value >= at[_beat]) {
      switch (_beat) {
        case 0 || 1 || 2:
          Sfx.play('thud', volume: .3 + .1 * _beat);
          HapticFeedback.selectionClick();
        case 3:
          Sfx.unlock();
          HapticFeedback.mediumImpact();
        case 4:
          Sfx.pet(_focus!.sound);
        default:
          Sfx.pop();
      }
      _beat++;
    }
  }

  Future<void> _named(String name) async {
    store.rename(_focus!.id, name);
    setState(() => _naming = false);
    _calm ? _camera.value = 0 : await _camera.reverse();
    if (!mounted) return;
    setState(() => _focus = null);
  }

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.paddingOf(context);
    final cine = _focus != null;
    return Material(
      color: OT.space,
      child: Stack(fit: StackFit.expand, children: [
        const Sky(),
        LayoutBuilder(builder: (context, box) {
          // the island stands between the top bar and the tiles, as large as the screen allows
          final top = pad.top + 72, bottom = pad.bottom + 74 + 104, room = box.maxHeight - top - bottom;
          final w = [box.maxWidth, room / ((homeBottom - homeTop) * homeAspect) * 1.12, 560.0].reduce(min), h = w * homeAspect;
          final rect = Rect.fromLTWH((box.maxWidth - w) / 2, top + room / 2 - h * (homeTop + homeBottom) / 2, w, h);
          return _world(rect, box.biggest);
        }),
        // interface: steps aside while the camera is away
        IgnorePointer(
          ignoring: cine,
          child: AnimatedOpacity(
            opacity: cine ? 0 : 1,
            duration: OT.change,
            child: Stack(children: [
              Positioned(left: OT.s16, right: OT.s16, top: pad.top + OT.s8, child: const TopBar()),
              if (kPreviewTools) Positioned(left: OT.s16 + 6, top: pad.top + 76, child: _PreviewTools(store: store)),
              Positioned(
                left: OT.s16, right: OT.s16, bottom: pad.bottom + 74 + OT.s12,
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 480),
                    child: Row(children: [
                      for (final (i, (icon, label)) in [
                        (Icons.favorite_border_rounded, tr('Pogłaszcz')),
                        (Icons.spa_outlined, tr('Dekoruj')),
                        (Icons.layers_outlined, tr('Buduj')),
                        (Icons.event_available_outlined, tr('Misje')),
                      ].indexed) ...[
                        if (i > 0) const SizedBox(width: OT.s8 + 2),
                        Expanded(child: OTile(icon, label, onTap: () => switch (i) {
                                  0 => _petted.value++,
                                  // the next mission waits on the path of the current planet
                                  3 => Navigator.of(context).push(softRoute(context, PathScreen(world: currentWorld))),
                                  _ => soon(context, label),
                                })),
                      ],
                    ]),
                  ),
                ),
              ),
              Positioned(left: 0, right: 0, bottom: 0, child: BottomNav(index: 0, onTap: widget.onTab ?? (_) {})),
            ]),
          ),
        ),
        if (_hatching && !_calm)
          Positioned(
            right: OT.s16,
            top: pad.top + OT.s8,
            child: TextButton(
              onPressed: _skip,
              style: TextButton.styleFrom(minimumSize: const Size(OT.target, OT.target), foregroundColor: OT.text),
              child: Text(tr('Pomiń'), style: OT.label()),
            ),
          ),
        if (_naming) Positioned.fill(child: NameSheet(biome: _focus!, onDone: _named)),
      ]),
    );
  }

  Widget _world(Rect r, Size screen) => AnimatedBuilder(
        animation: Listenable.merge([_idle, _camera, _scene]),
        builder: (context, _) {
          final float = _calm ? 0.0 : sin(_idle.value * 2 * pi) * 3;
          final k = OT.easeInOut.transform(_camera.value);
          var m = Matrix4.translationValues(0, float * (1 - k), 0);
          if (_focus case final f?) {
            final from = r.topLeft + Offset(f.egg.dx * r.width, f.egg.dy * r.height - r.width * .12);
            final to = Offset(screen.width / 2, screen.height * .44);
            final s = 1 + (2.35 + .15 * _scene.value - 1) * k;
            final at = Offset.lerp(from, to, k)!;
            // on a phone the picture always covers the screen, also when the camera is near its edge
            final dx = r.left < 1 ? min(-r.left * s, max(screen.width - r.right * s, at.dx - from.dx * s)) : at.dx - from.dx * s;
            m = Matrix4.identity()
              ..translateByDouble(dx, at.dy - from.dy * s + float * (1 - k), 0, 1)
              ..scaleByDouble(s, s, 1, 1);
          }
          return Transform(transform: m, child: _planet(r, k));
        },
      );

  Widget _planet(Rect r, double k) {
    final now = store.now;
    final eggs = [for (final e in store.eggs) (biomeById(e.planet), e)]..sort((a, b) => a.$1.egg.dy.compareTo(b.$1.egg.dy));
    final active = eggs.where((e) => e.$1 == _focus);
    final orion = orionStages[orionStageAt(app.planetsDone)];
    return Stack(clipBehavior: Clip.none, children: [
      Positioned.fromRect(rect: r, child: _island(r)),
      standing(r, orionSpot, orion.width, orion.aspect, _Orion(idle: _idle.value, art: orion.art, name: store.orion, petted: _petted)),
      for (final (b, e) in eggs)
        if (b != _focus) _inhabitant(r, b, e, now),
      // the rest of the planet dims behind the hatching egg
      if (_focus case final f?)
        Positioned.fill(
          left: -screenPad, right: -screenPad, top: -screenPad, bottom: -screenPad,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment(0, 0),
                  radius: .32,
                  colors: [OT.space.withValues(alpha: .12 * k), OT.space.withValues(alpha: .78 * k)],
                  transform: _Shift(Offset(r.left + f.egg.dx * r.width + screenPad, r.top + f.egg.dy * r.height + screenPad)),
                ),
              ),
            ),
          ),
        ),
      for (final (b, e) in active) _inhabitant(r, b, e, now),
    ]);
  }

  /// Her island; on wide screens its edges melt into the sky.
  Widget _island(Rect r) => r.left < 1
      ? const Art(homeArt)
      : ShaderMask(
          blendMode: BlendMode.dstIn,
          shaderCallback: (b) =>
              const LinearGradient(colors: [Colors.transparent, Colors.white, Colors.white, Colors.transparent], stops: [0, .06, .94, 1]).createShader(b),
          child: const Art(homeArt));

  static const screenPad = 400.0;

  static const _eggSize = .29; // of the picture's width

  /// Progress that glides to its new value when it jumps (after a pause or with preview tools).
  Widget _eased(Biome b, Incubation e, int now, Widget Function(double p) build) => TweenAnimationBuilder<double>(
        tween: Tween(end: e.progress(now)),
        duration: _calm ? Duration.zero : const Duration(milliseconds: 1400),
        curve: Curves.easeInOut,
        builder: (_, p, __) => build(p),
      );

  /// Places a square picture so that [foot] of its height touches the ground at [at].
  Widget _spot(Rect r, Offset at, double size, double foot, Widget child) {
    final s = r.width * size;
    return Positioned(left: r.left + at.dx * r.width - s / 2, top: r.top + at.dy * r.height - s * foot, width: s, height: s, child: child);
  }

  Widget _inhabitant(Rect r, Biome b, Incubation e, int now) {
    final p = e.progress(now), ready = !e.hatched && p >= 1, playing = _hatching && b == _focus;
    final s = r.width * _eggSize;
    final phase = (_idle.value + b.egg.dx) % 1;
    final showUi = _focus == null;
    final still = _calm;
    return Stack(clipBehavior: Clip.none, key: ValueKey(b.id), children: [
      Positioned(
        left: r.left + b.egg.dx * r.width - s * .42,
        top: r.top + b.egg.dy * r.height - s * .13,
        // a frozen egg cools the ground around it
        child: IgnorePointer(child: GroundShadow(width: s * .84, color: Color.lerp(const Color(0xB0120C40), OT.ice.withValues(alpha: .75), e.hatched ? 0 : EggLook(p).frost)!)),
      ),
      if (ready && !playing)
        Positioned(
          left: r.left + b.egg.dx * r.width - s * .6,
          top: r.top + b.egg.dy * r.height - s * .24,
          child: IgnorePointer(
              child: GroundShadow(width: s * 1.2, color: OT.reward.withValues(alpha: .55 + (still ? 0 : .3 * sin(phase * 4 * pi))))),
        ),
      _spot(
        r, b.egg, _eggSize, .94,
        playing
            ? HatchScene(biome: b, t: _scene.value, piece: _piece)
            : e.hatched
                ? Creature(biome: b, name: e.name, idle: still ? 0 : phase, onTap: () => _tapEgg(b))
                : Semantics(
                    button: true,
                    label: '${worldOf(b.world).name}: ${stateName(e.state(now).index)}, ${ready ? tr('dotknij, żeby się wykluło') : shortTime(e.remainingMs(now))}',
                    child: _Pressable(
                      onTap: () => _tapEgg(b),
                      child: _eased(b, e, now, (q) => EggView(biome: b, progress: q, idle: still ? 0 : phase)),
                    ),
                  ),
      ),
      if (!playing && !_naming)
        Positioned(
          left: (r.left + b.egg.dx * r.width - 80).clamp(OT.s4 - 34, max(0.0, MediaQuery.sizeOf(context).width - 160 + 34 - OT.s4)).toDouble(),
          width: 160,
          top: r.top + b.egg.dy * r.height - s * .94 + s * _topOf(b, e, p) - 64,
          height: 64,
          child: IgnorePointer(
            child: AnimatedOpacity(
              duration: OT.change,
              opacity: showUi && !e.hatched ? 1 : 0,
              child: Align(
                alignment: Alignment.bottomCenter,
                child: ready
                    ? ReadyIndicator(idle: still ? 0 : phase)
                    : e.hatched
                        ? null
                        : EggProgressPill(progress: p, remainingMs: e.remainingMs(now), expanded: _tapped == b.id),
              ),
            ),
          ),
        ),
      if (e.hatched && showUi)
        Positioned(
          left: r.left + b.egg.dx * r.width - 80,
          width: 160,
          top: r.top + b.egg.dy * r.height + s * .1,
          child: IgnorePointer(child: Center(child: NameTag(e.name))),
        ),
    ]);
  }

  /// Top of the shell inside the egg picture, for the current egg size.
  double _topOf(Biome b, Incubation e, double p) => .93 - (.93 - .25) * EggLook(p).size;
}

class _Shift extends GradientTransform {
  final Offset center;
  const _Shift(this.center);
  @override
  Matrix4 transform(Rect b, {TextDirection? textDirection}) => Matrix4.translationValues(center.dx - b.width / 2, center.dy - b.height / 2, 0);
}

/// A newborn that lives in its biome.
class Creature extends StatelessWidget {
  final Biome biome;
  final String name;
  final double idle;
  final VoidCallback onTap;
  const Creature({super.key, required this.biome, required this.name, required this.idle, required this.onTap});
  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: name,
        child: _Pressable(
          hop: true,
          onTap: onTap,
          child: Transform.scale(
              scaleY: 1 + sin(idle * 2 * pi) * .014, scaleX: 1 - sin(idle * 2 * pi) * .007, alignment: Alignment.bottomCenter, child: Art(biome.art('2'))),
        ),
      );
}

class NameTag extends StatelessWidget {
  final String name;
  const NameTag(this.name, {super.key});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: OT.s8 + 2, vertical: 2),
        decoration: BoxDecoration(color: OT.surface.withValues(alpha: .88), borderRadius: BorderRadius.circular(OT.rFull)),
        child: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: OT.caption()),
      );
}

/// Orion from the approved sheet, at the stage it has reached.
class _Orion extends StatelessWidget {
  final double idle;
  final String art, name;
  final ValueNotifier<int> petted;
  const _Orion({required this.idle, required this.art, required this.name, required this.petted});
  @override
  Widget build(BuildContext context) => Stack(clipBehavior: Clip.none, children: [
        Positioned.fill(top: null, bottom: -12, child: LayoutBuilder(builder: (_, b) => Center(child: GroundShadow(width: b.maxWidth * .95, color: const Color(0xC0120C40))))),
        Positioned.fill(
          child: Semantics(
            button: true,
            label: name,
            child: _Pressable(
              hop: true,
              also: petted,
              onTap: () => Sfx.pet('kot'),
              child: Transform.scale(
                  scaleY: 1 + sin(idle * 2 * pi) * .016, scaleX: 1 - sin(idle * 2 * pi) * .008, alignment: Alignment.bottomCenter, child: Art(art)),
            ),
          ),
        ),
      ]);
}

/// Touch feedback for living things: a soft squeeze, and for creatures a happy hop.
class _Pressable extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;
  final bool hop;
  final Listenable? also; // the same reaction, started by a button elsewhere
  const _Pressable({required this.child, required this.onTap, this.hop = false, this.also});
  @override
  State<_Pressable> createState() => _PressableState();
}

class _PressableState extends State<_Pressable> with SingleTickerProviderStateMixin {
  bool _down = false;
  late final _hop = AnimationController(vsync: this, duration: const Duration(milliseconds: 520));
  @override
  void initState() {
    super.initState();
    widget.also?.addListener(_react);
  }

  void _react() {
    if (widget.hop && !MediaQuery.disableAnimationsOf(context)) _hop.forward(from: 0);
    widget.onTap();
  }

  @override
  void dispose() {
    widget.also?.removeListener(_react);
    _hop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _down = true),
        onTapCancel: () => setState(() => _down = false),
        onTapUp: (_) => setState(() => _down = false),
        onTap: _react,
        child: AnimatedBuilder(
          animation: _hop,
          builder: (_, child) => Transform.translate(offset: Offset(0, -16 * sin(Curves.easeOut.transform(_hop.value) * pi)), child: child),
          child: AnimatedScale(scale: _down ? .95 : 1, alignment: Alignment.bottomCenter, duration: OT.press, curve: OT.easeOut, child: widget.child),
        ),
      );
}

/// One small button, so that the picture stays as designed.
class _PreviewTools extends StatelessWidget {
  final HomeStore store;
  const _PreviewTools({required this.store});
  @override
  Widget build(BuildContext context) => PopupMenuButton<VoidCallback>(
        tooltip: 'Demo',
        color: OT.elevated,
        onSelected: (f) => f(),
        itemBuilder: (_) => [
          for (final (icon, label, f) in <(IconData, String, VoidCallback)>[
            (Icons.fast_forward_rounded, 'Przyspiesz jajka o 25%', () => store.skip(.25)),
            (Icons.movie_outlined, 'Pokaż wstęp jeszcze raz', store.replayIntro),
            (Icons.replay_rounded, 'Nowa gra od początku', () {
              app.reset();
              store.reset();
            }),
          ])
            PopupMenuItem(value: f, child: Row(children: [Icon(icon, color: OT.highlight), const SizedBox(width: OT.s12), Text(label, style: OT.body())])),
        ],
        child: Container(
          height: 32,
          padding: const EdgeInsets.symmetric(horizontal: OT.s12),
          decoration: BoxDecoration(color: OT.surface.withValues(alpha: .8), borderRadius: BorderRadius.circular(OT.rFull), border: Border.all(color: OT.border)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.fast_forward_rounded, size: 18, color: OT.highlight),
            const SizedBox(width: OT.s4),
            Text('Demo', style: OT.caption()),
          ]),
        ),
      );
}
