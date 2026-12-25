import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../i18n.dart';
import '../sound.dart';
import '../state.dart';
import 'egg_view.dart';
import 'hatching.dart';
import 'incubation.dart';
import 'name_sheet.dart';
import 'tokens.dart';
import 'worlds.dart';

/// Preview buttons that move time forward. Switch off before the app reaches children.
const kPreviewTools = true;

final home = HomeStore();

/// The first eggs of the prototype. Later they arrive from rescued planets.
void seedPrototype(HomeStore s) {
  for (final (id, at) in [('tetra', .9965), ('triomi', .58), ('deca', .06)]) {
    s.place(id, biomeById(id).incubation, startAt: at);
  }
}

/// Home: the planet itself is the incubator. Eggs stand in their native biomes, each with its own
/// countdown; a ready egg waits for a tap, then the camera flies in and it hatches on the spot.
class HomePlanetScreen extends StatefulWidget {
  final HomeStore store;
  const HomePlanetScreen({super.key, required this.store});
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
      for (final p in ['0', '1', '2', 'ice', 'light', 'crack1', 'crack2', 'frozen', 'bloom']) {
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
        // night sky in the violet key of the new concept
        Image.asset('assets/img/space_bg.webp', fit: BoxFit.cover, excludeFromSemantics: true, color: const Color(0xFF6F5FC4), colorBlendMode: BlendMode.modulate, opacity: const AlwaysStoppedAnimation(.75)),
        LayoutBuilder(builder: (context, box) {
          final top = pad.top + 44, bottom = pad.bottom + 56.0; // the picture has empty margins, so it may reach under the bars
          final w = [box.maxWidth, (box.maxHeight - top - bottom) / homeAspect, 560.0].reduce(min);
          final rect = Rect.fromLTWH((box.maxWidth - w) / 2, top + (box.maxHeight - top - bottom - w * homeAspect) / 2 + w * .05, w, w * homeAspect);
          return _world(rect, box.biggest);
        }),
        // interface: steps aside while the camera is away
        IgnorePointer(
          ignoring: cine,
          child: AnimatedOpacity(
            opacity: cine ? 0 : 1,
            duration: OT.change,
            child: Stack(children: [
              Positioned(left: OT.s16, right: OT.s16, top: pad.top + OT.s8, child: const _TopBar()),
              if (kPreviewTools) Positioned(right: OT.s16, top: pad.top + 64, child: _PreviewTools(store: store)),
              Positioned(left: 0, right: 0, bottom: 0, child: _BottomNav(bottom: pad.bottom)),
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
            m = Matrix4.identity()
              ..translateByDouble(at.dx - from.dx * s, at.dy - from.dy * s + float * (1 - k), 0, 1)
              ..scaleByDouble(s, s, 1, 1);
          }
          return Transform(transform: m, child: _planet(r, k));
        },
      );

  Widget _planet(Rect r, double k) {
    final now = store.now;
    final eggs = [for (final e in store.eggs) (biomeById(e.planet), e)]..sort((a, b) => a.$1.egg.dy.compareTo(b.$1.egg.dy));
    final active = eggs.where((e) => e.$1 == _focus);
    return Stack(clipBehavior: Clip.none, children: [
      Positioned.fromRect(rect: r, child: const Art(homeArt)),
      for (final (b, e) in eggs)
        Positioned.fromRect(
          rect: Rect.fromLTRB(r.left + b.layer.left * r.width, r.top + b.layer.top * r.height, r.left + b.layer.right * r.width, r.top + b.layer.bottom * r.height),
          child: _eased(b, e, now, (p) => Stack(fit: StackFit.expand, children: [
                Art(b.art('frozen'), opacity: EggLook(p).frost),
                Art(b.art('bloom'), opacity: EggLook(p).bloom),
              ])),
        ),
      _spot(r, orionSpot, .25, .97, _Orion(idle: _idle.value)),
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

  static const screenPad = 400.0;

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
    final s = r.width * .31;
    final phase = (_idle.value + b.egg.dx) % 1;
    final showUi = _focus == null;
    final still = _calm;
    return Stack(clipBehavior: Clip.none, key: ValueKey(b.id), children: [
      Positioned(
        left: r.left + b.egg.dx * r.width - s * .42,
        top: r.top + b.egg.dy * r.height - s * .13,
        child: IgnorePointer(child: GroundShadow(width: s * .84)),
      ),
      if (ready && !playing)
        Positioned(
          left: r.left + b.egg.dx * r.width - s * .6,
          top: r.top + b.egg.dy * r.height - s * .24,
          child: IgnorePointer(
              child: GroundShadow(width: s * 1.2, color: OT.reward.withValues(alpha: .55 + (still ? 0 : .3 * sin(phase * 4 * pi))))),
        ),
      _spot(
        r, b.egg, .31, .94,
        playing
            ? HatchScene(biome: b, t: _scene.value, piece: _piece)
            : e.hatched
                ? Creature(biome: b, name: e.name, idle: still ? 0 : phase, onTap: () => _tapEgg(b))
                : Semantics(
                    button: true,
                    label: '${b.planet}: ${stateName(e.state(now).index)}, ${ready ? tr('dotknij, żeby się wykluło') : shortTime(e.remainingMs(now))}',
                    child: _Pressable(
                      onTap: () => _tapEgg(b),
                      child: _eased(b, e, now, (q) => EggView(biome: b, progress: q, idle: still ? 0 : phase)),
                    ),
                  ),
      ),
      if (!playing && !_naming)
        Positioned(
          left: r.left + b.egg.dx * r.width - 80,
          width: 160,
          bottom: null,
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

class _Orion extends StatelessWidget {
  final double idle;
  const _Orion({required this.idle});
  @override
  Widget build(BuildContext context) => Stack(clipBehavior: Clip.none, children: [
        Positioned.fill(top: null, bottom: -6, child: LayoutBuilder(builder: (_, b) => Center(child: GroundShadow(width: b.maxWidth * .8)))),
        Positioned.fill(
          child: Semantics(
            button: true,
            label: 'Orion',
            child: _Pressable(
              hop: true,
              onTap: () => Sfx.pet('kot'),
              child: Transform.scale(
                  scaleY: 1 + sin(idle * 2 * pi) * .016, scaleX: 1 - sin(idle * 2 * pi) * .008, alignment: Alignment.bottomCenter, child: const Art(orionArt)),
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
  const _Pressable({required this.child, required this.onTap, this.hop = false});
  @override
  State<_Pressable> createState() => _PressableState();
}

class _PressableState extends State<_Pressable> with SingleTickerProviderStateMixin {
  bool _down = false;
  late final _hop = AnimationController(vsync: this, duration: const Duration(milliseconds: 520));
  @override
  void dispose() {
    _hop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _down = true),
        onTapCancel: () => setState(() => _down = false),
        onTapUp: (_) => setState(() => _down = false),
        onTap: () {
          if (widget.hop && !MediaQuery.disableAnimationsOf(context)) _hop.forward(from: 0);
          widget.onTap();
        },
        child: AnimatedBuilder(
          animation: _hop,
          builder: (_, child) => Transform.translate(offset: Offset(0, -16 * sin(Curves.easeOut.transform(_hop.value) * pi)), child: child),
          child: AnimatedScale(scale: _down ? .95 : 1, alignment: Alignment.bottomCenter, duration: OT.press, curve: OT.easeOut, child: widget.child),
        ),
      );
}

class _TopBar extends StatelessWidget {
  const _TopBar();
  @override
  Widget build(BuildContext context) => Row(children: [
        Semantics(
          label: tr('Profil'),
          child: Container(
            width: OT.target,
            height: OT.target,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: OT.elevated,
              border: Border.all(color: OT.highlight, width: 2),
              image: const DecorationImage(image: AssetImage('assets/lost_worlds/avatar.webp'), fit: BoxFit.cover),
            ),
          ),
        ),
        const SizedBox(width: OT.s8),
        Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          Text(tr('Poziom {0}', [app.rank]), style: OT.caption()),
          const SizedBox(height: OT.s4),
          EggProgressBar(value: app.rankProgress, color: OT.action, height: 6, width: 72),
        ]),
        const Spacer(),
        _Resource(icon: Icons.bolt_rounded, color: OT.energy, value: app.bal, label: tr('Kosmiczna energia')),
        const SizedBox(width: OT.s8),
        _Resource(icon: Icons.star_rounded, color: OT.reward, value: app.totalStars, label: tr('Złote gwiazdki')),
      ]);
}

class _Resource extends StatelessWidget {
  final IconData icon;
  final Color color;
  final int value;
  final String label;
  const _Resource({required this.icon, required this.color, required this.value, required this.label});
  @override
  Widget build(BuildContext context) => Semantics(
        label: '$label: $value',
        excludeSemantics: true,
        child: Container(
          height: 36,
          padding: const EdgeInsets.fromLTRB(OT.s8, 0, OT.s12, 0),
          decoration: BoxDecoration(color: OT.surface, borderRadius: BorderRadius.circular(OT.rFull), border: Border.all(color: OT.border)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 20, color: color),
            const SizedBox(width: OT.s4),
            Text('$value', style: OT.caption().copyWith(fontSize: 14)),
          ]),
        ),
      );
}

class _PreviewTools extends StatelessWidget {
  final HomeStore store;
  const _PreviewTools({required this.store});
  @override
  Widget build(BuildContext context) {
    Widget b(IconData i, String label, VoidCallback f) => TextButton.icon(
        onPressed: f,
        style: TextButton.styleFrom(foregroundColor: OT.text, minimumSize: const Size(OT.target, OT.target), padding: const EdgeInsets.symmetric(horizontal: OT.s12)),
        icon: Icon(i, size: 18, color: OT.highlight),
        label: Text(label, style: OT.caption()));
    return Container(
      decoration: BoxDecoration(color: OT.surface.withValues(alpha: .8), borderRadius: BorderRadius.circular(OT.r20)),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        b(Icons.fast_forward_rounded, 'Demo +25%', () => store.skip(.25)),
        if (store.eggs.any((e) => e.hatched))
          b(Icons.replay_rounded, 'Od nowa', () {
            store.clear();
            seedPrototype(store);
          }),
      ]),
    );
  }
}

class _BottomNav extends StatelessWidget {
  final double bottom;
  const _BottomNav({required this.bottom});
  @override
  Widget build(BuildContext context) {
    final tabs = [(Icons.home_rounded, tr('Dom')), (Icons.public_rounded, tr('Wszechświat')), (Icons.pets_rounded, tr('Przyjaciele')), (Icons.card_giftcard_rounded, tr('Nagrody'))];
    return Container(
      padding: EdgeInsets.fromLTRB(OT.s8, OT.s8, OT.s8, bottom + OT.s8),
      decoration: const BoxDecoration(color: OT.surface, border: Border(top: BorderSide(color: OT.border)), borderRadius: BorderRadius.vertical(top: Radius.circular(OT.r28))),
      child: Row(children: [
        for (final (i, (icon, label)) in tabs.indexed)
          Expanded(
            child: Semantics(
              button: true,
              selected: i == 0,
              child: InkWell(
                borderRadius: BorderRadius.circular(OT.r20),
                onTap: i == 0
                    ? null
                    : () => ScaffoldMessenger.maybeOf(context)
                      ?..hideCurrentSnackBar()
                      ..showSnackBar(SnackBar(
                        backgroundColor: OT.elevated,
                        behavior: SnackBarBehavior.floating,
                        margin: const EdgeInsets.fromLTRB(OT.s16, 0, OT.s16, OT.s12),
                        duration: const Duration(seconds: 2),
                        content: Text(tr('„{0}” powstanie w następnym kroku.', [label]), style: OT.body()),
                      )),
                child: SizedBox(
                  height: 56,
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Icon(icon, size: 26, color: i == 0 ? OT.highlight : OT.textMuted),
                    const SizedBox(height: 2),
                    FittedBox(child: Text(label, style: OT.caption(i == 0 ? OT.text : OT.textMuted))),
                  ]),
                ),
              ),
            ),
          ),
      ]),
    );
  }
}
