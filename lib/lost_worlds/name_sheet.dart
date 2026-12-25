import 'package:flutter/material.dart';

import '../i18n.dart';
import 'tokens.dart';
import 'ui.dart';
import 'worlds.dart';

/// Slides up after hatching: the child gives the newborn a name (a suggestion is already there).
class NameSheet extends StatefulWidget {
  final Biome biome;
  final ValueChanged<String> onDone;
  const NameSheet({super.key, required this.biome, required this.onDone});
  @override
  State<NameSheet> createState() => _NameSheetState();
}

class _NameSheetState extends State<NameSheet> {
  late final _text = TextEditingController(text: widget.biome.defaultName);
  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _done() => widget.onDone(_text.text.trim().isEmpty ? widget.biome.defaultName : _text.text);

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom, safe = MediaQuery.paddingOf(context).bottom;
    return Align(
      alignment: Alignment.bottomCenter,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 1, end: 0),
        duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : OT.sheet,
        curve: OT.easeOut,
        builder: (_, v, child) => FractionalTranslation(translation: Offset(0, v), child: child),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 520),
          padding: EdgeInsets.fromLTRB(OT.s24, OT.s24, OT.s24, OT.s24 + (bottom > 0 ? bottom : safe)),
          decoration: const BoxDecoration(
              color: OT.surface, border: Border(top: BorderSide(color: OT.line, width: 1.5)), borderRadius: BorderRadius.vertical(top: Radius.circular(OT.r28))),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(tr('{0}\njest już z tobą!', [widget.biome.creature]), textAlign: TextAlign.center, style: OT.h2()),
            const SizedBox(height: OT.s4),
            Text(tr('Jak ma na imię?'), textAlign: TextAlign.center, style: OT.body(OT.textMuted)),
            const SizedBox(height: OT.s16),
            NameField(controller: _text, onDone: _done),
            const SizedBox(height: OT.s16),
            OButton(tr('Witaj w domu!'), onTap: _done),
          ]),
        ),
      ),
    );
  }
}
