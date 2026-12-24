import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../core/motion.dart';
import '../core/tones.dart';

/// A cooker knob. A notch is one minute.
class Knob extends StatefulWidget {
  const Knob({
    super.key,
    required this.label,
    required this.enabled,
    required this.onTurn,
    this.size = 62,
  });

  final String label;
  final bool enabled;
  final ValueChanged<int> onTurn;
  final double size;

  @override
  State<Knob> createState() => _KnobState();
}

class _KnobState extends State<Knob> with TickerProviderStateMixin {
  static const _notch = math.pi / 10;
  late final _angle = AnimationController.unbounded(vsync: this);
  late final _grip = AnimationController.unbounded(vsync: this);
  int _at = 0;

  @override
  void initState() {
    super.initState();
    _angle.addListener(() {
      final n = (_angle.value / _notch).round();
      if (n != _at) {
        final by = n - _at;
        _at = n;
        HapticFeedback.selectionClick();
        widget.onTurn(by);
      }
    });
  }

  @override
  void dispose() {
    _angle.dispose();
    _grip.dispose();
    super.dispose();
  }

  void _nudge(int by) =>
      _angle.springTo((_at + by) * _notch, spring: Springs.snap);

  @override
  Widget build(BuildContext context) {
    return Semantics(
      slider: true,
      enabled: widget.enabled,
      label: '${widget.label} time',
      value: 'one minute per step',
      increasedValue: 'one minute more',
      decreasedValue: 'one minute less',
      onIncrease: widget.enabled ? () => _nudge(1) : null,
      onDecrease: widget.enabled ? () => _nudge(-1) : null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onPanStart: widget.enabled
            ? (_) {
                _angle.stop();
                _grip.springTo(1);
              }
            : null,
        onPanUpdate: widget.enabled
            ? (d) {
                final c = context.size!.center(Offset.zero);
                final now = d.localPosition - c, was = now - d.delta;
                var a = now.direction - was.direction;
                if (a > math.pi) a -= 2 * math.pi;
                if (a < -math.pi) a += 2 * math.pi;
                // Near the hub a small move is a huge angle; use the sideways
                // component there instead.
                _angle.value += now.distance > 16
                    ? a.clamp(-.4, .4)
                    : d.delta.dx / 40;
              }
            : null,
        onPanEnd: widget.enabled
            ? (_) {
                _angle.springTo(_at * _notch);
                _grip.springTo(0);
              }
            : null,
        child: AnimatedBuilder(
          animation: Listenable.merge([_angle, _grip]),
          builder: (_, _) => Transform.scale(
            scale: 1 + 0.12 * _grip.value,
            child: AnimatedOpacity(
              opacity: widget.enabled ? 1 : 0.4,
              duration: const Duration(milliseconds: 300),
              child: CustomPaint(
                size: Size.square(widget.size),
                painter: _KnobPainter(_angle.value, _grip.value),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _KnobPainter extends CustomPainter {
  _KnobPainter(this.angle, this.grip);

  final double angle, grip;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    canvas
      ..drawCircle(
        c + Offset(1.5, 4 + 3 * grip),
        r - 3,
        Paint()
          ..color = const Color(0x59141E2A)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, 5 + 4 * grip),
      )
      ..drawCircle(c, r - 2, Paint()..color = Tones.rim)
      ..drawCircle(
        c,
        r - 5,
        Paint()
          ..shader = ui.Gradient.linear(
            Offset(0, 0),
            Offset(size.width, size.height),
            const [Color(0xFFFFFEFA), Color(0xFFDEDCD2)],
          ),
      )
      ..save()
      ..translate(c.dx, c.dy)
      ..rotate(angle)
      ..drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(0, -r * .02),
            width: r * .42,
            height: r * 1.5,
          ),
          Radius.circular(r * .2),
        ),
        Paint()..color = Tones.rim,
      )
      ..drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(0, -r * .44),
            width: 3.4,
            height: r * .5,
          ),
          const Radius.circular(2),
        ),
        Paint()..color = Tones.butter,
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_KnobPainter o) => o.angle != angle || o.grip != grip;
}
