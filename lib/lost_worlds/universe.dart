import 'package:flutter/material.dart';

import '../i18n.dart';
import 'incubation.dart';
import 'tokens.dart';
import 'ui.dart';
import 'worlds.dart';

/// Planets of the main journey: name, number, place in the picture.
const _planets = [
  ('Deca', 10, Offset(.496, .355)),
  ('Nona', 9, Offset(.347, .406)),
  ('Octa', 8, Offset(.251, .462)),
  ('Septa', 7, Offset(.198, .522)),
  ('Hexa', 6, Offset(.243, .585)),
  ('Penta', 5, Offset(.377, .641)),
  ('Tetra', 4, Offset(.540, .705)),
  ('Triomi', 3, Offset(.398, .775)),
  ('Duomi', 2, Offset(.245, .831)),
];

/// The Universe tab: the journey rises from Duomi to the Golden Kingdom.
class UniverseScreen extends StatefulWidget {
  final HomeStore store;
  final ValueChanged<int> onTab;
  const UniverseScreen({super.key, required this.store, required this.onTab});
  @override
  State<UniverseScreen> createState() => _UniverseScreenState();
}

class _UniverseScreenState extends State<UniverseScreen> {
  bool _side = false;

  void _open(String name) {
    if (name != 'Tetra') return soon(context, name);
    Navigator.of(context).push(PageRouteBuilder(
      transitionDuration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : OT.sheet,
      pageBuilder: (_, __, ___) => const Scaffold(body: TetraScreen()),
      transitionsBuilder: (_, a, __, child) {
        final c = CurvedAnimation(parent: a, curve: OT.easeOut);
        return FadeTransition(opacity: c, child: ScaleTransition(scale: Tween(begin: .94, end: 1.0).animate(c), child: child));
      },
    ));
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
                  left: r.left + r.width * .69, width: r.width * .30, top: r.top + r.height * .225,
                  child: Column(children: [
                    FittedBox(child: Text(tr('Złote\nKrólestwo'), textAlign: TextAlign.center, style: OT.label(OT.reward).copyWith(height: 1.15))),
                    const SizedBox(height: 4),
                    const Icon(Icons.lock_rounded, color: OT.text, size: 20),
                  ]),
                ),
                for (final (name, n, at) in _planets) _planet(r, name, n, at),
              ]);
            }),
          )
        else
          Center(
            child: Padding(
              padding: const EdgeInsets.all(OT.s32),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.travel_explore_rounded, size: 56, color: OT.highlight),
                const SizedBox(height: OT.s16),
                Text(tr('Poboczne światy jeszcze śpią'), textAlign: TextAlign.center, style: OT.h2()),
              ]),
            ),
          ),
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

  Widget _planet(Rect r, String name, int n, Offset at) {
    final now = name == 'Tetra';
    final h = r.height * .0585; // rows touch each other, so every planet gets the largest possible target
    return Positioned(
      left: r.left + (at.dx - .115) * r.width, width: r.width * .58,
      top: r.top + at.dy * r.height - h / 2, height: h,
      child: Press(
        onTap: () => _open(name),
        label: '$name, $n',
        child: Row(children: [
          SizedBox(
            width: r.width * .23,
            child: Center(child: now ? null : Text('$n', style: OT.label(OT.onAccent).copyWith(fontSize: r.width * .042, height: 1))),
          ),
          const SizedBox(width: OT.s8),
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: FittedBox(
                child: Text('$name · $n',
                    style: OT.label().copyWith(fontSize: now ? 21 : 16, shadows: now ? const [Shadow(color: OT.highlight, blurRadius: 14)] : null)),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

/// Tetra · 4: the crystal world.
class TetraScreen extends StatelessWidget {
  const TetraScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.paddingOf(context);
    Widget row(IconData i, String a, String b) => Padding(
          padding: const EdgeInsets.symmetric(vertical: OT.s8 + 2),
          child: Row(children: [
            Container(
              width: 44, height: 44,
              decoration: BoxDecoration(shape: BoxShape.circle, color: OT.elevated, border: Border.all(color: OT.line)),
              child: Icon(i, color: OT.text, size: 24),
            ),
            const SizedBox(width: OT.s16),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(a, style: OT.caption(OT.textMuted).copyWith(fontSize: 14)), Text(b, style: OT.label())])),
          ]),
        );
    return Material(
      color: OT.space,
      child: Stack(fit: StackFit.expand, children: [
        const Sky(),
        const Plate(tetraArt, aspect: 1960 / 944, alignment: Alignment(0, .35)),
        Positioned(
          left: OT.s16, right: OT.s16, top: pad.top + OT.s12,
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            OIcon(Icons.chevron_left_rounded, tr('Wróć'), onTap: () => Navigator.of(context).pop()),
            Expanded(
              child: Column(children: [
                const SizedBox(height: OT.s4),
                Text('Tetra · 4', style: OT.display()),
                Text(tr('Kryształowy świat'), style: OT.body().copyWith(fontSize: 18)),
              ]),
            ),
            const SizedBox(width: OT.target),
          ]),
        ),
        Positioned(
          left: OT.s24, right: OT.s24, bottom: pad.bottom + OT.s24,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: OT.s16, vertical: OT.s4),
                  decoration: BoxDecoration(color: OT.surface.withValues(alpha: .92), borderRadius: BorderRadius.circular(OT.r20), border: Border.all(color: OT.line, width: 1.5)),
                  child: Column(children: [
                    row(Icons.category_outlined, tr('Temat'), tr('Mnożenie i geometria')),
                    const Divider(height: 1, color: OT.border),
                    row(Icons.donut_large_rounded, tr('Twój postęp'), '0%'),
                    const Divider(height: 1, color: OT.border),
                    row(Icons.flag_outlined, tr('Wyzwania'), '0 / 5'),
                  ]),
                ),
                const SizedBox(height: OT.s16),
                OButton(tr('Kontynuuj'), onTap: () => soon(context, tr('Droga przez Tetrę'))),
              ]),
            ),
          ),
        ),
      ]),
    );
  }
}
