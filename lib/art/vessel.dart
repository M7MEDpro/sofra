import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../core/motion.dart';
import '../core/tones.dart';
import 'food.dart';

const _tau = math.pi * 2;

/// Enamelware from above. [pot] runs from 0 (a plate) to 1 (a pot with
/// handles), so a dish can change vessel on its way to the table.
///
/// Drawn on a fixed 240-unit board and scaled, so the food keeps its texture
/// at every size.
class Vessel extends StatelessWidget {
  const Vessel({
    super.key,
    required this.dish,
    required this.size,
    this.pot = 0,
    this.turn = 0,
    this.shadow = 1,
    this.cooked = 1,
  });

  final String dish;
  final double size;
  final double pot;
  final double turn;
  final double shadow;

  /// 0 = still raw (dimmed), 1 = done.
  final double cooked;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: FittedBox(
        child: SizedBox.square(
          dimension: 240,
          child: Stack(
            fit: StackFit.expand,
            children: [
              CustomPaint(painter: _BodyPainter(pot, shadow)),
              Transform.rotate(
                angle: turn,
                child: Transform.scale(
                  scale: mix(76, 79, pot) / 80,
                  child: Opacity(
                    opacity: 0.45 + 0.55 * cooked.clamp(0, 1),
                    child: RepaintBoundary(
                      child: CustomPaint(
                        size: const Size.square(240),
                        painter: FoodPainter(dish),
                      ),
                    ),
                  ),
                ),
              ),
              CustomPaint(painter: _LipPainter(pot)),
            ],
          ),
        ),
      ),
    );
  }
}

class _BodyPainter extends CustomPainter {
  _BodyPainter(this.pot, this.shadow);

  final double pot, shadow;

  @override
  void paint(Canvas canvas, Size size) {
    const c = Offset(120, 120);
    final outer = mix(110, 97, pot);
    if (shadow > 0) {
      canvas.drawCircle(
        c + Offset(5, mix(9, 14, pot)),
        outer,
        Paint()
          ..color = Color.fromRGBO(24, 32, 44, 0.24 * shadow)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, mix(9, 14, pot)),
      );
    }
    if (pot > 0.01) {
      for (final side in [-1.0, 1.0]) {
        final h = Path()
          ..moveTo(120 + side * 90, 98)
          ..cubicTo(
            120 + side * (90 + 32 * pot),
            96,
            120 + side * (90 + 32 * pot),
            144,
            120 + side * 90,
            142,
          );
        final p = Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round;
        canvas
          ..drawPath(
            h,
            p
              ..strokeWidth = 11
              ..color = Tones.rim,
          )
          ..drawPath(
            h,
            p
              ..strokeWidth = 5
              ..color = const Color(0xFF6F8CAB),
          );
      }
    }
    canvas
      ..drawCircle(c, outer, Paint()..color = Tones.rim)
      ..drawCircle(c, outer - mix(4.5, 5, pot), Paint()..color = Tones.enamel);
    // The wall or well, shaded by the one light in the room (top left).
    canvas.drawCircle(
      c,
      mix(84, 85, pot),
      Paint()
        ..shader = ui.Gradient.linear(
          const Offset(60, 60),
          const Offset(180, 180),
          [
            Color.lerp(const Color(0xFFDCDAD0), const Color(0xFFB9C0C4), pot)!,
            Color.lerp(const Color(0xFFFFFEFA), const Color(0xFFF1F0EA), pot)!,
          ],
        ),
    );
  }

  @override
  bool shouldRepaint(_BodyPainter o) => o.pot != pot || o.shadow != shadow;
}

class _LipPainter extends CustomPainter {
  _LipPainter(this.pot);

  final double pot;

  @override
  void paint(Canvas canvas, Size size) {
    const c = Offset(120, 120);
    // Shadow the wall casts on the food.
    final r = mix(76, 79, pot);
    canvas
      ..save()
      ..clipPath(Path()..addOval(Rect.fromCircle(center: c, radius: r)))
      ..drawCircle(
        c + const Offset(5, 6),
        r + 7,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 17
          ..color = Color.fromRGBO(30, 24, 16, mix(0.16, 0.34, pot))
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
      )
      ..restore();
    // Two chips in the enamel. Old pots cook better.
    final chip = Paint()..color = const Color(0xFF52606C);
    final o = mix(107, 94, pot);
    canvas
      ..drawOval(
        Rect.fromCenter(
          center: c + Offset(math.cos(0.7), math.sin(0.7)) * o,
          width: 6,
          height: 4,
        ),
        chip,
      )
      ..drawCircle(c + Offset(math.cos(3.9), math.sin(3.9)) * o, 1.8, chip);
  }

  @override
  bool shouldRepaint(_LipPainter o) => o.pot != pot;
}

/// Gas ring. The lit part is the time left: it burns down clockwise.
class FlamePainter extends CustomPainter {
  FlamePainter({required this.time, required this.left, required this.power})
    : super(repaint: time);

  final Animation<double> time;
  final double left;

  /// 0..1 ring brightness, for lighting and going out.
  final double power;

  static const _n = 40;

  @override
  void paint(Canvas canvas, Size size) {
    const c = Offset(120, 120);
    final t = time.value;
    final path = Path();
    final core = Path();
    for (var i = 0; i < _n; i++) {
      final a = -math.pi / 2 + i / _n * _tau;
      final on = ((left * _n - i).clamp(0.0, 1.0)) * power;
      if (on < 0.02) {
        canvas.drawCircle(
          c + Offset(math.cos(a), math.sin(a)) * 104,
          1.7,
          Paint()..color = const Color(0x4DC3D0DB),
        );
        continue;
      }
      // Slow and shallow on purpose: a simmer, not a strobe.
      final lick =
          1 +
          0.12 * math.sin(t * 5.2 + i * 1.9) +
          0.07 * math.sin(t * 8.1 + i * 4.3);
      _tongue(path, c, a, 98, 17 * lick * on, 5.4);
      _tongue(core, c, a, 98, 9 * lick * on, 3.2);
    }
    canvas
      ..drawPath(path, Paint()..color = Tones.flame)
      ..drawPath(core, Paint()..color = const Color(0xFFFFE9BE));
  }

  void _tongue(Path p, Offset c, double a, double r, double h, double w) {
    final n = Offset(math.cos(a), math.sin(a));
    final s = Offset(-n.dy, n.dx);
    final b = c + n * r;
    final tip = b + n * h;
    p
      ..moveTo((b + s * w).dx, (b + s * w).dy)
      ..quadraticBezierTo(
        (b + s * w * 0.9 + n * h * 0.55).dx,
        (b + s * w * 0.9 + n * h * 0.55).dy,
        tip.dx,
        tip.dy,
      )
      ..quadraticBezierTo(
        (b - s * w * 0.9 + n * h * 0.55).dx,
        (b - s * w * 0.9 + n * h * 0.55).dy,
        (b - s * w).dx,
        (b - s * w).dy,
      )
      ..close();
  }

  @override
  bool shouldRepaint(FlamePainter o) => o.left != left || o.power != power;
}

/// Bubbles breaking the surface, and steam above them.
class SimmerPainter extends CustomPainter {
  SimmerPainter({
    required this.time,
    required this.boil,
    required this.steam,
    this.seed = 0,
  }) : super(repaint: time);

  final Animation<double> time;
  final double boil, steam;
  final int seed;

  static double _hash(int n) {
    final v = math.sin(n * 127.1 + 311.7) * 43758.5453;
    return v - v.floorToDouble();
  }

  @override
  void paint(Canvas canvas, Size size) {
    const c = Offset(120, 120);
    final t = time.value;
    if (boil > 0.01) {
      final p = Paint()..style = PaintingStyle.stroke;
      for (var i = 0; i < 11; i++) {
        final life = t * 0.55 + _hash(i + seed) * 9;
        final k = life.floor();
        final f = life - k;
        final a = _hash(k * 13 + i * 7 + seed) * _tau;
        final r = 16 + _hash(k * 5 + i * 3 + seed) * 52;
        final at = c + Offset(math.cos(a), math.sin(a)) * r;
        final grow = f < 0.75 ? easeOut.transform(f / 0.75) : 1.0;
        final fade = f < 0.75 ? 1.0 : 1 - (f - 0.75) / 0.25;
        final s =
            (2.5 + 5 * _hash(i * 3 + seed)) * grow +
            (f > 0.75 ? 4 * (1 - fade) : 0);
        p
          ..strokeWidth = 1.5
          ..color = Color.fromRGBO(255, 255, 255, 0.5 * fade * boil);
        canvas.drawCircle(at, s, p);
      }
    }
    if (steam > 0.01) {
      for (var i = 0; i < 3; i++) {
        final life = (t * 0.16 + i / 3) % 1.0;
        final path = Path();
        final x = 120 + (i - 1) * 32.0;
        final y0 = 112 - life * 92;
        for (var k = 0; k <= 12; k++) {
          final q = k / 12;
          final dx = math.sin(q * 4.2 + t * 0.9 + i * 2.1) * (5 + 9 * q);
          final dy = y0 - q * 46;
          k == 0 ? path.moveTo(x + dx, dy) : path.lineTo(x + dx, dy);
        }
        canvas.drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeCap = StrokeCap.round
            ..strokeWidth = 13 + 8 * life
            ..color = Color.fromRGBO(
              255,
              255,
              255,
              0.24 * steam * math.sin(life * math.pi),
            )
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9),
        );
      }
    }
  }

  @override
  bool shouldRepaint(SimmerPainter o) => o.boil != boil || o.steam != steam;
}

/// The lid drops on when a dish is done and rattles until someone comes.
class LidPainter extends CustomPainter {
  const LidPainter();

  @override
  void paint(Canvas canvas, Size size) {
    const c = Offset(120, 120);
    canvas
      ..drawCircle(
        c + const Offset(3, 7),
        90,
        Paint()
          ..color = const Color(0x4018202C)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
      )
      ..drawCircle(c, 91, Paint()..color = Tones.rim)
      ..drawCircle(
        c,
        86.5,
        Paint()
          ..shader = ui.Gradient.radial(const Offset(94, 88), 130, const [
            Color(0xFFFFFEFA),
            Color(0xFFE3E1D8),
          ]),
      )
      ..drawCircle(
        c,
        60,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4
          ..color = const Color(0x334A6A8C),
      )
      ..drawCircle(
        c + const Offset(2, 5),
        17,
        Paint()..color = const Color(0x3818202C),
      )
      ..drawCircle(c, 16, Paint()..color = Tones.rim)
      ..drawCircle(
        c - const Offset(4, 4),
        5,
        Paint()..color = const Color(0x66FFFFFF),
      );
  }

  @override
  bool shouldRepaint(LidPainter o) => false;
}
