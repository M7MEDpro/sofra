import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../core/motion.dart';
import '../core/tones.dart';
import '../data/models.dart';
import '../plan/planner.dart';

String clock(DateTime t) {
  final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
  return '$h:${t.minute.toString().padLeft(2, '0')}';
}

/// The plan, drawn as ribbons that all end at the table. Pull sideways to move
/// lunch.
class Ribbons extends StatefulWidget {
  const Ribbons({
    super.key,
    required this.plan,
    required this.dishes,
    required this.serveAt,
    required this.onShift,
  });

  final Plan plan;
  final List<Dish> dishes;
  final DateTime serveAt;

  /// Minutes, in fives.
  final ValueChanged<int> onShift;

  @override
  State<Ribbons> createState() => _RibbonsState();
}

class _RibbonsState extends State<Ribbons> with TickerProviderStateMixin {
  late final _pull = AnimationController.unbounded(vsync: this);
  late final _settle = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  )..forward();
  late Plan _old = widget.plan;
  int _given = 0;

  @override
  void didUpdateWidget(Ribbons o) {
    super.didUpdateWidget(o);
    if (o.plan != widget.plan) {
      _old = o.plan;
      _settle.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _pull.dispose();
    _settle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final rows = widget.dishes.length;
    return Semantics(
      slider: true,
      label: 'Serving time',
      value: clock(widget.serveAt),
      increasedValue: clock(widget.serveAt.add(const Duration(minutes: 5))),
      decreasedValue: clock(
        widget.serveAt.subtract(const Duration(minutes: 5)),
      ),
      onIncrease: () => widget.onShift(5),
      onDecrease: () => widget.onShift(-5),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onHorizontalDragStart: (_) {
          _pull.stop();
          _given = 0;
        },
        onHorizontalDragUpdate: (d) {
          _pull.value += d.delta.dx;
          final want = (_pull.value / 16).truncate();
          if (want != _given) {
            HapticFeedback.selectionClick();
            widget.onShift((want - _given) * 5);
            _given = want;
          }
        },
        onHorizontalDragEnd: (_) => _pull.springTo(0, spring: Springs.glide),
        child: AnimatedSize(
          duration: const Duration(milliseconds: 320),
          curve: easeOut,
          alignment: Alignment.topCenter,
          child: SizedBox(
            height: math.max(rows, 1) * 32.0,
            width: double.infinity,
            child: CustomPaint(
              painter: _RibbonPainter(
                widget.plan,
                _old,
                widget.dishes,
                _settle,
                _pull,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RibbonPainter extends CustomPainter {
  _RibbonPainter(this.plan, this.old, this.dishes, this.settle, this.pull)
    : super(repaint: Listenable.merge([settle, pull]));

  final Plan plan, old;
  final List<Dish> dishes;
  final Animation<double> settle, pull;

  @override
  void paint(Canvas canvas, Size size) {
    if (dishes.isEmpty) return;
    final lean = rubber(pull.value, 26);
    final right = size.width - 2 + lean;
    final spanMin = math.max(-plan.start, 20.0);
    final unit = (size.width - 2) / spanMin;

    for (var r = 0; r < dishes.length; r++) {
      final d = dishes[r];
      final t = easeOut.transform(
        span(settle.value, r * 0.09, 0.62 + r * 0.09),
      );
      final before = old.of(d);
      final y = r * 32.0 + 3;
      final slots = plan.of(d);
      final tint = Color(d.tint);
      for (final s in slots) {
        final from = before.length > s.index ? before[s.index] : null;
        final a = mix(from?.start ?? 0, s.start, t);
        final b = mix(from?.end ?? 0, s.end, t);
        // Pulled ribbons stretch like cloth, more the further from the table.
        final give = lean * 0.0 - lean * (-a / spanMin) * 0.55;
        final rect = Rect.fromLTRB(
          right + a * unit + give,
          y,
          right + b * unit + give * (b == 0 ? 0 : 1),
          y + 26,
        );
        if (rect.width < 1) continue;
        final first = s.index == 0, last = s.index == slots.length - 1;
        canvas.drawRRect(
          RRect.fromRectAndCorners(
            Rect.fromLTRB(
              rect.left + (first ? 0 : 1),
              rect.top,
              rect.right - (last ? 0 : 1),
              rect.bottom,
            ),
            topLeft: Radius.circular(first ? 9 : 2),
            bottomLeft: Radius.circular(first ? 9 : 2),
            topRight: Radius.circular(last ? 9 : 2),
            bottomRight: Radius.circular(last ? 9 : 2),
          ),
          // Solid where it needs your hands, pale where it looks after itself.
          Paint()
            ..color = s.step.hands
                ? tint
                : Color.lerp(Tones.enamel, tint, .38)!,
        );
      }
      final tp = TextPainter(
        text: TextSpan(text: d.name, style: type(15, weight: 600)),
        textDirection: TextDirection.ltr,
      )..layout();
      final left =
          right +
          mix(before.isEmpty ? 0 : before.first.start, slots.first.start, t) *
              unit;
      if (left > tp.width + 10) {
        tp.paint(canvas, Offset(left - tp.width - 9 - lean * .4, y + 4));
      } else {
        final wide = slots.reduce(
          (a, b) => b.end - b.start > a.end - a.start ? b : a,
        );
        final x = right + wide.start * unit + 10;
        tp.paint(canvas, Offset(x - lean * .4, y + 4));
      }
      tp.dispose();
    }
  }

  @override
  bool shouldRepaint(_RibbonPainter o) => true;
}
