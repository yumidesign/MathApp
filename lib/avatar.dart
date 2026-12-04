import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'state.dart';

/// Everything that changes how the blocky character looks.
class Look {
  final String head; // hair, beanie, cat, detective, headphones, crown, helmet
  final Color shirt;
  final bool star;
  final bool glasses, wings, pet;
  final Color hair;
  final Color skin;
  const Look({
    this.head = 'hair',
    this.shirt = const Color(0xFF2AA7F5),
    this.star = false,
    this.glasses = false,
    this.wings = false,
    this.pet = false,
    this.hair = const Color(0xFF6B3E26),
    this.skin = const Color(0xFFF6C9A0),
  });
}

const skinTones = [Color(0xFFF6C9A0), Color(0xFFE8B48A), Color(0xFFC68B5E), Color(0xFF8D5A3B)];
const hairColors = [
  Color(0xFF6B3E26),
  Color(0xFF2B2B2B),
  Color(0xFFF2C14E),
  Color(0xFFD9692B),
  Color(0xFFFF7AB6),
  Color(0xFF8E6CFF),
];

class ShopItem {
  final String id, slot, name, emoji;
  final int price;
  const ShopItem(this.id, this.slot, this.name, this.emoji, this.price);
}

const shopSlots = [('me', 'Ja'), ('head', 'Głowa'), ('shirt', 'Ubranie'), ('extra', 'Dodatki'), ('bg', 'Tło')];

const shopItems = [
  ShopItem('hair', 'head', 'Fryzura', '💇', 0),
  ShopItem('beanie', 'head', 'Czapka', '🧢', 25),
  ShopItem('cat', 'head', 'Kocie uszy', '🐱', 40),
  ShopItem('helmet', 'head', 'Kask', '⛑️', 50),
  ShopItem('detective', 'head', 'Detektyw', '🕵️', 60),
  ShopItem('headphones', 'head', 'Słuchawki', '🎧', 80),
  ShopItem('crown', 'head', 'Korona', '👑', 120),
  ShopItem('blue', 'shirt', 'Niebieska', '🟦', 0),
  ShopItem('red', 'shirt', 'Czerwona', '🟥', 15),
  ShopItem('green', 'shirt', 'Zielona', '🟩', 15),
  ShopItem('brown', 'shirt', 'Brązowa', '🟫', 20),
  ShopItem('star', 'shirt', 'Z gwiazdą', '⭐', 45),
  ShopItem('gold', 'shirt', 'Złota', '🟨', 90),
  ShopItem('none', 'extra', 'Nic', '➖', 0),
  ShopItem('glasses', 'extra', 'Okulary', '👓', 30),
  ShopItem('pet', 'extra', 'Kotek', '🐈', 70),
  ShopItem('wings', 'extra', 'Skrzydła', '🪽', 150),
  ShopItem('sky', 'bg', 'Dzień', '🌤️', 0),
  ShopItem('sunset', 'bg', 'Zachód słońca', '🌅', 35),
  ShopItem('night', 'bg', 'Noc', '🌙', 35),
  ShopItem('candy', 'bg', 'Cukierkowe', '🍭', 60),
];

const shirtColors = {
  'blue': Color(0xFF2AA7F5),
  'red': Color(0xFFFF5A3C),
  'green': Color(0xFF34C759),
  'brown': Color(0xFFA9744F),
  'star': Color(0xFF7C5CFF),
  'gold': Color(0xFFFFB800),
};

const bgGradients = {
  'sky': [Color(0xFF5CC8FF), Color(0xFFB8E8FF)],
  'sunset': [Color(0xFFFF7A59), Color(0xFFFFC371)],
  'night': [Color(0xFF0B1636), Color(0xFF3B2A8A)],
  'candy': [Color(0xFFFF9ED2), Color(0xFFB9F0FF)],
};

int _idx(String? s, int len) => ((int.tryParse(s ?? '0') ?? 0).clamp(0, len - 1)).toInt();

Look lookFromWear(Map<String, String> w) => Look(
      head: w['head'] ?? 'hair',
      shirt: shirtColors[w['shirt']] ?? shirtColors['blue']!,
      star: w['shirt'] == 'star',
      glasses: w['extra'] == 'glasses',
      wings: w['extra'] == 'wings',
      pet: w['extra'] == 'pet',
      skin: skinTones[_idx(w['skin'], skinTones.length)],
      hair: hairColors[_idx(w['hairc'], hairColors.length)],
    );

Look get myLook => lookFromWear(app.wear);

// ---------------------------------------------------------------------------
// Avatar
// ---------------------------------------------------------------------------

/// Static avatar (used for suspects and small previews).
class Avatar extends StatelessWidget {
  final Look look;
  final double height;
  const Avatar(this.look, {super.key, this.height = 150});
  @override
  Widget build(BuildContext context) {
    final w = height * (look.pet ? 150 : 100) / 152;
    return CustomPaint(size: Size(w, height), painter: AvatarPainter(look));
  }
}

/// Avatar that breathes (bobs) and blinks.
class AnimatedAvatar extends StatefulWidget {
  final Look look;
  final double height;
  const AnimatedAvatar(this.look, {super.key, this.height = 150});
  @override
  State<AnimatedAvatar> createState() => _AnimatedAvatarState();
}

class _AnimatedAvatarState extends State<AnimatedAvatar> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 3200))
    ..repeat();
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final w = widget.height * (widget.look.pet ? 150 : 100) / 152;
    return AnimatedBuilder(
      animation: _c,
      builder: (_, __) {
        final t = _c.value;
        final blink = (t > .46 && t < .5) || (t > .53 && t < .56);
        return CustomPaint(
          size: Size(w, widget.height),
          painter: AvatarPainter(widget.look, bob: math.sin(t * 2 * math.pi) * 2.2, blink: blink),
        );
      },
    );
  }
}

Color _shade(Color c, double f) => Color.fromARGB(
      255,
      (c.r * 255 * f).round().clamp(0, 255),
      (c.g * 255 * f).round().clamp(0, 255),
      (c.b * 255 * f).round().clamp(0, 255),
    );

class AvatarPainter extends CustomPainter {
  final Look l;
  final double bob;
  final bool blink;
  AvatarPainter(this.l, {this.bob = 0, this.blink = false});

  static const _ink = Color(0xFF10243A);
  static final _outline = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.6
    ..color = const Color(0x4010243A);

  /// A block with a toon "3D" look: lit top, shaded side, soft outline.
  void _b(Canvas c, double x, double y, double w, double h, double r, Color col) {
    final rr = RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, h), Radius.circular(r));
    c.drawRRect(rr, Paint()..color = col);
    c.save();
    c.clipRRect(rr);
    c.drawRect(Rect.fromLTWH(x, y, w, h * .3), Paint()..color = Colors.white.withValues(alpha: .22));
    c.drawRect(Rect.fromLTWH(x + w * .74, y, w * .26, h), Paint()..color = Colors.black.withValues(alpha: .11));
    c.drawRect(Rect.fromLTWH(x, y + h * .86, w, h * .14), Paint()..color = Colors.black.withValues(alpha: .08));
    c.restore();
    c.drawRRect(rr, _outline);
  }

  /// Flat detail (eyes, mouth…).
  void _f(Canvas c, double x, double y, double w, double h, double r, Color col) =>
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, h), Radius.circular(r)), Paint()..color = col);

  @override
  void paint(Canvas c, Size s) {
    c.scale(s.height / 152);
    // ground shadow (does not bob)
    c.drawOval(Rect.fromCenter(center: const Offset(50, 150), width: 70, height: 8),
        Paint()..color = Colors.black.withValues(alpha: .18));
    if (l.pet) _pet(c);
    c.translate(0, bob);
    const y0 = 12.0;
    final shirtD = _shade(l.shirt, .82);
    const pants = Color(0xFF3B4A6B);
    if (l.wings) {
      final wp = Paint()..color = const Color(0xFFDDF1FF);
      for (final dx in [-1.0, 1.0]) {
        final path = Path()
          ..moveTo(50 + dx * 18, y0 + 66)
          ..quadraticBezierTo(50 + dx * 62, y0 + 40, 50 + dx * 48, y0 + 104)
          ..quadraticBezierTo(50 + dx * 34, y0 + 96, 50 + dx * 20, y0 + 92)
          ..close();
        c.drawPath(path, wp);
        c.drawPath(path, _outline);
      }
    }
    _b(c, 30, y0 + 98, 18, 32, 5, pants);
    _b(c, 52, y0 + 98, 18, 32, 5, pants);
    _b(c, 28, y0 + 126, 22, 11, 4, const Color(0xFF22313F));
    _b(c, 50, y0 + 126, 22, 11, 4, const Color(0xFF22313F));
    _b(c, 13, y0 + 60, 15, 34, 6, shirtD);
    _b(c, 72, y0 + 60, 15, 34, 6, shirtD);
    _b(c, 14, y0 + 89, 13, 10, 4, l.skin);
    _b(c, 73, y0 + 89, 13, 10, 4, l.skin);
    _b(c, 27, y0 + 57, 46, 44, 9, l.shirt);
    _f(c, 30, y0 + 94, 40, 5, 2, Colors.black.withValues(alpha: .12)); // belt line
    if (l.star) {
      final p = Path();
      for (var i = 0; i < 10; i++) {
        final r = i.isEven ? 10.0 : 4.2;
        final a = -math.pi / 2 + i * math.pi / 5;
        final o = Offset(50 + r * math.cos(a), y0 + 78 + r * math.sin(a));
        i == 0 ? p.moveTo(o.dx, o.dy) : p.lineTo(o.dx, o.dy);
      }
      p.close();
      c.drawPath(p, Paint()..color = const Color(0xFFFFC928));
      c.drawPath(p, _outline);
    }
    // neck shadow + head
    _f(c, 38, y0 + 52, 24, 8, 3, _shade(l.skin, .8));
    _b(c, 24, y0 + 9, 52, 48, 13, l.skin);
    // face
    final eh = blink ? 2.0 : 12.0, ey = blink ? y0 + 32 : y0 + 26;
    _f(c, 36, ey, 10, eh, 3, _ink);
    _f(c, 54, ey, 10, eh, 3, _ink);
    if (!blink) {
      _f(c, 39, y0 + 28, 4, 4, 2, Colors.white);
      _f(c, 57, y0 + 28, 4, 4, 2, Colors.white);
    }
    final mouth = Path()
      ..moveTo(42, y0 + 44)
      ..quadraticBezierTo(50, y0 + 51, 58, y0 + 44);
    c.drawPath(
        mouth,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round
          ..color = const Color(0xFFB8341F));
    _f(c, 29, y0 + 38, 8, 5, 3, const Color(0x66FF6F61));
    _f(c, 63, y0 + 38, 8, 5, 3, const Color(0x66FF6F61));
    _hat(c, y0);
    if (l.glasses) {
      final frame = Paint()
        ..color = _ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2;
      for (final x in [33.0, 51.0]) {
        final rr = RRect.fromRectAndRadius(Rect.fromLTWH(x, y0 + 24, 16, 15), const Radius.circular(4));
        c.drawRRect(rr, Paint()..color = Colors.white.withValues(alpha: .3));
        c.drawRRect(rr, frame);
      }
      c.drawLine(const Offset(49, y0 + 30), const Offset(51, y0 + 30), frame);
    }
  }

  void _hat(Canvas c, double y0) {
    switch (l.head) {
      case 'crown':
        _b(c, 22, y0 + 5, 56, 13, 7, l.hair);
        final crown = Path()
          ..moveTo(28, y0 + 8)
          ..lineTo(28, y0 - 10)
          ..lineTo(39, y0)
          ..lineTo(50, y0 - 14)
          ..lineTo(61, y0)
          ..lineTo(72, y0 - 10)
          ..lineTo(72, y0 + 8)
          ..close();
        c.drawPath(crown, Paint()..color = const Color(0xFFFFC928));
        c.drawPath(crown, _outline);
        _f(c, 46, y0 - 3, 8, 8, 4, const Color(0xFFFF5A3C));
        _f(c, 31, y0 + 1, 5, 5, 3, const Color(0xFF7C5CFF));
        _f(c, 64, y0 + 1, 5, 5, 3, const Color(0xFF34C759));
      case 'cat':
        _b(c, 22, y0 + 4, 56, 14, 7, l.hair);
        for (final x in [24.0, 58.0]) {
          final ear = Path()
            ..moveTo(x, y0 + 8)
            ..lineTo(x + 3, y0 - 10)
            ..lineTo(x + 18, y0 + 4)
            ..close();
          c.drawPath(ear, Paint()..color = l.hair);
          c.drawPath(ear, _outline);
          final inner = Path()
            ..moveTo(x + 4, y0 + 5)
            ..lineTo(x + 5.5, y0 - 4)
            ..lineTo(x + 13, y0 + 3)
            ..close();
          c.drawPath(inner, Paint()..color = const Color(0xFFFFD1E6));
        }
      case 'detective':
        _b(c, 18, y0 + 6, 64, 10, 5, const Color(0xFF8B5E3C));
        _b(c, 27, y0 - 6, 46, 16, 7, const Color(0xFFA9744F));
        _f(c, 27, y0 + 4, 46, 4, 1, const Color(0xFF5E3B22));
      case 'beanie':
        _b(c, 22, y0 + 1, 56, 18, 9, const Color(0xFFFF5A3C));
        _f(c, 22, y0 + 13, 56, 7, 3, const Color(0xFFB8341F));
        c.drawCircle(Offset(50, y0 - 3), 6, Paint()..color = Colors.white);
        c.drawCircle(Offset(50, y0 - 3), 6, _outline);
      case 'helmet':
        _b(c, 20, y0 + 1, 60, 22, 11, Colors.white);
        _f(c, 45, y0 + 4, 10, 13, 2, const Color(0xFFFF5A3C));
        _f(c, 40, y0 + 7.5, 20, 6, 2, const Color(0xFFFF5A3C));
      case 'headphones':
        _b(c, 22, y0 + 5, 56, 16, 8, l.hair);
        final band = Path()
          ..moveTo(20, y0 + 26)
          ..quadraticBezierTo(50, y0 - 18, 80, y0 + 26);
        c.drawPath(
            band,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 6
              ..color = const Color(0xFF10243A));
        _b(c, 14, y0 + 22, 14, 22, 6, const Color(0xFF7C5CFF));
        _b(c, 72, y0 + 22, 14, 22, 6, const Color(0xFF7C5CFF));
      default:
        _b(c, 22, y0 + 4, 56, 17, 9, l.hair);
        _b(c, 22, y0 + 12, 11, 24, 5, l.hair);
        _b(c, 67, y0 + 12, 11, 24, 5, l.hair);
        _f(c, 40, y0 + 14, 18, 7, 3, l.hair); // fringe
    }
  }

  void _pet(Canvas c) {
    const o = Color(0xFFFFA94D);
    const y0 = 12.0;
    _b(c, 104, y0 + 112, 30, 26, 8, o);
    _b(c, 107, y0 + 90, 28, 25, 8, o);
    for (final x in [108.0, 124.0]) {
      final ear = Path()
        ..moveTo(x, y0 + 94)
        ..lineTo(x + 2, y0 + 82)
        ..lineTo(x + 11, y0 + 92)
        ..close();
      c.drawPath(ear, Paint()..color = o);
    }
    _f(c, 114, y0 + 99, 4, 6, 2, _ink);
    _f(c, 124, y0 + 99, 4, 6, 2, _ink);
    _f(c, 119, y0 + 106, 4, 3, 1.5, const Color(0xFFFF7AB6));
    final tail = Path()
      ..moveTo(132, y0 + 132)
      ..quadraticBezierTo(150, y0 + 128, 144, y0 + 110);
    c.drawPath(
        tail,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6
          ..strokeCap = StrokeCap.round
          ..color = o);
  }

  @override
  bool shouldRepaint(covariant AvatarPainter old) => old.l != l || old.bob != bob || old.blink != blink;
}

// ---------------------------------------------------------------------------
// Stage: animated blocky world behind the avatar
// ---------------------------------------------------------------------------

class AvatarStage extends StatefulWidget {
  final Look look;
  final String bg;
  final double height;
  final Widget? overlay;
  const AvatarStage({super.key, required this.look, required this.bg, this.height = 230, this.overlay});
  @override
  State<AvatarStage> createState() => _AvatarStageState();
}

class _AvatarStageState extends State<AvatarStage> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 40))..repeat();
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: SizedBox(
        height: widget.height,
        child: Stack(children: [
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _c,
              builder: (_, __) => CustomPaint(painter: _StagePainter(widget.bg, _c.value)),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 30,
            child: Center(child: AnimatedAvatar(widget.look, height: widget.height * .68)),
          ),
          if (widget.overlay != null) Positioned.fill(child: widget.overlay!),
        ]),
      ),
    );
  }
}

class _StagePainter extends CustomPainter {
  final String bg;
  final double t;
  _StagePainter(this.bg, this.t);

  @override
  void paint(Canvas c, Size s) {
    final g = bgGradients[bg] ?? bgGradients['sky']!;
    final night = bg == 'night';
    c.drawRect(
        Offset.zero & s,
        Paint()
          ..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: g)
              .createShader(Offset.zero & s));
    // sun or moon + stars
    final sunC = Offset(s.width - 56, 64);
    if (night) {
      final rnd = math.Random(7);
      for (var i = 0; i < 26; i++) {
        final tw = .4 + .6 * (0.5 + 0.5 * math.sin((t * 40 + i) * 1.3));
        c.drawRect(Rect.fromLTWH(rnd.nextDouble() * s.width, rnd.nextDouble() * s.height * .6, 3, 3),
            Paint()..color = Colors.white.withValues(alpha: tw));
      }
      c.drawCircle(sunC, 22, Paint()..color = const Color(0xFFFFF4C2));
      c.drawCircle(sunC + const Offset(9, -6), 18, Paint()..color = g.first);
    } else {
      c.drawCircle(sunC, 40, Paint()..color = Colors.white.withValues(alpha: .25));
      final sun = RRect.fromRectAndRadius(Rect.fromCenter(center: sunC, width: 44, height: 44), const Radius.circular(10));
      c.drawRRect(sun, Paint()..color = const Color(0xFFFFE066));
      c.drawRRect(sun.deflate(8), Paint()..color = const Color(0xFFFFF3A6));
    }
    // drifting blocky clouds
    for (var i = 0; i < 3; i++) {
      final speed = [1.0, .6, .8][i];
      final w = s.width + 160;
      final x = ((t * speed * w * 2 + i * w / 3) % w) - 120;
      final y = 26.0 + i * 34;
      final p = Paint()..color = Colors.white.withValues(alpha: night ? .18 : .9);
      for (final (dx, dy, bw, bh) in [(0.0, 10.0, 70.0, 22.0), (14.0, 0.0, 34.0, 20.0), (40.0, 4.0, 26.0, 18.0)]) {
        c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x + dx, y + dy, bw, bh), const Radius.circular(8)), p);
      }
    }
    // hills
    final hill = Paint()..color = const Color(0xFF3FA34D).withValues(alpha: night ? .5 : .55);
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(-20, s.height - 90, 150, 80), const Radius.circular(30)), hill);
    c.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(s.width - 140, s.height - 100, 170, 90), const Radius.circular(34)), hill);
    // trees
    _tree(c, 34, s.height - 44, night);
    _tree(c, s.width - 40, s.height - 44, night, small: true);
    // ground: grass blocks + dirt
    const bs = 22.0;
    final cols = (s.width / bs).ceil();
    for (var i = 0; i < cols; i++) {
      final x = i * bs;
      c.drawRect(Rect.fromLTWH(x, s.height - 44, bs, 14),
          Paint()..color = i.isEven ? const Color(0xFF59C761) : const Color(0xFF4AB554));
      c.drawRect(Rect.fromLTWH(x, s.height - 30, bs, 30),
          Paint()..color = i.isEven ? const Color(0xFF9C6B43) : const Color(0xFF8B5E3C));
      c.drawRect(Rect.fromLTWH(x + 4, s.height - 22, 5, 5), Paint()..color = const Color(0xFF6E472A));
    }
    c.drawRect(Rect.fromLTWH(0, s.height - 44, s.width, 3), Paint()..color = Colors.white.withValues(alpha: .25));
  }

  void _tree(Canvas c, double x, double ground, bool night, {bool small = false}) {
    final k = small ? .75 : 1.0;
    c.drawRect(Rect.fromLTWH(x - 6 * k, ground - 40 * k, 12 * k, 40 * k), Paint()..color = const Color(0xFF7A4E2D));
    final leaf = Paint()..color = night ? const Color(0xFF2E7D3A) : const Color(0xFF3DBB4F);
    final leaf2 = Paint()..color = night ? const Color(0xFF256B31) : const Color(0xFF34A845);
    c.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(x - 24 * k, ground - 76 * k, 48 * k, 40 * k), Radius.circular(8 * k)), leaf);
    c.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(x - 14 * k, ground - 94 * k, 28 * k, 24 * k), Radius.circular(6 * k)), leaf2);
  }

  @override
  bool shouldRepaint(covariant _StagePainter old) => old.t != t || old.bg != bg;
}

// ---------------------------------------------------------------------------
// Confetti
// ---------------------------------------------------------------------------

class ConfettiBurst extends StatefulWidget {
  final int count;
  const ConfettiBurst({super.key, this.count = 36});
  @override
  State<ConfettiBurst> createState() => _ConfettiBurstState();
}

class _ConfettiBurstState extends State<ConfettiBurst> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1300))
    ..forward();
  late final List<List<double>> _p = _make();

  List<List<double>> _make() {
    final r = math.Random();
    return List.generate(
        widget.count, (_) => [r.nextDouble() * 2 - 1, -(r.nextDouble() * 1.2 + .6), r.nextDouble(), r.nextDouble()]);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: AnimatedBuilder(
          animation: _c,
          builder: (_, __) => CustomPaint(size: Size.infinite, painter: _ConfettiPainter(_p, _c.value)),
        ),
      );
}

class _ConfettiPainter extends CustomPainter {
  final List<List<double>> p;
  final double t;
  _ConfettiPainter(this.p, this.t);
  static const _cols = [
    Color(0xFFFF5A3C),
    Color(0xFFFFC928),
    Color(0xFF2AA7F5),
    Color(0xFF34C759),
    Color(0xFF7C5CFF),
    Color(0xFFFF7AB6)
  ];
  @override
  void paint(Canvas c, Size s) {
    if (t >= 1) return;
    final o = Offset(s.width / 2, s.height * .45);
    for (var i = 0; i < p.length; i++) {
      final q = p[i];
      final x = o.dx + q[0] * 260 * t;
      final y = o.dy + q[1] * 420 * t + 620 * t * t;
      c.save();
      c.translate(x, y);
      c.rotate(q[2] * 6 + t * 8);
      c.drawRect(const Rect.fromLTWH(-5, -3, 10, 6),
          Paint()..color = _cols[i % _cols.length].withValues(alpha: (1 - t).clamp(0.0, 1.0).toDouble()));
      c.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter old) => old.t != t;
}

// ---------------------------------------------------------------------------
// Treasure chest
// ---------------------------------------------------------------------------

class ChestArt extends StatelessWidget {
  final double open; // 0 closed … 1 open
  final double size;
  const ChestArt({super.key, this.open = 0, this.size = 120});
  @override
  Widget build(BuildContext context) => CustomPaint(size: Size(size, size), painter: _ChestPainter(open));
}

class _ChestPainter extends CustomPainter {
  final double open;
  _ChestPainter(this.open);
  @override
  void paint(Canvas c, Size s) {
    c.scale(s.width / 120);
    const wood = Color(0xFF9C6B43), woodD = Color(0xFF7A4E2D), gold = Color(0xFFFFC928), goldD = Color(0xFFE09A00);
    c.drawOval(Rect.fromCenter(center: const Offset(60, 112), width: 100, height: 10), Paint()..color = Colors.black26);
    if (open > 0) {
      c.drawCircle(
          const Offset(60, 52), 30 + 26 * open, Paint()..color = const Color(0xFFFFF3A6).withValues(alpha: .55 * open));
      for (final (x, col) in [(44.0, const Color(0xFF7C5CFF)), (60.0, gold), (76.0, const Color(0xFF2AA7F5))]) {
        c.drawRRect(
            RRect.fromRectAndRadius(
                Rect.fromCenter(center: Offset(x, 58 - 22 * open), width: 12, height: 12), const Radius.circular(3)),
            Paint()..color = col);
      }
    }
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(14, 56, 92, 52), const Radius.circular(8)), Paint()..color = wood);
    for (final y in [70.0, 86.0]) {
      c.drawRect(Rect.fromLTWH(18, y, 84, 3), Paint()..color = woodD);
    }
    c.drawRect(const Rect.fromLTWH(14, 56, 92, 8), Paint()..color = goldD);
    for (final x in [22.0, 90.0]) {
      c.drawRect(Rect.fromLTWH(x, 56, 8, 52), Paint()..color = gold);
    }
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(52, 62, 16, 18), const Radius.circular(4)), Paint()..color = gold);
    c.drawRect(const Rect.fromLTWH(58, 68, 4, 7), Paint()..color = woodD);
    c.save();
    c.translate(60, 56);
    c.translate(0, -18 * open);
    c.rotate(-0.5 * open);
    final lid = RRect.fromRectAndCorners(const Rect.fromLTWH(-48, -26, 96, 28),
        topLeft: const Radius.circular(22), topRight: const Radius.circular(22));
    c.drawRRect(lid, Paint()..color = wood);
    c.drawRect(const Rect.fromLTWH(-38, -26, 8, 28), Paint()..color = gold);
    c.drawRect(const Rect.fromLTWH(30, -26, 8, 28), Paint()..color = gold);
    c.drawRect(const Rect.fromLTWH(-48, -4, 96, 6), Paint()..color = goldD);
    c.restore();
  }

  @override
  bool shouldRepaint(covariant _ChestPainter old) => old.open != open;
}
