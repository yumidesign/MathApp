import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'i18n.dart';
import 'state.dart';
import 'theme.dart';

/// Row of language chips. Changing the language rebuilds the whole app.
class LanguagePicker extends StatelessWidget {
  final bool dark;
  const LanguagePicker({super.key, this.dark = true});
  @override
  Widget build(BuildContext context) {
    return Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.center, children: [
      for (final (code, name, flag) in languages)
        GestureDetector(
          onTap: () {
            if (app.lang == code) return;
            HapticFeedback.selectionClick();
            app.lang = code;
            app.save();
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(99),
              color: app.lang == code ? C.gem : (dark ? Colors.white.withValues(alpha: .1) : C.bg),
              border: Border.all(color: app.lang == code ? C.coin : (dark ? Colors.white24 : C.line), width: 2),
            ),
            child: Text('$flag $name',
                style: nunito(14, weight: FontWeight.w800, color: app.lang == code || dark ? Colors.white : C.ink)),
          ),
        ),
    ]);
  }
}
