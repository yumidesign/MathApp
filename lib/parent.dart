import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'state.dart';
import 'theme.dart';
import 'widgets.dart';

/// Parent panel — in Ukrainian. Baloo 2 has no Cyrillic, so headings use Nunito Black.
TextStyle _h(double size) => nunito(size, weight: FontWeight.w900, height: 1.15);

class ParentScreen extends StatefulWidget {
  const ParentScreen({super.key});
  @override
  State<ParentScreen> createState() => _ParentScreenState();
}

class _ParentScreenState extends State<ParentScreen> {
  bool unlocked = false;
  String pinVal = '';
  bool pinWrong = false;

  final nameC = TextEditingController(text: app.name);
  final ptsC = TextEditingController(text: '${app.ratePts}');
  final robC = TextEditingController(text: '${app.rateRobux}');
  final plusC = TextEditingController(text: '${app.plus}');
  final minusC = TextEditingController(text: '${app.minus}');
  final pinC = TextEditingController();
  final impC = TextEditingController();
  String saveMsg = '', copyMsg = '', impMsg = '';

  @override
  void dispose() {
    for (final c in [nameC, ptsC, robC, plusC, minusC, pinC, impC]) {
      c.dispose();
    }
    super.dispose();
  }

  void _pinKey(String k) => setState(() {
        pinWrong = false;
        if (k == 'del') {
          if (pinVal.isNotEmpty) pinVal = pinVal.substring(0, pinVal.length - 1);
        } else if (k == 'ok') {
          if (pinVal == app.pin) {
            unlocked = true;
          } else {
            pinWrong = true;
            pinVal = '';
          }
        } else if (pinVal.length < 6) {
          pinVal += k;
        }
      });

  void _save() {
    final p = pinC.text.trim();
    if (p.isNotEmpty && !RegExp(r'^\d{4,6}$').hasMatch(p)) {
      setState(() => saveMsg = 'PIN — від 4 до 6 цифр');
      return;
    }
    app.name = nameC.text.trim().length > 20 ? nameC.text.trim().substring(0, 20) : nameC.text.trim();
    app.ratePts = (int.tryParse(ptsC.text) ?? 1500).clamp(100, 1000000);
    app.rateRobux = (int.tryParse(robC.text) ?? 400).clamp(1, 100000);
    app.plus = (int.tryParse(plusC.text) ?? 10).clamp(1, 50);
    app.minus = (int.tryParse(minusC.text) ?? 2).clamp(0, 20);
    if (p.isNotEmpty) {
      app.pin = p;
      app.pinSet = true;
      pinC.clear();
    }
    app.save();
    setState(() => saveMsg = 'Збережено ✓');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: C.bg,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListenableBuilder(
              listenable: app,
              builder: (context, _) => ListView(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 34),
                children: unlocked ? _panel() : _lock(),
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _lock() => [
        Panel(
          child: Column(children: [
            Text('Для батьків', style: _h(28)),
            const SizedBox(height: 6),
            Text(app.pinSet ? 'Введіть PIN' : 'Введіть PIN (спочатку: 1234)', style: nunito(16, color: C.muted)),
            const SizedBox(height: 14),
            Text(pinWrong ? '✕' : (pinVal.isEmpty ? '····' : '•' * pinVal.length),
                style: baloo(52, color: pinWrong ? C.bad : C.sky)),
            const SizedBox(height: 14),
            Keypad(onKey: _pinKey),
            const SizedBox(height: 14),
            Btn('Назад', () => Navigator.of(context).pop(), kind: BtnKind.secondary),
          ]),
        ),
      ];

  Widget _field(String label, TextEditingController c, {bool number = false, String? hint}) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: nunito(14, weight: FontWeight.w700)),
          const SizedBox(height: 4),
          TextField(
            controller: c,
            keyboardType: number ? TextInputType.number : TextInputType.text,
            inputFormatters: number ? [FilteringTextInputFormatter.digitsOnly] : null,
            style: nunito(16),
            decoration: InputDecoration(
              hintText: hint,
              isDense: true,
              filled: true,
              fillColor: C.bg,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: C.line, width: 2)),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: C.line, width: 2)),
            ),
          ),
        ],
      );

  List<Widget> _panel() {
    final mon = mondayOf(DateTime.now());
    const wd = ['Пн', 'Вт', 'Ср', 'Чт', 'Пт', 'Сб', 'Нд'];
    final weekDays = [for (var i = 0; i < 7; i++) mon.add(Duration(days: i))];
    final logs = weekDays.map((d) => app.days[ymd(d)]).toList();
    final lessons = logs.where((d) => d?.lesson ?? false).length;
    final ok = logs.fold<int>(0, (s, d) => s + (d?.ok ?? 0));
    final bad = logs.fold<int>(0, (s, d) => s + (d?.bad ?? 0));
    final mins = logs.fold<int>(0, (s, d) => s + (d?.min ?? 0));
    final weak = app.stats.entries.where((e) => e.value[1] > 0).toList()
      ..sort((a, b) => (b.value[1] - b.value[0]).compareTo(a.value[1] - a.value[0]));
    final weakTxt = weak.take(8).map((e) {
      final p = e.key.split('x');
      return '${p[0]} × ${p[1]} (${e.value[1]} пом.)';
    }).join(', ');
    final code = app.backupCode();

    return [
      Row(children: [
        Expanded(child: Text('Для батьків', style: _h(28))),
        Btn('Вийти', () => Navigator.of(context).pop(), kind: BtnKind.secondary),
      ]),
      const SizedBox(height: 12),
      Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const CoinIcon(size: 34),
            const SizedBox(width: 8),
            Text('${app.bal} балів', style: _h(26)),
          ]),
          const SizedBox(height: 4),
          Text('За цей тиждень: ${app.weekPts()} · уроків: $lessons із 7', style: nunito(14, weight: FontWeight.w700, color: C.muted)),
          Text('Планета ${app.currentPlanet} із 10 · пройдено планет: ${app.planetsDone} · значків: ${app.badges.length} із ${AppState.badgeList.length}',
              style: nunito(14, weight: FontWeight.w700, color: C.muted)),
          const SizedBox(height: 12),
          Text(app.robuxHint() /* Polish hint as daughter sees it */, style: nunito(14, color: C.muted)),
          const SizedBox(height: 10),
          if (app.pending.isEmpty)
            Text('Запитів на Robux немає.', style: nunito(15, weight: FontWeight.w700))
          else ...[
            Text('Чекає на вас:', style: nunito(16, weight: FontWeight.w800, color: C.red)),
            const SizedBox(height: 6),
            for (var i = 0; i < app.pending.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: C.okBg, borderRadius: BorderRadius.circular(14)),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('${app.pending[i]['robux']} Robux · списано ${app.pending[i]['pts']} балів · ${app.pending[i]['d']}',
                        style: nunito(15, weight: FontWeight.w800)),
                    const SizedBox(height: 8),
                    Row(children: [
                      Expanded(child: Btn('Купила ✓', () => setState(() => app.confirmRequest(i)), kind: BtnKind.success, expand: true, cyrillic: true)),
                      const SizedBox(width: 8),
                      Expanded(child: Btn('Скасувати', () => setState(() => app.cancelRequest(i)), kind: BtnKind.secondary, expand: true, cyrillic: true)),
                    ]),
                  ]),
                ),
              ),
            Text('«Скасувати» повертає бали доньці.', style: nunito(13, color: C.muted)),
          ],
          const SizedBox(height: 8),
          Text('Robux купуєте ви — застосунок лише списує бали й зберігає історію.', style: nunito(14, color: C.muted)),
        ]),
      ),
      const SizedBox(height: 12),
      Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Цей тиждень', style: nunito(17, weight: FontWeight.w800)),
          const SizedBox(height: 8),
          Row(children: [
            for (var i = 0; i < 7; i++)
              Expanded(
                child: Container(
                  margin: EdgeInsets.only(left: i == 0 ? 0 : 5),
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  decoration: BoxDecoration(
                    color: (logs[i]?.lesson ?? false) ? C.okBg : C.bg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(children: [
                    Text(wd[i], style: nunito(13, weight: FontWeight.w700)),
                    Text((logs[i]?.lesson ?? false) ? '✓' : '·', style: nunito(20, weight: FontWeight.w900, color: C.ok)),
                    Text('${logs[i]?.pts ?? 0}', style: nunito(11, color: C.muted)),
                  ]),
                ),
              ),
          ]),
          const SizedBox(height: 8),
          Text(
              'Точність: ${ok + bad == 0 ? '—' : '${(ok * 100 / (ok + bad)).round()}%'} · хвилин за тиждень: $mins',
              style: nunito(14, weight: FontWeight.w700, color: C.muted)),
        ]),
      ),
      const SizedBox(height: 12),
      Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Таблиця множення', style: nunito(17, weight: FontWeight.w800)),
          const SizedBox(height: 8),
          for (final t in tableOrder)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(children: [
                SizedBox(width: 40, child: Text('×$t', style: nunito(16, weight: FontWeight.w800))),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(9),
                    child: LinearProgressIndicator(
                      value: app.mastery(t),
                      minHeight: 10,
                      backgroundColor: C.line,
                      valueColor: AlwaysStoppedAnimation(app.mastery(t) >= .8 ? C.ok : C.sky),
                    ),
                  ),
                ),
                SizedBox(
                  width: 92,
                  child: Text(app.intro.contains(t) ? '${(app.mastery(t) * 100).round()}%' : 'ще не почали',
                      textAlign: TextAlign.right, style: nunito(13, color: C.muted)),
                ),
              ]),
            ),
          const SizedBox(height: 8),
          Text('Найчастіші помилки: ${weakTxt.isEmpty ? 'поки немає' : weakTxt}', style: nunito(14, color: C.bad)),
        ]),
      ),
      const SizedBox(height: 12),
      Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Історія (куплено)', style: nunito(17, weight: FontWeight.w800)),
          const SizedBox(height: 6),
          Text(
              app.log.isEmpty
                  ? 'Ще не було.'
                  : app.log.reversed.map((l) => '${l['d']}: −${l['pts']} балів → ${l['robux']} Robux').join('\n'),
              style: nunito(15)),
        ]),
      ),
      const SizedBox(height: 12),
      Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Налаштування', style: nunito(17, weight: FontWeight.w800)),
          const SizedBox(height: 10),
          _field("Ім'я доньки", nameC),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(child: _field('Балів для обміну', ptsC, number: true)),
            const SizedBox(width: 10),
            Expanded(child: _field('Скільки Robux', robC, number: true)),
          ]),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(child: _field('+ за правильну', plusC, number: true)),
            const SizedBox(width: 10),
            Expanded(child: _field('− за помилку', minusC, number: true)),
          ]),
          const SizedBox(height: 10),
          _field('Новий PIN (4–6 цифр)', pinC, number: true, hint: 'не змінювати'),
          const SizedBox(height: 12),
          Row(children: [
            Btn('Зберегти', _save),
            const SizedBox(width: 12),
            Expanded(child: Text(saveMsg, style: nunito(14, color: C.muted))),
          ]),
        ]),
      ),
      const SizedBox(height: 12),
      Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Резервна копія', style: nunito(17, weight: FontWeight.w800)),
          const SizedBox(height: 6),
          Text(
              'Бали зберігаються лише на цьому телефоні. Раз на тиждень копіюйте код і зберігайте його собі (наприклад, у нотатки). '
              'Якщо дані зникнуть або донька перейде на інший телефон — вставте код нижче. Підходить і код із браузерної версії.',
              style: nunito(14, color: C.muted)),
          const SizedBox(height: 10),
          Row(children: [
            Btn('Скопіювати код', () async {
              await Clipboard.setData(ClipboardData(text: code));
              if (mounted) setState(() => copyMsg = 'Скопійовано ✓');
            }, kind: BtnKind.secondary),
            const SizedBox(width: 12),
            Expanded(child: Text(copyMsg, style: nunito(14, color: C.muted))),
          ]),
          const SizedBox(height: 12),
          _field('Відновити з коду', impC, hint: 'Вставте код резервної копії'),
          const SizedBox(height: 10),
          Row(children: [
            Btn('Відновити', () {
              final okR = app.restore(impC.text);
              setState(() => impMsg = okR ? 'Відновлено ✓' : 'Код не підходить');
            }, kind: BtnKind.secondary),
            const SizedBox(width: 12),
            Expanded(child: Text(impMsg, style: nunito(14, color: C.muted))),
          ]),
        ]),
      ),
    ];
  }
}
