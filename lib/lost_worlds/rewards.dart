import 'package:flutter/material.dart';

import '../daily.dart';
import '../i18n.dart';
import '../progress.dart' show openShop;
import '../robux.dart' show ParentShield;
import '../state.dart';
import '../stickers.dart';
import 'tokens.dart';
import 'ui.dart';

/// The Rewards tab: today's goal, the streak, the level, stickers and the rewards set by the parent.
class RewardsScreen extends StatelessWidget {
  final ValueChanged<int> onTab;
  const RewardsScreen({super.key, required this.onTab});

  @override
  Widget build(BuildContext context) {
    final goal = app.goalDay == today(), streak = app.streak(), gift = app.nextStreakReward;
    final can = app.affordable.length;
    return Material(
      color: Colors.transparent,
      child: Column(children: [
        Expanded(
          child: SafeArea(
            bottom: false,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: ListView(padding: const EdgeInsets.fromLTRB(OT.s16, OT.s12, OT.s16, OT.s24), children: [
                  Row(children: [const ParentShield(), const Spacer(), const ResourcePill()]),
                  const SizedBox(height: OT.s8),
                  Text(tr('Nagrody'), textAlign: TextAlign.center, style: OT.h1()),
                  const SizedBox(height: OT.s16),
                  Press(
                    onTap: () => Navigator.of(context).push(softRoute(context, const DayScreen())),
                    child: OCard(
                      padding: const EdgeInsets.all(OT.s16),
                      child: Column(children: [
                        Row(children: [
                          const GoalRing(size: 64),
                          const SizedBox(width: OT.s16),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(tr('Cel dnia: {0} misje', [AppState.dailyGoal]), style: OT.label().copyWith(fontSize: 18)),
                              Text(goal ? tr('Zrobione! +{0} energii', [AppState.goalBonus]) : tr('Nagroda: +{0} energii', [AppState.goalBonus]), style: OT.body(OT.textMuted).copyWith(fontSize: 15)),
                            ]),
                          ),
                          const Icon(Icons.chevron_right_rounded, color: OT.highlight),
                        ]),
                        const Padding(padding: EdgeInsets.symmetric(vertical: OT.s12), child: Divider(height: 1, color: OT.border)),
                        const WeekStrip(large: true),
                        const SizedBox(height: OT.s8),
                        Text(gift == null ? tr('Dni z rzędu: {0}', [streak]) : tr('Dni z rzędu: {0}. Za {1} dni czeka +{2} energii', [streak, gift.$1, gift.$2]),
                            textAlign: TextAlign.center, style: OT.caption(OT.textMuted).copyWith(fontSize: 13)),
                      ]),
                    ),
                  ),
                  const SizedBox(height: OT.s12),
                  OCard(
                    padding: const EdgeInsets.all(OT.s16),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        Expanded(child: Text(tr('Poziom {0} · {1}', [app.rank, AppState.rankName(app.rank)]), style: OT.label().copyWith(fontSize: 18))),
                        Text(tr('jeszcze {0}', [app.toNextRank]), style: OT.caption(OT.textMuted).copyWith(fontSize: 13)),
                      ]),
                      const SizedBox(height: OT.s8),
                      OBar(app.rankProgress),
                    ]),
                  ),
                  const SizedBox(height: OT.s12),
                  OButton(can > 0 ? tr('Nagrody do odebrania: {0}', [can]) : tr('Zobacz nagrody'), onTap: () => openShop(context)),
                  const SizedBox(height: OT.s16),
                  Text(tr('Naklejki'), style: OT.h2()),
                  const SizedBox(height: OT.s8),
                  const StickerAlbum(),
                ]),
              ),
            ),
          ),
        ),
        BottomNav(index: 3, onTap: onTab),
      ]),
    );
  }
}
