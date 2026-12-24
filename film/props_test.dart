import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sofra/art/vessel.dart';

/// The app icon's front, and every dish on its own for the promo.
///     flutter test film/props_test.dart
void main() {
  testWidgets('props', (t) async {
    for (final d in [
      'molokhia',
      'rice',
      'bamia',
      'salad',
      'kofta',
      'shakshuka',
      'lentil',
    ]) {
      for (final pot in [0.0, 1.0]) {
        await snap(
          t,
          'build/props/$d${pot == 0 ? '' : '_pot'}.png',
          const Size(300, 300),
          4,
          Center(
            child: Vessel(dish: d, size: 270, pot: pot),
          ),
        );
      }
    }
    await snap(
      t,
      'build/props/lid.png',
      const Size(300, 300),
      4,
      const Center(
        child: SizedBox.square(
          dimension: 240,
          child: CustomPaint(painter: LidPainter()),
        ),
      ),
    );
    for (final (name, w) in [('icon', 440.0), ('icon_front', 316.0)]) {
      await snap(
        t,
        'build/props/$name.png',
        const Size(512, 512),
        2,
        Center(
          child: Vessel(dish: 'shakshuka', size: w, pot: 1),
        ),
      );
    }
  });
}

/// Paints one thing on nothing and keeps it as a transparent picture.
Future<void> snap(
  WidgetTester t,
  String path,
  Size size,
  double dpr,
  Widget child,
) async {
  final key = GlobalKey();
  t.view
    ..physicalSize = size * dpr
    ..devicePixelRatio = dpr;
  debugDisableShadows = false;
  await t.pumpWidget(
    RepaintBoundary(
      key: key,
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: SizedBox.fromSize(size: size, child: child),
        ),
      ),
    ),
  );
  await t.pump();
  await t.runAsync(() async {
    final b = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final png = await (await b.toImage(
      pixelRatio: dpr,
    )).toByteData(format: ui.ImageByteFormat.png);
    File(path)
      ..createSync(recursive: true)
      ..writeAsBytesSync(png!.buffer.asUint8List());
  });
  debugDisableShadows = true;
}

class Draw extends CustomPainter {
  const Draw(this.f);
  final void Function(Canvas, Size) f;
  @override
  void paint(Canvas canvas, Size size) => f(canvas, size);
  @override
  bool shouldRepaint(Draw o) => true;
}
