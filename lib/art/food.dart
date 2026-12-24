import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

const _tau = math.pi * 2;

Offset _polar(double r, double a) => Offset(math.cos(a), math.sin(a)) * r;

/// Food seen from above, drawn into a circle of [radius]. Everything is seeded
/// by the dish, so the same okra lands in the same place in the pot, on the
/// plate and in the recipe.
class FoodPainter extends CustomPainter {
  const FoodPainter(this.id, {this.radius = 80});

  final String id;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    canvas
      ..save()
      ..translate(c.dx, c.dy)
      ..scale(radius / 100)
      ..clipPath(
        Path()..addOval(Rect.fromCircle(center: Offset.zero, radius: 100)),
      );
    final rnd = math.Random(id.hashCode ^ 0x5f3a);
    switch (id) {
      case 'molokhia':
        _molokhia(canvas, math.Random(11));
      case 'rice':
        _rice(canvas, math.Random(5));
      case 'bamia':
        _bamia(canvas, math.Random(9));
      case 'salad':
        _salad(canvas, math.Random(3));
      case 'kofta':
        _kofta(canvas, math.Random(8));
      case 'shakshuka':
        _shakshuka(canvas, math.Random(14));
      case 'lentil':
        _lentil(canvas, math.Random(2));
      default:
        _base(canvas, const Color(0xFFC9A36A), const Color(0xFFAD8450));
        _specks(canvas, rnd, 60, const Color(0x55FFFFFF), 2);
    }
    canvas.restore();
  }

  void _base(Canvas c, Color mid, Color edge) {
    c.drawCircle(
      Offset.zero,
      101,
      Paint()
        ..shader = ui.Gradient.radial(
          const Offset(-18, -22),
          128,
          [mid, mid, edge],
          const [0, 0.55, 1],
        ),
    );
  }

  void _specks(Canvas c, math.Random r, int n, Color col, double s) {
    final p = Paint()..color = col;
    for (var i = 0; i < n; i++) {
      c.drawCircle(
        _polar(math.sqrt(r.nextDouble()) * 96, r.nextDouble() * _tau),
        s * (0.5 + r.nextDouble()),
        p,
      );
    }
  }

  /// Soft highlights that say "liquid".
  void _gloss(Canvas c, double alpha) {
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..color = Color.fromRGBO(255, 255, 255, alpha);
    c
      ..drawArc(
        Rect.fromCircle(center: Offset.zero, radius: 86),
        3.5,
        0.8,
        false,
        p..strokeWidth = 5,
      )
      ..drawArc(
        Rect.fromCircle(center: Offset.zero, radius: 86),
        4.48,
        0.14,
        false,
        p..strokeWidth = 5,
      );
  }

  void _leaf(Canvas c, Offset at, double a, double l, Color col) {
    c
      ..save()
      ..translate(at.dx, at.dy)
      ..rotate(a);
    final path = Path()
      ..moveTo(-l, 0)
      ..quadraticBezierTo(0, -l * 0.62, l, 0)
      ..quadraticBezierTo(0, l * 0.62, -l, 0);
    c
      ..drawPath(path, Paint()..color = col)
      ..drawLine(
        Offset(-l * 0.7, 0),
        Offset(l * 0.7, 0),
        Paint()
          ..color = const Color(0x33FFFFFF)
          ..strokeWidth = 0.8,
      )
      ..restore();
  }

  void _parsley(Canvas c, math.Random r, int n, {double within = 88}) {
    for (var i = 0; i < n; i++) {
      final at = _polar(
        math.sqrt(r.nextDouble()) * within,
        r.nextDouble() * _tau,
      );
      final a = r.nextDouble() * _tau;
      for (var k = -1; k <= 1; k++) {
        _leaf(
          c,
          at + _polar(3, a + k * 0.9),
          a + k * 0.9,
          3.6,
          k == 0 ? const Color(0xFF5B8A48) : const Color(0xFF4A7A3D),
        );
      }
    }
  }

  void _molokhia(Canvas c, math.Random r) {
    _base(c, const Color(0xFF567F45), const Color(0xFF3B6135));
    for (var i = 0; i < 260; i++) {
      final at = _polar(math.sqrt(r.nextDouble()) * 97, r.nextDouble() * _tau);
      _leaf(
        c,
        at,
        r.nextDouble() * _tau,
        2.2 + r.nextDouble() * 3.4,
        Color.lerp(
          const Color(0xFF3F6A36),
          const Color(0xFF7DA25E),
          r.nextDouble(),
        )!,
      );
    }
    // The tasha: garlic and coriander, still sizzling where it was tipped in.
    c.drawOval(
      Rect.fromCenter(center: const Offset(14, 12), width: 88, height: 62),
      Paint()
        ..color = const Color(0x66C79A45)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9),
    );
    for (var i = 0; i < 46; i++) {
      final p =
          const Offset(14, 12) +
          Offset(
            (r.nextDouble() + r.nextDouble() - 1) * 42,
            (r.nextDouble() + r.nextDouble() - 1) * 28,
          );
      c.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: p, width: 5 + r.nextDouble() * 3, height: 4),
          const Radius.circular(1.6),
        ),
        Paint()
          ..color = Color.lerp(
            const Color(0xFFE3BE6E),
            const Color(0xFFA9752E),
            r.nextDouble(),
          )!,
      );
    }
    _gloss(c, 0.28);
  }

  void _rice(Canvas c, math.Random r) {
    _base(c, const Color(0xFFF1E4C6), const Color(0xFFD9C59B));
    final p = Paint()..strokeCap = StrokeCap.round;
    for (var i = 0; i < 520; i++) {
      final at = _polar(math.sqrt(r.nextDouble()) * 97, r.nextDouble() * _tau);
      final d = _polar(3.1, r.nextDouble() * _tau);
      p
        ..strokeWidth = 3.2
        ..color = const Color(0x26806030);
      c.drawLine(
        at - d + const Offset(.8, 1.2),
        at + d + const Offset(.8, 1.2),
        p,
      );
      p.color = Color.lerp(
        const Color(0xFFFBF5E6),
        const Color(0xFFEBDCB8),
        r.nextDouble(),
      )!;
      c.drawLine(at - d, at + d, p);
    }
    final v = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 2.4;
    for (var i = 0; i < 62; i++) {
      final at = _polar(math.sqrt(r.nextDouble()) * 92, r.nextDouble() * _tau);
      final a = r.nextDouble() * _tau;
      final d = _polar(6 + r.nextDouble() * 3, a);
      final n = _polar(r.nextDouble() * 6 - 3, a + math.pi / 2);
      v.color = Color.lerp(
        const Color(0xFFA96E33),
        const Color(0xFFC98E4B),
        r.nextDouble(),
      )!;
      c.drawPath(
        Path()
          ..moveTo(at.dx - d.dx, at.dy - d.dy)
          ..quadraticBezierTo(
            at.dx + n.dx,
            at.dy + n.dy,
            at.dx + d.dx,
            at.dy + d.dy,
          ),
        v,
      );
    }
  }

  void _sauce(Canvas c, math.Random r) {
    _base(c, const Color(0xFFC25A38), const Color(0xFF9C3F28));
    for (var i = 0; i < 40; i++) {
      final at = _polar(math.sqrt(r.nextDouble()) * 92, r.nextDouble() * _tau);
      c.drawOval(
        Rect.fromCenter(
          center: at,
          width: 10 + r.nextDouble() * 18,
          height: 8 + r.nextDouble() * 10,
        ),
        Paint()
          ..color = Color.lerp(
            const Color(0x40DB7A4E),
            const Color(0x408A3220),
            r.nextDouble(),
          )!,
      );
    }
    _specks(c, r, 46, const Color(0x88E9A15E), 1.7);
  }

  void _bamia(Canvas c, math.Random r) {
    _sauce(c, r);
    // Okra pods on a loose sunflower layout, so they fill the bowl evenly
    // without looking placed.
    for (var i = 0; i < 25; i++) {
      final at = _polar(
        18.2 * math.sqrt(i + 0.4),
        i * 2.39996 + r.nextDouble() * .3,
      );
      final a = r.nextDouble() * _tau;
      final l = 14.0 + r.nextDouble() * 5;
      c
        ..save()
        ..translate(at.dx, at.dy)
        ..rotate(a);
      final pod = Path()
        ..moveTo(-l * 0.72, -5.6)
        ..quadraticBezierTo(l * 0.3, -7.4, l, 0)
        ..quadraticBezierTo(l * 0.3, 7.4, -l * 0.72, 5.6)
        ..quadraticBezierTo(-l * 0.95, 0, -l * 0.72, -5.6);
      c
        ..drawPath(
          pod.shift(const Offset(1.5, 3)),
          Paint()..color = const Color(0x40401008),
        )
        ..drawPath(
          pod,
          Paint()
            ..color = Color.lerp(
              const Color(0xFF7E9448),
              const Color(0xFF9AAA5E),
              r.nextDouble(),
            )!,
        );
      final ridge = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1
        ..color = const Color(0x66DDE2A8);
      c
        ..drawPath(
          Path()
            ..moveTo(-l * 0.66, -2)
            ..quadraticBezierTo(l * 0.3, -3, l * 0.88, 0),
          ridge,
        )
        ..drawPath(
          Path()
            ..moveTo(-l * 0.66, 2)
            ..quadraticBezierTo(l * 0.3, 3, l * 0.88, 0),
          ridge,
        )
        ..drawOval(
          Rect.fromCenter(
            center: Offset(-l * 0.76, 0),
            width: 5.4,
            height: 11.4,
          ),
          Paint()..color = const Color(0xFF6A7C3C),
        )
        ..restore();
    }
    _gloss(c, 0.26);
  }

  void _salad(Canvas c, math.Random r) {
    _base(c, const Color(0xFFD9CFA9), const Color(0xFFB9B384));
    void cube(Offset at, double s, Color fill, Color edge, bool skin) {
      c
        ..save()
        ..translate(at.dx, at.dy)
        ..rotate(r.nextDouble() * _tau);
      final rr = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset.zero, width: s, height: s * .92),
        Radius.circular(s * 0.24),
      );
      c
        ..drawRRect(
          rr.shift(const Offset(1.2, 2.2)),
          Paint()..color = const Color(0x2E302010),
        )
        ..drawRRect(rr, Paint()..color = fill);
      if (skin) {
        c.drawLine(
          Offset(-s * 0.36, -s * 0.4),
          Offset(s * 0.36, -s * 0.4),
          Paint()
            ..strokeWidth = s * 0.17
            ..strokeCap = StrokeCap.round
            ..color = edge,
        );
      }
      c.restore();
    }

    for (var i = 0; i < 118; i++) {
      final at = _polar(
        9.0 * math.sqrt(i + 0.5),
        i * 2.39996 + r.nextDouble() * .5,
      );
      final s = 14.0 + r.nextDouble() * 5;
      switch (r.nextInt(10)) {
        case < 5:
          cube(
            at,
            s,
            Color.lerp(
              const Color(0xFFCF5A43),
              const Color(0xFFDD7A5C),
              r.nextDouble(),
            )!,
            const Color(0xFFAE3E2D),
            true,
          );
        case < 9:
          cube(
            at,
            s,
            Color.lerp(
              const Color(0xFFCBDDA0),
              const Color(0xFFDCE8BC),
              r.nextDouble(),
            )!,
            const Color(0xFF6E9150),
            true,
          );
        default:
          c.drawArc(
            Rect.fromCenter(center: at, width: 20, height: 16),
            r.nextDouble() * _tau,
            2.6,
            false,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 3.6
              ..strokeCap = StrokeCap.round
              ..color = const Color(0xFFE6CBD6),
          );
      }
    }
    _parsley(c, r, 16);
  }

  void _kofta(Canvas c, math.Random r) {
    _base(c, const Color(0xFFE9E1CB), const Color(0xFFD3C7A6));
    _parsley(c, r, 44, within: 96);
    c.rotate(-0.42);
    for (var i = 0; i < 5; i++) {
      final y = (i - 2) * 29.0;
      final half = 62.0 - (i - 2).abs() * 9;
      final x = (r.nextDouble() - 0.5) * 10;
      final body = RRect.fromRectAndRadius(
        Rect.fromLTRB(x - half, y - 11.5, x + half, y + 11.5),
        const Radius.circular(11.5),
      );
      c
        ..drawRRect(
          body.shift(const Offset(2, 5)),
          Paint()..color = const Color(0x3D2A1608),
        )
        ..drawRRect(
          body,
          Paint()
            ..shader = ui.Gradient.linear(
              Offset(0, y - 12),
              Offset(0, y + 12),
              const [Color(0xFFA97750), Color(0xFF7C5034)],
            ),
        );
      final mark = Paint()
        ..strokeWidth = 4.4
        ..strokeCap = StrokeCap.round
        ..color = const Color(0x8C4A2C1B);
      for (var k = -2; k <= 2; k++) {
        c.drawLine(
          Offset(x + k * half * 0.36 - 3, y - 7),
          Offset(x + k * half * 0.36 + 3, y + 7),
          mark,
        );
      }
    }
    final drizzle = Path()..moveTo(-60, -74);
    for (var i = 0; i < 7; i++) {
      final y = -70.0 + i * 23;
      drizzle.quadraticBezierTo(
        i.isEven ? 74 : -74,
        y + 4,
        i.isEven ? 30.0 : -30.0,
        y + 16,
      );
    }
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    c
      ..drawPath(
        drizzle.shift(const Offset(1, 2.5)),
        p
          ..strokeWidth = 6
          ..color = const Color(0x33301A08),
      )
      ..drawPath(
        drizzle,
        p
          ..strokeWidth = 5.4
          ..color = const Color(0xFFF5EBD3),
      );
    c.rotate(0.42);
  }

  void _shakshuka(Canvas c, math.Random r) {
    _sauce(c, r);
    for (var i = 0; i < 9; i++) {
      final at = _polar(30 + r.nextDouble() * 60, i * 0.7 + r.nextDouble());
      c.drawArc(
        Rect.fromCenter(center: at, width: 38, height: 26),
        r.nextDouble() * _tau,
        2.0,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 7
          ..strokeCap = StrokeCap.round
          ..color = i.isEven
              ? const Color(0xFF8BA055)
              : const Color(0xFFCB7B3E),
      );
    }
    const eggs = [
      Offset(-36, -30),
      Offset(40, -22),
      Offset(-16, 44),
      Offset(46, 42),
    ];
    for (var i = 0; i < eggs.length; i++) {
      final at = eggs[i];
      final white = Path();
      final ph = r.nextDouble() * _tau;
      for (var k = 0; k <= 60; k++) {
        final a = k / 60 * _tau;
        final rr =
            27 + 3.2 * math.sin(a * 3 + ph) + 2.2 * math.sin(a * 5 + ph * 2);
        final q = at + _polar(rr, a);
        k == 0 ? white.moveTo(q.dx, q.dy) : white.lineTo(q.dx, q.dy);
      }
      c
        ..drawPath(
          white.shift(const Offset(1, 3)),
          Paint()..color = const Color(0x33401008),
        )
        ..drawPath(white, Paint()..color = const Color(0xFFF8F1E3))
        ..drawCircle(
          at + const Offset(2, 1),
          12.5,
          Paint()
            ..shader = ui.Gradient.radial(at - const Offset(3, 4), 17, const [
              Color(0xFFF7BE4B),
              Color(0xFFE79A2C),
            ]),
        )
        ..drawOval(
          Rect.fromCenter(
            center: at + const Offset(-3, -4),
            width: 6,
            height: 3.6,
          ),
          Paint()..color = const Color(0xAAFFFFFF),
        );
    }
    _parsley(c, r, 13);
  }

  void _lentil(Canvas c, math.Random r) {
    _base(c, const Color(0xFFE2AC4B), const Color(0xFFC68A30));
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 6
      ..color = const Color(0xCCF8E8C2);
    final swirl = Path();
    for (var i = 0; i <= 120; i++) {
      final a = i / 120 * _tau * 2.2;
      final q = const Offset(-8, 4) + _polar(8 + i * 0.44, a);
      i == 0 ? swirl.moveTo(q.dx, q.dy) : swirl.lineTo(q.dx, q.dy);
    }
    c.drawPath(swirl, p);
    _specks(c, r, 40, const Color(0xAA9A5B24), 1.5);
    for (var i = 0; i < 6; i++) {
      final at = _polar(20 + r.nextDouble() * 46, i * 1.05 + 0.4);
      c
        ..save()
        ..translate(at.dx, at.dy)
        ..rotate(r.nextDouble() * _tau);
      final b = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset.zero, width: 17, height: 15),
        const Radius.circular(4),
      );
      c
        ..drawRRect(
          b.shift(const Offset(1, 3)),
          Paint()..color = const Color(0x33402008),
        )
        ..drawRRect(b, Paint()..color = const Color(0xFFCB9552))
        ..drawRRect(b.deflate(3), Paint()..color = const Color(0xFFDDB276))
        ..restore();
    }
    _parsley(c, r, 9);
    _gloss(c, 0.34);
  }

  @override
  bool shouldRepaint(FoodPainter o) => o.id != id || o.radius != radius;
}
