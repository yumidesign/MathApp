import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'i18n.dart';

import 'lang_picker.dart';
import 'pet.dart';
import 'pet_picker.dart';
import 'questions.dart';
import 'robux.dart';
import 'settings.dart';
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
                    IconButton(
                      tooltip: tr('Ustawienia'),
                      onPressed: () => _go(SettingsScreen()),
                      icon: Icon(Icons.settings_rounded, color: Colors.white, size: 30),
                    ),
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
                        onTap: () => _go(SettingsScreen()),
                        child: Container(
                          padding: EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          decoration: BoxDecoration(color: C.bg, borderRadius: BorderRadius.circular(99)),
                          child: Text(tr('⚙️ Ustawienia'), style: nunito(15, weight: FontWeight.w900, color: C.sky)),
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
                    Expanded(child: _stat('🎁', '${app.log.length}', tr('nagród dostałam'))),
                    SizedBox(width: 10),
                    Expanded(child: _stat('⏳', '${app.pending.length}', tr('czeka na rodzica'))),
                  ]),
                  SizedBox(height: 10),
                  Btn(tr('🛍️ Sklep nagród'), () => _go(RobuxScreen()), kind: BtnKind.success, expand: true),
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
