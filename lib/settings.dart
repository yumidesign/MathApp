import 'package:flutter/material.dart';
import 'robux.dart';
import 'package:flutter/services.dart';

import 'i18n.dart';
import 'lang_picker.dart';
import 'pet.dart';
import 'pet_picker.dart';
import 'sound.dart';
import 'state.dart';
import 'theme.dart';
import 'widgets.dart';
import 'world.dart';

/// Child's settings: language, name, age, pet, sounds.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final TextEditingController _nick = TextEditingController(text: app.name);

  @override
  void dispose() {
    _nick.dispose();
    super.dispose();
  }

  void _saveName(String v) {
    final n = v.trim();
    app.name = n.length > 16 ? n.substring(0, 16) : n;
    app.save();
  }

  Widget _label(String t) => Padding(
        padding: EdgeInsets.only(bottom: 8),
        child: Text(t, style: nunito(14, weight: FontWeight.w900, color: C.muted)),
      );

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) => Scaffold(
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: 560),
              child: ListView(padding: EdgeInsets.fromLTRB(16, 10, 16, 30), children: [
                Row(children: [
                  CloseBtn(onTap: () => Navigator.of(context).pop(), label: '‹'),
                  SizedBox(width: 12),
                  Expanded(child: Text(tr('Ustawienia'), style: baloo(32, color: Colors.white))),
                ]),
                SizedBox(height: 14),
                Panel(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    _label(tr('Język')),
                    LanguagePicker(dark: false),
                  ]),
                ),
                SizedBox(height: 12),
                Panel(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    _label(tr('Twoje imię')),
                    TextField(
                      controller: _nick,
                      maxLength: 16,
                      textCapitalization: TextCapitalization.words,
                      style: baloo(26),
                      onChanged: _saveName,
                      decoration: InputDecoration(
                        counterText: '',
                        filled: true,
                        fillColor: C.bg,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                      ),
                    ),
                    SizedBox(height: 14),
                    _label(tr('Ile masz lat?')),
                    Wrap(spacing: 8, runSpacing: 8, children: [
                      for (var a = 6; a <= 12; a++)
                        GestureDetector(
                          onTap: () {
                            Sfx.tap();
                            HapticFeedback.selectionClick();
                            app.age = a;
                            app.save();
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
                            child: Text('$a', style: baloo(22, color: app.age == a ? Colors.white : C.ink)),
                          ),
                        ),
                    ]),
                  ]),
                ),
                SizedBox(height: 12),
                Panel(
                  child: Row(children: [
                    LumiView(stage: petStage(app.planetsDone), size: 76, float: false),
                    SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        _label(tr('Moje zwierzątko')),
                        Text('${app.petName} · ${mySpecies.type}', style: nunito(17, weight: FontWeight.w900)),
                      ]),
                    ),
                  ]),
                ),
                SizedBox(height: 8),
                Btn(tr('Zmień zwierzątko lub imię'),
                    () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => PetPickerScreen())),
                    kind: BtnKind.secondary, expand: true),
                SizedBox(height: 12),
                Panel(
                  child: Column(children: [
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      value: app.sound,
                      onChanged: (v) {
                        app.sound = v;
                        app.save();
                      },
                      title: Text(tr('Dźwięki'), style: nunito(17, weight: FontWeight.w800)),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      value: app.voice,
                      onChanged: (v) {
                        app.voice = v;
                        app.save();
                      },
                      title: Text(tr('Zwierzątko mówi'), style: nunito(17, weight: FontWeight.w800)),
                    ),
                  ]),
                ),
                SizedBox(height: 12),
                GestureDetector(
                  onTap: () => openParent(context),
                  child: Container(
                    padding: EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(22),
                      gradient: LinearGradient(colors: [Color(0xFF3B4C78), Color(0xFF26345A)]),
                      border: Border.all(color: Colors.white24, width: 1.5),
                      boxShadow: e1,
                    ),
                    child: Row(children: [
                      Text('🛡️', style: TextStyle(fontSize: 34)),
                      SizedBox(width: 12),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(tr('Panel rodzica'), style: baloo(22, color: Colors.white)),
                          Text(
                              app.pending.isEmpty
                                  ? tr('Nagrody, kurs punktów, postępy. Chroniony PIN-em.')
                                  : tr('{0} nagród czeka na potwierdzenie', [app.pending.length]),
                              style: nunito(14, weight: FontWeight.w700, color: app.pending.isEmpty ? Colors.white70 : C.coin)),
                        ]),
                      ),
                      Text('›', style: baloo(30, color: Colors.white70)),
                    ]),
                  ),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}
