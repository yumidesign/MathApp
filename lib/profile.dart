import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'pet.dart';
import 'pet_picker.dart';
import 'questions.dart';
import 'robux.dart';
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
  bool _editing = false;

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
    setState(() => _editing = false);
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
                constraints: const BoxConstraints(maxWidth: 560),
                child: ListView(padding: const EdgeInsets.fromLTRB(16, 10, 16, 30), children: [
                  Row(children: [
                    CloseBtn(onTap: () => Navigator.of(context).pop(), label: '‹'),
                    const SizedBox(width: 12),
                    Expanded(child: Text('Mój profil', style: baloo(32, color: Colors.white))),
                  ]),
                  const SizedBox(height: 8),
                  // ---------- avatar + nick ----------
                  GestureDetector(
                    onTap: () => _go(const LumiScreen()),
                    child: Center(child: LumiView(stage: stage, size: 150)),
                  ),
                  Text('${app.petName} · ${mySpecies.type} · ${petNames[stage]}',
                      textAlign: TextAlign.center, style: nunito(13, weight: FontWeight.w700, color: Colors.white60)),
                  const SizedBox(height: 8),
                  Center(
                    child: SizedBox(
                      width: 260,
                      child: Btn('Zmień zwierzątko lub imię', () => _go(const PetPickerScreen()), kind: BtnKind.secondary, expand: true),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Center(
                    child: SizedBox(
                      width: 260,
                      child: Btn('✨ Cała przemiana', () => _go(const JourneyScreen()), kind: BtnKind.success, expand: true),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Panel(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Mój nick', style: nunito(14, weight: FontWeight.w800, color: C.muted)),
                      const SizedBox(height: 4),
                      if (_editing)
                        Row(children: [
                          Expanded(
                            child: TextField(
                              controller: _nick,
                              autofocus: true,
                              maxLength: 16,
                              textCapitalization: TextCapitalization.words,
                              style: baloo(26),
                              decoration: const InputDecoration(counterText: '', isDense: true),
                              onSubmitted: (_) => _saveNick(),
                            ),
                          ),
                          const SizedBox(width: 10),
                          SizedBox(width: 110, child: Btn('Zapisz', _saveNick, kind: BtnKind.success, expand: true)),
                        ])
                      else
                        GestureDetector(
                          onTap: () => setState(() => _editing = true),
                          child: Row(children: [
                            Expanded(
                              child: Text(app.name.isEmpty ? 'Dodaj nick' : app.name,
                                  style: baloo(30, color: app.name.isEmpty ? C.muted : C.ink)),
                            ),
                            Text('✏️ Zmień', style: nunito(15, weight: FontWeight.w800, color: C.sky)),
                          ]),
                        ),
                      const SizedBox(height: 14),
                      Text('Ile masz lat?', style: nunito(14, weight: FontWeight.w800, color: C.muted)),
                      const SizedBox(height: 8),
                      Wrap(spacing: 8, runSpacing: 8, children: [
                        for (var a = 6; a <= 12; a++)
                          GestureDetector(
                            onTap: () {
                              HapticFeedback.selectionClick();
                              app.age = a;
                              app.save();
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 160),
                              width: 48,
                              height: 48,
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
                  const SizedBox(height: 14),
                  // ---------- treasure ----------
                  Text('Mój skarb', style: baloo(26, color: Colors.white)),
                  const SizedBox(height: 6),
                  Row(children: [
                    Expanded(child: _stat('🪙', '${app.bal}', 'pkt teraz')),
                    const SizedBox(width: 10),
                    Expanded(child: _stat('📈', '${app.earned}', 'zarobione razem')),
                  ]),
                  const SizedBox(height: 10),
                  Row(children: [
                    Expanded(child: _stat('💎', '${app.robuxReceived}', 'Robux dostałam')),
                    const SizedBox(width: 10),
                    Expanded(child: _stat('⏳', '${app.robuxWaiting}', 'Robux czeka')),
                  ]),
                  const SizedBox(height: 10),
                  Btn('Skarbiec Robux', () => _go(const RobuxScreen()), kind: BtnKind.success, expand: true),
                  const SizedBox(height: 18),
                  // ---------- progress ----------
                  Text('Moje postępy', style: baloo(26, color: Colors.white)),
                  const SizedBox(height: 6),
                  Row(children: [
                    Expanded(child: _stat('🪐', '${app.planetsDone}/10', 'planety tabliczki')),
                    const SizedBox(width: 10),
                    Expanded(child: _stat('🌲', '${app.themesDone}/${themePlanets.length}', 'planety wiedzy')),
                  ]),
                  const SizedBox(height: 10),
                  Row(children: [
                    Expanded(child: _stat('⭐', '${app.totalStars}', 'gwiazdek')),
                    const SizedBox(width: 10),
                    Expanded(child: _stat('🚀', '${app.lessonsTotal}', pl(app.lessonsTotal, ['misja', 'misje', 'misji']))),
                  ]),
                  const SizedBox(height: 10),
                  Row(children: [
                    Expanded(child: _stat('✅', '${app.okTotal}', 'dobrych odpowiedzi')),
                    const SizedBox(width: 10),
                    Expanded(child: _stat('🔥', '${app.streak()}', 'dni z rzędu')),
                  ]),
                  const SizedBox(height: 18),
                  // ---------- badges ----------
                  Text('Moje odznaki · ${app.badges.length}/${AppState.badgeList.length}', style: baloo(26, color: Colors.white)),
                  const SizedBox(height: 6),
                  Panel(
                    padding: const EdgeInsets.all(12),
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
                                      ? const RadialGradient(colors: [Color(0xFFFFF1B8), Color(0xFFFFC928)])
                                      : null,
                                  color: app.badges.contains(b.$1) ? null : C.line,
                                ),
                                child: Text(app.badges.contains(b.$1) ? b.$2 : '🔒', style: const TextStyle(fontSize: 26)),
                              ),
                              const SizedBox(height: 4),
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
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        child: Row(children: [
          Text(icon, style: const TextStyle(fontSize: 28)),
          const SizedBox(width: 8),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(value, style: baloo(26))),
              Text(label, maxLines: 2, style: nunito(12, weight: FontWeight.w700, color: C.muted)),
            ]),
          ),
        ]),
      );
}
