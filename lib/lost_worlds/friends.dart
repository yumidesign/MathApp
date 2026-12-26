import 'package:flutter/material.dart';

import '../i18n.dart';
import '../sound.dart';
import '../state.dart';
import 'egg_view.dart';
import 'home_screen.dart';
import 'incubation.dart';
import 'journey.dart';
import 'tokens.dart';
import 'ui.dart';
import 'worlds.dart';

/// Everyone the child has met: Orion, the hatched creatures and the eggs on their way.
class FriendsScreen extends StatelessWidget {
  final HomeStore store;
  final ValueChanged<int> onTab;
  const FriendsScreen({super.key, required this.store, required this.onTab});

  @override
  Widget build(BuildContext context) {
    final i = orionStageAt(app.planetsDone), stage = orionStages[i];
    final next = i + 1 < orionStages.length ? orionStages[i + 1] : null;
    return Material(
      color: Colors.transparent,
      child: Column(children: [
        Expanded(
          child: SafeArea(
            bottom: false,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: ListView(padding: const EdgeInsets.fromLTRB(OT.s16, OT.s16, OT.s16, OT.s24), children: [
                  Text(tr('Przyjaciele'), textAlign: TextAlign.center, style: OT.h1()),
                  const SizedBox(height: OT.s16),
                  Press(
                    label: store.orion,
                    onTap: () => Sfx.pet('kot'),
                    child: OCard(
                      padding: const EdgeInsets.all(OT.s16),
                      child: Row(children: [
                        SizedBox(width: 132, height: 132, child: Image.asset(stage.art, fit: BoxFit.contain, excludeFromSemantics: true)),
                        const SizedBox(width: OT.s16),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(store.orion, style: OT.h2()),
                            Text(stage.name, style: OT.body(OT.highlight)),
                            if (next != null) ...[
                              const SizedBox(height: OT.s8),
                              OBar((app.planetsDone - stage.planets) / (next.planets - stage.planets)),
                              const SizedBox(height: OT.s4),
                              Text(tr('Urośnie po uratowaniu planet: {0}', [next.planets]), style: OT.caption(OT.textMuted).copyWith(fontSize: 13)),
                            ],
                          ]),
                        ),
                      ]),
                    ),
                  ),
                  const SizedBox(height: OT.s12),
                  for (final b in biomes) Padding(padding: const EdgeInsets.only(bottom: OT.s12), child: _friend(context, b)),
                ]),
              ),
            ),
          ),
        ),
        BottomNav(index: 2, onTap: onTab),
      ]),
    );
  }

  Widget _friend(BuildContext context, Biome b) {
    final e = store.of(b.id), world = worldOf(b.world);
    final now = store.now;
    final (Widget art, String title, String text) = switch (e) {
      null => (
          Stack(alignment: Alignment.center, children: [
            Opacity(opacity: .35, child: Image.asset(b.art('ice'), excludeFromSemantics: true)),
            const Icon(Icons.lock_rounded, color: OT.text, size: 28),
          ]),
          tr('Nieznane jajko'),
          tr('Czeka na planecie {0}', [world.name]),
        ),
      Incubation(hatched: true) => (Image.asset(b.art('2'), excludeFromSemantics: true), e.name, '${b.creature} · ${world.name}'),
      _ => (
          EggView(biome: b, progress: e.progress(now)),
          tr('Jajko z planety {0}', [world.name]),
          e.state(now) == EggState.ready ? tr('Gotowe! Dotknij je w domu.') : '${stateName(e.state(now).index)} · ${shortTime(e.remainingMs(now))}',
        ),
    };
    return Press(
      label: '$title, $text',
      onTap: () => e == null
          ? hint(context, tr('Uratuj planetę {0}, żeby znaleźć to jajko.', [world.name]))
          : e.hatched
              ? Sfx.pet(b.sound)
              : homeTab.value = 0,
      child: OCard(
        child: Row(children: [
          SizedBox(width: 92, height: 92, child: art),
          const SizedBox(width: OT.s16),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: OT.label().copyWith(fontSize: 18)), Text(text, style: OT.body(OT.textMuted).copyWith(fontSize: 15))])),
        ]),
      ),
    );
  }
}
