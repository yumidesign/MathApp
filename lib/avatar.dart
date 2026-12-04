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
  const Look({
    this.head = 'hair',
    this.shirt = const Color(0xFF2AA7F5),
    this.star = false,
    this.glasses = false,
    this.wings = false,
    this.pet = false,
    this.hair = const Color(0xFF6B3E26),
  });
}

class ShopItem {
  final String id, slot, name, emoji;
  final int price;
  const ShopItem(this.id, this.slot, this.name, this.emoji, this.price);
}

const shopSlots = [('head', 'Głowa'), ('shirt', 'Ubranie'), ('extra', 'Dodatki'), ('bg', 'Tło')];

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
  ShopItem('sky', 'bg', 'Niebo', '🌤️', 0),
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
  'sky': [Color(0xFF2AA7F5), Color(0xFF7C5CFF)],
  'sunset': [Color(0xFFFF8A5C), Color(0xFFFF5A9E)],
  'night': [Color(0xFF0B1636), Color(0xFF3B2A8A)],
  'candy': [Color(0xFFFF9ED2), Color(0xFF9EE7FF)],
};

Look lookFromWear(Map<String, String> w) => Look(
      head: w['head'] ?? 'hair',
      shirt: shirtColors[w['shirt']] ?? shirtColors['blue']!,
      star: w['shirt'] == 'star',
      glasses: w['extra'] == 'glasses',
      wings: w['extra'] == 'wings',
      pet: w['extra'] == 'pet',
    );

Look get myLook => lookFromWear(app.wear);

class Avatar extends StatelessWidget {
  final Look look;
  final double height;
  const Avatar(this.look, {super.key, this.height = 150});
  @override
  Widget build(BuildContext context) {
    final w = height * (look.pet ? 150 : 100) / 152;
    return CustomPaint(size: Size(w, height), painter: _AvatarPainter(look));
  }
}

Color _darker(Color c, [double f = .82]) => Color.fromARGB(
    255, (c.r * 255 * f).round().clamp(0, 255), (c.g * 255 * f).round().clamp(0, 255), (c.b * 255 * f).round().clamp(0, 255));

class _AvatarPainter extends CustomPainter {
  final Look l;
  _AvatarPainter(this.l);

  void _r(Canvas c, double x, double y, double w, double h, double r, Color col) =>
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, h), Radius.circular(r)), Paint()..color = col);

  @override
  void paint(Canvas c, Size s) {
    final unit = s.height / 152;
    c.scale(unit);
    const skin = Color(0xFFF6C9A0);
    const pants = Color(0xFF3B4A6B);
    const ink = Color(0xFF10243A);
    final shirtD = _darker(l.shirt);
    const y0 = 12.0;
    if (l.wings) {
      _r(c, 2, y0 + 58, 24, 40, 12, const Color(0xFFBFE3FF));
      _r(c, 74, y0 + 58, 24, 40, 12, const Color(0xFFBFE3FF));
    }
    _r(c, 30, y0 + 98, 18, 34, 5, pants);
    _r(c, 52, y0 + 98, 18, 34, 5, pants);
    _r(c, 28, y0 + 128, 22, 10, 4, const Color(0xFF22313F));
    _r(c, 50, y0 + 128, 22, 10, 4, const Color(0xFF22313F));
    _r(c, 14, y0 + 60, 14, 34, 6, shirtD);
    _r(c, 72, y0 + 60, 14, 34, 6, shirtD);
    _r(c, 15, y0 + 90, 12, 9, 4, skin);
    _r(c, 73, y0 + 90, 12, 9, 4, skin);
    _r(c, 28, y0 + 58, 44, 42, 8, l.shirt);
    if (l.star) {
      final p = Path();
      for (var i = 0; i < 10; i++) {
        final r = i.isEven ? 9.0 : 4.0;
        final a = -1.5708 + i * 0.6283;
        final o = Offset(50 + r * math.cos(a), y0 + 79 + r * math.sin(a));
        i == 0 ? p.moveTo(o.dx, o.dy) : p.lineTo(o.dx, o.dy);
      }
      c.drawPath(p..close(), Paint()..color = const Color(0xFFFFC928));
    }
    // head
    _r(c, 25, y0 + 10, 50, 46, 12, skin);
    _r(c, 37, y0 + 27, 9, 11, 3, ink);
    _r(c, 54, y0 + 27, 9, 11, 3, ink);
    _r(c, 40, y0 + 28, 3, 3, 1, Colors.white);
    _r(c, 57, y0 + 28, 3, 3, 1, Colors.white);
    _r(c, 43, y0 + 44, 14, 4, 2, const Color(0xFFB8341F));
    _r(c, 30, y0 + 38, 7, 4, 2, const Color(0xFFFF9C8A));
    _r(c, 63, y0 + 38, 7, 4, 2, const Color(0xFFFF9C8A));
    switch (l.head) {
      case 'crown':
        _r(c, 23, y0 + 6, 54, 12, 6, l.hair);
        _r(c, 28, y0 - 6, 44, 14, 3, const Color(0xFFFFC928));
        for (final x in [30.0, 46.0, 62.0]) {
          _r(c, x, y0 - 12, 8, 10, 2, const Color(0xFFFFC928));
        }
        _r(c, 46, y0 - 2, 8, 6, 2, const Color(0xFFFF5A3C));
      case 'cat':
        _r(c, 24, y0 + 4, 52, 12, 6, const Color(0xFFFF7AB6));
        _r(c, 26, y0 - 6, 14, 14, 3, const Color(0xFFFF7AB6));
        _r(c, 60, y0 - 6, 14, 14, 3, const Color(0xFFFF7AB6));
        _r(c, 29, y0 - 2, 8, 8, 2, const Color(0xFFFFD1E6));
        _r(c, 63, y0 - 2, 8, 8, 2, const Color(0xFFFFD1E6));
      case 'detective':
        _r(c, 20, y0 + 6, 60, 10, 4, const Color(0xFF8B5E3C));
        _r(c, 28, y0 - 4, 44, 14, 6, const Color(0xFFA9744F));
      case 'beanie':
        _r(c, 23, y0 + 2, 54, 18, 8, const Color(0xFFFF5A3C));
        _r(c, 23, y0 + 14, 54, 6, 3, const Color(0xFFB8341F));
        _r(c, 44, y0 - 6, 12, 10, 5, Colors.white);
      case 'helmet':
        _r(c, 22, y0 + 2, 56, 20, 10, Colors.white);
        _r(c, 45, y0 + 5, 10, 12, 2, const Color(0xFFFF5A3C));
        _r(c, 40, y0 + 8, 20, 6, 2, const Color(0xFFFF5A3C));
      case 'headphones':
        _r(c, 23, y0 + 6, 54, 16, 8, l.hair);
        _r(c, 24, y0 - 2, 52, 7, 3, const Color(0xFF10243A));
        _r(c, 17, y0 + 22, 12, 20, 5, const Color(0xFF7C5CFF));
        _r(c, 71, y0 + 22, 12, 20, 5, const Color(0xFF7C5CFF));
      default:
        _r(c, 23, y0 + 6, 54, 16, 8, l.hair);
        _r(c, 23, y0 + 14, 10, 22, 5, l.hair);
        _r(c, 67, y0 + 14, 10, 22, 5, l.hair);
    }
    if (l.glasses) {
      final frame = Paint()
        ..color = ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2;
      for (final x in [34.0, 51.0]) {
        final rr = RRect.fromRectAndRadius(Rect.fromLTWH(x, y0 + 25, 15, 14), const Radius.circular(4));
        c.drawRRect(rr, Paint()..color = Colors.white.withValues(alpha: .35));
        c.drawRRect(rr, frame);
      }
    }
    if (l.pet) {
      // small blocky cat sitting on the right
      const o = Color(0xFFFFA94D);
      _r(c, 104, y0 + 114, 30, 24, 7, o);
      _r(c, 108, y0 + 92, 26, 24, 7, o);
      _r(c, 109, y0 + 86, 8, 9, 2, o);
      _r(c, 125, y0 + 86, 8, 9, 2, o);
      _r(c, 114, y0 + 100, 4, 5, 1, ink);
      _r(c, 124, y0 + 100, 4, 5, 1, ink);
      _r(c, 132, y0 + 120, 14, 6, 3, o);
    }
  }

  @override
  bool shouldRepaint(covariant _AvatarPainter old) => old.l != l;
}

/// Background stage with blocky grass, used behind the avatar.
class AvatarStage extends StatelessWidget {
  final Look look;
  final String bg;
  final double height;
  final Widget? overlay;
  const AvatarStage({super.key, required this.look, required this.bg, this.height = 230, this.overlay});
  @override
  Widget build(BuildContext context) {
    final g = bgGradients[bg] ?? bgGradients['sky']!;
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: Container(
        height: height,
        decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: g)),
        child: Stack(children: [
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 44,
            child: Row(children: [
              for (var i = 0; i < 10; i++)
                Expanded(child: Container(color: i.isEven ? const Color(0xFF4AB554) : const Color(0xFF59C761))),
            ]),
          ),
          Positioned(left: 0, right: 0, bottom: 24, child: Center(child: Avatar(look, height: height * .72))),
          if (overlay != null) Positioned.fill(child: overlay!),
        ]),
      ),
    );
  }
}
