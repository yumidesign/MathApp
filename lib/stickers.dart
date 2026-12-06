import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'fx.dart';
import 'sound.dart';
import 'state.dart';
import 'theme.dart';
import 'widgets.dart';

/// Sticker packs: one per creature, 9 stickers each, every sticker has a short story.
class StickerPack {
  final String id, title;
  final Color color;
  final List<(String, String)> items; // title, story
  const StickerPack(this.id, this.title, this.color, this.items);
  String asset(int i) => 'assets/img/st_${id}_$i.webp';
}

const stickerPacks = [
  StickerPack('kot', 'Kosmiczny Kot', Color(0xFF6C4BFF), [
    ('Drzemka na księżycu', 'Kosmiczny Kot najbardziej lubi spać na rogalu księżyca. Mówi, że to najwygodniejszy hamak w całym kosmosie. Ciekawostka: księżyc nie świeci sam — odbija światło Słońca!'),
    ('Łowca gwiazd', 'Co noc Kot łapie siatką spadające gwiazdy. Nie zatrzymuje ich na zawsze — każdą wypuszcza, kiedy ktoś pomyśli życzenie.'),
    ('Kot astronauta', 'Ten hełm Kot dostał od prawdziwych astronautów. W kosmosie nie ma powietrza, więc bez hełmu nie da się oddychać — nawet kosmicznym kotom!'),
    ('Mleko z Drogi Mlecznej', 'Nasza galaktyka nazywa się Droga Mleczna, bo z Ziemi wygląda jak rozlane mleko na niebie. Kot sprawdził — smakuje gwiazdkami!'),
    ('Kryształowe pazurki', 'Pazurki Kota są z kryształu i świecą na turkusowo. Kot nigdy nie drapie nimi przyjaciół — używa ich tylko do rysowania gwiazdozbiorów.'),
    ('Kłębek-planeta', 'Kot bawi się małą planetą z pierścieniem jak kłębkiem włóczki. Saturn ma prawdziwe pierścienie — zrobione z lodu i kamyków.'),
    ('Surfing na komecie', 'Komety mają długie, świecące ogony. Kot surfuje na nich jak na desce i krzyczy: „Miauuu-hu!”.'),
    ('Mapa gwiazd', 'Na tej mapie Kot zaznacza wszystkie planety, które odwiedziłaś. Każda gwiazdka na mapie to jedna rozwiązana misja.'),
    ('Król Księżyców', 'Korona z księżyców to najważniejsza nagroda w galaktyce. Kot dostał ją za odwagę — i dzieli się nią z Tobą!'),
  ]),
  StickerPack('smok', 'Kryształowy Smok', Color(0xFF2FBF9A), [
    ('Pierwsze „dzień dobry”', 'Smok wykluł się z miętowego jajka i od razu się uśmiechnął. Pierwsze, co powiedział, to: „Ile jest 2 × 2?”.'),
    ('Ulubiony kryształ', 'Ten kryształ Smok znalazł w górach. Kryształy rosną bardzo powoli — niektóre przez tysiące lat!'),
    ('Bańki zamiast ognia', 'Ten smok nie zieje ogniem, tylko kolorowymi bańkami. Mówi, że tak jest milej i nikt się nie parzy.'),
    ('Drzemka na skarbie', 'Smoki lubią spać na monetach. Ten smok liczy je przed snem zamiast owieczek: dwa, cztery, sześć, osiem…'),
    ('Lot w chmurach', 'Chmury są zrobione z malutkich kropelek wody. Smok lata przez nie i wylatuje cały mokry — i bardzo szczęśliwy.'),
    ('Smoczy latawiec', 'W wietrzny dzień Smok puszcza latawiec. Gdy wiatr wieje mocno, latawiec leci wyżej — tak jak Ty z każdą misją!'),
    ('Pianki przy ognisku', 'Raz w roku Smok rozpala malutkie ognisko i piecze pianki dla przyjaciół. Zawsze robi ich tyle, żeby podzielić po równo.'),
    ('Smocze liczydło', 'Na liczydle Smok ćwiczy mnożenie. Pięć rzędów po pięć koralików to dwadzieścia pięć — sprawdź sama!'),
    ('Pod tęczą', 'Tęcza ma siedem kolorów: czerwony, pomarańczowy, żółty, zielony, niebieski, granatowy i fioletowy. Smok zna je wszystkie na pamięć.'),
  ]),
  StickerPack('lis', 'Słoneczny Lis', Color(0xFFFF9A2E), [
    ('Promyk słońca', 'Lis łapie promyki słońca w łapki. Światło ze Słońca leci do Ziemi około ośmiu minut!'),
    ('Latarnia', 'W ciemnym lesie Lis zapala gwiezdną latarnię, żeby nikt się nie zgubił. Zawsze wraca do domu przed kolacją.'),
    ('Taniec liści', 'Jesienią Lis skacze w kolorowe liście. Liście zmieniają kolor, bo drzewa przygotowują się do zimowego snu.'),
    ('Obserwator', 'Przez lornetkę Lis widzi bardzo daleko. Lisy mają świetny słuch — słyszą mysz pod śniegiem!'),
    ('Mól książkowy', 'Lis uwielbia czytać. Ulubiona książka? Atlas gwiazd z obrazkami. Czyta ją już piąty raz.'),
    ('Świetliki', 'Wieczorem Lis bawi się ze świetlikami. Świetliki świecą same — mają w brzuszkach małe latarenki.'),
    ('Zjeżdżalnia z tęczy', 'Po deszczu Lis zjeżdża po tęczy jak po zjeżdżalni. Wieje przy tym wszystkimi ogonami naraz!'),
    ('Złoty kompas', 'Kompas zawsze pokazuje północ. Lis używa go, żeby znaleźć drogę na kolejną planetę.'),
    ('Korona słońca', 'Najmądrzejszy lis dostaje słoneczną koronę. Każdy nowy ogon to nowa mądrość — ten ma ich już pięć!'),
  ]),
  StickerPack('lumi', 'Gwiezdny Lumi', Color(0xFFA78BFA), [
    ('Teleskop', 'Lumi patrzy przez teleskop na odległe galaktyki. Niektóre gwiazdy są tak daleko, że ich światło leci do nas tysiące lat.'),
    ('Rakieta', 'Lumi zbudował rakietę z pudełek i gwiazdek. Leci nią tylko na krótkie wycieczki — zawsze z zapiętym pasem.'),
    ('Baloniki-planety', 'Merkury, Wenus, Ziemia, Mars… Lumi ma balonik w kształcie każdej planety. W Układzie Słonecznym jest ich osiem.'),
    ('Słoik gwiazd', 'Lumi zbiera gwiazdki do słoika — po jednej za każdą dobrą odpowiedź. Słoik jest już prawie pełny!'),
    ('Kosmiczny basen', 'W kosmicznym basenie woda błyszczy jak galaktyka. Lumi pływa na kole i liczy przelatujące planety.'),
    ('Mały nauczyciel', 'Lumi rysuje na tablicy gwiazdy i planety. Mówi, że najlepiej uczy się, kiedy tłumaczy coś innym.'),
    ('Taniec z kometą', 'Kiedy Lumi jest szczęśliwy, tańczy z kometą. Kometa zostawia za sobą tęczowy ślad.'),
    ('Drzemka w chmurce', 'Po trudnej misji Lumi odpoczywa na puszystej chmurce. Odpoczynek jest ważny — mózg wtedy porządkuje, czego się nauczył.'),
    ('Gwiezdny tron', 'Tron z gwiazd dostaje ten, kto nigdy się nie poddaje. Lumi mówi: „Każdy błąd to krok do przodu!”.'),
  ]),
];

StickerPack packById(String id) => stickerPacks.firstWhere((p) => p.id == id, orElse: () => stickerPacks.first);

extension StickerState on AppState {
  int stickerCount(String pack) => stickers[pack] ?? 0;
  int get stickersTotal => stickers.values.fold(0, (a, b) => a + b);

  /// Gives the next sticker from the pack of the chosen creature (or any unfinished pack).
  (StickerPack, int)? awardSticker() {
    final order = [packById(petKind), ...stickerPacks.where((p) => p.id != petKind)];
    for (final p in order) {
      final n = stickerCount(p.id);
      if (n < p.items.length) {
        stickers[p.id] = n + 1;
        save();
        return (p, n);
      }
    }
    return null;
  }
}

// ---------------------------------------------------------------------------
// Album
// ---------------------------------------------------------------------------

class StickerAlbum extends StatefulWidget {
  const StickerAlbum({super.key});
  @override
  State<StickerAlbum> createState() => _StickerAlbumState();
}

class _StickerAlbumState extends State<StickerAlbum> {
  late String _pack = app.petKind;

  @override
  Widget build(BuildContext context) {
    final p = packById(_pack);
    final have = app.stickerCount(p.id);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SizedBox(
        height: 44,
        child: ListView(scrollDirection: Axis.horizontal, children: [
          for (final pk in stickerPacks)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: GestureDetector(
                onTap: () {
                  Sfx.tap();
                  setState(() => _pack = pk.id);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: pk.id == _pack ? pk.color : Colors.white.withValues(alpha: .1),
                    borderRadius: BorderRadius.circular(99),
                    border: Border.all(color: pk.id == _pack ? Colors.white : Colors.white24, width: 2),
                  ),
                  child: Text('${pk.title} ${app.stickerCount(pk.id)}/9',
                      style: nunito(14, weight: FontWeight.w900, color: Colors.white)),
                ),
              ),
            ),
        ]),
      ),
      const SizedBox(height: 10),
      Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [
            p.color.withValues(alpha: .45),
            const Color(0xFF1B1446),
          ]),
          border: Border.all(color: Colors.white24, width: 1.5),
        ),
        child: Column(children: [
          Row(children: [
            Expanded(child: Text(p.title, style: baloo(24, color: Colors.white))),
            Text('$have/9', style: baloo(22, color: C.coin)),
          ]),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(9),
            child: LinearProgressIndicator(
              value: have / 9,
              minHeight: 8,
              backgroundColor: Colors.white12,
              valueColor: const AlwaysStoppedAnimation(C.coin),
            ),
          ),
          const SizedBox(height: 10),
          GridView.count(
            crossAxisCount: 3,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            children: [
              for (var i = 0; i < 9; i++) _slot(p, i, i < have),
            ],
          ),
          const SizedBox(height: 6),
          Text(have < 9 ? 'Nową naklejkę dostajesz za każdą nową zaliczoną stację.' : 'Cały pak zebrany! 🎉',
              textAlign: TextAlign.center, style: nunito(13, weight: FontWeight.w700, color: Colors.white70)),
        ]),
      ),
    ]);
  }

  Widget _slot(StickerPack p, int i, bool owned) {
    final fresh = owned && !app.stickersSeen.contains('${p.id}$i');
    return GestureDetector(
      onTap: () {
        if (!owned) {
          Sfx.tap();
          return;
        }
        if (fresh) {
          app.stickersSeen.add('${p.id}$i');
          app.save();
        }
        showSticker(context, p, i).then((_) => setState(() {}));
      },
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: owned ? .08 : .04),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: owned ? Colors.white24 : Colors.white12, width: 1.5),
        ),
        padding: const EdgeInsets.all(6),
        child: Stack(alignment: Alignment.center, children: [
          if (owned)
            _Wobble(child: Image.asset(p.asset(i), filterQuality: FilterQuality.medium))
          else
            Opacity(
              opacity: .35,
              child: ColorFiltered(
                colorFilter: const ColorFilter.mode(Color(0xFF0E0A2A), BlendMode.srcATop),
                child: Image.asset(p.asset(i)),
              ),
            ),
          if (!owned) Text('${i + 1}', style: baloo(26, color: Colors.white38)),
          if (fresh)
            Positioned(
              top: 0,
              right: 0,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(color: C.red, borderRadius: BorderRadius.circular(99)),
                child: Text('NOWA', style: nunito(10, weight: FontWeight.w900, color: Colors.white)),
              ),
            ),
        ]),
      ),
    );
  }
}

/// Subtle idle tilt so stickers feel like real paper.
class _Wobble extends StatefulWidget {
  final Widget child;
  const _Wobble({required this.child});
  @override
  State<_Wobble> createState() => _WobbleState();
}

class _WobbleState extends State<_Wobble> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: Duration(milliseconds: 2600 + Random().nextInt(1200)))..repeat(reverse: true);
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        builder: (_, child) => Transform.rotate(angle: (Curves.easeInOut.transform(_c.value) - .5) * .08, child: child),
        child: widget.child,
      );
}

// ---------------------------------------------------------------------------
// Popup: the sticker flies in, peels with a 3D tilt, then the story appears.
// ---------------------------------------------------------------------------

Future<void> showSticker(BuildContext context, StickerPack p, int i, {bool isNew = false}) {
  if (isNew) {
    Sfx.sparkle();
  } else {
    Sfx.pop();
  }
  HapticFeedback.mediumImpact();
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'naklejka',
    barrierColor: const Color(0xDD070B20),
    transitionDuration: const Duration(milliseconds: 650),
    pageBuilder: (ctx, a, __) => _StickerPopup(pack: p, index: i, isNew: isNew),
    transitionBuilder: (ctx, a, __, child) => child,
  );
}

class _StickerPopup extends StatefulWidget {
  final StickerPack pack;
  final int index;
  final bool isNew;
  const _StickerPopup({required this.pack, required this.index, required this.isNew});
  @override
  State<_StickerPopup> createState() => _StickerPopupState();
}

class _StickerPopupState extends State<_StickerPopup> with TickerProviderStateMixin {
  late final AnimationController _in = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))..forward();
  late final AnimationController _idle = AnimationController(vsync: this, duration: const Duration(seconds: 4))..repeat();
  Offset _tilt = Offset.zero;

  @override
  void dispose() {
    _in.dispose();
    _idle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.pack;
    final (title, story) = p.items[widget.index];
    return Material(
      color: Colors.transparent,
      child: Stack(children: [
        Positioned.fill(child: ThemeParticles(fx: Fx.stars, count: 24, opacity: .7)),
        SafeArea(
          child: Center(
            child: AnimatedBuilder(
              animation: Listenable.merge([_in, _idle]),
              builder: (_, __) {
                final t = _in.value;
                final fly = Curves.easeOutBack.transform((t / .55).clamp(0.0, 1.0));
                final txt = Curves.easeOut.transform(((t - .45) / .4).clamp(0.0, 1.0));
                final idle = sin(_idle.value * 2 * pi);
                return Column(mainAxisSize: MainAxisSize.min, children: [
                  if (widget.isNew)
                    Opacity(opacity: txt, child: Text('Nowa naklejka!', style: baloo(30, color: C.coin))),
                  const SizedBox(height: 6),
                  GestureDetector(
                    onPanUpdate: (d) => setState(() => _tilt = Offset(
                        (_tilt.dx + d.delta.dx / 300).clamp(-.35, .35), (_tilt.dy + d.delta.dy / 300).clamp(-.35, .35))),
                    onPanEnd: (_) => setState(() => _tilt = Offset.zero),
                    onTap: () {
                      Sfx.pet(p.id);
                      HapticFeedback.lightImpact();
                    },
                    child: SizedBox(
                      width: 300,
                      height: 300,
                      child: Stack(alignment: Alignment.center, children: [
                        Container(
                          width: 300,
                          height: 300,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: RadialGradient(colors: [p.color.withValues(alpha: .55 * fly), p.color.withValues(alpha: 0)]),
                          ),
                        ),
                        Transform(
                          alignment: Alignment.center,
                          transform: Matrix4.identity()
                            ..setEntry(3, 2, .0016)
                            ..translate(0.0, 240 * (1 - fly) + 6 * idle)
                            ..rotateZ((1 - fly) * .9 + .03 * idle)
                            ..rotateX(_tilt.dy + .06 * idle)
                            ..rotateY(-_tilt.dx),
                          child: Transform.scale(
                            scale: .3 + .7 * fly,
                            child: Image.asset(p.asset(widget.index), width: 250, height: 250, filterQuality: FilterQuality.medium),
                          ),
                        ),
                        if (t > .35 && t < 1)
                          Positioned.fill(child: CustomPaint(painter: BurstPainter((t - .35) / .65, Fx.stars, count: 16, seed: widget.index))),
                      ]),
                    ),
                  ),
                  Opacity(
                    opacity: txt,
                    child: Transform.translate(
                      offset: Offset(0, 20 * (1 - txt)),
                      child: Container(
                        width: 340,
                        margin: const EdgeInsets.only(top: 8),
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFFBF2),
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(color: p.color, width: 3),
                        ),
                        child: Column(children: [
                          Text('${p.title} · ${widget.index + 1}/9', style: nunito(13, weight: FontWeight.w900, color: p.color)),
                          Text(title, textAlign: TextAlign.center, style: baloo(26)),
                          const SizedBox(height: 6),
                          Text(story, textAlign: TextAlign.center, style: nunito(16, weight: FontWeight.w600).copyWith(height: 1.4)),
                          const SizedBox(height: 12),
                          Btn('Super!', () => Navigator.of(context).pop(), kind: BtnKind.success, expand: true),
                        ]),
                      ),
                    ),
                  ),
                ]);
              },
            ),
          ),
        ),
      ]),
    );
  }
}
