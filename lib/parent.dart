import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'i18n.dart';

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
  final pocketC = TextEditingController(text: '${app.ratePocket}');
  final pinC = TextEditingController();
  final impC = TextEditingController();
  String saveMsg = '', copyMsg = '', impMsg = '';

  @override
  void dispose() {
    for (final c in [nameC, ptsC, robC, plusC, minusC, pinC, impC, pocketC]) {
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
      setState(() => saveMsg = tr('PIN — від 4 до 6 цифр'));
      return;
    }
    app.name = nameC.text.trim().length > 20 ? nameC.text.trim().substring(0, 20) : nameC.text.trim();
    app.ratePts = (int.tryParse(ptsC.text) ?? 1500).clamp(100, 1000000);
    app.rateRobux = (int.tryParse(robC.text) ?? 400).clamp(1, 100000);
    app.ratePocket = (int.tryParse(pocketC.text) ?? 100).clamp(1, 100000);
    app.plus = (int.tryParse(plusC.text) ?? 10).clamp(1, 50);
    app.minus = (int.tryParse(minusC.text) ?? 2).clamp(0, 20);
    if (p.isNotEmpty) {
      app.pin = p;
      app.pinSet = true;
      pinC.clear();
    }
    app.save();
    setState(() => saveMsg = tr('Збережено ✓'));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: C.bg,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: 560),
            child: ListenableBuilder(
              listenable: app,
              builder: (context, _) => ListView(
                padding: EdgeInsets.fromLTRB(18, 12, 18, 34),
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
            Text(tr('Для батьків'), style: _h(28)),
            SizedBox(height: 6),
            Text(app.pinSet ? tr('Введіть PIN') : tr('Введіть PIN (спочатку: 1234)'), style: nunito(16, color: C.muted)),
            SizedBox(height: 14),
            Text(pinWrong ? '✕' : (pinVal.isEmpty ? '····' : '•' * pinVal.length),
                style: baloo(52, color: pinWrong ? C.bad : C.sky)),
            SizedBox(height: 14),
            Keypad(onKey: _pinKey),
            SizedBox(height: 14),
            Btn(tr('Назад'), () => Navigator.of(context).pop(), kind: BtnKind.secondary),
          ]),
        ),
      ];

  Widget _field(String label, TextEditingController c, {bool number = false, String? hint}) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: nunito(14, weight: FontWeight.w700)),
          SizedBox(height: 4),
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
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: C.line, width: 2)),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: C.line, width: 2)),
            ),
          ),
        ],
      );

  Widget _rewardsPanel() {
    Widget sw(String title, bool v, ValueChanged<bool> on) => SwitchListTile(
          contentPadding: EdgeInsets.zero,
          value: v,
          onChanged: (x) => setState(() {
            on(x);
            app.save();
          }),
          title: Text(title, style: nunito(16, weight: FontWeight.w800)),
        );
    return Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(tr('Нагороди і курс обміну'), style: nunito(17, weight: FontWeight.w800)),
        Text(tr('Дитина бачить ці нагороди в «Магазині нагород» і обирає, на що витратити бали.'),
            style: nunito(13, color: C.muted)),
        SizedBox(height: 8),
        sw('💎 Robux', app.robuxOn, (x) => app.robuxOn = x),
        if (app.robuxOn) ...[
          Row(children: [
            Expanded(child: _field(tr('Балів для обміну'), ptsC, number: true)),
            SizedBox(width: 10),
            Expanded(child: _field(tr('Скільки Robux'), robC, number: true)),
          ]),
          SizedBox(height: 4),
          Text(tr('Більші пакети (800, 1700, 4500) автоматично дешевші на 5–15%.'), style: nunito(13, color: C.muted)),
        ],
        sw(tr('🪙 Кишенькові'), app.pocketOn, (x) => app.pocketOn = x),
        if (app.pocketOn) ...[
          _field(tr('Балів за 1 zł'), pocketC, number: true),
          SizedBox(height: 4),
          Text(tr('Дитина бачить 5, 10 і 20 zł за цим курсом.'), style: nunito(13, color: C.muted)),
        ],
        SizedBox(height: 10),
        Btn(tr('Зберегти курс'), _save, kind: BtnKind.secondary, cyrillic: true),
        SizedBox(height: 14),
        Text(tr('🎁 Свої нагороди'), style: nunito(16, weight: FontWeight.w900)),
        SizedBox(height: 6),
        for (final r in app.rewards)
          Container(
            margin: EdgeInsets.only(bottom: 8),
            padding: EdgeInsets.fromLTRB(12, 6, 4, 6),
            decoration: BoxDecoration(color: C.bg, borderRadius: BorderRadius.circular(14)),
            child: Row(children: [
              Text('${r['emoji']}', style: TextStyle(fontSize: 24)),
              SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(tr(r['title'] as String), style: nunito(15, weight: FontWeight.w800)),
                  Text(tr('{0} балів', [r['cost']]), style: nunito(13, weight: FontWeight.w700, color: C.coinDark)),
                ]),
              ),
              Switch(
                value: r['on'] == true,
                onChanged: (x) => setState(() {
                  r['on'] = x;
                  app.save();
                }),
              ),
              IconButton(icon: Icon(Icons.edit_rounded), tooltip: tr('Змінити'), onPressed: () => _editReward(r)),
            ]),
          ),
        Row(children: [
          Expanded(child: Btn(tr('+ Додати нагороду'), () => _editReward(null), kind: BtnKind.success, cyrillic: true)),
        ]),
        SizedBox(height: 6),
        TextButton(
          onPressed: () => setState(() {
            app.rewards = AppState.defaultRewards();
            app.save();
          }),
          child: Text(tr('Повернути стандартний список'), style: nunito(14, weight: FontWeight.w800, color: C.muted)),
        ),
      ]),
    );
  }

  Future<void> _editReward(Map<String, dynamic>? r) async {
    final titleC = TextEditingController(text: r == null ? '' : tr(r['title'] as String));
    final emojiC = TextEditingController(text: r == null ? '🎁' : r['emoji'] as String);
    final costC = TextEditingController(text: r == null ? '500' : '${r['cost']}');
    final res = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(r == null ? tr('Нова нагорода') : tr('Змінити нагороду'), style: nunito(20, weight: FontWeight.w900)),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Row(children: [
            SizedBox(width: 70, child: _field(tr('Значок'), emojiC)),
            SizedBox(width: 10),
            Expanded(child: _field(tr('Назва'), titleC)),
          ]),
          SizedBox(height: 10),
          _field(tr('Ціна в балах'), costC, number: true),
        ]),
        actions: [
          if (r != null)
            TextButton(onPressed: () => Navigator.of(ctx).pop('del'), child: Text(tr('Видалити'), style: TextStyle(color: C.bad))),
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: Text(tr('Скасувати'))),
          TextButton(onPressed: () => Navigator.of(ctx).pop('ok'), child: Text(tr('Зберегти'))),
        ],
      ),
    );
    if (!mounted) return;
    setState(() {
      if (res == 'del' && r != null) app.rewards.remove(r);
      if (res == 'ok' && titleC.text.trim().isNotEmpty) {
        final cost = (int.tryParse(costC.text) ?? 500).clamp(1, 1000000);
        final emoji = emojiC.text.trim().isEmpty ? '🎁' : emojiC.text.trim();
        if (r == null) {
          app.rewards.add({'id': 'c${DateTime.now().millisecondsSinceEpoch}', 'emoji': emoji, 'title': titleC.text.trim(), 'cost': cost, 'on': true});
        } else {
          // keep the translatable default title if the parent didn't change it
          if (titleC.text.trim() != tr(r['title'] as String)) r['title'] = titleC.text.trim();
          r['emoji'] = emoji;
          r['cost'] = cost;
        }
      }
      app.save();
    });
    titleC.dispose();
    emojiC.dispose();
    costC.dispose();
  }

  List<Widget> _panel() {
    final mon = mondayOf(DateTime.now());
    final wd = [tr('Пн'), tr('Вт'), tr('Ср'), tr('Чт'), tr('Пт'), tr('Сб'), tr('Нд')];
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
      return tr('{0} × {1} ({2} пом.)', [p[0], p[1], e.value[1]]);
    }).join(', ');
    final code = app.backupCode();

    return [
      Row(children: [
        Expanded(child: Text(tr('Для батьків'), style: _h(28))),
        Btn(tr('Вийти'), () => Navigator.of(context).pop(), kind: BtnKind.secondary),
      ]),
      SizedBox(height: 12),
      Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            CoinIcon(size: 34),
            SizedBox(width: 8),
            Text(tr('{0} балів', [app.bal]), style: _h(26)),
          ]),
          SizedBox(height: 4),
          Text(tr('За цей тиждень: {0} · уроків: {1} із 7', [app.weekPts(), lessons]), style: nunito(14, weight: FontWeight.w700, color: C.muted)),
          Text(tr('Планета {0} із 10 · пройдено планет: {1} · значків: {2} із {3}', [app.currentPlanet, app.planetsDone, app.badges.length, AppState.badgeList.length]),
              style: nunito(14, weight: FontWeight.w700, color: C.muted)),
          SizedBox(height: 12),
          Text(app.robuxHint() /* Polish hint as daughter sees it */, style: nunito(14, color: C.muted)),
          SizedBox(height: 10),
          if (app.pending.isEmpty)
            Text(tr('Запитів на нагороди немає.'), style: nunito(15, weight: FontWeight.w700))
          else ...[
            Text(tr('Чекає на вас:'), style: nunito(16, weight: FontWeight.w800, color: C.red)),
            SizedBox(height: 6),
            for (var i = 0; i < app.pending.length; i++)
              Padding(
                padding: EdgeInsets.only(bottom: 10),
                child: Container(
                  padding: EdgeInsets.all(12),
                  decoration: BoxDecoration(color: C.okBg, borderRadius: BorderRadius.circular(14)),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(tr('{0} · списано {1} балів · {2}', [AppState.rewardLabel(app.pending[i]), app.pending[i]['pts'], app.pending[i]['d']]),
                        style: nunito(15, weight: FontWeight.w800)),
                    SizedBox(height: 8),
                    Row(children: [
                      Expanded(child: Btn(tr('Видано ✓'), () => setState(() => app.confirmRequest(i)), kind: BtnKind.success, expand: true, cyrillic: true)),
                      SizedBox(width: 8),
                      Expanded(child: Btn(tr('Скасувати'), () => setState(() => app.cancelRequest(i)), kind: BtnKind.secondary, expand: true, cyrillic: true)),
                    ]),
                  ]),
                ),
              ),
            Text(tr('«Скасувати» повертає бали доньці.'), style: nunito(13, color: C.muted)),
          ],
          SizedBox(height: 8),
          Text(tr('Нагороди видаєте ви — застосунок лише списує бали й зберігає історію.'), style: nunito(14, color: C.muted)),
        ]),
      ),
      SizedBox(height: 12),
      Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(tr('Цей тиждень'), style: nunito(17, weight: FontWeight.w800)),
          SizedBox(height: 8),
          Row(children: [
            for (var i = 0; i < 7; i++)
              Expanded(
                child: Container(
                  margin: EdgeInsets.only(left: i == 0 ? 0 : 5),
                  padding: EdgeInsets.symmetric(vertical: 6),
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
          SizedBox(height: 8),
          Text(
              tr('Точність: {0} · хвилин за тиждень: {1}', [ok + bad == 0 ? '—' : '${(ok * 100 / (ok + bad)).round()}%', mins]),
              style: nunito(14, weight: FontWeight.w700, color: C.muted)),
        ]),
      ),
      SizedBox(height: 12),
      Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(tr('Таблиця множення'), style: nunito(17, weight: FontWeight.w800)),
          SizedBox(height: 8),
          for (final t in tableOrder)
            Padding(
              padding: EdgeInsets.symmetric(vertical: 3),
              child: Row(children: [
                SizedBox(width: 40, child: Text('×${t}', style: nunito(16, weight: FontWeight.w800))),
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
                  child: Text(app.intro.contains(t) ? '${(app.mastery(t) * 100).round()}%' : tr('ще не почали'),
                      textAlign: TextAlign.right, style: nunito(13, color: C.muted)),
                ),
              ]),
            ),
          SizedBox(height: 8),
          Text(tr('Найчастіші помилки: {0}', [weakTxt.isEmpty ? tr('поки немає') : weakTxt]), style: nunito(14, color: C.bad)),
        ]),
      ),
      SizedBox(height: 12),
      Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(tr('Історія (куплено)'), style: nunito(17, weight: FontWeight.w800)),
          SizedBox(height: 6),
          Text(
              app.log.isEmpty
                  ? tr('Ще не було.')
                  : app.log.reversed.map((l) => tr('{0}: −{1} балів → {2}', [l['d'], l['pts'], AppState.rewardLabel(l)])).join('\n'),
              style: nunito(15)),
        ]),
      ),
      SizedBox(height: 12),
      _rewardsPanel(),
      SizedBox(height: 12),
      Panel(
        color: Color(0xFFFFF1EE),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(tr('🛠 Режим розробника'), style: nunito(17, weight: FontWeight.w800)),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: app.dev,
            onChanged: (x) => setState(() {
              app.dev = x;
              app.save();
            }),
            title: Text(tr('Усе відкрито + кнопка «⏭ DEV» в уроках'), style: nunito(16, weight: FontWeight.w800)),
            subtitle: Text(tr('Кнопка одразу завершує місію на 3 зірки. Вимкніть перед тим, як дати телефон дитині.'),
                style: nunito(13, color: C.muted)),
          ),
          if (app.dev)
            Btn(tr('Позначити всі місії пройденими'), () async {
              final ok = await showDialog<bool>(
                context: context,
                builder: (c) => AlertDialog(
                  title: Text(tr('Позначити всі місії пройденими?')),
                  content: Text(tr('Усі планети отримають по 3 зірки. Звірятко виросте. Повернути назад можна кнопкою «Скинути зірки місій».')),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(c, false), child: Text(tr('Скасувати'))),
                    TextButton(onPressed: () => Navigator.pop(c, true), child: Text(tr('Так'))),
                  ],
                ),
              );
              if (ok == true) setState(app.devPassAll);
            }, kind: BtnKind.secondary, expand: true, cyrillic: true),
          if (app.dev) ...[
            SizedBox(height: 8),
            Btn(tr('Повернути прогрес до планети…'), () async {
              final n = await showDialog<int>(
                context: context,
                builder: (c) => SimpleDialog(
                  title: Text(tr('З якої планети продовжити?')),
                  children: [
                    for (var p = 1; p <= 10; p++)
                      SimpleDialogOption(
                        onPressed: () => Navigator.pop(c, p),
                        child: Text(tr('Планета {0}', [p]), style: nunito(16, weight: FontWeight.w700)),
                      ),
                  ],
                ),
              );
              if (n != null) setState(() => app.devRollbackTo(n));
            }, kind: BtnKind.secondary, expand: true, cyrillic: true),
          ],
          if (app.dev) ...[
            SizedBox(height: 8),
            Btn(tr('Скинути зірки місій'), () async {
              final ok = await showDialog<bool>(
                context: context,
                builder: (c) => AlertDialog(
                  title: Text(tr('Скинути зірки місій?')),
                  content: Text(tr('Усі місії знову стануть непройденими. Бали, нагороди й наліпки залишаться.')),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(c, false), child: Text(tr('Скасувати'))),
                    TextButton(onPressed: () => Navigator.pop(c, true), child: Text(tr('Так'))),
                  ],
                ),
              );
              if (ok == true) setState(app.devResetStars);
            }, kind: BtnKind.secondary, expand: true, cyrillic: true),
          ],
        ]),
      ),
      SizedBox(height: 12),
      Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(tr('Налаштування'), style: nunito(17, weight: FontWeight.w800)),
          SizedBox(height: 10),
          _field(tr('Ім\'я доньки'), nameC),
          SizedBox(height: 10),
          Row(children: [
            Expanded(child: _field(tr('+ за правильну'), plusC, number: true)),
            SizedBox(width: 10),
            Expanded(child: _field(tr('− за помилку'), minusC, number: true)),
          ]),
          SizedBox(height: 10),
          _field(tr('Новий PIN (4–6 цифр)'), pinC, number: true, hint: tr('не змінювати')),
          SizedBox(height: 12),
          Row(children: [
            Btn(tr('Зберегти'), _save),
            SizedBox(width: 12),
            Expanded(child: Text(saveMsg, style: nunito(14, color: C.muted))),
          ]),
        ]),
      ),
      SizedBox(height: 12),
      Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(tr('Резервна копія'), style: nunito(17, weight: FontWeight.w800)),
          SizedBox(height: 6),
          Text(
              tr('Бали зберігаються лише на цьому телефоні. Раз на тиждень копіюйте код і зберігайте його собі (наприклад, у нотатки). Якщо дані зникнуть або донька перейде на інший телефон — вставте код нижче. Підходить і код із браузерної версії.'),
              style: nunito(14, color: C.muted)),
          SizedBox(height: 10),
          Row(children: [
            Btn(tr('Скопіювати код'), () async {
              await Clipboard.setData(ClipboardData(text: code));
              if (mounted) setState(() => copyMsg = tr('Скопійовано ✓'));
            }, kind: BtnKind.secondary),
            SizedBox(width: 12),
            Expanded(child: Text(copyMsg, style: nunito(14, color: C.muted))),
          ]),
          SizedBox(height: 12),
          _field(tr('Відновити з коду'), impC, hint: tr('Вставте код резервної копії')),
          SizedBox(height: 10),
          Row(children: [
            Btn(tr('Відновити'), () {
              final okR = app.restore(impC.text);
              setState(() => impMsg = okR ? tr('Відновлено ✓') : tr('Код не підходить'));
            }, kind: BtnKind.secondary),
            SizedBox(width: 12),
            Expanded(child: Text(impMsg, style: nunito(14, color: C.muted))),
          ]),
        ]),
      ),
    ];
  }
}
