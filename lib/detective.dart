import 'dart:math';

import 'package:flutter/material.dart';

import 'avatar.dart';
import 'theme.dart';
import 'widgets.dart';

final _r = Random();

class Suspect {
  final String name;
  final bool hat, glasses, blue, pet;
  final Color shirt;
  const Suspect(this.name, this.hat, this.glasses, this.blue, this.pet, this.shirt);
  Look get look => Look(head: hat ? 'detective' : 'hair', shirt: shirt, glasses: glasses, pet: pet);
  bool attr(int i) => [hat, glasses, blue, pet][i];
}

const _titles = [
  'Kto zjadł tort?',
  'Kto zabrał klucze?',
  'Kto pomalował ścianę?',
  'Kto ukrył pilota?',
  'Kto wypuścił chomika?',
  'Kto zjadł ostatnie ciastko?',
  'Kto schował skarpetki?',
  'Kto zgasił światło?',
];
const _names = ['Bruno', 'Lila', 'Mia', 'Kuki', 'Fred', 'Tosia', 'Rex', 'Nela', 'Bolek', 'Zuza'];
const _otherShirts = [Color(0xFFFF5A3C), Color(0xFF34C759), Color(0xFF7C5CFF), Color(0xFFA9744F), Color(0xFFFFB800)];

String _clue(int attr, bool v) => switch (attr) {
      0 => v ? '🎩 Sprawca nosi kapelusz.' : '🎩 Sprawca nie nosi kapelusza.',
      1 => v ? '👓 Sprawca ma okulary.' : '👓 Sprawca nie ma okularów.',
      2 => v ? '🟦 Sprawca ma niebieską koszulkę.' : '🟦 Sprawca nie ma niebieskiej koszulki.',
      _ => v ? '🐈 Sprawca ma kotka.' : '🐈 Sprawca nie ma kotka.',
    };

class Case {
  final String title;
  final List<Suspect> suspects;
  final int culprit;
  final List<String> clues; // exactly 4, together they point to one suspect
  Case(this.title, this.suspects, this.culprit, this.clues);

  factory Case.random() {
    final combos = List.generate(16, (i) => i)..shuffle(_r);
    final names = List.of(_names)..shuffle(_r);
    final sus = <Suspect>[];
    for (var i = 0; i < 4; i++) {
      final m = combos[i];
      final blue = m & 4 != 0;
      sus.add(Suspect(names[i], m & 1 != 0, m & 2 != 0, blue, m & 8 != 0,
          blue ? const Color(0xFF2AA7F5) : _otherShirts[_r.nextInt(_otherShirts.length)]));
    }
    final culprit = _r.nextInt(4);
    final c = sus[culprit];
    final order = [0, 1, 2, 3]..shuffle(_r);
    final used = <int>[];
    var remaining = [for (var i = 0; i < 4; i++) if (i != culprit) i];
    // Clues that eliminate someone first, then the rest (still true) for flavour.
    for (final a in order) {
      if (remaining.isEmpty) break;
      final keep = remaining.where((i) => sus[i].attr(a) == c.attr(a)).toList();
      if (keep.length < remaining.length) {
        used.add(a);
        remaining = keep;
      }
    }
    for (final a in order) {
      if (!used.contains(a)) used.add(a);
    }
    // Shuffle so the decisive clue is not always first, but keep all four.
    used.shuffle(_r);
    return Case(_titles[_r.nextInt(_titles.length)], sus, culprit, [for (final a in used) _clue(a, c.attr(a))]);
  }
}

/// "Who did it?" board shown at the end of a lesson.
class CaseBoard extends StatefulWidget {
  final Case kase;
  final void Function(bool solved) onDone;
  const CaseBoard({super.key, required this.kase, required this.onDone});
  @override
  State<CaseBoard> createState() => _CaseBoardState();
}

class _CaseBoardState extends State<CaseBoard> {
  int? picked;
  bool answered = false;

  @override
  Widget build(BuildContext context) {
    final k = widget.kase;
    final solved = answered && picked == k.culprit;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(k.title, style: baloo(40, color: Colors.white)),
      const SizedBox(height: 12),
      Panel(
        color: C.gold,
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Twoje wskazówki', style: nunito(17, weight: FontWeight.w800)),
          const SizedBox(height: 4),
          for (final c in k.clues) Text(c, style: nunito(16)),
        ]),
      ),
      const SizedBox(height: 12),
      GridView.count(
        crossAxisCount: 2,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: .95,
        children: [
          for (var i = 0; i < 4; i++)
            GestureDetector(
              onTap: answered ? null : () => setState(() => picked = i),
              child: Container(
                padding: const EdgeInsets.only(top: 8),
                decoration: BoxDecoration(
                  color: answered && i == k.culprit ? C.okBg : C.card,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                      color: picked == i ? (answered && i != k.culprit ? C.bad : C.xp) : Colors.transparent, width: 4),
                ),
                child: Column(children: [
                  Expanded(child: FittedBox(child: Avatar(k.suspects[i].look, height: 150))),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8, top: 2),
                    child: Text(k.suspects[i].name, style: nunito(16, weight: FontWeight.w800)),
                  ),
                ]),
              ),
            ),
        ],
      ),
      const SizedBox(height: 12),
      if (!answered)
        Btn(picked == null ? 'Wybierz podejrzanego' : 'To ${k.suspects[picked!].name}! Oskarżam!',
            picked == null ? null : () => setState(() => answered = true),
            expand: true)
      else ...[
        Panel(
          color: solved ? C.okBg : C.badBg,
          padding: const EdgeInsets.all(14),
          child: Text(
              solved
                  ? 'Brawo, detektywie! To był${_fem(k.suspects[k.culprit].name)} ${k.suspects[k.culprit].name}. +30 pkt, +10 💎'
                  : 'Niestety! Sprawcą był${_fem(k.suspects[k.culprit].name)} ${k.suspects[k.culprit].name}. Sprawdź wskazówki jeszcze raz.',
              style: nunito(17, weight: FontWeight.w800, color: solved ? C.ok : C.bad)),
        ),
        const SizedBox(height: 12),
        Btn('Dalej', () => widget.onDone(solved), kind: BtnKind.success, expand: true),
      ],
    ]);
  }

  String _fem(String n) => n.endsWith('a') ? 'a' : '';
}
