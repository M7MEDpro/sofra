import 'package:flutter_test/flutter_test.dart';
import 'package:sofra/data/cookbook.dart';
import 'package:sofra/data/models.dart';
import 'package:sofra/plan/planner.dart';
import 'package:sofra/state/kitchen.dart';

void main() {
  /// Every combination of one to five dishes.
  Iterable<List<Dish>> tables() sync* {
    for (var mask = 1; mask < 1 << cookbook.length; mask++) {
      final t = [
        for (var i = 0; i < cookbook.length; i++)
          if (mask >> i & 1 == 1) cookbook[i],
      ];
      if (t.length <= 5) yield t;
    }
  }

  test('every dish on every possible table lands at zero', () {
    for (final t in tables()) {
      final p = plan(t);
      for (final d in t) {
        expect(p.of(d).length, d.steps.length);
        final last = p.of(d).last;
        // Only a pair of hands can hold a dish back from the exact minute.
        expect(
          last.end,
          last.step.hands ? lessThanOrEqualTo(0) : 0,
          reason: d.name,
        );
      }
      expect(p.end, 0);
    }
  });

  test('the cook never needs a third hand', () {
    for (final t in tables()) {
      final busy = plan(t).slots.where((s) => s.step.hands).toList();
      for (var i = 1; i < busy.length; i++) {
        expect(
          busy[i].start,
          greaterThanOrEqualTo(busy[i - 1].end - 1e-6),
          reason: t.map((d) => d.name).join(', '),
        );
      }
    }
  });

  test('steps keep their order', () {
    for (final t in tables()) {
      final p = plan(t);
      for (final d in t) {
        final s = p.of(d);
        for (var i = 1; i < s.length; i++) {
          expect(s[i].start, greaterThanOrEqualTo(s[i - 1].end - 1e-6));
        }
      }
    }
  });

  test('turning a knob moves that dish only', () {
    final bamia = dishById('bamia'), rice = dishById('rice');
    final p = plan([bamia, rice]);
    final q = stretch(p, bamia, -10, 4);
    expect(q.of(bamia).last.end, 4);
    expect(q.of(rice).last.end, p.of(rice).last.end);
    // It can't be turned back past the present.
    expect(stretch(p, bamia, -10, -60).of(bamia).last.end, -9.5);
  });

  test('flame burns down from full to nothing', () {
    final rice = dishById('rice');
    final p = plan([rice]);
    final fire = p.of(rice).where((s) => s.step.fire);
    expect(Cook(plan: p, now: fire.first.start).flame(rice), 1);
    expect(Cook(plan: p, now: fire.last.end).flame(rice), 0);
    expect(Cook(plan: p, now: 0).potOf(rice), PotState.ready);
  });

  test('amounts read like a recipe', () {
    const g = Ingredient('Rice', 75, 'g');
    expect(g.amount(6), '450 g');
    expect(const Ingredient('Broth', 250, 'ml').amount(6), '1.5 l');
    expect(const Ingredient('Onion', .25, '').amount(6), '1½');
    expect(const Ingredient('Onion', .25, '').amount(1), '½');
  });
}
