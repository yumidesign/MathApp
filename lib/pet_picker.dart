import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'pet.dart';
import 'sound.dart';
import 'state.dart';
import 'theme.dart';
import 'widgets.dart';
import 'world.dart';

/// Choose a creature and give it a name. Writes straight to [app].
class PetPicker extends StatefulWidget {
  final bool showPreview;
  const PetPicker({super.key, this.showPreview = true});
  @override
  State<PetPicker> createState() => _PetPickerState();
}

class _PetPickerState extends State<PetPicker> {
  late final TextEditingController _name = TextEditingController(text: app.petName);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _setName(String v) {
    final n = v.trim();
    app.petName = n.isEmpty ? 'Lumi' : (n.length > 14 ? n.substring(0, 14) : n);
    app.save();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final stage = petStage(app.planetsDone);
        final sp = mySpecies;
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (widget.showPreview) ...[
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              transitionBuilder: (c, a) => ScaleTransition(scale: Tween(begin: .7, end: 1.0).animate(a), child: c),
              child: Center(
                key: ValueKey(sp.id),
                child: LumiView(stage: stage == 0 ? 2 : stage, size: 190, kind: sp.id, interactive: true),
              ),
            ),
            Text(sp.type, textAlign: TextAlign.center, style: baloo(28, color: Colors.white)),
            Text(sp.about, textAlign: TextAlign.center, style: nunito(15, color: Colors.white70)),
            const SizedBox(height: 14),
          ],
          GridView.count(
            crossAxisCount: 4,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: .78,
            children: [
              for (final s in species)
                GestureDetector(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    app.petKind = s.id;
                    app.save();
                    Sfx.pet(s.id);
                    Sfx.say('Cześć! Jestem ${app.petName}!');
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                      color: s.id == sp.id ? s.color.withValues(alpha: .35) : Colors.white.withValues(alpha: .08),
                      border: Border.all(color: s.id == sp.id ? C.coin : Colors.white24, width: s.id == sp.id ? 3 : 1.5),
                    ),
                    child: Column(children: [
                      Expanded(child: Image.asset(petAsset(2, s.id))),
                      Text(s.type.split(' ').last, // short name: stworek, kotek, smok, lis
                          maxLines: 1,
                          style: nunito(13, weight: FontWeight.w900, color: Colors.white)),
                    ]),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Text('Jak ma się nazywać?', style: nunito(17, weight: FontWeight.w900, color: Colors.white)),
          const SizedBox(height: 6),
          TextField(
            controller: _name,
            maxLength: 14,
            textCapitalization: TextCapitalization.words,
            style: baloo(26),
            onChanged: _setName,
            onSubmitted: _setName,
            decoration: InputDecoration(
              counterText: '',
              hintText: 'Lumi',
              filled: true,
              fillColor: C.card,
              contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
              suffixIcon: _name.text != 'Lumi'
                  ? IconButton(
                      tooltip: 'Wróć do „Lumi”',
                      icon: const Icon(Icons.refresh_rounded),
                      onPressed: () {
                        _name.text = 'Lumi';
                        _setName('Lumi');
                      },
                    )
                  : null,
            ),
          ),
          const SizedBox(height: 6),
          Text('Wpisz dowolne imię albo zostaw „Lumi”.', style: nunito(14, color: Colors.white60)),
        ]);
      },
    );
  }
}

class PetPickerScreen extends StatelessWidget {
  const PetPickerScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(padding: const EdgeInsets.fromLTRB(16, 10, 16, 30), children: [
              Row(children: [
                CloseBtn(onTap: () => Navigator.of(context).pop(), label: '‹'),
                const SizedBox(width: 12),
                Expanded(child: Text('Moje zwierzątko', style: baloo(32, color: Colors.white))),
              ]),
              const SizedBox(height: 6),
              const PetPicker(),
              const SizedBox(height: 10),
              Text('Możesz zmienić zwierzątko w każdej chwili — przemiany i postępy zostają.',
                  textAlign: TextAlign.center, style: nunito(14, color: Colors.white60)),
              const SizedBox(height: 14),
              Btn('Gotowe!', () => Navigator.of(context).pop(), kind: BtnKind.success, expand: true),
            ]),
          ),
        ),
      ),
    );
  }
}
