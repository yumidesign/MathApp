import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'daily.dart';
import 'effects.dart';
import 'i18n.dart';
import 'robux.dart';
import 'sound.dart';
import 'state.dart';
import 'theme.dart';
import 'widgets.dart';

/// Opens the rewards shop. The coin pill flies into the shop's pill (Hero 'balance'),
/// the shop fades and grows in from the top, so the tap on coins visibly "goes" to the shop.
Future<void> openShop(BuildContext context, {Offer? focus}) {
  Sfx.coin();
  HapticFeedback.lightImpact();
  return Navigator.of(context).push(PageRouteBuilder<void>(
    transitionDuration: Duration(milliseconds: 520),
    reverseTransitionDuration: Duration(milliseconds: 360),
    pageBuilder: (_, __, ___) => RobuxScreen(focus: focus),
    transitionsBuilder: (_, a, __, child) {
      final c = CurvedAnimation(parent: a, curve: Curves.easeOutCubic);
      return FadeTransition(
        opacity: c,
        child: ScaleTransition(scale: Tween(begin: .92, end: 1.0).animate(c), alignment: Alignment.topRight, child: child),
      );
    },
  ));
}

/// Flame chip for the top bar. Bright when today's mission is done, dim (and wobbling) when the streak is at risk.
class StreakChip extends StatefulWidget {
  final VoidCallback onTap;
  const StreakChip({super.key, required this.onTap});
  @override
  State<StreakChip> createState() => _StreakChipState();
}

class _StreakChipState extends State<StreakChip> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: Duration(milliseconds: 1800))..repeat();
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final st = app.streak();
    final lit = app.days[today()]?.lesson ?? false;
    return Semantics(
      button: true,
      label: tr('Seria'),
      child: GestureDetector(
        onTap: () {
          Sfx.tap();
          HapticFeedback.selectionClick();
          widget.onTap();
        },
        child: AnimatedBuilder(
          animation: _c,
          builder: (_, __) {
            final t = _c.value;
            final wob = !lit && st > 0 && t < .2 ? sin(t * 5 * 2 * pi) * .12 : 0.0;
            return Container(
              padding: EdgeInsets.fromLTRB(8, 5, 11, 5),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(99),
                gradient: lit
                    ? LinearGradient(colors: [Color(0xFFFFB13D), Color(0xFFFF5E2B)])
                    : LinearGradient(colors: [Color(0xFF3B4C78), Color(0xFF26345A)]),
                border: Border.all(color: lit ? Color(0xFFFFE0A8) : Colors.white24, width: 1.5),
                boxShadow: lit ? [BoxShadow(color: Color(0xFFFF7A2B).withValues(alpha: .35 + .2 * sin(t * 2 * pi)), blurRadius: 12)] : null,
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Transform.rotate(
                  angle: wob,
                  child: Opacity(opacity: lit ? 1 : .55, child: Text('🔥', style: TextStyle(fontSize: 18))),
                ),
                SizedBox(width: 3),
                Text('$st', style: baloo(19, color: Colors.white)),
              ]),
            );
          },
        ),
      ),
    );
  }
}

/// Home card: rank (grows with all points ever earned), a track of rewards — ones the child
/// can take now glow, the rest show how much is missing — and one motivating hint.
class RewardsCard extends StatefulWidget {
  final Widget? trailing;
  final VoidCallback? onChanged;
  const RewardsCard({super.key, this.trailing, this.onChanged});
  @override
  State<RewardsCard> createState() => _RewardsCardState();
}

class _RewardsCardState extends State<RewardsCard> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: Duration(milliseconds: 1600))..repeat();
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _shop([Offer? o]) async {
    await openShop(context, focus: o);
    widget.onChanged?.call();
  }

  @override
  Widget build(BuildContext context) {
    final r = app.rank;
    final track = app.rewardTrack;
    final can = app.affordable.length;
    return Container(
      margin: EdgeInsets.fromLTRB(14, 2, 14, 6),
      padding: EdgeInsets.fromLTRB(10, 8, 10, 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: .10),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: C.coin.withValues(alpha: .5)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // ---------- rank ----------
        Row(children: [
          _RankBadge(rank: r, progress: app.rankProgress),
          SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Flexible(
                  child: Text(AppState.rankName(r),
                      maxLines: 1, overflow: TextOverflow.ellipsis, style: baloo(19, color: Colors.white)),
                ),
                SizedBox(width: 6),
                Text(tr('poziom {0}', [r]), style: nunito(12, weight: FontWeight.w800, color: Colors.white60)),
              ]),
              SizedBox(height: 3),
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: TweenAnimationBuilder<double>(
                  tween: Tween(end: app.rankProgress),
                  duration: Duration(milliseconds: 900),
                  curve: Curves.easeOutCubic,
                  builder: (_, v, __) => LinearProgressIndicator(
                    value: v,
                    minHeight: 7,
                    backgroundColor: Colors.white.withValues(alpha: .15),
                    valueColor: AlwaysStoppedAnimation(C.gem),
                  ),
                ),
              ),
              SizedBox(height: 3),
              Text(tr('Jeszcze {0} pkt do: {1}', [app.toNextRank, AppState.rankName(r + 1)]),
                  maxLines: 1, overflow: TextOverflow.ellipsis, style: nunito(12, weight: FontWeight.w800, color: Colors.white70)),
            ]),
          ),
          if (widget.trailing != null) ...[SizedBox(width: 8), widget.trailing!],
        ]),
        if (track.isNotEmpty) ...[
          SizedBox(height: 8),
          SizedBox(
            height: 92,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: track.length,
              separatorBuilder: (_, __) => SizedBox(width: 8),
              itemBuilder: (_, i) => _RewardChip(o: track[i], anim: _c, onTap: () => _shop(track[i])),
            ),
          ),
        ],
        SizedBox(height: 6),
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => _shop(),
          child: Row(children: [
            Expanded(
              child: Text(can > 0 ? tr('🎁 Nagrody do odebrania: {0}! {1}', [can, _nextLine()]) : app.motivation(),
                  maxLines: 2, overflow: TextOverflow.ellipsis, style: nunito(13, weight: FontWeight.w800, color: Colors.white)),
            ),
            SizedBox(width: 4),
            Text(tr('Sklep ›'), style: nunito(13, weight: FontWeight.w900, color: C.coin)),
          ]),
        ),
      ]),
    );
  }

  String _nextLine() {
    final n = app.nextOffer;
    if (n == null) return '';
    return tr('Do „{0}” brakuje {1} pkt', [n.title, n.cost - app.bal]);
  }
}

class _RankBadge extends StatelessWidget {
  final int rank;
  final double progress;
  const _RankBadge({required this.rank, required this.progress});
  @override
  Widget build(BuildContext context) => SizedBox(
        width: 50,
        height: 50,
        child: Stack(alignment: Alignment.center, children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(colors: [Color(0xFF7B5CF0), Color(0xFF3A2A8C)]),
              boxShadow: [BoxShadow(color: C.gem.withValues(alpha: .5), blurRadius: 10)],
            ),
          ),
          SizedBox(
            width: 50,
            height: 50,
            child: CircularProgressIndicator(
              value: progress,
              strokeWidth: 4,
              backgroundColor: Colors.white.withValues(alpha: .15),
              valueColor: AlwaysStoppedAnimation(C.coin),
            ),
          ),
          Text('$rank', style: baloo(24, color: Colors.white)),
        ]),
      );
}

class _RewardChip extends StatelessWidget {
  final Offer o;
  final Animation<double> anim;
  final VoidCallback onTap;
  const _RewardChip({required this.o, required this.anim, required this.onTap});
  @override
  Widget build(BuildContext context) {
    final can = o.cost <= app.bal;
    final need = o.cost - app.bal;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedBuilder(
        animation: anim,
        builder: (_, child) {
          final t = anim.value;
          return Transform.scale(
            scale: can ? 1 + .03 * sin(t * 2 * pi) : 1,
            child: Container(
              width: 78,
              padding: EdgeInsets.fromLTRB(4, 4, 4, 5),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                gradient: can
                    ? LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFFFF0A8), Color(0xFFFFB928)])
                    : null,
                color: can ? null : Colors.white.withValues(alpha: .07),
                border: Border.all(color: can ? Color(0xFFFFF8D6) : Colors.white24, width: can ? 2 : 1),
                boxShadow: can ? [BoxShadow(color: C.coin.withValues(alpha: .35 + .25 * sin(t * 2 * pi)), blurRadius: 12)] : null,
              ),
              child: child,
            ),
          );
        },
        child: Column(children: [
          Expanded(
            child: Opacity(
              opacity: can ? 1 : .55,
              child: Image.asset(o.asset, fit: BoxFit.contain, errorBuilder: (_, __, ___) => Text(o.emoji, style: TextStyle(fontSize: 30))),
            ),
          ),
          if (can)
            Text(tr('Odbierz!'), style: nunito(13, weight: FontWeight.w900, color: Color(0xFF7A4A00)))
          else ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                value: (app.bal / o.cost).clamp(0.0, 1.0).toDouble(),
                minHeight: 4,
                backgroundColor: Colors.white.withValues(alpha: .15),
                valueColor: AlwaysStoppedAnimation(C.coin),
              ),
            ),
            SizedBox(height: 2),
            Text(tr('−{0} pkt', [need]), style: nunito(12, weight: FontWeight.w900, color: Colors.white70)),
          ],
        ]),
      ),
    );
  }
}

/// Shows the streak scene once a day, after the first mission of the day.
Future<void> maybeShowStreak(BuildContext context) async {
  if (!(app.days[today()]?.lesson ?? false) || app.streakSeenDay == today()) return;
  app.streakSeenDay = today();
  app.save();
  await Navigator.of(context).push(PageRouteBuilder<void>(
    opaque: false,
    barrierColor: Colors.black.withValues(alpha: .6),
    transitionDuration: Duration(milliseconds: 300),
    pageBuilder: (_, __, ___) => StreakScene(),
    transitionsBuilder: (_, a, __, child) => FadeTransition(opacity: a, child: child),
  ));
}

/// "🔥 N dni z rzędu!" — big flame, this week's fires and the next streak gift.
class StreakScene extends StatefulWidget {
  const StreakScene({super.key});
  @override
  State<StreakScene> createState() => _StreakSceneState();
}

class _StreakSceneState extends State<StreakScene> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: Duration(milliseconds: 1400))..forward();

  @override
  void initState() {
    super.initState();
    Future.delayed(Duration(milliseconds: 250), Sfx.sparkle);
    HapticFeedback.mediumImpact();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final st = app.streak();
    final next = app.nextStreakReward;
    return Material(
      type: MaterialType.transparency,
      child: Center(
        child: Padding(
          padding: EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: 420),
            child: AnimatedBuilder(
              animation: _c,
              builder: (_, __) {
                final t = _c.value;
                final pop = Curves.elasticOut.transform((t / .7).clamp(0.0, 1.0).toDouble());
                final fade = ((t - .3) / .4).clamp(0.0, 1.0).toDouble();
                return Stack(alignment: Alignment.center, clipBehavior: Clip.none, children: [
                  Container(
                    padding: EdgeInsets.fromLTRB(18, 22, 18, 18),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(28),
                      gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF3A2470), Color(0xFF1B2A4A)]),
                      border: Border.all(color: Color(0xFFFFB13D), width: 2),
                      boxShadow: [BoxShadow(color: Color(0xFFFF7A2B).withValues(alpha: .45), blurRadius: 30)],
                    ),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Transform.scale(scale: .4 + .6 * pop, child: Text('🔥', style: TextStyle(fontSize: 92))),
                      Text('$st', style: baloo(64, color: Color(0xFFFFB13D))),
                      Text(tr('{0} z rzędu!', [plt(st, 'dzień|dni|dni')]), style: baloo(28, color: Colors.white)),
                      SizedBox(height: 14),
                      Opacity(opacity: fade, child: WeekStrip(large: true)),
                      SizedBox(height: 14),
                      Opacity(
                        opacity: fade,
                        child: Text(
                          next == null
                              ? tr('Jesteś niesamowita! Graj codziennie, a seria będzie rosła.')
                              : tr('Jeszcze {0} {1} i dostaniesz +{2} pkt 🎁', [next.$1 - st, plt(next.$1 - st, 'dzień|dni|dni'), next.$2]),
                          textAlign: TextAlign.center,
                          style: nunito(16, weight: FontWeight.w800, color: Colors.white),
                        ),
                      ),
                      SizedBox(height: 4),
                      Opacity(
                        opacity: fade,
                        child: Text(tr('Wróć jutro, żeby seria nie zgasła!'),
                            textAlign: TextAlign.center, style: nunito(14, weight: FontWeight.w700, color: Colors.white60)),
                      ),
                      SizedBox(height: 16),
                      Btn(tr('Super!'), t < .6 ? null : () => Navigator.of(context).pop(), expand: true),
                    ]),
                  ),
                  if (t > .1) Positioned.fill(child: IgnorePointer(child: ConfettiBurst(count: 40))),
                ]);
              },
            ),
          ),
        ),
      ),
    );
  }
}
