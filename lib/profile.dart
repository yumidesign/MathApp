import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'i18n.dart';

import 'lang_picker.dart';
import 'pet.dart';
import 'pet_picker.dart';
import 'questions.dart';
import 'robux.dart';
import 'sound.dart';
import 'stickers.dart';
import 'state.dart';
import 'theme.dart';
import 'widgets.dart';
import 'world.dart';

/// The child's own profile: nickname, age, everything she has and has earned.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final TextEditingController _nick = TextEditingController(text: app.name);

  @override
  void dispose() {
    _nick.dispose();
    super.dispose();
  }

  void _saveNick() {
    final v = _nick.text.trim();
    if (v.isNotEmpty) app.name = v.length > 16 ? v.substring(0, 16) : v;
    _nick.text = app.name;
    app.save();
    HapticFeedback.lightImpact();
  }

  Future<void> _edit() async {
    Sfx.tap();
    _nick.text = app.name;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: C.card,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(20, 14, 20, 24 + MediaQuery.viewInsetsOf(ctx).bottom),
        child: StatefulBuilder(
          builder: (ctx, set) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Center(child: Container(width: 44, height: 5, decoration: BoxDecoration(color: C.line, borderRadius: BorderRadius.circular(9)))),
            SizedBox(height: 12),
            Text(tr('Język'), style: nunito(14, weight: FontWeight.w800, color: C.muted)),
            SizedBox(height: 8),
            const LanguagePicker(dark: false),
            SizedBox(height: 14),
            Text(tr('Twoje imię'), style: nunito(14, weight: FontWeight.w800, color: C.muted)),
            SizedBox(height: 4),
            TextField(
              controller: _nick,
              maxLength: 16,
              textCapitalization: TextCapitalization.words,
              style: baloo(26),
              decoration: InputDecoration(
                counterText: '',
                filled: true,
                fillColor: C.bg,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
              ),
            ),
            SizedBox(height: 14),
            Text(tr('Ile masz lat?'), style: nunito(14, weight: FontWeight.w800, color: C.muted)),
            SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (var a = 6; a <= 12; a++)
                GestureDetector(
                  onTap: () {
                    Sfx.tap();
                    HapticFeedback.selectionClick();
                    set(() => app.age = a);
                  },
                  child: AnimatedContainer(
                    duration: Duration(milliseconds: 160),
                    width: 46,
                    height: 46,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: app.age == a ? C.gem : C.bg,
                      border: Border.all(color: app.age == a ? C.gemDark : C.line, width: 2),
                    ),
                    child: Text('${a}', style: baloo(22, color: app.age == a ? Colors.white : C.ink)),
                  ),
                ),
            ]),
            SizedBox(height: 10),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: app.sound,
              onChanged: (v) => set(() => app.sound = v),
              title: Text(tr('Dźwięki'), style: nunito(17, weight: FontWeight.w800)),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: app.voice,
              onChanged: (v) => set(() => app.voice = v),
              title: Text(tr('Zwierzątko mówi'), style: nunito(17, weight: FontWeight.w800)),
            ),
            SizedBox(height: 8),
            Btn(tr('Zapisz'), () {
              _saveNick();
              Navigator.of(ctx).pop();
            }, kind: BtnKind.success, expand: true),
          ]),
        ),
      ),
    );
    app.save();
    if (mounted) setState(() {});
  }

  Future<void> _go(Widget w) async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => w));
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final stage = petStage(app.planetsDone);
        return Scaffold(
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: 560),
                child: ListView(padding: EdgeInsets.fromLTRB(16, 10, 16, 30), children: [
                  Row(children: [
                    CloseBtn(onTap: () => Navigator.of(context).pop(), label: '‹'),
                    SizedBox(width: 12),
                    Expanded(child: Text(tr('Mój profil'), style: baloo(32, color: Colors.white))),
                  ]),
                  SizedBox(height: 8),
                  // ---------- avatar + nick ----------
                  Center(child: LumiView(stage: stage, size: 150, interactive: true)),
                  GestureDetector(
                    onTap: () => _go(LumiScreen()),
                    child: Text('${app.petName} · ${mySpecies.type} · ${petNames[stage]} ›',
                        textAlign: TextAlign.center, style: nunito(13, weight: FontWeight.w800, color: Colors.white70)),
                  ),
                  SizedBox(height: 8),
                  Center(
                    child: SizedBox(
                      width: 260,
                      child: Btn(tr('Zmień zwierzątko lub imię'), () => _go(PetPickerScreen()), kind: BtnKind.secondary, expand: true),
                    ),
                  ),
                  SizedBox(height: 8),
                  Center(
                    child: SizedBox(
                      width: 260,
                      child: Btn(tr('✨ Cała przemiana'), () => _go(JourneyScreen()), kind: BtnKind.success, expand: true),
                    ),
                  ),
                  SizedBox(height: 10),
                  Panel(
                    child: Row(children: [
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(app.name.isEmpty ? tr('Bez imienia') : app.name, style: baloo(32)),
                          Text(app.age > 0 ? tr('Wiek: {0}', [app.age]) : tr('Wiek: nie ustawiony'),
                              style: nunito(16, weight: FontWeight.w800, color: C.muted)),
                        ]),
                      ),
                      GestureDetector(
                        onTap: _edit,
                        child: Container(
                          padding: EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          decoration: BoxDecoration(color: C.bg, borderRadius: BorderRadius.circular(99)),
                          child: Text(tr('✏️ Zmień'), style: nunito(15, weight: FontWeight.w900, color: C.sky)),
                        ),
                      ),
                    ]),
                  ),
                  SizedBox(height: 14),
                  // ---------- treasure ----------
                  Text(tr('Mój skarb'), style: baloo(26, color: Colors.white)),
                  SizedBox(height: 6),
                  Row(children: [
                    Expanded(child: _stat('🪙', '${app.bal}', tr('pkt teraz'))),
                    SizedBox(width: 10),
                    Expanded(child: _stat('📈', '${app.earned}', tr('zarobione razem'))),
                  ]),
                  SizedBox(height: 10),
                  Row(children: [
                    Expanded(child: _stat('💎', '${app.robuxReceived}', tr('Robux dostałam'))),
                    SizedBox(width: 10),
                    Expanded(child: _stat('⏳', '${app.robuxWaiting}', tr('Robux czeka'))),
                  ]),
                  SizedBox(height: 10),
                  Btn(tr('Skarbiec Robux'), () => _go(RobuxScreen()), kind: BtnKind.success, expand: true),
                  SizedBox(height: 18),
                  // ---------- progress ----------
                  Text(tr('Moje postępy'), style: baloo(26, color: Colors.white)),
                  SizedBox(height: 6),
                  Row(children: [
                    Expanded(child: _stat('🪐', '${app.planetsDone}/10', tr('planety tabliczki'))),
                    SizedBox(width: 10),
                    Expanded(child: _stat('🌲', '${app.themesDone}/${themePlanets.length}', tr('planety wiedzy'))),
                  ]),
                  SizedBox(height: 10),
                  Row(children: [
                    Expanded(child: _stat('⭐', '${app.totalStars}', 'gwiazdek')),
                    SizedBox(width: 10),
                    Expanded(child: _stat('🚀', '${app.lessonsTotal}', plt(app.lessonsTotal, 'misja|misje|misji'))),
                  ]),
                  SizedBox(height: 10),
                  Row(children: [
                    Expanded(child: _stat('✅', '${app.okTotal}', tr('dobrych odpowiedzi'))),
                    SizedBox(width: 10),
                    Expanded(child: _stat('🔥', '${app.streak()}', tr('dni z rzędu'))),
                  ]),
                  SizedBox(height: 18),
                  // ---------- badges ----------
                  Text(tr('Moje naklejki · {0}/36', [app.stickersTotal]), style: baloo(26, color: Colors.white)),
                  SizedBox(height: 6),
                  StickerAlbum(),
                  SizedBox(height: 18),
                  Text(tr('Moje odznaki · {0}/{1}', [app.badges.length, AppState.badgeList.length]), style: baloo(26, color: Colors.white)),
                  SizedBox(height: 6),
                  Panel(
                    padding: EdgeInsets.all(12),
                    child: Wrap(spacing: 8, runSpacing: 10, alignment: WrapAlignment.center, children: [
                      for (final b in AppState.badgeList)
                        SizedBox(
                          width: 92,
                          child: Opacity(
                            opacity: app.badges.contains(b.$1) ? 1 : .3,
                            child: Column(children: [
                              Container(
                                width: 54,
                                height: 54,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: app.badges.contains(b.$1)
                                      ? RadialGradient(colors: [Color(0xFFFFF1B8), Color(0xFFFFC928)])
                                      : null,
                                  color: app.badges.contains(b.$1) ? null : C.line,
                                ),
                                child: Text(app.badges.contains(b.$1) ? b.$2 : '🔒', style: TextStyle(fontSize: 26)),
                              ),
                              SizedBox(height: 4),
                              Text(b.$3, textAlign: TextAlign.center, style: nunito(12, weight: FontWeight.w800)),
                            ]),
                          ),
                        ),
                    ]),
                  ),
                ]),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _stat(String icon, String value, String label) => Panel(
        padding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        child: Row(children: [
          Text(icon, style: TextStyle(fontSize: 28)),
          SizedBox(width: 8),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(value, style: baloo(26))),
              Text(label, maxLines: 2, style: nunito(12, weight: FontWeight.w700, color: C.muted)),
            ]),
          ),
        ]),
      );
}
