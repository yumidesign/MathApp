import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'theme.dart';

/// Swipeable history cards. Front: big picture, year, title. Tap → 3D flip to the fact.
class FactCards extends StatefulWidget {
  final List<(String, String, String, String)> cards;
  const FactCards({super.key, required this.cards});
  @override
  State<FactCards> createState() => _FactCardsState();
}

class _FactCardsState extends State<FactCards> {
  final _pc = PageController(viewportFraction: .78);
  double _page = 0;
  final _flipped = <int>{};

  @override
  void initState() {
    super.initState();
    _pc.addListener(() => setState(() => _page = _pc.page ?? 0));
  }

  @override
  void dispose() {
    _pc.dispose();
    super.dispose();
  }

  static const _colors = [
    [Color(0xFFFF6B6B), Color(0xFFC92A2A)],
    [Color(0xFF7C5CFF), Color(0xFF4B2FC9)],
    [Color(0xFF2AA7F5), Color(0xFF1468B8)],
    [Color(0xFFFFB13D), Color(0xFFE07A00)],
    [Color(0xFF25BD6A), Color(0xFF127A43)],
  ];

  @override
  Widget build(BuildContext context) {
    final n = widget.cards.length;
    return Column(children: [
      SizedBox(
        height: 330,
        child: PageView.builder(
          controller: _pc,
          itemCount: n,
          onPageChanged: (_) => HapticFeedback.selectionClick(),
          itemBuilder: (_, i) {
            final d = (i - _page).clamp(-1.0, 1.0);
            return Transform(
              alignment: Alignment.center,
              transform: Matrix4.identity()
                ..setEntry(3, 2, .0012)
                ..rotateY(-d * .45),
              child: Transform.scale(scale: 1 - d.abs() * .12, child: Opacity(opacity: 1 - d.abs() * .35, child: _card(i))),
            );
          },
        ),
      ),
      const SizedBox(height: 8),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        for (var i = 0; i < n; i++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: (_page.round() == i) ? 18 : 7,
            height: 7,
            margin: const EdgeInsets.symmetric(horizontal: 2.5),
            decoration: BoxDecoration(
              color: _flipped.contains(i) ? C.ok : (_page.round() == i ? C.sky : C.line),
              borderRadius: BorderRadius.circular(9),
            ),
          ),
      ]),
      const SizedBox(height: 4),
      Text('Odkryte: ${_flipped.length}/$n', style: nunito(13, weight: FontWeight.w800, color: C.muted)),
    ]);
  }

  Widget _card(int i) {
    final (emoji, year, title, text) = widget.cards[i];
    final col = _colors[i % _colors.length];
    final open = _flipped.contains(i);
    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        setState(() => open ? _flipped.remove(i) : _flipped.add(i));
      },
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: open ? 1 : 0),
        duration: const Duration(milliseconds: 520),
        curve: Curves.easeInOutBack,
        builder: (_, v, __) {
          final back = v > .5;
          return Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, .0015)
              ..rotateY(v * pi),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
              child: back
                  ? Transform(alignment: Alignment.center, transform: Matrix4.rotationY(pi), child: _back(title, text, col))
                  : _front(emoji, year, title, col),
            ),
          );
        },
      ),
    );
  }

  Widget _front(String emoji, String year, String title, List<Color> col) => Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(26),
          gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: col),
          border: Border.all(color: Colors.white.withValues(alpha: .7), width: 3),
          boxShadow: [BoxShadow(color: col[1].withValues(alpha: .5), blurRadius: 18, offset: const Offset(0, 10))],
        ),
        child: Stack(children: [
          Positioned(right: -20, top: -20, child: Text(emoji, style: TextStyle(fontSize: 150, color: Colors.white.withValues(alpha: .15)))),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              if (year.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(99)),
                  child: Text(year, style: baloo(24, color: col[1])),
                ),
              const SizedBox(height: 10),
              Text(emoji, style: const TextStyle(fontSize: 86)),
              const SizedBox(height: 8),
              Text(title, textAlign: TextAlign.center, style: baloo(28, color: Colors.white)),
              const SizedBox(height: 6),
              Text('dotknij, żeby odkryć 👆', style: nunito(13, weight: FontWeight.w800, color: Colors.white70)),
            ]),
          ),
        ]),
      );

  Widget _back(String title, String text, List<Color> col) => Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(26),
          color: const Color(0xFFFFFBF0),
          border: Border.all(color: col[0], width: 4),
          boxShadow: [BoxShadow(color: col[1].withValues(alpha: .4), blurRadius: 18, offset: const Offset(0, 10))],
        ),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Text(title, textAlign: TextAlign.center, style: baloo(24, color: col[1])),
          const SizedBox(height: 10),
          Text(text, textAlign: TextAlign.center, style: nunito(17, weight: FontWeight.w700).copyWith(height: 1.35)),
        ]),
      );
}
