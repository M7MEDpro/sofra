import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../art/vessel.dart';
import '../core/bars.dart';
import '../core/buttons.dart';
import '../core/motion.dart';
import '../core/tones.dart';
import '../data/demo_repository.dart';
import '../data/models.dart';
import '../dish/dish_screen.dart';
import '../plan/planner.dart';
import '../state/kitchen.dart';
import 'knob.dart';
import 'layout.dart';
import 'ribbons.dart';
import 'shelf.dart';

/// One vessel and everything that can be true of its position. The same object
/// is the plate on the table and the pot on the stove.
class _Body {
  _Body(TickerProvider v)
    : move = AnimationController.unbounded(vsync: v, value: 1),
      place = AnimationController.unbounded(vsync: v),
      lid = AnimationController.unbounded(vsync: v),
      gone = AnimationController(
        vsync: v,
        duration: const Duration(milliseconds: 200),
      );

  /// Between table spots.
  final AnimationController move;

  /// 0 on the table, 1 on the stove.
  final AnimationController place;
  final AnimationController lid;
  final AnimationController gone;
  Spot? from, to;
  bool leaving = false;

  Spot get spot {
    final a = from!, b = to!, t = move.value;
    return Spot(Offset.lerp(a.at, b.at, t)!, mix(a.size, b.size, t));
  }

  void dispose() {
    for (final c in [move, place, lid, gone]) {
      c.dispose();
    }
  }
}

/// A single tall room: table above, stove below. The camera walks between them
/// and the food makes the trip with it.
class KitchenScreen extends ConsumerStatefulWidget {
  const KitchenScreen({super.key});

  @override
  ConsumerState<KitchenScreen> createState() => _KitchenScreenState();
}

class _KitchenScreenState extends ConsumerState<KitchenScreen>
    with TickerProviderStateMixin {
  late final _cam = AnimationController.unbounded(vsync: this);
  late final _time = AnimationController.unbounded(vsync: this);
  late final _speed = AnimationController.unbounded(vsync: this, value: 1);
  late final Ticker _ticker = createTicker(_tick);
  final _bodies = <Dish, _Body>{};
  final _order = <Dish>[];
  Duration _last = Duration.zero;
  double _owed = 0;
  bool _shelf = false;
  Offset? _pickedFrom;

  /// How fast the clock runs while "skip ahead" is held: minutes per second.
  static const _skip = 5.0;

  @override
  void initState() {
    super.initState();
    _ticker.start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _cam.dispose();
    _time.dispose();
    _speed.dispose();
    for (final b in _bodies.values) {
      b.dispose();
    }
    super.dispose();
  }

  void _tick(Duration at) {
    final dt = (at - _last).inMicroseconds / 1e6;
    _last = at;
    final cook = ref.read(cookProvider);
    // Nothing on the stove, nothing to redraw.
    if (cook == null) return;
    _time.value += math.min(dt, 0.1);
    final all = cook.finished;
    if (all) return;
    _owed += dt * (_speed.value <= 1.01 ? 1 / 60 : (_speed.value - 1) * _skip);
    // A quarter second of real time is as often as a timer needs to move.
    if (_speed.value <= 1.01 && _owed < 0.25 / 60) return;
    ref.read(cookProvider.notifier).advance(_owed);
    _owed = 0;
    _react();
  }

  void _react() {
    final cook = ref.read(cookProvider)!;
    for (final d in _order) {
      if (cook.potOf(d) != PotState.ready) continue;
      final b = _bodies[d]!;
      if (!d.usesFire) {
        ref.read(cookProvider.notifier).serve(d);
      } else if (b.lid.value == 0 && !b.lid.isAnimating) {
        b.lid.springTo(1, spring: Springs.weight);
        HapticFeedback.heavyImpact();
      }
    }
    if (ref.read(cookProvider)!.finished) _everyoneSit();
  }

  void _everyoneSit() {
    Future<void>.delayed(const Duration(milliseconds: 260), () {
      if (mounted) _cam.springTo(0, spring: Springs.glide);
    });
  }

  // Actions ----------------------------------------------------------------

  void _start(Meal meal) {
    final p = ref.read(planProvider);
    final now = ref.read(nowProvider)();
    var at = now.difference(meal.serveAt).inSeconds / 60;
    if (at > p.start) {
      ref
          .read(mealProvider.notifier)
          .serveAt(now.add(Duration(seconds: (-p.start * 60).round())));
      at = p.start;
    }
    HapticFeedback.mediumImpact();
    ref.read(cookProvider.notifier).begin(at: at);
    final pots = meal.dishes.where((d) => d.usesFire).toList();
    for (var i = 0; i < pots.length; i++) {
      final b = _bodies[pots[i]]!;
      b.lid.value = 0;
      Future<void>.delayed(Duration(milliseconds: 70 * i), () {
        if (mounted) b.place.springTo(1, spring: Springs.weight);
      });
    }
    Future<void>.delayed(const Duration(milliseconds: 90), () {
      if (mounted) _cam.springTo(1, spring: Springs.glide);
    });
  }

  void _serve(Dish d) {
    HapticFeedback.mediumImpact();
    ref.read(cookProvider.notifier).serve(d);
    _bodies[d]!.place.springTo(0, spring: Springs.glide);
    if (ref.read(cookProvider)!.finished) _everyoneSit();
  }

  void _stop() {
    ref.read(cookProvider.notifier).stop();
    for (final b in _bodies.values) {
      b.place.springTo(0, spring: Springs.glide);
      b.lid.value = 0;
    }
    _cam.springTo(0, spring: Springs.glide);
  }

  Future<void> _sitDown() async {
    await ref.read(cookProvider.notifier).sitDown();
    for (final b in _bodies.values) {
      b.lid.value = 0;
    }
  }

  Future<void> _open(Dish d) async {
    final b = _bodies[d]!;
    await Navigator.of(context).push(DishRoute(dish: d, from: b.spot));
  }

  /// Keeps one body per dish and sends each to its current spot.
  void _arrange(List<Dish> dishes, Rect table) {
    for (final d in _order) {
      final b = _bodies[d]!;
      if (!dishes.contains(d) && !b.leaving) {
        b.leaving = true;
        b.gone.forward().whenComplete(() {
          if (!mounted) return;
          setState(() {
            _order.remove(d);
            _bodies.remove(d)?.dispose();
          });
        });
      }
    }
    for (var i = 0; i < dishes.length; i++) {
      final d = dishes[i];
      final target = plateSpot(i, dishes.length, table);
      final b = _bodies[d];
      if (b == null || b.leaving) {
        final fresh = _Body(this);
        if (b != null) {
          _order.remove(d);
          WidgetsBinding.instance.addPostFrameCallback((_) => b.dispose());
        }
        fresh.to = target;
        final picked = _pickedFrom;
        if (picked != null) {
          fresh.from = Spot(picked, 112);
          _pickedFrom = null;
          fresh.move.value = 0;
          fresh.move.springTo(1, spring: Springs.weight);
        } else {
          // First laying of the table: plates are set down one at a time.
          fresh.from = Spot(
            target.at - const Offset(0, 46),
            target.size * 1.16,
          );
          fresh.move.value = 0;
          Future<void>.delayed(Duration(milliseconds: 160 + 110 * i), () {
            if (mounted && _bodies[d] == fresh) {
              fresh.move.springTo(1, spring: Springs.weight);
            }
          });
        }
        _bodies[d] = fresh;
        _order.add(d);
      } else if ((b.to!.at - target.at).distance > 0.5 ||
          (b.to!.size - target.size).abs() > 0.5) {
        final now = b.spot;
        b
          ..from = now
          ..to = target
          ..move.value = 0;
        b.move.springTo(1, spring: Springs.weight, velocity: 0);
      }
    }
  }

  // Build ------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final meal = ref.watch(mealProvider);
    final m = meal.value;
    if (m == null) {
      return Scaffold(
        body: meal.hasError
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        "Couldn't load your kitchen. Check your connection and try again.",
                        textAlign: TextAlign.center,
                        style: type(19, height: 1.4),
                      ),
                      const SizedBox(height: 20),
                      BigButton(
                        label: 'Try again',
                        onTap: () => ref.invalidate(mealProvider),
                      ),
                    ],
                  ),
                ),
              )
            : const SizedBox.expand(),
      );
    }
    final cook = ref.watch(cookProvider);
    final Plan plan = cook?.plan ?? ref.watch(planProvider);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: cook != null && !cook.finished ? lightBars : darkBars,
      child: PopScope(
        canPop: !_shelf,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) setState(() => _shelf = false);
        },
        child: Scaffold(
          body: LayoutBuilder(
            builder: (context, box) {
              final w = box.maxWidth, h = box.maxHeight;
              final pad = MediaQuery.paddingOf(context);
              final sitting = cook?.finished ?? false;
              final panelH = _shelf
                  ? 278 + pad.bottom
                  : sitting
                  ? 232 + pad.bottom
                  : 178 + math.max(m.dishes.length, 1) * 32.0 + pad.bottom;
              final table = Rect.fromLTRB(0, pad.top + 84, w, h - panelH - 4);
              final hob = Rect.fromLTRB(
                0,
                pad.top + 196,
                w,
                h - pad.bottom - 112,
              );
              _arrange(m.dishes, table);
              final pots = m.dishes.where((d) => d.usesFire).toList();

              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onVerticalDragUpdate: cook == null
                    ? null
                    : (d) => _cam.value = (_cam.value - d.delta.dy / h).clamp(
                        -0.04,
                        1.04,
                      ),
                onVerticalDragEnd: cook == null
                    ? null
                    : (d) {
                        final v = -d.velocity.pixelsPerSecond.dy / h;
                        final to = v.abs() > 0.6
                            ? (v > 0 ? 1.0 : 0.0)
                            : _cam.value.roundToDouble();
                        _cam.springTo(to, spring: Springs.glide, velocity: v);
                      },
                child: AnimatedBuilder(
                  animation: _cam,
                  builder: (_, _) {
                    final cam = _cam.value;
                    return Stack(
                      // Off-screen vessels collapse to nothing; the room must not.
                      fit: StackFit.expand,
                      clipBehavior: Clip.hardEdge,
                      children: [
                        if (cam < 0.999)
                          Positioned(
                            left: 0,
                            right: 0,
                            top: -cam * h,
                            height: h,
                            child: _tableHalf(m, cook, plan, panelH, pad),
                          ),
                        if (cam > 0.001 && cook != null)
                          Positioned(
                            left: 0,
                            right: 0,
                            top: (1 - cam) * h,
                            height: h,
                            child: _stoveHalf(m, cook, pots, hob, pad),
                          ),
                        for (final d in _order)
                          _vessel(d, m, cook, pots, hob, h, cam),
                        if (cam < 0.999)
                          Positioned(
                            left: 0,
                            right: 0,
                            bottom: cam * h,
                            child: _panel(m, cook, plan, panelH, pad),
                          ),
                      ],
                    );
                  },
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _tableHalf(
    Meal m,
    Cook? cook,
    Plan plan,
    double panelH,
    EdgeInsets pad,
  ) {
    return ColoredBox(
      color: Tones.butter,
      child: Padding(
        padding: EdgeInsets.fromLTRB(24, pad.top + 14, 24, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              m.name,
              style: type(33, weight: 800, tracking: -0.4, height: 1.1),
            ),
            const SizedBox(height: 2),
            Text(
              m.people == 1 ? 'Just you' : 'For ${m.people} people',
              style: type(18, color: Tones.inkSoft),
            ),
          ],
        ),
      ),
    );
  }

  Widget _panel(Meal m, Cook? cook, Plan plan, double height, EdgeInsets pad) {
    final sitting = cook?.finished ?? false;
    final now = ref.read(nowProvider)();
    final startAt = m.serveAt.add(Duration(seconds: (plan.start * 60).round()));
    final tight = now.isAfter(startAt);
    final eatAt = now.add(Duration(seconds: (-plan.start * 60).round()));

    final Widget body;
    if (_shelf) {
      body = Shelf(
        key: const ValueKey('shelf'),
        onClose: () => setState(() => _shelf = false),
        onPick: (d, from) {
          _pickedFrom = m.dishes.contains(d) ? null : from;
          ref.read(mealProvider.notifier).toggle(d);
        },
      );
    } else if (sitting) {
      body = Padding(
        key: const ValueKey('sit'),
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 14),
            Text(
              'Everything is hot.\nSit down.',
              style: type(36, weight: 800, height: 1.12, tracking: -0.4),
            ),
            const Spacer(),
            BigButton(label: "We're eating", onTap: _sitDown),
            const SizedBox(height: 14),
          ],
        ),
      );
    } else {
      body = Padding(
        key: const ValueKey('plan'),
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 62,
              child: Row(
                children: [
                  _ServeTime(m.serveAt),
                  const Spacer(),
                  if (cook == null)
                    TextAction(
                      label: 'Add a dish',
                      onTap: () => setState(() => _shelf = true),
                    )
                  else
                    TextAction(
                      label: 'Stop',
                      color: Tones.tomato,
                      onTap: _stop,
                    ),
                ],
              ),
            ),
            if (m.dishes.isEmpty)
              SizedBox(
                height: 32,
                child: Text(
                  'Add a dish and it gets a place in the plan.',
                  style: type(17, color: Tones.inkSoft),
                ),
              )
            else
              Ribbons(
                plan: plan,
                dishes: m.dishes,
                serveAt: m.serveAt,
                onShift: cook != null
                    ? (_) {}
                    : (min) => ref
                          .read(mealProvider.notifier)
                          .serveAt(
                            ref
                                .read(mealProvider)
                                .requireValue
                                .serveAt
                                .add(Duration(minutes: min)),
                          ),
              ),
            const Spacer(),
            BigButton(
              label: cook != null
                  ? 'Back to the stove'
                  : tight
                  ? 'Start now, eat at ${clock(eatAt)}'
                  : 'Start by ${clock(startAt)}',
              onTap: m.dishes.isEmpty
                  ? null
                  : cook != null
                  ? () => _cam.springTo(1, spring: Springs.glide)
                  : () => _start(m),
            ),
            const SizedBox(height: 14),
          ],
        ),
      );
    }

    return AnimatedContainer(
      duration: const Duration(milliseconds: 420),
      curve: easeOut,
      height: height,
      padding: EdgeInsets.only(top: 8, bottom: pad.bottom),
      decoration: const BoxDecoration(
        color: Tones.enamel,
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
      child: ClipRect(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 260),
          switchInCurve: easeOut,
          layoutBuilder: (c, p) => Stack(
            children: [
              for (final x in [...p, ?c])
                Positioned.fill(
                  child: OverflowBox(
                    alignment: Alignment.topCenter,
                    maxHeight: height - pad.bottom - 8,
                    minHeight: height - pad.bottom - 8,
                    child: x,
                  ),
                ),
            ],
          ),
          child: body,
        ),
      ),
    );
  }

  Widget _stoveHalf(
    Meal m,
    Cook cook,
    List<Dish> pots,
    Rect hob,
    EdgeInsets pad,
  ) {
    final demo = ref.watch(repositoryProvider) is DemoRepository;
    final left = cook.late - cook.now;
    final late = cook.late.round();
    return ColoredBox(
      color: Tones.slate,
      child: Stack(
        children: [
          Positioned(
            left: 24,
            right: 24,
            top: pad.top + 6,
            height: 48,
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    late > 0
                        ? '${_mins(left)} left, $late late'
                        : '${_mins(left)} to go',
                    style: type(
                      18,
                      weight: 600,
                      color: late > 0 ? Tones.flame : Tones.slateSoft,
                    ),
                  ),
                ),
                if (demo)
                  Semantics(
                    button: true,
                    label: 'Hold to skip ahead',
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTapDown: (_) =>
                          _speed.springTo(2, spring: Springs.glide),
                      onTapUp: (_) => _speed.springTo(1),
                      onTapCancel: () => _speed.springTo(1),
                      child: AnimatedBuilder(
                        animation: _speed,
                        builder: (_, _) => Container(
                          height: 38,
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: Color.lerp(
                              Tones.slateDeep,
                              Tones.butter,
                              (_speed.value - 1).clamp(0, 1),
                            ),
                            borderRadius: BorderRadius.circular(19),
                          ),
                          child: Text(
                            'Hold to skip',
                            style: type(
                              16,
                              weight: 600,
                              color: Color.lerp(
                                Tones.slateSoft,
                                Tones.ink,
                                (_speed.value - 1).clamp(0, 1),
                              )!,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Positioned(
            left: 24,
            right: 24,
            top: pad.top + 62,
            height: 130,
            child: _Now(
              cook: cook,
              onDone: (s) => ref.read(cookProvider.notifier).tick(s),
            ),
          ),
          for (var i = 0; i < pots.length; i++)
            _label(pots[i], cook, burnerSpot(i, pots.length, hob)),
          Positioned(
            left: 18,
            right: 18,
            bottom: pad.bottom + 8,
            height: 92,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                for (final d in pots)
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Knob(
                        key: ValueKey('knob-${d.id}'),
                        label: d.name,
                        enabled: cook.potOf(d) == PotState.cooking,
                        size: 58,
                        onTurn: (n) => ref
                            .read(cookProvider.notifier)
                            .turn(d, n.toDouble()),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        d.name,
                        style: type(14, weight: 500, color: Tones.slateSoft),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static String _mins(double m) {
    final n = math.max(0, m.ceil());
    if (n < 60) return '$n min';
    return n % 60 == 0 ? '${n ~/ 60} h' : '${n ~/ 60} h ${n % 60} min';
  }

  Widget _label(Dish d, Cook cook, Spot s) {
    final st = cook.potOf(d);
    final left = math.max(0.0, cook.left(d));
    final sec = (left * 60).ceil();
    final text = switch (st) {
      PotState.ready => 'Take it off',
      PotState.served => '',
      _ =>
        sec >= 3600
            ? _mins(left)
            : '${sec ~/ 60}:${(sec % 60).toString().padLeft(2, '0')}',
    };
    return Positioned(
      left: s.at.dx - 90,
      width: 180,
      top: s.at.dy + s.size * 0.51,
      child: IgnorePointer(
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: type(
            24,
            weight: 700,
            color: st == PotState.ready
                ? Tones.flame
                : st == PotState.cooking
                ? Tones.enamel
                : Tones.slateSoft,
          ),
        ),
      ),
    );
  }

  Widget _vessel(
    Dish d,
    Meal m,
    Cook? cook,
    List<Dish> pots,
    Rect hob,
    double h,
    double cam,
  ) {
    final b = _bodies[d]!;
    final pi = pots.indexOf(d);
    return AnimatedBuilder(
      key: ValueKey('vessel-${d.id}'),
      animation: Listenable.merge([b.move, b.place, b.lid, b.gone]),
      builder: (_, _) {
        final p = pi < 0 ? 0.0 : b.place.value;
        final t = b.spot;
        final s = pi < 0 ? t : burnerSpot(pi, pots.length, hob);
        final a = t.at - Offset(0, cam * h);
        final z = s.at + Offset(0, (1 - cam) * h);
        final travel = math.sin(p.clamp(0, 1) * math.pi);
        final at =
            Offset.lerp(a, z, p)! +
            Offset(26 * travel * (pi.isEven ? -1 : 1), 0);
        final size =
            mix(t.size, s.size, p) *
            (1 + 0.13 * travel) *
            (1 - 0.12 * b.gone.value);
        if (at.dy < -size || at.dy > h + size) return const SizedBox.shrink();

        final st = cook?.potOf(d);
        final burning = st == PotState.cooking ? 1.0 : 0.0;
        final hot = st == PotState.served || (cook?.finished ?? false);
        final ready = st == PotState.ready && pi >= 0;
        final onStove = p > 0.5;

        return Positioned(
          left: at.dx - size / 2,
          top: at.dy - size / 2,
          width: size,
          height: size,
          child: Opacity(
            opacity: (1 - b.gone.value) * span(b.move.value, 0, 0.25),
            child: Semantics(
              button: true,
              label: ready ? 'Take ${d.name} to the table' : d.name,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: ready
                    ? () => _serve(d)
                    : onStove
                    ? null
                    : () => _open(d),
                child: FittedBox(
                  child: SizedBox.square(
                    dimension: 240,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        if (p > 0.9)
                          TweenAnimationBuilder<double>(
                            tween: Tween(end: burning),
                            duration: const Duration(milliseconds: 420),
                            curve: easeOut,
                            builder: (_, v, _) => CustomPaint(
                              size: const Size.square(240),
                              painter: FlamePainter(
                                time: _time,
                                left: cook?.flame(d) ?? 0,
                                power: v,
                              ),
                            ),
                          ),
                        Vessel(
                          dish: d.id,
                          size: 240,
                          pot: p.clamp(0, 1),
                          cooked: st == null || !onStove
                              ? 1
                              : (1 - (cook?.flame(d) ?? 0) * 1.1),
                        ),
                        if (p > 0.9 || hot)
                          TweenAnimationBuilder<double>(
                            tween: Tween(end: burning),
                            duration: const Duration(milliseconds: 600),
                            builder: (_, v, _) => CustomPaint(
                              size: const Size.square(240),
                              painter: SimmerPainter(
                                time: _time,
                                boil: v,
                                steam: hot && d.usesFire ? 1 : v,
                                seed: d.id.length * 7 + pi,
                              ),
                            ),
                          ),
                        if (b.lid.value > 0.001 && onStove) _lid(b, ready),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _lid(_Body b, bool ready) {
    final still = reduceMotion(context);
    return AnimatedBuilder(
      animation: _time,
      child: const RepaintBoundary(
        child: CustomPaint(size: Size.square(240), painter: LidPainter()),
      ),
      builder: (_, child) {
        // One short rattle every two seconds: noticeable, not nagging.
        final beat = (_time.value % 2.0) / 2.0;
        final shake = ready && !still && beat < 0.22
            ? math.sin(beat * 210) * (1 - beat / 0.22)
            : 0.0;
        final v = b.lid.value;
        return Opacity(
          opacity: (v * 2).clamp(0, 1),
          child: Transform.translate(
            offset: Offset(shake * 2.2, -46 * (1 - v)),
            child: Transform.rotate(
              angle: shake * 0.035,
              child: Transform.scale(scale: 1 + 0.2 * (1 - v), child: child),
            ),
          ),
        );
      },
    );
  }
}

class _ServeTime extends StatelessWidget {
  const _ServeTime(this.at);

  final DateTime at;

  @override
  Widget build(BuildContext context) {
    final s = clock(at);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        for (var i = 0; i < s.length; i++)
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            transitionBuilder: (c, a) => FadeTransition(
              opacity: a,
              child: SlideTransition(
                position: Tween(
                  begin: const Offset(0, .35),
                  end: Offset.zero,
                ).animate(a),
                child: c,
              ),
            ),
            child: Text(
              s[i],
              key: ValueKey('$i${s[i]}'),
              style: type(44, weight: 800, height: 1.1, tracking: -0.5),
            ),
          ),
      ],
    );
  }
}

/// The one thing to do right now, and what's after it.
class _Now extends StatelessWidget {
  const _Now({required this.cook, required this.onDone});

  final Cook cook;
  final ValueChanged<Slot> onDone;

  @override
  Widget build(BuildContext context) {
    final task = cook.task;
    final next = cook.upcoming;
    final ready = cook.plan.slots
        .map((s) => s.dish)
        .toSet()
        .where((d) => d.usesFire && cook.potOf(d) == PotState.ready)
        .toList();
    final String text;
    final String? then;
    if (ready.isNotEmpty) {
      text = ready.length == 1
          ? '${ready.first.name} is ready'
          : '${ready.length} pots are ready';
      then = 'Tap a lid to take it to the table';
    } else if (task != null) {
      text = task.step.text;
      then = next == null
          ? null
          : 'Then in ${math.max(1, (next.start - cook.now).ceil())} min: ${_lower(next.step.text)}';
    } else {
      text = next == null
          ? 'Hands free until it lands'
          : 'Hands free for ${math.max(1, (next.start - cook.now).ceil())} min';
      then = next == null ? null : 'Next: ${_lower(next.step.text)}';
    }
    return Stack(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 320),
                switchInCurve: easeOut,
                layoutBuilder: (c, p) =>
                    Stack(alignment: Alignment.topLeft, children: [...p, ?c]),
                transitionBuilder: (c, a) => FadeTransition(
                  opacity: a,
                  child: SlideTransition(
                    position: Tween(
                      begin: const Offset(0, 0.16),
                      end: Offset.zero,
                    ).animate(a),
                    child: c,
                  ),
                ),
                child: Column(
                  key: ValueKey(
                    task == null || ready.isNotEmpty
                        ? text.replaceAll(RegExp(r'\d+'), '#')
                        : Cook.key(task),
                  ),
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      text,
                      maxLines: 2,
                      style: type(
                        30,
                        weight: 700,
                        color: Tones.butter,
                        height: 1.12,
                        tracking: -0.3,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      then ?? '',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: type(16, color: Tones.slateSoft, height: 1.3),
                    ),
                  ],
                ),
              ),
            ),
            if (task != null && ready.isEmpty) const SizedBox(width: 98),
          ],
        ),
        Positioned(
          right: 0,
          top: 0,
          child: _Tick(
            show: task != null && ready.isEmpty,
            onTap: () {
              final t = task;
              if (t != null) onDone(t);
            },
          ),
        ),
      ],
    );
  }

  static String _lower(String s) => s[0].toLowerCase() + s.substring(1);
}

class _Tick extends StatelessWidget {
  const _Tick({required this.show, required this.onTap});

  final bool show;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    ignoring: !show,
    child: AnimatedOpacity(
      opacity: show ? 1 : 0,
      duration: const Duration(milliseconds: 180),
      child: SizedBox(
        width: 84,
        child: FittedBox(
          child: SizedBox(
            width: 92,
            child: BigButton(
              label: 'Done',
              color: Tones.butter,
              ink: Tones.ink,
              onTap: onTap,
            ),
          ),
        ),
      ),
    ),
  );
}
