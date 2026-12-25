import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';

import '../i18n.dart';
import '../sound.dart';
import 'tokens.dart';
import 'ui.dart';
import 'worlds.dart';

enum IntroStep { welcome, film, story, birth }

/// The opening: welcome → "Birth of the Universe" → the lost worlds → Orion hatches → a name.
/// Every cinematic can be skipped and nothing here asks for an account.
class IntroFlow extends StatefulWidget {
  final ValueChanged<String> onDone;
  final IntroStep start;
  const IntroFlow({super.key, required this.onDone, this.start = IntroStep.welcome});
  @override
  State<IntroFlow> createState() => _IntroFlowState();
}

class _IntroFlowState extends State<IntroFlow> with TickerProviderStateMixin {
  late IntroStep _step = widget.start;
  late final _idle = AnimationController(vsync: this, duration: OT.idle);
  late final _hatch = AnimationController(vsync: this, duration: const Duration(milliseconds: 3600))..addListener(_beats);
  late final _born = AnimationController(vsync: this, duration: const Duration(milliseconds: 1500));
  final _name = TextEditingController(text: 'Orion');
  VideoPlayerController? _film;
  int _page = 0, _beat = 0;

  bool get _calm => MediaQuery.disableAnimationsOf(context);

  @override
  void initState() {
    super.initState();
    if (_step == IntroStep.birth) _born.value = 1;
    if (_step == IntroStep.film) _playFilm();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _calm ? _idle.stop() : _idle.repeat();
    for (final a in [storyArt, birthArt, shellArt, orionBaby]) {
      precacheImage(AssetImage(a), context);
    }
  }

  @override
  void dispose() {
    _film?.dispose();
    _idle.dispose();
    _hatch.dispose();
    _born.dispose();
    _name.dispose();
    super.dispose();
  }

  Future<void> _playFilm() async {
    final v = VideoPlayerController.asset(introFilm);
    _film = v;
    if (mounted) setState(() => _step = IntroStep.film);
    try {
      await v.initialize().timeout(const Duration(seconds: 12));
      await v.setVolume(0);
      if (!mounted || _film != v) return;
      v.addListener(() {
        if (v.value.hasError || (v.value.isInitialized && v.value.position >= v.value.duration && v.value.duration > Duration.zero)) _toStory();
      });
      await v.play();
      if (mounted) setState(() {});
    } catch (e) {
      debugPrint('The opening film could not play: $e');
      _toStory(); // the story goes on without the film
    }
  }

  void _toStory() {
    if (!mounted || _step != IntroStep.film) return;
    final v = _film;
    _film = null;
    v?.pause();
    setState(() => _step = IntroStep.story);
    Future.delayed(const Duration(seconds: 1), () => v?.dispose()); // after the cross-fade
  }

  void _beats() {
    const at = [.1, .3, .5, .8];
    while (_beat < at.length && _hatch.value >= at[_beat]) {
      if (_beat < 3) {
        Sfx.play('thud', volume: .3 + .1 * _beat);
        HapticFeedback.selectionClick();
      } else {
        Sfx.unlock();
        HapticFeedback.mediumImpact();
      }
      _beat++;
    }
  }

  Future<void> _tapEgg() async {
    if (_hatch.isAnimating || _step != IntroStep.story) return;
    _beat = 0;
    if (!_calm) await _hatch.forward(from: 0);
    if (!mounted) return;
    setState(() => _step = IntroStep.birth);
    if (_calm) {
      _born.value = 1;
    } else {
      _born.forward(from: 0);
      Future.delayed(const Duration(milliseconds: 500), () {
        if (mounted) Sfx.pet('kot');
      });
    }
  }

  @override
  Widget build(BuildContext context) => Material(
        color: OT.space,
        child: Stack(fit: StackFit.expand, children: [
          const Sky(),
          AnimatedSwitcher(
            // the flash itself covers the change from the egg to newborn Orion
            duration: _calm || _step == IntroStep.birth ? Duration.zero : const Duration(milliseconds: 700),
            child: KeyedSubtree(
              key: ValueKey(_step),
              child: switch (_step) {
                IntroStep.welcome => _welcome(),
                IntroStep.film => _filmView(),
                IntroStep.story => _story(),
                IntroStep.birth => _birth(),
              },
            ),
          ),
        ]),
      );

  double _breath(double amount) => _calm ? 1 : 1 + sin(_idle.value * 2 * pi) * amount;

  Widget _bottom(Widget child, {double inset = 0}) => Positioned(
        left: 0, right: 0, bottom: 0,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Padding(padding: EdgeInsets.fromLTRB(OT.s24, 0, OT.s24, OT.s24 + max(inset, MediaQuery.paddingOf(context).bottom)), child: child),
          ),
        ),
      );

  Widget _welcome() => LayoutBuilder(builder: (context, box) {
        return Stack(fit: StackFit.expand, children: [
          Plate(welcomeArt, aspect: 1960 / 936, on: (r) {
            final feet = min(.862, (box.maxHeight - 100 - r.top) / r.height); // always above the button
            return [
              Positioned(
                left: r.left, width: r.width, top: r.top + r.height * .2,
                child: Text(tr('Ucz się · Ratuj · Rośnij · Twórz'), textAlign: TextAlign.center, style: OT.body().copyWith(fontSize: 15, fontWeight: FontWeight.w700)),
              ),
              standing(
                r, Offset(.56, feet), feet < .8 ? .5 : .69, 900 / 860,
                AnimatedBuilder(
                    animation: _idle,
                    builder: (_, child) => Transform.scale(scaleY: _breath(.012), alignment: Alignment.bottomCenter, child: child),
                    child: Semantics(label: 'Orion', image: true, child: Image.asset(orionYoung, fit: BoxFit.fill))),
              ),
            ];
          }),
          _bottom(OButton(tr('Zaczynamy przygodę'), onTap: () => _calm ? setState(() => _step = IntroStep.story) : _playFilm())),
        ]);
      });

  Widget _filmView() {
    final v = _film;
    return Stack(fit: StackFit.expand, children: [
      if (v != null && v.value.isInitialized)
        FittedBox(fit: BoxFit.cover, clipBehavior: Clip.hardEdge, child: SizedBox(width: v.value.size.width, height: v.value.size.height, child: VideoPlayer(v)))
      else
        const Center(child: CircularProgressIndicator(color: OT.highlight)),
      Positioned(
        right: OT.s16,
        top: MediaQuery.paddingOf(context).top + OT.s8,
        child: TextButton(
          onPressed: _toStory,
          style: TextButton.styleFrom(minimumSize: const Size(OT.target, OT.target), foregroundColor: OT.text, backgroundColor: OT.space.withValues(alpha: .45)),
          child: Text(tr('Pomiń'), style: OT.label()),
        ),
      ),
    ]);
  }

  Widget _story() {
    final pages = [
      (tr('Zagubione Światy'), tr('Dawno temu Wszechświat był pełen światła. Potem planety zgubiły swoją moc i zasnęły.')),
      (tr('Ukryte jajka'), tr('Ich stworki schowały się w jajkach. Czekają na kogoś, kto obudzi światy mądrością.')),
      (tr('Jajko Oriona'), tr('To jajko świeci najmocniej ze wszystkich. Ktoś w środku chce cię poznać!')),
    ];
    final last = _page == pages.length - 1;
    return AnimatedBuilder(
      animation: _hatch,
      builder: (context, _) {
        final t = _hatch.value;
        var shake = 0.0;
        for (final (i, at) in [.1, .3, .5].indexed) {
          final k = ((t - at) / .13).clamp(0.0, 1.0);
          if (k > 0 && k < 1) shake += sin(k * 5 * pi) * (1 - k) * (5 + 3 * i);
        }
        final light = Curves.easeInCubic.transform(((t - .55) / .4).clamp(0.0, 1.0));
        return Stack(fit: StackFit.expand, children: [
          Transform.scale(
            scale: 1 + .16 * Curves.easeInOut.transform(t),
            alignment: const Alignment(0, -.4),
            child: Transform.translate(
              offset: Offset(shake, 0),
              child: Plate(storyArt, aspect: 1960 / 936, on: (r) => [
                    // light grows inside the egg
                    Positioned(
                      left: r.left - r.width * .5, width: r.width * 2, top: r.top + r.height * .3 - r.width, height: r.width * 2,
                      child: IgnorePointer(
                        child: Opacity(
                          opacity: light,
                          child: const DecoratedBox(
                              decoration: BoxDecoration(gradient: RadialGradient(radius: .5, colors: [Colors.white, OT.buttonEdge, Color(0x008A55F2)], stops: [.1, .4, 1]))),
                        ),
                      ),
                    ),
                    if (last)
                      Positioned(
                        left: r.left + r.width * .22, width: r.width * .56, top: r.top + r.height * .13, height: r.height * .34,
                        child: Semantics(button: true, label: tr('Jajko Oriona'), child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: _tapEgg)),
                      ),
                  ]),
            ),
          ),
          IgnorePointer(
            ignoring: t > 0,
            child: Opacity(
              opacity: (1 - t * 8).clamp(0.0, 1.0),
              child: Stack(children: [
                _bottom(Column(mainAxisSize: MainAxisSize.min, children: [
                  AnimatedSwitcher(
                    duration: OT.change,
                    child: SizedBox(
                      key: ValueKey(_page),
                      height: 150,
                      child: Column(children: [
                        Text(pages[_page].$1, textAlign: TextAlign.center, style: OT.h1()),
                        const SizedBox(height: OT.s8),
                        Text(pages[_page].$2, textAlign: TextAlign.center, style: OT.body().copyWith(fontSize: 17)),
                      ]),
                    ),
                  ),
                  const SizedBox(height: OT.s48),
                  SizedBox(
                    height: 64,
                    child: last
                        ? Center(child: OButton(tr('Obudź Oriona'), onTap: _tapEgg))
                        : Stack(alignment: Alignment.center, children: [
                            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                              for (var i = 0; i < pages.length; i++)
                                AnimatedContainer(
                                  duration: OT.change,
                                  margin: const EdgeInsets.symmetric(horizontal: 5),
                                  width: i == _page ? 12 : 9,
                                  height: i == _page ? 12 : 9,
                                  decoration: BoxDecoration(shape: BoxShape.circle, color: i == _page ? OT.buttonEdge : OT.border),
                                ),
                            ]),
                            Align(alignment: Alignment.centerRight, child: ORound(onTap: () => setState(() => _page++))),
                          ]),
                  ),
                ])),
              ]),
            ),
          ),
          if (t > .8) IgnorePointer(child: ColoredBox(color: const Color(0xFFF3DEFF).withValues(alpha: ((t - .8) / .18).clamp(0.0, 1.0)))),
        ]);
      },
    );
  }

  Widget _birth() {
    final keys = MediaQuery.viewInsetsOf(context).bottom;
    void done() => widget.onDone(_name.text);
    return AnimatedBuilder(
      animation: Listenable.merge([_born, _idle]),
      builder: (context, _) {
        final t = _born.value;
        final rise = Curves.easeOutBack.transform((t / .55).clamp(0.0, 1.0));
        final form = OT.easeOut.transform(((t - .55) / .45).clamp(0.0, 1.0));
        return Stack(fit: StackFit.expand, children: [
          Plate(birthArt, aspect: 1960 / 940, alignment: const Alignment(0, .55), on: (r) => [
                standing(
                    r, const Offset(.55, .523), .802, 760 / 725,
                    Transform.scale(
                        scaleX: .55 + .45 * rise,
                        scaleY: (.55 + .45 * rise) * _breath(.012),
                        alignment: Alignment.bottomCenter,
                        child: Semantics(label: 'Orion', image: true, child: Image.asset(orionBaby, fit: BoxFit.fill)))),
                standing(r, const Offset(.4787, .6122), .8298, 420 / 780, Image.asset(shellArt, fit: BoxFit.fill, excludeFromSemantics: true)),
              ]),
          // keeps the form readable above the keyboard
          Positioned(
            left: 0, right: 0, bottom: 0, height: 300 + keys,
            child: const IgnorePointer(
                child: DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x000A0A30), Color(0xE6150F4E)], stops: [0, .35])))),
          ),
          Opacity(
            opacity: form,
            child: Transform.translate(
              offset: Offset(0, 24 * (1 - form)),
              child: Stack(children: [
                _bottom(
                  inset: keys,
                  Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    FittedBox(fit: BoxFit.scaleDown, child: Text(tr('Orion jest już z tobą!'), textAlign: TextAlign.center, style: OT.h1())),
                    Text(tr('Możesz nadać mu własne imię.'), textAlign: TextAlign.center, style: OT.body(OT.textMuted)),
                    const SizedBox(height: OT.s16),
                    NameField(controller: _name, onDone: done),
                    const SizedBox(height: OT.s16),
                    OButton(tr('Dalej'), onTap: done),
                  ]),
                ),
              ]),
            ),
          ),
          if (t < .4) IgnorePointer(child: ColoredBox(color: const Color(0xFFF3DEFF).withValues(alpha: 1 - Curves.easeOut.transform(t / .4)))),
        ]);
      },
    );
  }
}
