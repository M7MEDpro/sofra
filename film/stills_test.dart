import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sofra/kitchen/knob.dart';

import 'rig.dart';
import 'stage.dart';

void main() {
  testWidgets('a whole lunch', (t) async {
    await Rig.loadFont('Gabarito', 'assets/fonts/Gabarito.ttf');
    final r = Rig(t, 'build/film/s', dpr: 2);
    await r.mount(app());
    await r.hold(.55);
    await r.still('00_laying');
    await r.hold(1.8);
    await r.still('01_table');
    await t.tap(find.text('Add a dish'));
    await r.hold(.8);
    await r.still('02_shelf');
    await t.drag(find.byType(ListView), const Offset(-420, 0));
    await r.hold(.5);
    await t.tap(find.text('Kofta'));
    await r.hold(.16);
    await r.still('03_flying');
    await r.hold(1.4);
    await r.still('04_five');
    await t.tap(find.text('Past meals'));
    await r.hold(.6);
    await r.still('05_past');
    await t.tap(find.text('Done'));
    await r.hold(1.2);
    await r.still('06_plan5');
    await t.tap(find.bySemanticsLabel('Bamia'));
    await r.hold(.2);
    await r.still('07_opening');
    await r.hold(1);
    await r.still('08_dish');
    final g = await t.startGesture(const Offset(120, 220));
    for (var i = 0; i < 12; i++) {
      await g.moveBy(const Offset(12, 0));
      await r.frame();
    }
    await g.up();
    await r.hold(1);
    await r.still('09_people');
    await t.tap(find.text('Back to the table'));
    await r.hold(1.2);
    await t.tap(find.textContaining('Start'));
    await r.hold(.3);
    await r.still('10_down');
    await r.hold(1.4);
    await r.still('11_stove');
    final skip = await t.startGesture(t.getCenter(find.text('Hold to skip')));
    await r.hold(8);
    await r.still('12_cooking');
    await skip.up();
    await r.hold(.6);
    await t.tap(find.text('Done'));
    await r.hold(.5);
    final k = await t.startGesture(
      t.getCenter(find.byType(Knob).at(2)) + const Offset(0, -24),
    );
    for (var i = 0; i < 20; i++) {
      await k.moveBy(const Offset(2, .6));
      await r.frame();
    }
    await r.still('13_knob');
    await k.up();
    await r.hold(.4);
    final s2 = await t.startGesture(t.getCenter(find.text('Hold to skip')));
    for (
      var i = 0;
      i < 60 && find.text('Take it off').evaluate().length < 4;
      i++
    ) {
      await r.hold(.25);
    }
    await s2.up();
    await r.hold(.5);
    await r.still('14_ready');
    for (final d in ['Molokhia', 'Rice', 'Bamia', 'Kofta']) {
      await t.tap(find.bySemanticsLabel('Take $d to the table'));
      await r.hold(.18);
    }
    await r.still('15_lift');
    await r.hold(2);
    await r.still('16_sit');
    await t.tap(find.text("We're eating"));
    await r.hold(1);
    await r.still('17_after');
    final e = t.takeException();
    expect(e, isNull, reason: e is FlutterError ? e.toStringDeep() : null);
    r.strike();
  });
}
