import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/demo_repository.dart';
import '../data/models.dart';
import '../data/repository.dart';
import '../plan/planner.dart';

/// Overridden in `main` when Supabase keys are supplied.
final repositoryProvider = Provider<SofraRepository>((_) => DemoRepository());

final nowProvider = Provider<DateTime Function()>((_) => DateTime.now);

final dishesProvider = FutureProvider<List<Dish>>(
  (ref) => ref.watch(repositoryProvider).dishes(),
);
final pastProvider = FutureProvider<List<Meal>>(
  (ref) => ref.watch(repositoryProvider).past(),
);

class MealController extends AsyncNotifier<Meal> {
  static const maxDishes = 5;
  static const burners = 4;

  @override
  Future<Meal> build() => ref.watch(repositoryProvider).meal();

  void _set(Meal m) {
    state = AsyncData(m);
    ref.read(repositoryProvider).save(m);
  }

  /// Why [d] can't join the table, or null if it can.
  String? refuse(Dish d) {
    final m = state.value;
    if (m == null || m.dishes.contains(d)) return null;
    if (m.dishes.length >= maxDishes) return 'The table is full.';
    if (d.usesFire && m.dishes.where((x) => x.usesFire).length >= burners) {
      return 'All four burners are taken.';
    }
    return null;
  }

  void toggle(Dish d) {
    final m = state.value;
    if (m == null || refuse(d) != null) return;
    _set(
      m.copyWith(
        dishes: m.dishes.contains(d)
            ? m.dishes.where((x) => x != d).toList()
            : [...m.dishes, d],
      ),
    );
  }

  void people(int n) =>
      _set(state.requireValue.copyWith(people: n.clamp(1, 12)));
  void serveAt(DateTime t) => _set(state.requireValue.copyWith(serveAt: t));

  void again(Meal past) => _set(
    state.requireValue.copyWith(
      name: past.name,
      people: past.people,
      dishes: past.dishes,
    ),
  );
}

final mealProvider = AsyncNotifierProvider<MealController, Meal>(
  MealController.new,
);

final planProvider = Provider<Plan>(
  (ref) => plan(ref.watch(mealProvider).value?.dishes ?? const []),
);

/// What a pot is doing.
enum PotState { waiting, prep, cooking, resting, ready, served }

@immutable
class Cook {
  const Cook({
    required this.plan,
    required this.now,
    this.done = const {},
    this.served = const {},
  });

  final Plan plan;

  /// Minutes relative to the planned serving time; negative before.
  final double now;

  /// Hands-on steps ticked off, as `dish:index`.
  final Set<String> done;
  final Set<Dish> served;

  static String key(Slot s) => '${s.dish.id}:${s.index}';

  Cook copyWith({
    Plan? plan,
    double? now,
    Set<String>? done,
    Set<Dish>? served,
  }) => Cook(
    plan: plan ?? this.plan,
    now: now ?? this.now,
    done: done ?? this.done,
    served: served ?? this.served,
  );

  Slot? current(Dish d) {
    for (final s in plan.of(d)) {
      if (now >= s.start && now < s.end) return s;
    }
    return null;
  }

  PotState potOf(Dish d) {
    if (served.contains(d)) return PotState.served;
    final mine = plan.of(d);
    if (now >= mine.last.end) return PotState.ready;
    final s = current(d);
    if (s == null) return PotState.waiting;
    if (s.step.fire) return PotState.cooking;
    return s.step.hands ? PotState.prep : PotState.resting;
  }

  /// Minutes until the dish as a whole is ready.
  double left(Dish d) => plan.of(d).last.end - now;

  /// How much of the burner's work is still ahead, 0..1. Drives the flame.
  double flame(Dish d) {
    final fire = plan.of(d).where((s) => s.step.fire);
    if (fire.isEmpty) return 0;
    final from = fire.first.start, to = fire.last.end;
    return ((to - now) / (to - from)).clamp(0.0, 1.0);
  }

  /// The hands-on step to show: the latest one due and not ticked off. Falling
  /// behind on ticking must never leave an old instruction on screen while a
  /// newer one is waiting.
  Slot? get task {
    Slot? due;
    for (final s in plan.slots) {
      if (!s.step.hands || now < s.start || done.contains(key(s))) continue;
      if (served.contains(s.dish) || potOf(s.dish) == PotState.ready) continue;
      if (due == null || s.start >= due.start) due = s;
    }
    return due;
  }

  Slot? get upcoming {
    for (final s in plan.slots) {
      if (s.step.hands && s.start > now) return s;
    }
    return null;
  }

  double get late => plan.end;
  bool get finished => plan.slots.every((s) => served.contains(s.dish));
}

/// The running cook. The screen feeds it time; it never reads a clock itself,
/// which is what makes "skip ahead" and the tests possible.
class CookController extends Notifier<Cook?> {
  @override
  Cook? build() => null;

  void begin({double? at}) {
    final p = ref.read(planProvider);
    state = Cook(plan: p, now: at ?? p.start);
  }

  void advance(double minutes) {
    final c = state;
    if (c != null) state = c.copyWith(now: c.now + minutes);
  }

  void turn(Dish d, double minutes) {
    final c = state;
    if (c != null) {
      state = c.copyWith(plan: stretch(c.plan, d, c.now, minutes));
    }
  }

  void tick(Slot s) {
    final c = state;
    if (c == null) return;
    // Doing this one means the ones before it are behind you too.
    state = c.copyWith(
      done: {
        ...c.done,
        for (final x in c.plan.slots)
          if (x.step.hands && x.start <= s.start) Cook.key(x),
      },
    );
  }

  void serve(Dish d) {
    final c = state;
    if (c == null || c.potOf(d) != PotState.ready) return;
    state = c.copyWith(served: {...c.served, d});
  }

  Future<void> sitDown() async {
    await ref
        .read(repositoryProvider)
        .served(ref.read(mealProvider).requireValue);
    ref.invalidate(pastProvider);
    state = null;
  }

  void stop() => state = null;
}

final cookProvider = NotifierProvider<CookController, Cook?>(
  CookController.new,
);
