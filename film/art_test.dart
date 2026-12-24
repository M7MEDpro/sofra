import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sofra/art/vessel.dart';
import 'package:sofra/core/tones.dart';
import 'package:sofra/data/cookbook.dart';

import 'rig.dart';

void main() {
  testWidgets('art', (t) async {
    await Rig.loadFont('Gabarito', 'assets/fonts/Gabarito.ttf');
    final r = Rig(t, 'build/film', dpr: 2);
    const time = AlwaysStoppedAnimation(3.3);
    await r.mount(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Column(
          children: [
            Expanded(
              flex: 3,
              child: ColoredBox(
                color: Tones.butter,
                child: Center(
                  child: Wrap(
                    alignment: WrapAlignment.center,
                    children: [
                      for (final d in cookbook) Vessel(dish: d.id, size: 128),
                    ],
                  ),
                ),
              ),
            ),
            Expanded(
              flex: 2,
              child: ColoredBox(
                color: Tones.slate,
                child: Center(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (final (d, l) in [('molokhia', .7), ('bamia', .35)])
                        SizedBox.square(
                          dimension: 190,
                          child: FittedBox(
                            child: SizedBox.square(
                              dimension: 240,
                              child: Stack(
                                children: [
                                  CustomPaint(
                                    size: const Size.square(240),
                                    painter: FlamePainter(
                                      time: time,
                                      left: l,
                                      power: 1,
                                    ),
                                  ),
                                  Vessel(dish: d, size: 240, pot: 1),
                                  CustomPaint(
                                    size: const Size.square(240),
                                    painter: SimmerPainter(
                                      time: time,
                                      boil: 1,
                                      steam: 1,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
    await r.still('art');
    r.strike();
  });
}
