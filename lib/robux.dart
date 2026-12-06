import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'effects.dart';
import 'i18n.dart';
import 'sound.dart';
import 'state.dart';
import 'theme.dart';
import 'widgets.dart';

/// Rewards shop: the child spends points on Robux packs, pocket money
/// or rewards the parent set up. Every purchase is a request the parent approves.
class RobuxScreen extends StatelessWidget {
  const RobuxScreen({super.key});

  Future<void> _ask(BuildContext context, Offer o) async {
    Offer? after;
    if (o.robux > 0) {
      for (final x in app.offers) {
        if (x.robux > o.robux) {
          after = x;
          break;
        }
      }
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        child: Panel(
          padding: EdgeInsets.all(22),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(o.emoji, style: TextStyle(fontSize: 56)),
            Text(tr('Wymienić na: {0}?', [o.title]), textAlign: TextAlign.center, style: baloo(28)),
            SizedBox(height: 8),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              CoinIcon(size: 30),
              SizedBox(width: 6),
              Text(tr('−{0} pkt', [o.cost]), style: baloo(30, color: C.bad)),
            ]),
            SizedBox(height: 6),
            Text(tr('Zostanie Ci {0} pkt. Rodzic dostanie prośbę i potwierdzi nagrodę.', [app.bal - o.cost]),
                textAlign: TextAlign.center, style: nunito(16, color: C.muted)),
            if (after != null) ...[
              SizedBox(height: 12),
              Panel(
                color: C.okBg,
                padding: EdgeInsets.all(12),
                child: Text(
                    tr('💡 Albo zbieraj dalej: jeszcze {0} pkt i dostaniesz {1} Robux', [after.cost - app.bal, after.robux]) +
                        (after.bonus > 0 ? tr(' (o {0}% taniej!)', [after.bonus]) : ''),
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
    if (app.requestOffer(o)) {
      HapticFeedback.heavyImpact();
      Sfx.coin();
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
                Text(tr('„{0}” czeka na rodzica. Pokaż telefon — rodzic potwierdzi w swoim panelu.', [o.title]),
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
        final all = app.offers;
        final robux = all.where((o) => o.robux > 0).toList();
        final pocket = all.where((o) => o.zl > 0).toList();
        final other = all.where((o) => o.robux == 0 && o.zl == 0).toList();
        return Scaffold(
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: 560),
                child: ListView(padding: EdgeInsets.fromLTRB(16, 10, 16, 30), children: [
                  Row(children: [
                    CloseBtn(onTap: () => Navigator.of(context).pop(), label: '‹'),
                    SizedBox(width: 12),
                    Expanded(child: Text(tr('Sklep nagród'), style: baloo(32, color: Colors.white))),
                  ]),
                  SizedBox(height: 14),
                  Panel(
                    child: Column(children: [
                      Text(tr('Masz'), style: nunito(15, weight: FontWeight.w700, color: C.muted)),
                      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                        CoinIcon(size: 46),
                        SizedBox(width: 10),
                        Text(tr('{0} pkt', [app.bal]), style: baloo(48, color: C.coinDark)),
                      ]),
                      SizedBox(height: 6),
                      Text(app.robuxHint(), textAlign: TextAlign.center, style: nunito(16, weight: FontWeight.w800)),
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
                      Text(tr('Wybierz, na co chcesz wydać punkty. Każdą nagrodę potwierdza rodzic.'),
                          textAlign: TextAlign.center, style: nunito(14, color: C.muted)),
                    ]),
                  ),
                  if (all.isEmpty) ...[
                    SizedBox(height: 20),
                    Text(tr('Rodzic jeszcze nie dodał nagród.'), textAlign: TextAlign.center, style: nunito(16, color: Colors.white70)),
                  ],
                  if (robux.isNotEmpty) ..._section(context, '💎 Robux', robux, tr('Im dłużej zbierasz, tym taniej wychodzą większe pakiety!')),
                  if (pocket.isNotEmpty) ..._section(context, tr('🪙 Kieszonkowe'), pocket, null),
                  if (other.isNotEmpty) ..._section(context, tr('🎁 Nagrody od rodziców'), other, null),
                  if (app.pending.isNotEmpty) ...[
                    SizedBox(height: 14),
                    Text(tr('Czeka na rodzica'), style: baloo(24, color: Colors.white)),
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
                              child: Text('${AppState.rewardLabel(r)} · ${tr('{0} pkt', [r['pts']])} · ${r['d']}',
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
                    for (final r in app.log.reversed.take(8))
                      Text('✅ ${AppState.rewardLabel(r)} · ${r['d']}', style: nunito(15, color: Colors.white70)),
                  ],
                ]),
              ),
            ),
          ),
        );
      },
    );
  }

  List<Widget> _section(BuildContext context, String title, List<Offer> items, String? sub) => [
        SizedBox(height: 18),
        Text(title, style: baloo(24, color: Colors.white)),
        if (sub != null) Text(sub, style: nunito(13, weight: FontWeight.w700, color: Colors.white60)),
        SizedBox(height: 8),
        for (final o in items) _card(context, o),
      ];

  Widget _card(BuildContext context, Offer o) {
    final can = app.bal >= o.cost;
    final prog = (app.bal / o.cost).clamp(0.0, 1.0).toDouble();
    final missing = o.cost - app.bal;
    final days = (missing / 150).ceil();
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
            Container(
              width: 56,
              height: 56,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), boxShadow: e1),
              child: o.robux >= 1700 ? Image.asset('assets/img/chest_open.webp', width: 48) : Text(o.emoji, style: TextStyle(fontSize: 32)),
            ),
            SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(o.title, style: baloo(22)),
                Row(children: [
                  CoinIcon(size: 18),
                  SizedBox(width: 4),
                  Text(tr('{0} pkt', [o.cost]), style: nunito(16, weight: FontWeight.w800, color: C.coinDark)),
                ]),
              ]),
            ),
            if (o.bonus > 0)
              Container(
                padding: EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(color: C.ok, borderRadius: BorderRadius.circular(99)),
                child: Text('−${o.bonus}%', style: nunito(14, weight: FontWeight.w900, color: Colors.white)),
              ),
          ]),
          SizedBox(height: 10),
          if (can)
            Btn(tr('Wymień'), () => _ask(context, o), kind: BtnKind.success, expand: true)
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
            Text(tr('Brakuje {0} pkt · to około {1} {2} nauki', [missing, days, plt(days, 'dzień|dni|dni')]),
                style: nunito(14, weight: FontWeight.w700, color: C.muted)),
          ],
        ]),
      ),
    );
  }
}
