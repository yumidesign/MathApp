import 'dart:math';

import 'package:flutter/material.dart';

import '../i18n.dart';
import 'incubation.dart';
import 'tokens.dart';
import 'worlds.dart';

double _smooth(double a, double b, double x) {
  final t = ((x - a) / (b - a)).clamp(0.0, 1.0).toDouble();
  return t * t * (3 - 2 * t);
}

/// What an egg and its biome look like at a given progress. One number drives everything, so the
/// change is gradual during hours of incubation and still smooth when progress jumps.
class EggLook {
  final double p;
  const EggLook(this.p);
  double get ice => 1 - _smooth(.18, .48, p);
  double get frost => 1 - _smooth(.2, .5, p); // biome
  double get bloom => _smooth(.5, .78, p); // biome
  double get light => _smooth(.42, .8, p) * .55 + _smooth(.95, 1, p) * .3;
  double get crack1 => _smooth(.72, .78, p);
  double get crack2 => _smooth(.86, .96, p);
  double get size => .84 + .16 * _smooth(.3, .85, p);
}

/// A picture whose opacity follows a value, without an extra layer.
class Art extends StatelessWidget {
  final String asset;
  final double opacity;
  const Art(this.asset, {super.key, this.opacity = 1});
  @override
  Widget build(BuildContext context) => opacity <= .004
      ? const SizedBox.expand()
      : Image.asset(asset,
          fit: BoxFit.fill, gaplessPlayback: true, filterQuality: FilterQuality.medium,
          excludeFromSemantics: true, opacity: AlwaysStoppedAnimation(opacity.clamp(0.0, 1.0).toDouble()));
}

/// Soft contact shadow, so that art stands on the ground.
class GroundShadow extends StatelessWidget {
  final double width;
  final Color color;
  const GroundShadow({super.key, required this.width, this.color = const Color(0x8017123A)});
  @override
  Widget build(BuildContext context) => Container(
        width: width,
        height: width * .34,
        decoration: BoxDecoration(gradient: RadialGradient(colors: [color, color.withValues(alpha: 0)], radius: .5), shape: BoxShape.rectangle),
        transform: Matrix4.identity(),
      );
}

/// The egg itself in any incubation state. [idle] (0..1, looping) gives every planet its own rhythm.
class EggView extends StatelessWidget {
  final Biome biome;
  final double progress, idle, glow;
  const EggView({super.key, required this.biome, required this.progress, this.idle = 0, this.glow = 0});

  @override
  Widget build(BuildContext context) {
    final k = EggLook(progress);
    final wave = sin(idle * 2 * pi);
    // life only shows once the ice is gone
    final alive = 1 - k.ice;
    var angle = 0.0, sx = 1.0, sy = 1.0;
    switch (biome.style) {
      case HatchStyle.crystal: // two quick shivers per cycle
        final f = idle * 2 % 1;
        angle = f < .16 ? sin(f / .16 * 6 * pi) * .022 * alive : 0;
      case HatchStyle.sun: // breathes like warm embers
        sx = 1 + wave * .012 * alive;
        sy = 1 + wave * .022 * alive;
      case HatchStyle.blossom: // rocks slowly
        angle = wave * .035 * alive;
    }
    final ready = progress >= 1;
    if (ready) {
      // one small hop per cycle: "tap me"
      final f = ((idle * 2) % 1) / .32;
      if (f < 1) sy *= 1 + sin(f * 2 * pi) * .05;
    }
    final pulse = .85 + .15 * sin(idle * 4 * pi);
    return Transform.scale(
      scale: k.size,
      alignment: const Alignment(0, .86),
      child: Transform(
        alignment: const Alignment(0, .86),
        transform: Matrix4.identity()
          ..rotateZ(angle)
          ..scaleByDouble(sx, sy, 1, 1),
        child: Stack(fit: StackFit.expand, children: [
          Art(biome.art('0')),
          Art(biome.art('ice'), opacity: k.ice),
          Art(biome.art('light'), opacity: (k.light * pulse + glow).clamp(0.0, 1.0).toDouble()),
          Art(biome.art('crack1'), opacity: k.crack1 * (1 - k.crack2)),
          Art(biome.art('crack2'), opacity: k.crack2),
        ]),
      ),
    );
  }
}

String shortTime(int ms) {
  final s = (ms / 1000).ceil();
  if (s < 60) return tr('{0} s', [s]);
  final m = (s / 60).ceil();
  if (m < 60) return tr('{0} min', [m]);
  return m % 60 == 0 ? tr('{0} h', [m ~/ 60]) : tr('{0} h {1} min', [m ~/ 60, m % 60]);
}

/// Countdown and progress, shown right above an egg on the planet.
/// [expanded] adds the name of the state for a moment after a tap.
class EggProgressPill extends StatelessWidget {
  final double progress;
  final int remainingMs;
  final bool expanded;
  const EggProgressPill({super.key, required this.progress, required this.remainingMs, this.expanded = false});

  @override
  Widget build(BuildContext context) {
    final i = stateFor(progress).index;
    return AnimatedSize(
      duration: OT.change,
      curve: OT.easeOut,
      alignment: Alignment.bottomCenter,
      child: Container(
        padding: const EdgeInsets.fromLTRB(OT.s8, OT.s4, OT.s12, OT.s8 - 1),
        decoration: BoxDecoration(
          color: OT.surface.withValues(alpha: .92),
          borderRadius: BorderRadius.circular(OT.r12),
          border: Border.all(color: OT.border),
        ),
        child: IntrinsicWidth(
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (expanded) Text('${stateName(i)} · ${(progress * 100).floor()}%', textAlign: TextAlign.center, style: OT.caption(stateColors[i])),
            Row(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(stateIcons[i], size: 14, color: stateColors[i]),
              const SizedBox(width: OT.s4),
              Text(shortTime(remainingMs), style: OT.caption().copyWith(fontFeatures: const [FontFeature.tabularFigures()])),
            ]),
            const SizedBox(height: 3),
            EggProgressBar(value: progress, color: stateColors[i]),
          ]),
        ),
      ),
    );
  }
}

class EggProgressBar extends StatelessWidget {
  final double value, height;
  final double? width; // null = as wide as the parent
  final Color color;
  const EggProgressBar({super.key, required this.value, required this.color, this.height = 4, this.width});
  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(OT.rFull),
        child: Container(
          height: height,
          width: width,
          constraints: const BoxConstraints(minWidth: 62),
          color: OT.border,
          alignment: Alignment.centerLeft,
          child: FractionallySizedBox(
              widthFactor: value.clamp(.08, 1.0).toDouble(), child: Container(decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(OT.rFull)))),
        ),
      );
}

/// Replaces the countdown once an egg is ready. It stays for as long as the child needs.
class ReadyIndicator extends StatelessWidget {
  final double idle;
  const ReadyIndicator({super.key, this.idle = 0});
  @override
  Widget build(BuildContext context) => Transform.translate(
        offset: Offset(0, -4 * (.5 + .5 * sin(idle * 4 * pi))),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            padding: const EdgeInsets.fromLTRB(OT.s12, OT.s4 + 2, OT.s16, OT.s4 + 2),
            decoration: BoxDecoration(color: OT.reward, borderRadius: BorderRadius.circular(OT.rFull)),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.touch_app_rounded, size: 18, color: OT.onAccent),
              const SizedBox(width: OT.s4),
              Text(tr('Gotowe!'), style: OT.caption(OT.onAccent).copyWith(fontSize: 14)),
            ]),
          ),
          CustomPaint(size: const Size(14, 7), painter: _Tail()),
        ]),
      );
}

class _Tail extends CustomPainter {
  @override
  void paint(Canvas c, Size s) => c.drawPath(
      Path()
        ..moveTo(0, -1)
        ..lineTo(s.width, -1)
        ..lineTo(s.width / 2, s.height)
        ..close(),
      Paint()..color = OT.reward);
  @override
  bool shouldRepaint(_Tail o) => false;
}
