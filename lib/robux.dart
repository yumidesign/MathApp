import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'effects.dart';
import 'state.dart';
import 'theme.dart';
import 'widgets.dart';

/// "Skarbiec Robux": packages, how many points are missing, and requests to mum.
class RobuxScreen extends StatelessWidget {
  const RobuxScreen({super.key});

  Future<void> _ask(BuildContext context, (int, int, int) pack) async {
    final (robux, _, cost) = pack;
    // the package she could get if she keeps saving
    final next = app.packs.where((p) => p.$1 > robux).toList();
    final after = next.isEmpty ? null : next.first;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        child: Panel(
          padding: const EdgeInsets.all(22),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text('Wymienić na $robux Robux?', textAlign: TextAlign.center, style: baloo(30)),
            const SizedBox(height: 8),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              const CoinIcon(size: 30),
              const SizedBox(width: 6),
              Text('−$cost pkt', style: baloo(30, color: C.bad)),
            ]),
            const SizedBox(height: 6),
            Text('Zostanie Ci ${app.bal - cost} pkt. Mama dostanie prośbę i kupi Robuxy.',
                textAlign: TextAlign.center, style: nunito(16, color: C.muted)),
            if (after != null) ...[
              const SizedBox(height: 12),
              Panel(
                color: C.okBg,
                padding: const EdgeInsets.all(12),
                child: Text(
                    '💡 Albo zbieraj dalej: jeszcze ${after.$3 - app.bal} pkt i dostaniesz ${after.$1} Robux'
                    '${after.$2 > 0 ? ' (o ${after.$2}% taniej!)' : ''}.',
                    textAlign: TextAlign.center,
                    style: nunito(16, weight: FontWeight.w800, color: C.ok)),
              ),
            ],
            const SizedBox(height: 16),
            Btn('Tak, wymieniam!', () => Navigator.of(ctx).pop(true), kind: BtnKind.success, expand: true),
            const SizedBox(height: 10),
            Btn('Zbieram dalej', () => Navigator.of(ctx).pop(false), kind: BtnKind.secondary, expand: true),
          ]),
        ),
      ),
    );
    if (ok != true || !context.mounted) return;
    if (app.requestRobux(robux, cost)) {
      HapticFeedback.heavyImpact();
      await showDialog<void>(
        context: context,
        builder: (ctx) => Dialog(
          backgroundColor: Colors.transparent,
          child: Stack(alignment: Alignment.center, children: [
            Panel(
              padding: const EdgeInsets.all(22),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Image.asset('assets/img/chest_open.webp', width: 170, height: 160),
                Text('Prośba wysłana!', style: baloo(32), textAlign: TextAlign.center),
                const SizedBox(height: 6),
                Text('$robux Robux czeka na mamę. Pokaż jej telefon — potwierdzi w panelu rodzica, kiedy kupi.',
                    textAlign: TextAlign.center, style: nunito(16, color: C.muted)),
                const SizedBox(height: 16),
                Btn('Super!', () => Navigator.of(ctx).pop(), expand: true),
              ]),
            ),
            const Positioned.fill(child: ConfettiBurst(count: 70)),
          ]),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final next = app.nextPack;
        return Scaffold(
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: ListView(padding: const EdgeInsets.fromLTRB(16, 10, 16, 30), children: [
                  Row(children: [
                    CloseBtn(onTap: () => Navigator.of(context).pop(), label: '‹'),
                    const SizedBox(width: 12),
                    Expanded(child: Text('Skarbiec Robux', style: baloo(32, color: Colors.white))),
                  ]),
                  const SizedBox(height: 14),
                  // ---------- balance ----------
                  Panel(
                    child: Column(children: [
                      Text('Masz', style: nunito(15, weight: FontWeight.w700, color: C.muted)),
                      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                        const CoinIcon(size: 46),
                        const SizedBox(width: 10),
                        Text('${app.bal} pkt', style: baloo(48, color: C.coinDark)),
                      ]),
                      const SizedBox(height: 6),
                      Text(
                          next == null
                              ? 'Masz dość na każdy pakiet! 🎉'
                              : 'Do ${next.$1} Robux brakuje ${next.$3 - app.bal} pkt',
                          textAlign: TextAlign.center,
                          style: nunito(17, weight: FontWeight.w800)),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(99),
                        child: LinearProgressIndicator(
                          value: app.robuxProgress,
                          minHeight: 14,
                          backgroundColor: C.line,
                          valueColor: const AlwaysStoppedAnimation(C.coin),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text('Im dłużej zbierasz, tym taniej wychodzą większe pakiety!',
                          textAlign: TextAlign.center, style: nunito(14, color: C.muted)),
                    ]),
                  ),
                  const SizedBox(height: 14),
                  // ---------- packages ----------
                  for (final p in app.packs) _pack(context, p),
                  // ---------- waiting for mum ----------
                  if (app.pending.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text('Czeka na mamę', style: baloo(24, color: Colors.white)),
                    const SizedBox(height: 8),
                    for (final r in app.pending)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Panel(
                          padding: const EdgeInsets.all(14),
                          child: Row(children: [
                            const Text('⏳', style: TextStyle(fontSize: 26)),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text('${r['robux']} Robux · ${r['pts']} pkt · ${r['d']}',
                                  style: nunito(16, weight: FontWeight.w800)),
                            ),
                          ]),
                        ),
                      ),
                  ],
                  if (app.log.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text('Już dostałaś', style: baloo(24, color: Colors.white)),
                    const SizedBox(height: 6),
                    for (final r in app.log.reversed.take(6))
                      Text('✅ ${r['robux']} Robux · ${r['d']}', style: nunito(15, color: Colors.white70)),
                  ],
                ]),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _pack(BuildContext context, (int, int, int) p) {
    final (robux, bonus, cost) = p;
    final can = app.bal >= cost;
    final prog = (app.bal / cost).clamp(0.0, 1.0).toDouble();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: can ? const [Color(0xFFFFF4C2), Color(0xFFFFD45C)] : const [Color(0xFFFFFFFF), Color(0xFFEEF3FA)],
          ),
          border: can ? Border.all(color: C.coin, width: 2.5) : null,
          boxShadow: e1,
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Image.asset(robux >= 1700 ? 'assets/img/chest_open.webp' : 'assets/img/chest_closed.webp', width: 54, height: 54),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('$robux Robux', style: baloo(28)),
                Row(children: [
                  const CoinIcon(size: 18),
                  const SizedBox(width: 4),
                  Text('$cost pkt', style: nunito(16, weight: FontWeight.w800, color: C.coinDark)),
                ]),
              ]),
            ),
            if (bonus > 0)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(color: C.ok, borderRadius: BorderRadius.circular(99)),
                child: Text('−$bonus%', style: nunito(14, weight: FontWeight.w900, color: Colors.white)),
              ),
          ]),
          const SizedBox(height: 10),
          if (can)
            Btn('Wymień na $robux Robux', () => _ask(context, p), kind: BtnKind.success, expand: true)
          else ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                value: prog,
                minHeight: 10,
                backgroundColor: C.line,
                valueColor: const AlwaysStoppedAnimation(C.coin),
              ),
            ),
            const SizedBox(height: 6),
            Text('Brakuje ${cost - app.bal} pkt · to około ${((cost - app.bal) / 150).ceil()} ${((cost - app.bal) / 150).ceil() == 1 ? 'dzień' : 'dni'} nauki',
                style: nunito(14, weight: FontWeight.w700, color: C.muted)),
          ],
        ]),
      ),
    );
  }
}
