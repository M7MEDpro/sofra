import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../art/vessel.dart';
import '../core/buttons.dart';
import '../core/motion.dart';
import '../core/tones.dart';
import '../data/models.dart';
import '../kitchen/layout.dart';
import '../state/kitchen.dart';

/// The plate you tapped grows until it is the page.
class DishRoute extends PageRouteBuilder<void> {
  DishRoute({required Dish dish, required Spot from})
    : super(
        opaque: false,
        transitionDuration: const Duration(milliseconds: 620),
        reverseTransitionDuration: const Duration(milliseconds: 440),
        pageBuilder: (_, a, _) => DishScreen(dish: dish, from: from, arrive: a),
        transitionsBuilder: (_, _, _, child) => child,
      );
}

class _Circle extends CustomClipper<Path> {
  _Circle(this.at, this.r);

  final Offset at;
  final double r;

  @override
  Path getClip(Size size) =>
      Path()..addOval(Rect.fromCircle(center: at, radius: r));

  @override
  bool shouldReclip(_Circle o) => o.at != at || o.r != r;
}

class DishScreen extends ConsumerStatefulWidget {
  const DishScreen({
    super.key,
    required this.dish,
    required this.from,
    required this.arrive,
  });

  final Dish dish;
  final Spot from;
  final Animation<double> arrive;

  @override
  ConsumerState<DishScreen> createState() => _DishScreenState();
}

class _DishScreenState extends ConsumerState<DishScreen>
    with TickerProviderStateMixin {
  static const _seat = math.pi / 7;
  late final _spin = AnimationController.unbounded(vsync: this)
    ..addListener(_count);
  final _scroll = ScrollController();
  late final int _base = ref.read(mealProvider).requireValue.people;
  late int _people = _base;

  @override
  void dispose() {
    _spin.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _count() {
    final n = (_base + (_spin.value / _seat).round()).clamp(1, 12);
    if (n == _people) return;
    HapticFeedback.selectionClick();
    setState(() => _people = n);
  }

  void _end(double velocity) {
    final to = ((_spin.value + velocity * 0.12) / _seat).roundToDouble().clamp(
      1.0 - _base,
      12.0 - _base,
    );
    _spin.springTo(to * _seat, spring: Springs.glide, velocity: velocity);
    // Saved once the hand lets go, not on every seat it passes.
    ref.read(mealProvider.notifier).people((_base + to).round());
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.dish;
    final on = ref.watch(mealProvider).value?.dishes.contains(d) ?? false;
    final cooking = ref.watch(cookProvider) != null;
    final pad = MediaQuery.paddingOf(context);
    return LayoutBuilder(
      builder: (context, box) {
        final w = box.maxWidth, h = box.maxHeight;
        final home = Spot(Offset(w / 2, pad.top + w * 0.36), w * 1.02);
        return AnimatedBuilder(
          animation: Listenable.merge([widget.arrive, _scroll]),
          builder: (context, content) {
            final back = widget.arrive.status == AnimationStatus.reverse;
            final raw = widget.arrive.value;
            final t = back
                ? Curves.easeInOutCubic.transform(raw)
                : const Cubic(0.32, 0.72, 0, 1).transform(raw);
            final off = _scroll.hasClients
                ? math.max(0.0, _scroll.offset)
                : 0.0;
            final at =
                Offset.lerp(widget.from.at, home.at, t)! -
                Offset(0, off * 0.55 * t);
            final size = mix(widget.from.size, home.size, t);
            final reach = math.sqrt(w * w + h * h);
            return ClipPath(
              clipper: _Circle(at, mix(widget.from.size * 0.46, reach, t)),
              child: Material(
                color: Color.lerp(Tones.butter, Tones.enamel, span(t, 0, .5)),
                child: Stack(
                  children: [
                    Positioned(
                      left: at.dx - size / 2,
                      top: at.dy - size / 2,
                      child: AnimatedBuilder(
                        animation: _spin,
                        builder: (_, _) => Stack(
                          alignment: Alignment.center,
                          children: [
                            CustomPaint(
                              size: Size.square(size),
                              painter: _Seats(
                                _people,
                                _spin.value,
                                span(t, .6, 1),
                              ),
                            ),
                            Vessel(
                              dish: d.id,
                              size: size * mix(1, .84, t),
                              turn: _spin.value,
                            ),
                          ],
                        ),
                      ),
                    ),
                    Opacity(
                      opacity: span(raw, back ? .55 : .35, back ? 1 : .75),
                      child: content,
                    ),
                  ],
                ),
              ),
            );
          },
          child: Stack(
            children: [
              ListView(
                controller: _scroll,
                padding: EdgeInsets.fromLTRB(24, 0, 24, pad.bottom + 100),
                children: [
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onHorizontalDragStart: (_) => _spin.stop(),
                    onHorizontalDragUpdate: (x) =>
                        _spin.value += x.delta.dx / 118,
                    onHorizontalDragEnd: (x) =>
                        _end(x.velocity.pixelsPerSecond.dx / 118),
                    child: SizedBox(height: pad.top + w * 0.88),
                  ),
                  Text(
                    d.name,
                    style: type(44, weight: 800, height: 1, tracking: -0.8),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    d.blurb,
                    style: type(18, color: Tones.inkSoft, height: 1.35),
                  ),
                  const SizedBox(height: 26),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 160),
                        child: Text(
                          _people == 1 ? 'For one' : 'For $_people',
                          key: ValueKey(_people),
                          style: type(24, weight: 700),
                        ),
                      ),
                      const Spacer(),
                      Text(
                        'Turn the plate',
                        style: type(16, color: Tones.inkSoft),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  for (final i in d.ingredients)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 7),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 104,
                            child: AnimatedSwitcher(
                              duration: const Duration(milliseconds: 160),
                              layoutBuilder: (c, p) =>
                                  Stack(children: [...p, ?c]),
                              child: Text(
                                i.amount(_people),
                                key: ValueKey(i.amount(_people)),
                                style: type(18, weight: 700),
                              ),
                            ),
                          ),
                          Expanded(child: Text(i.name, style: type(18))),
                        ],
                      ),
                    ),
                  const SizedBox(height: 26),
                  Text('${d.minutes} minutes', style: type(24, weight: 700)),
                  const SizedBox(height: 8),
                  for (final s in d.steps)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            width: 104,
                            child: Text(
                              '${s.minutes} min',
                              style: type(
                                18,
                                weight: 700,
                                color: s.hands ? Tones.ink : Tones.inkSoft,
                              ),
                            ),
                          ),
                          Expanded(
                            child: Text(s.text, style: type(18, height: 1.3)),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: pad.bottom + 112,
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Tones.enamel.withValues(alpha: 0),
                          Tones.enamel,
                        ],
                        stops: const [0, 0.42],
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 24,
                right: 24,
                bottom: pad.bottom + 14,
                child: Row(
                  children: [
                    Expanded(
                      child: BigButton(
                        label: 'Back to the table',
                        onTap: () => Navigator.of(context).pop(),
                      ),
                    ),
                    if (!cooking) ...[
                      const SizedBox(width: 18),
                      TextAction(
                        label: on ? 'Remove' : 'Add',
                        color: Tones.tomato,
                        onTap: () {
                          Navigator.of(context).pop();
                          ref.read(mealProvider.notifier).toggle(d);
                        },
                      ),
                      const SizedBox(width: 6),
                    ],
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// A mark round the plate for everyone who's eating.
class _Seats extends CustomPainter {
  _Seats(this.people, this.turn, this.show);

  final int people;
  final double turn, show;

  @override
  void paint(Canvas canvas, Size size) {
    if (show <= 0) return;
    final c = size.center(Offset.zero);
    final r = size.width * 0.44;
    for (var i = 0; i < 12; i++) {
      final a = math.pi / 2 + (i - 5.5) * 0.158;
      final on = i < people;
      canvas.drawCircle(
        c + Offset(math.cos(math.pi - a), math.sin(math.pi - a)) * r,
        (on ? 6.0 : 3.0) * show,
        Paint()..color = on ? Tones.tomato : Tones.ink.withValues(alpha: 0.22),
      );
    }
  }

  @override
  bool shouldRepaint(_Seats o) =>
      o.people != people || o.turn != turn || o.show != show;
}
