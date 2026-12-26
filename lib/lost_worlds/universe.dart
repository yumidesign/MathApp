import 'package:flutter/material.dart';

import '../i18n.dart';
import '../planet.dart';
import '../state.dart';
import '../world.dart';
import 'journey.dart';
import 'tokens.dart';
import 'ui.dart';
import 'world_screens.dart';
import 'worlds.dart';

/// The Universe tab: the journey rises from Duomi to the Golden Kingdom. A planet opens when the
/// one below it is rescued; the side worlds branch off the journey.
class UniverseScreen extends StatefulWidget {
  final ValueChanged<int> onTab;
  const UniverseScreen({super.key, required this.onTab});
  @override
  State<UniverseScreen> createState() => _UniverseScreenState();
}

class _UniverseScreenState extends State<UniverseScreen> {
  bool _side = false;

  void _open(World w) {
    if (!app.planetUnlocked(w.id)) return hint(context, tr('Najpierw uratuj planetę {0}.', [worldBefore(w).name]));
    Navigator.of(context).push(softRoute(context, WorldScreen(world: w)));
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top, bottom = MediaQuery.paddingOf(context).bottom + 74;
    return Material(
      color: OT.space,
      child: Stack(fit: StackFit.expand, children: [
        const Sky(),
        if (!_side)
          Positioned.fill(
            child: LayoutBuilder(builder: (context, box) {
              // the journey (.20–.87 of the picture) fits between the header and the bar
              final room = box.maxHeight - top - 128 - bottom;
              final h = (room / .67).clamp(0.0, box.maxWidth * 1960 / 940), w = h * 940 / 1960;
              final r = Rect.fromLTWH((box.maxWidth - w) / 2, top + 128 + (room - h * .67) / 2 - h * .20, w, h);
              return Stack(children: [
                Positioned.fromRect(
                  rect: r,
                  child: ShaderMask(
                    blendMode: BlendMode.dstIn,
                    shaderCallback: (b) => const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.transparent, Colors.white, Colors.white, Colors.transparent], stops: [0, .15, .88, 1])
                        .createShader(b),
                    child: ShaderMask(
                      blendMode: BlendMode.dstIn,
                      // where the picture is narrower than the screen, its sides melt into the sky
                      shaderCallback: (b) => LinearGradient(
                          colors: [r.left < 1 ? Colors.white : Colors.transparent, Colors.white, Colors.white, r.left < 1 ? Colors.white : Colors.transparent], stops: const [0, .12, .9, 1]).createShader(b),
                      child: Image.asset(universeArt, fit: BoxFit.fill, excludeFromSemantics: true),
                    ),
                  ),
                ),
                Positioned(
                  left: r.left + r.width * .30, width: r.width * .69, top: r.top + r.height * .205, height: r.height * .12,
                  child: Press(
                    label: goldenKingdom.name,
                    onTap: () => _open(goldenKingdom),
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: SizedBox(
                        width: r.width * .30,
                        child: Column(children: [
                          FittedBox(child: Text(tr('Złote\nKrólestwo'), textAlign: TextAlign.center, style: OT.label(OT.reward).copyWith(height: 1.15))),
                          const SizedBox(height: 4),
                          Icon(app.planetUnlocked(goldenKingdom.id) ? (app.planetDone(goldenKingdom.id) ? Icons.check_circle_rounded : Icons.lock_open_rounded) : Icons.lock_rounded, color: OT.text, size: 20),
                        ]),
                      ),
                    ),
                  ),
                ),
                for (final w in worlds) if (w.spot case final at?) _planet(r, w, at),
              ]);
            }),
          )
        else
          Positioned.fill(top: top + 128, bottom: bottom, child: const _SideWorlds()),
        Positioned(
          left: OT.s16, right: OT.s16, top: top + OT.s12,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(children: [
                Row(children: [
                  OIcon(Icons.chevron_left_rounded, tr('Wróć'), onTap: () => widget.onTab(0)),
                  Expanded(child: Text(tr('Wszechświat'), textAlign: TextAlign.center, style: OT.h2())),
                  const SizedBox(width: OT.target),
                ]),
                const SizedBox(height: OT.s12),
                Container(
                  height: OT.target,
                  decoration: BoxDecoration(color: OT.elevated, borderRadius: BorderRadius.circular(OT.rFull), border: Border.all(color: OT.line, width: 1.5)),
                  child: Row(children: [
                    for (final (i, s) in [tr('Główna podróż'), tr('Poboczne światy')].indexed)
                      Expanded(
                        child: Press(
                          onTap: () => setState(() => _side = i == 1),
                          label: s,
                          selected: _side == (i == 1),
                          child: AnimatedContainer(
                            duration: OT.change,
                            alignment: Alignment.center,
                            padding: const EdgeInsets.symmetric(horizontal: OT.s12),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(OT.rFull),
                              color: _side == (i == 1) ? OT.highlight : Colors.transparent,
                            ),
                            child: FittedBox(child: Text(s, style: OT.label(_side == (i == 1) ? OT.onAccent : OT.text).copyWith(fontSize: 15))),
                          ),
                        ),
                      ),
                  ]),
                ),
              ]),
            ),
          ),
        ),
        Positioned(left: 0, right: 0, bottom: 0, child: BottomNav(index: 1, onTap: widget.onTab)),
      ]),
    );
  }

  Widget _planet(Rect r, World w, Offset at) {
    final open = app.planetUnlocked(w.id), done = app.planetDone(w.id), now = app.currentPlanet == w.id && !done;
    final h = r.height * .0585; // rows touch each other, so every planet gets the largest possible target
    return Positioned(
      left: r.left + (at.dx - .115) * r.width, width: r.width * .62,
      top: r.top + at.dy * r.height - h / 2, height: h,
      child: Press(
        onTap: () => _open(w),
        label: '${w.title}, ${done ? tr('uratowana') : open ? tr('otwarta') : tr('zamknięta')}',
        child: Row(children: [
          SizedBox(
            width: r.width * .23,
            child: Center(
              child: Container(
                width: r.width * .185,
                height: r.height * .046,
                alignment: Alignment.center,
                decoration: now
                    ? ShapeDecoration(
                        color: OT.action.withValues(alpha: .55),
                        shape: const OvalBorder(side: BorderSide(color: OT.reward, width: 2.5)),
                      )
                    : null,
                child: done
                    ? const Icon(Icons.check_circle_rounded, color: Color(0xFF1F9A78), size: 22, shadows: [Shadow(color: Colors.white, blurRadius: 4)])
                    : open
                        ? Text('${w.number}', style: OT.label(now ? OT.text : OT.onAccent).copyWith(fontSize: r.width * .048, height: 1))
                        : Icon(Icons.lock_rounded, color: OT.onAccent.withValues(alpha: .75), size: r.width * .042),
              ),
            ),
          ),
          const SizedBox(width: OT.s8),
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: FittedBox(
                child: Row(children: [
                  Text(w.title,
                      style: OT.label(open ? OT.text : OT.textMuted).copyWith(fontSize: now ? 21 : 16, shadows: now ? const [Shadow(color: OT.highlight, blurRadius: 14)] : null)),
                  if (done) ...[
                    const SizedBox(width: 6),
                    const Icon(Icons.star_rounded, color: OT.reward, size: 16),
                    Text('${app.planetStars(w.id)}', style: OT.caption(OT.reward).copyWith(fontSize: 13)),
                  ],
                ]),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

/// Reading, measures, nature: every side world opens after a planet of the journey.
class _SideWorlds extends StatelessWidget {
  const _SideWorlds();
  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.fromLTRB(OT.s16, OT.s8, OT.s16, OT.s24),
        children: [
          for (final p in themePlanets)
            () {
              final open = app.planetUnlocked(p.id);
              final parent = worlds.firstWhere((w) => w.id == AppState.themeParent[p.id]);
              return Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: OT.s12),
                    child: Press(
                      label: p.name,
                      onTap: () => open
                          ? Navigator.of(context).push(softRoute(context, PlanetScreen(planet: p)))
                          : hint(context, tr('Otworzy się, gdy uratujesz planetę {0}.', [parent.name])),
                      child: OCard(
                        child: Row(children: [
                          Opacity(opacity: open ? 1 : .4, child: Image.asset(p.asset, width: 72, height: 72, excludeFromSemantics: true)),
                          const SizedBox(width: OT.s12),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(p.name, style: OT.label(open ? OT.text : OT.textMuted)),
                              Text(open ? p.about : tr('Po planecie {0}', [parent.name]), maxLines: 2, overflow: TextOverflow.ellipsis, style: OT.caption(OT.textMuted).copyWith(fontSize: 13)),
                              if (open) Text('★ ${app.planetStars(p.id)}/15', style: OT.caption(OT.reward).copyWith(fontSize: 13)),
                            ]),
                          ),
                          Icon(open ? Icons.chevron_right_rounded : Icons.lock_rounded, color: OT.highlight),
                        ]),
                      ),
                    ),
                  ),
                ),
              );
            }(),
        ],
      );
}
