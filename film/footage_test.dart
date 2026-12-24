import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sofra/kitchen/knob.dart';

import 'rig.dart';
import 'stage.dart';

/// The shots the promo is cut from. `flutter test film/footage_test.dart`
void main() {
  testWidgets('footage', (t) async {
    await Rig.loadFont('Gabarito', 'assets/fonts/Gabarito.ttf');
    final r = Rig(t, 'build/footage', dpr: 2.5);
    Future<void> shot(String name, Future<void> Function() f) async {
      await r.roll(name);
      await f();
      await r.cut();
    }

    await r.mount(app());
    await shot('laying', () => r.hold(2.8));
    await t.tap(find.text('Add a dish'));
    await r.hold(.8);
    await t.drag(find.byType(ListView), const Offset(-420, 0));
    await r.hold(.6);
    await shot('adding', () async {
      await r.hold(.15);
      await r.tap(find.text('Kofta'));
      await r.hold(1.9);
    });
    await t.tap(find.text('Done'));
    await r.hold(1.2);
    await shot('dish', () async {
      await r.hold(.1);
      await r.tap(find.bySemanticsLabel('Bamia'));
      await r.hold(1.2);
      await r.drag((p) => Offset(120 + 150 * p, 220), .9);
      await r.hold(.9);
    });
    await t.tap(find.text('Back to the table'));
    await r.hold(1.2);
    await shot('walk', () async {
      await r.hold(.1);
      await r.tap(find.textContaining('Start'));
      await r.hold(2.1);
    });
    final skip = await t.startGesture(t.getCenter(find.text('Hold to skip')));
    await shot('cooking', () => r.hold(4.5));
    await r.hold(3.5);
    await skip.up();
    await r.hold(.6);
    await t.tap(find.text('Done'));
    await r.hold(.5);
    await shot('knob', () async {
      final c = t.getCenter(find.byType(Knob).at(2)) + const Offset(0, -24);
      await r.drag((p) => c + Offset(40 * p, 12 * p), .7);
      await r.hold(.9);
    });
    final s2 = await t.startGesture(t.getCenter(find.text('Hold to skip')));
    for (var i = 0; i < 60 && find.text('Take it off').evaluate().length < 4; i++) {
      await r.hold(.25);
    }
    await s2.up();
    await r.hold(.5);
    await shot('serve', () async {
      await r.hold(.2);
      for (final d in ['Molokhia', 'Rice', 'Bamia', 'Kofta']) {
        await r.tap(find.bySemanticsLabel('Take $d to the table'));
        await r.hold(.1);
      }
      await r.hold(3);
    });
    expect(t.takeException(), isNull);
    r.strike();
  }, timeout: const Timeout(Duration(minutes: 10)));
}
