import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../data/models.dart';

/// One step with a place in time. Minutes are relative to serving, so -20 is
/// twenty minutes before the food lands.
@immutable
class Slot {
  const Slot(this.dish, this.index, this.start, this.end);

  final Dish dish;
  final int index;
  final double start, end;

  CookStep get step => dish.steps[index];

  Slot shift(double by) => Slot(dish, index, start + by, end + by);
}

@immutable
class Plan {
  const Plan(this.slots);

  /// Sorted by start time.
  final List<Slot> slots;

  double get start => slots.isEmpty ? 0 : slots.first.start;
  double get end => slots.fold(0.0, (a, s) => math.max(a, s.end));

  List<Slot> of(Dish d) =>
      slots.where((s) => s.dish == d).toList()
        ..sort((a, b) => a.index - b.index);
}

/// Works backwards from the moment of serving.
///
/// Every dish ends at zero. Steps are placed latest-first, each one butted up
/// against the step after it, except that a cook has one pair of hands: if two
/// hands-on steps would overlap, the longer-running dish gives way and starts
/// earlier. What's left between steps is waiting time, never a clash.
Plan plan(List<Dish> dishes) {
  final placed = <Slot>[];
  final hands = <(double, double)>[];
  final next = {for (final d in dishes) d: d.steps.length - 1};
  final deadline = {for (final d in dishes) d: 0.0};

  double fit(double end, double length) {
    var e = end;
    var moved = true;
    while (moved) {
      moved = false;
      for (final (a, b) in hands) {
        if (e > a + 1e-9 && e - length < b - 1e-9) {
          e = a;
          moved = true;
        }
      }
    }
    return e;
  }

  while (true) {
    Dish? pick;
    double pickEnd = double.negativeInfinity;
    for (final d in dishes) {
      final i = next[d]!;
      if (i < 0) continue;
      final s = d.steps[i];
      final end = s.hands
          ? fit(deadline[d]!, s.minutes.toDouble())
          : deadline[d]!;
      final better =
          end > pickEnd + 1e-9 ||
          ((end - pickEnd).abs() < 1e-9 && d.minutes < pick!.minutes);
      if (better) {
        pick = d;
        pickEnd = end;
      }
    }
    if (pick == null) break;
    final i = next[pick]!;
    final s = pick.steps[i];
    final start = pickEnd - s.minutes;
    placed.add(Slot(pick, i, start, pickEnd));
    if (s.hands) hands.add((start, pickEnd));
    next[pick] = i - 1;
    deadline[pick] = start;
  }
  placed.sort((a, b) => a.start.compareTo(b.start));
  return Plan(placed);
}

/// Gives a dish [minutes] more (or less) on the step running at [now], and
/// slides the rest of that dish along with it. If that carries it past the
/// serving time, the plan's end says by how much.
Plan stretch(Plan p, Dish dish, double now, double minutes) {
  final mine = p.of(dish);
  final at = mine.indexWhere((s) => now >= s.start && now < s.end);
  if (at < 0) return p;
  final cur = mine[at];
  // Never let a turn of the knob end the step in the past.
  final end = math.max(cur.end + minutes, now + 0.5);
  final by = end - cur.end;
  final next = <Slot>[
    for (final s in p.slots)
      if (s.dish != dish || s.index < cur.index)
        s
      else if (s.index == cur.index)
        Slot(dish, s.index, s.start, end)
      else
        s.shift(by),
  ]..sort((a, b) => a.start.compareTo(b.start));
  return Plan(next);
}
