import 'package:flutter_test/flutter_test.dart';
import 'package:tabliczka/lost_worlds/incubation.dart';

void main() {
  const hour = 3600 * 1000;
  late int now;
  late HomeStore s;
  setUp(() {
    now = 1000000;
    s = HomeStore(clock: () => now);
  });

  test('five states follow progress', () {
    expect([0.0, .24, .25, .5, .75, .999, 1.0].map(stateFor), [
      EggState.frozen, EggState.frozen, EggState.awakening, EggState.growing, EggState.cracking, EggState.cracking, EggState.ready,
    ]);
  });

  test('eggs incubate independently, also while the app is closed', () {
    s.place('crystal', const Duration(hours: 2));
    s.place('sun', const Duration(hours: 6));
    final saved = s.dump();
    now += 3 * hour;
    final later = HomeStore(clock: () => now)..restore(saved);
    expect(later.of('crystal')!.state(later.now), EggState.ready);
    expect(later.of('crystal')!.remainingMs(later.now), 0);
    expect(later.of('sun')!.progress(later.now), .5);
  });

  test('a ready egg waits for the tap and never hatches by itself', () {
    s.place('crystal', const Duration(hours: 2));
    expect(s.hatch('crystal', defaultName: 'A'), isFalse);
    now += 24 * 365 * hour;
    expect(s.of('crystal')!.hatched, isFalse);
    expect(s.anyIncubating, isFalse);
    expect(s.hatch('crystal', defaultName: 'A'), isTrue);
    s.rename('crystal', '  ');
    expect(s.of('crystal')!.name, 'A');
    s.rename('crystal', ' Iskra ');
    final again = HomeStore(clock: () => now)..restore(s.dump());
    expect(again.of('crystal')!.hatched, isTrue);
    expect(again.of('crystal')!.name, 'Iskra');
  });

  test('moving the device clock back does not undo progress', () {
    s.place('crystal', const Duration(hours: 2));
    now += hour;
    expect(s.of('crystal')!.progress(s.now), .5);
    now -= 5 * hour;
    expect(s.of('crystal')!.progress(s.now), .5);
  });

  test('the opening is shown once and keeps the name', () {
    expect(s.introDone, isFalse);
    s.finishIntro(' Luna ');
    final again = HomeStore(clock: () => now)..restore(s.dump());
    expect(again.introDone, isTrue);
    expect(again.orion, 'Luna');
    again.replayIntro();
    again.finishIntro('  ');
    expect(again.orion, 'Luna');
  });

  test('the same egg is placed once', () {
    s.place('crystal', const Duration(hours: 2));
    s.place('crystal', const Duration(hours: 1));
    expect(s.eggs.length, 1);
  });
}
