import 'package:flutter/material.dart';

import 'avatar.dart';
import 'onboarding.dart';
import 'state.dart';
import 'theme.dart';
import 'widgets.dart';

class WardrobeScreen extends StatefulWidget {
  const WardrobeScreen({super.key});
  @override
  State<WardrobeScreen> createState() => _WardrobeScreenState();
}

class _WardrobeScreenState extends State<WardrobeScreen> {
  String slot = 'me';
  String msg = '';

  void _tap(ShopItem it) {
    setState(() {
      if (app.owned.contains(it.id)) {
        app.equip(it.slot, it.id);
        msg = 'Założone: ${it.name}';
      } else if (app.buy(it.id, it.price)) {
        app.equip(it.slot, it.id);
        msg = 'Kupione! ${it.emoji} ${it.name}';
      } else {
        msg = 'Brakuje ${it.price - app.gems} 💎. Zdobywaj je w lekcjach, skrzyniach i Anomaliach!';
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) => Scaffold(
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 30), children: [
                Row(children: [
                  Expanded(child: Text('Szafa', style: baloo(44, color: Colors.white))),
                  GemChip(app.gems),
                  const SizedBox(width: 8),
                  CloseBtn(onTap: () => Navigator.of(context).pop()),
                ]),
                const SizedBox(height: 10),
                AvatarStage(look: myLook, bg: app.wear['bg'] ?? 'sky', height: 240),
                const SizedBox(height: 12),
                Row(children: [
                  for (final (id, label) in shopSlots)
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => slot = id),
                        child: Container(
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: slot == id ? C.gem : Colors.white.withValues(alpha: .14),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(label, style: nunito(14, weight: FontWeight.w800, color: Colors.white)),
                        ),
                      ),
                    ),
                ]),
                const SizedBox(height: 12),
                if (slot == 'me')
                  HeroEditor(onChanged: () => setState(() {}))
                else
                GridView.count(
                  crossAxisCount: 3,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: .92,
                  children: [
                    for (final it in shopItems.where((i) => i.slot == slot))
                      Builder(builder: (_) {
                        final own = app.owned.contains(it.id);
                        final worn = app.wear[it.slot] == it.id;
                        return GestureDetector(
                          onTap: () => _tap(it),
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: C.card,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: worn ? C.xp : Colors.transparent, width: 3),
                              boxShadow: const [BoxShadow(color: Colors.black38, offset: Offset(0, 4))],
                            ),
                            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                              Text(it.emoji, style: const TextStyle(fontSize: 34)),
                              const SizedBox(height: 4),
                              Text(it.name,
                                  textAlign: TextAlign.center,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: nunito(13, weight: FontWeight.w800)),
                              Text(
                                  worn
                                      ? '✓ Założone'
                                      : own
                                          ? 'Masz'
                                          : '💎 ${it.price}',
                                  style: nunito(13,
                                      weight: FontWeight.w800, color: worn ? C.ok : (own ? C.muted : C.gem))),
                            ]),
                          ),
                        );
                      }),
                  ],
                ),
                const SizedBox(height: 12),
                if (msg.isNotEmpty) Text(msg, style: nunito(16, weight: FontWeight.w800, color: Colors.white)),
                const SizedBox(height: 8),
                Text('Kryształy 💎 zdobywasz za dobre odpowiedzi, skrzynie, Anomalie i rozwiązane sprawy. Nie zmniejszają punktów na Robux.',
                    style: nunito(14, color: Colors.white70)),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}
