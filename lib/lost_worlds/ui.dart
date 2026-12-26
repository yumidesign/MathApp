import 'package:flutter/material.dart';

import '../i18n.dart';
import '../profile.dart';
import '../progress.dart' show openShop;
import '../sound.dart';
import '../state.dart';
import 'tokens.dart';
import 'worlds.dart';

/// Shared controls, built after the approved screens: glowing violet pill, round button, outlined
/// tiles, name field, resource pill and the bottom bar.

/// Presses in a little while the finger is down.
class Press extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final String? label;
  final bool selected;
  const Press({super.key, required this.child, required this.onTap, this.label, this.selected = false});
  @override
  State<Press> createState() => _PressState();
}

class _PressState extends State<Press> {
  bool _down = false;
  void _set(bool v) => setState(() => _down = v);
  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        selected: widget.selected,
        label: widget.label,
        excludeSemantics: widget.label != null,
        onTap: widget.onTap,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (_) => _set(true),
          onTapCancel: () => _set(false),
          onTapUp: (_) => _set(false),
          onTap: widget.onTap == null
              ? null
              : () {
                  Sfx.tap();
                  widget.onTap!();
                },
          child: AnimatedScale(scale: _down ? .96 : 1, duration: OT.press, curve: OT.easeOut, child: widget.child),
        ),
      );
}

final _glass = BoxDecoration(
  gradient: OT.button,
  border: Border.all(color: OT.buttonEdge, width: 2),
  borderRadius: BorderRadius.circular(OT.rFull),
  boxShadow: [BoxShadow(color: OT.action.withValues(alpha: .55), blurRadius: 22)],
);

/// The main action of a screen.
class OButton extends StatelessWidget {
  final String text;
  final VoidCallback onTap;
  const OButton(this.text, {super.key, required this.onTap});
  @override
  Widget build(BuildContext context) => Press(
        onTap: onTap,
        label: text,
        child: Container(
          height: OT.cta,
          padding: const EdgeInsets.symmetric(horizontal: OT.s24),
          decoration: _glass,
          child: Center(
            child: FittedBox(
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Text(text, style: OT.label().copyWith(fontSize: 19)),
                const SizedBox(width: OT.s12),
                const Icon(Icons.arrow_forward_rounded, color: OT.text, size: 24),
              ]),
            ),
          ),
        ),
      );
}

/// Round arrow of the story pages.
class ORound extends StatelessWidget {
  final VoidCallback onTap;
  const ORound({super.key, required this.onTap});
  @override
  Widget build(BuildContext context) => Press(
        onTap: onTap,
        label: tr('Dalej'),
        child: Container(width: 64, height: 64, decoration: _glass, child: const Icon(Icons.arrow_forward_rounded, color: OT.text, size: 30)),
      );
}

/// Small round icon button in a header.
class OIcon extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const OIcon(this.icon, this.label, {super.key, required this.onTap});
  @override
  Widget build(BuildContext context) => Press(
        onTap: onTap,
        label: label,
        child: SizedBox.square(
          dimension: OT.target,
          child: Center(
            child: Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(shape: BoxShape.circle, color: OT.elevated, border: Border.all(color: OT.line, width: 1.5)),
              child: Icon(icon, color: OT.text, size: 26),
            ),
          ),
        ),
      );
}

class OTile extends StatelessWidget {
  final IconData icon;
  final String text;
  final VoidCallback onTap;
  const OTile(this.icon, this.text, {super.key, required this.onTap});
  @override
  Widget build(BuildContext context) => Press(
        onTap: onTap,
        label: text,
        child: Container(
          height: 80,
          padding: const EdgeInsets.symmetric(horizontal: 4),
          decoration: BoxDecoration(
            color: OT.surface.withValues(alpha: .86),
            borderRadius: BorderRadius.circular(OT.r20),
            border: Border.all(color: OT.line, width: 1.5),
          ),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(icon, color: OT.text, size: 32),
            const SizedBox(height: OT.s4),
            FittedBox(child: Text(text, style: OT.caption().copyWith(fontSize: 13))),
          ]),
        ),
      );
}

class NameField extends StatelessWidget {
  final TextEditingController controller;
  final VoidCallback onDone;
  const NameField({super.key, required this.controller, required this.onDone});
  @override
  Widget build(BuildContext context) {
    OutlineInputBorder b(Color c, double w) => OutlineInputBorder(borderRadius: BorderRadius.circular(OT.r28), borderSide: BorderSide(color: c, width: w));
    return TextField(
      controller: controller,
      maxLength: 14,
      textAlign: TextAlign.center,
      textCapitalization: TextCapitalization.words,
      style: OT.h2(),
      cursorColor: OT.highlight,
      onSubmitted: (_) => onDone(),
      decoration: InputDecoration(
        counterText: '',
        filled: true,
        fillColor: OT.surface,
        contentPadding: const EdgeInsets.symmetric(vertical: 14),
        suffixIcon: const Padding(padding: EdgeInsets.only(right: OT.s8), child: Icon(Icons.edit_outlined, color: OT.highlight, size: 22)),
        prefixIcon: const SizedBox(width: 48),
        enabledBorder: b(OT.line, 1.5),
        focusedBorder: b(OT.highlight, 2),
      ),
    );
  }
}

class TopBar extends StatelessWidget {
  const TopBar({super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: app, builder: (context, _) => _bar(context));

  Widget _bar(BuildContext context) => Row(children: [
        Press(
          label: tr('Profil'),
          onTap: () => Navigator.of(context).push(softRoute(context, const ProfileScreen())),
          child: Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: OT.buttonEdge, width: 2.5),
              boxShadow: [BoxShadow(color: OT.action.withValues(alpha: .5), blurRadius: 12)],
              image: const DecorationImage(image: AssetImage('assets/lost_worlds/avatar.webp'), fit: BoxFit.cover),
            ),
          ),
        ),
        const SizedBox(width: OT.s8),
        Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          Text(tr('Poziom {0}', [app.rank]), style: OT.caption().copyWith(fontSize: 14)),
          const SizedBox(height: OT.s4),
          Container(
            width: 72,
            height: 10,
            padding: const EdgeInsets.all(1.5),
            decoration: BoxDecoration(color: OT.elevated, borderRadius: BorderRadius.circular(OT.rFull), border: Border.all(color: OT.line)),
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
                widthFactor: app.rankProgress.clamp(.12, 1.0).toDouble(),
                child: Container(decoration: BoxDecoration(color: OT.buttonEdge, borderRadius: BorderRadius.circular(OT.rFull)))),
          ),
        ]),
        const Spacer(),
        const ResourcePill(),
      ]);
}

/// Energy (points) and stars; opens the rewards.
class ResourcePill extends StatelessWidget {
  const ResourcePill({super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: app, builder: (context, _) => Press(
        label: tr('Kosmiczna energia: {0}, gwiazdki: {1}', [app.bal, app.totalStars]),
        onTap: () => openShop(context),
        child: SizedBox(height: OT.target, child: Center(child: Container(
          height: 36,
          padding: const EdgeInsets.symmetric(horizontal: OT.s12),
          decoration: BoxDecoration(color: OT.surface, borderRadius: BorderRadius.circular(OT.rFull), border: Border.all(color: OT.line, width: 1.5)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            _res('bolt', app.bal, tr('Kosmiczna energia')),
            const SizedBox(width: OT.s12),
            _res('star', app.totalStars, tr('Złote gwiazdki')),
          ]),
        ))),
      ));

  Widget _res(String art, int value, String label) => Semantics(
        label: '$label: $value',
        excludeSemantics: true,
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Image.asset('assets/lost_worlds/$art.webp', height: 22),
          const SizedBox(width: OT.s4 + 2),
          Text('$value', style: OT.caption().copyWith(fontSize: 15)),
        ]),
      );
}

class BottomNav extends StatelessWidget {
  final int index;
  final ValueChanged<int> onTap;
  const BottomNav({super.key, required this.index, required this.onTap});
  @override
  Widget build(BuildContext context) {
    final tabs = [
      (Icons.home_outlined, Icons.home_rounded, tr('Dom')),
      (null, null, tr('Wszechświat')),
      (Icons.people_outline_rounded, Icons.people_rounded, tr('Przyjaciele')),
      (Icons.redeem_rounded, Icons.redeem_rounded, tr('Nagrody')),
    ];
    return Container(
      padding: EdgeInsets.fromLTRB(OT.s8, OT.s8, OT.s8, MediaQuery.paddingOf(context).bottom + OT.s8),
      decoration: const BoxDecoration(
          color: OT.surface, border: Border(top: BorderSide(color: OT.line, width: 1.5)), borderRadius: BorderRadius.vertical(top: Radius.circular(OT.r28))),
      child: Row(children: [
        for (final (i, (icon, full, label)) in tabs.indexed)
          Expanded(
            child: Press(
              onTap: () => onTap(i),
              label: label,
              selected: i == index,
              child: SizedBox(
                height: 56,
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  if (icon == null)
                    CustomPaint(size: const Size(34, 30), painter: _RingedPlanet(i == index))
                  else
                    Icon(i == index ? full : icon,
                      size: 30, color: i == index ? OT.highlight : OT.text, shadows: i == index ? const [Shadow(color: OT.action, blurRadius: 18), Shadow(color: OT.highlight, blurRadius: 8)] : null),
                  FittedBox(child: Text(label, style: OT.caption())),
                ]),
              ),
            ),
          ),
      ]),
    );
  }
}

/// The Universe tab icon: a planet with a ring.
class _RingedPlanet extends CustomPainter {
  final bool on;
  const _RingedPlanet(this.on);
  @override
  void paint(Canvas c, Size s) {
    final o = s.center(Offset.zero), r = s.height * .32;
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..color = on ? OT.highlight : OT.text;
    if (on) {
      c.drawCircle(o, r * 1.3, Paint()..color = OT.action..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8));
      c.drawCircle(o, r, Paint()..color = OT.highlight);
    } else {
      c.drawCircle(o, r, line);
    }
    c.save();
    c.translate(o.dx, o.dy);
    c.rotate(-.35);
    // the far side of the ring is hidden behind the planet
    final ring = Rect.fromCenter(center: Offset.zero, width: s.width * .96, height: s.height * .36);
    if (on) c.drawArc(ring, -.55, 4.24, false, Paint()..style = PaintingStyle.stroke..strokeWidth = 5..color = OT.surface);
    c.drawArc(ring, -.55, 4.24, false, line);
    c.restore();
  }

  @override
  bool shouldRepaint(_RingedPlanet o) => o.on != on;
}

/// An honest note for the parts of the prototype that are not built yet.
void soon(BuildContext context, String what) => hint(context, tr('„{0}” powstanie w następnym kroku.', [what]));

void hint(BuildContext context, String text) => ScaffoldMessenger.maybeOf(context)
  ?..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(
    backgroundColor: OT.elevated,
    behavior: SnackBarBehavior.floating,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(OT.r20), side: const BorderSide(color: OT.line)),
    margin: const EdgeInsets.fromLTRB(OT.s16, 0, OT.s16, OT.s12),
    duration: const Duration(seconds: 2),
    content: Text(text, style: OT.body()),
  ));

/// Screens grow softly out of the one below.
Route<T> softRoute<T>(BuildContext context, Widget screen) => PageRouteBuilder<T>(
      transitionDuration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : OT.sheet,
      reverseTransitionDuration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : OT.change,
      pageBuilder: (_, __, ___) => screen,
      transitionsBuilder: (_, a, __, child) {
        final c = CurvedAnimation(parent: a, curve: OT.easeOut);
        return FadeTransition(opacity: c, child: ScaleTransition(scale: Tween(begin: .96, end: 1.0).animate(c), child: child));
      },
    );

/// Outlined card.
class OCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  const OCard({super.key, required this.child, this.padding = const EdgeInsets.all(OT.s12)});
  @override
  Widget build(BuildContext context) => Container(
        padding: padding,
        decoration: BoxDecoration(color: OT.surface.withValues(alpha: .92), borderRadius: BorderRadius.circular(OT.r20), border: Border.all(color: OT.line, width: 1.5)),
        child: child,
      );
}

/// Progress in the main style.
class OBar extends StatelessWidget {
  final double value, height;
  const OBar(this.value, {super.key, this.height = 14});
  @override
  Widget build(BuildContext context) => Container(
        height: height,
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(color: OT.space, borderRadius: BorderRadius.circular(OT.rFull), border: Border.all(color: OT.line)),
        alignment: Alignment.centerLeft,
        child: value <= 0
            ? null
            : FractionallySizedBox(
                widthFactor: value.clamp(.08, 1.0).toDouble(),
                child: Container(decoration: BoxDecoration(gradient: OT.button, borderRadius: BorderRadius.circular(OT.rFull)))),
      );
}

/// The app's words next to Orion: a light bubble, as in the approved screens.
class Bubble extends StatelessWidget {
  final String title, text;
  const Bubble(this.title, this.text, {super.key});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: OT.s16, vertical: OT.s8 + 2),
        decoration: const BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFF3E9FF), Color(0xFFDCC8FB)]),
          borderRadius: BorderRadius.only(topLeft: Radius.circular(18), topRight: Radius.circular(18), bottomRight: Radius.circular(18), bottomLeft: Radius.circular(4)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          Text(title, style: OT.label(OT.onAccent).copyWith(fontSize: 15, height: 1.25)),
          Text(text, style: OT.body(OT.onAccent).copyWith(fontSize: 14, height: 1.25)),
        ]),
      );
}

/// The night sky behind every screen.
class Sky extends StatelessWidget {
  const Sky({super.key});
  @override
  Widget build(BuildContext context) => Image.asset(skyArt, fit: BoxFit.cover, excludeFromSemantics: true);
}

/// A picture made for a phone. On wide screens it stays phone-sized and melts into the sky.
/// [build] gets the picture's own rectangle, to place things on top of it.
class Plate extends StatelessWidget {
  final String art;
  final double aspect; // height / width
  final Alignment alignment;
  final List<Widget> Function(Rect r)? build_;
  const Plate(this.art, {super.key, required this.aspect, this.alignment = Alignment.topCenter, List<Widget> Function(Rect r)? on}) : build_ = on;
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        final wide = box.maxWidth / box.maxHeight > .62;
        final w = wide ? box.maxHeight / aspect : [box.maxWidth, box.maxHeight / aspect].reduce((a, b) => a > b ? a : b);
        final r = alignment.inscribe(Size(w, w * aspect), Offset.zero & box.biggest);
        Widget pic = Image.asset(art, fit: BoxFit.fill, gaplessPlayback: true, excludeFromSemantics: true, filterQuality: FilterQuality.medium);
        if (wide) {
          pic = ShaderMask(
              blendMode: BlendMode.dstIn,
              shaderCallback: (b) => const LinearGradient(colors: [Colors.transparent, Colors.white, Colors.white, Colors.transparent], stops: [0, .1, .9, 1]).createShader(b),
              child: pic);
        }
        return Stack(clipBehavior: Clip.none, children: [Positioned.fromRect(rect: r, child: pic), ...?build_?.call(r)]);
      });
}

/// Places [child] by its bottom centre at a point given as a fraction of the picture.
Widget standing(Rect r, Offset at, double width, double aspect, Widget child) {
  final w = r.width * width, h = w * aspect;
  return Positioned(left: r.left + at.dx * r.width - w / 2, top: r.top + at.dy * r.height - h, width: w, height: h, child: child);
}
