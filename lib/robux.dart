import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'i18n.dart';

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
          padding: EdgeInsets.all(22),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(tr('Wymienić na {0} Robux?', [robux]), textAlign: TextAlign.center, style: baloo(30)),
            SizedBox(height: 8),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              CoinIcon(size: 30),
              SizedBox(width: 6),
              Text(tr('−{0} pkt', [cost]), style: baloo(30, color: C.bad)),
            ]),
            SizedBox(height: 6),
            Text(tr('Zostanie Ci {0} pkt. Mama dostanie prośbę i kupi Robuxy.', [app.bal - cost]),
                textAlign: TextAlign.center, style: nunito(16, color: C.muted)),
            if (after != null) ...[
              SizedBox(height: 12),
              Panel(
                color: C.okBg,
                padding: EdgeInsets.all(12),
                child: Text(
                    tr('💡 Albo zbieraj dalej: jeszcze {0} pkt i dostaniesz {1} Robux', [after.$3 - app.bal, after.$1]) +
                    '${after.$2 > 0 ? tr(' (o {0}% taniej!)', [after.$2]) : ''}.',
                    textAlign: TextAlign.center,
                    style: nunito(16, weight: FontWeight.w800, color: C.ok)),
              ),
            ],
            SizedBox(height: 16),
            Btn(tr('Tak, wymieniam!'), () => Navigator.of(ctx).pop(true), kind: BtnKind.success, expand: true),
            SizedBox(height: 10),
            Btn(tr('Zbieram dalej'), () => Navigator.of(ctx).pop(false), kind: BtnKind.secondary, expand: true),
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
              padding: EdgeInsets.all(22),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Image.asset('assets/img/chest_open.webp', width: 170, height: 160),
                Text(tr('Prośba wysłana!'), style: baloo(32), textAlign: TextAlign.center),
                SizedBox(height: 6),
                Text(tr('{0} Robux czeka na mamę. Pokaż jej telefon — potwierdzi w panelu rodzica, kiedy kupi.', [robux]),
                    textAlign: TextAlign.center, style: nunito(16, color: C.muted)),
                SizedBox(height: 16),
                Btn(tr('Super!'), () => Navigator.of(ctx).pop(), expand: true),
              ]),
            ),
            Positioned.fill(child: ConfettiBurst(count: 70)),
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
                constraints: BoxConstraints(maxWidth: 560),
                child: ListView(padding: EdgeInsets.fromLTRB(16, 10, 16, 30), children: [
                  Row(children: [
                    CloseBtn(onTap: () => Navigator.of(context).pop(), label: '‹'),
                    SizedBox(width: 12),
                    Expanded(child: Text(tr('Skarbiec Robux'), style: baloo(32, color: Colors.white))),
                  ]),
                  SizedBox(height: 14),
                  // ---------- balance ----------
                  Panel(
                    child: Column(children: [
                      Text(tr('Masz'), style: nunito(15, weight: FontWeight.w700, color: C.muted)),
                      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                        CoinIcon(size: 46),
                        SizedBox(width: 10),
                        Text(tr('{0} pkt', [app.bal]), style: baloo(48, color: C.coinDark)),
                      ]),
                      SizedBox(height: 6),
                      Text(
                          next == null
                              ? tr('Masz dość na każdy pakiet! 🎉')
                              : tr('Do {0} Robux brakuje {1} pkt', [next.$1, next.$3 - app.bal]),
                          textAlign: TextAlign.center,
                          style: nunito(17, weight: FontWeight.w800)),
                      SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(99),
                        child: LinearProgressIndicator(
                          value: app.robuxProgress,
                          minHeight: 14,
                          backgroundColor: C.line,
                          valueColor: AlwaysStoppedAnimation(C.coin),
                        ),
                      ),
                      SizedBox(height: 8),
                      Text(tr('Im dłużej zbierasz, tym taniej wychodzą większe pakiety!'),
                          textAlign: TextAlign.center, style: nunito(14, color: C.muted)),
                    ]),
                  ),
                  SizedBox(height: 14),
                  // ---------- packages ----------
                  for (final p in app.packs) _pack(context, p),
                  // ---------- waiting for mum ----------
                  if (app.pending.isNotEmpty) ...[
                    SizedBox(height: 10),
                    Text(tr('Czeka na mamę'), style: baloo(24, color: Colors.white)),
                    SizedBox(height: 8),
                    for (final r in app.pending)
                      Padding(
                        padding: EdgeInsets.only(bottom: 8),
                        child: Panel(
                          padding: EdgeInsets.all(14),
                          child: Row(children: [
                            Text('⏳', style: TextStyle(fontSize: 26)),
                            SizedBox(width: 10),
                            Expanded(
                              child: Text(tr('{0} Robux · {1} pkt · {2}', [r['robux'], r['pts'], r['d']]),
                                  style: nunito(16, weight: FontWeight.w800)),
                            ),
                          ]),
                        ),
                      ),
                  ],
                  if (app.log.isNotEmpty) ...[
                    SizedBox(height: 10),
                    Text(tr('Już dostałaś'), style: baloo(24, color: Colors.white)),
                    SizedBox(height: 6),
                    for (final r in app.log.reversed.take(6))
                      Text(tr('✅ {0} Robux · {1}', [r['robux'], r['d']]), style: nunito(15, color: Colors.white70)),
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
      padding: EdgeInsets.only(bottom: 12),
      child: Container(
        padding: EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: can ? [Color(0xFFFFF4C2), Color(0xFFFFD45C)] : [Color(0xFFFFFFFF), Color(0xFFEEF3FA)],
          ),
          border: can ? Border.all(color: C.coin, width: 2.5) : null,
          boxShadow: e1,
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Image.asset(robux >= 1700 ? 'assets/img/chest_open.webp' : 'assets/img/chest_closed.webp', width: 54, height: 54),
            SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(tr('{0} Robux', [robux]), style: baloo(28)),
                Row(children: [
                  CoinIcon(size: 18),
                  SizedBox(width: 4),
                  Text(tr('{0} pkt', [cost]), style: nunito(16, weight: FontWeight.w800, color: C.coinDark)),
                ]),
              ]),
            ),
            if (bonus > 0)
              Container(
                padding: EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(color: C.ok, borderRadius: BorderRadius.circular(99)),
                child: Text('−${bonus}%', style: nunito(14, weight: FontWeight.w900, color: Colors.white)),
              ),
          ]),
          SizedBox(height: 10),
          if (can)
            Btn(tr('Wymień na {0} Robux', [robux]), () => _ask(context, p), kind: BtnKind.success, expand: true)
          else ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                value: prog,
                minHeight: 10,
                backgroundColor: C.line,
                valueColor: AlwaysStoppedAnimation(C.coin),
              ),
            ),
            SizedBox(height: 6),
            Text(tr('Brakuje {0} pkt · to około {1} {2} nauki', [cost - app.bal, ((cost - app.bal) / 150).ceil(), plt(((cost - app.bal) / 150).ceil(), tr('dzień|dni|dni'))]),
                style: nunito(14, weight: FontWeight.w700, color: C.muted)),
          ],
        ]),
      ),
    );
  }
}
