import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../art/vessel.dart';
import '../core/buttons.dart';
import '../core/press.dart';
import '../core/tones.dart';
import '../data/models.dart';
import '../state/kitchen.dart';

/// The cookbook and earlier meals, on a shelf under the table. The table stays
/// visible above it, so you watch each dish land.
class Shelf extends ConsumerStatefulWidget {
  const Shelf({super.key, required this.onClose, required this.onPick});

  final VoidCallback onClose;

  /// The dish and where on screen it was picked up from.
  final void Function(Dish dish, Offset from) onPick;

  @override
  ConsumerState<Shelf> createState() => _ShelfState();
}

class _ShelfState extends ConsumerState<Shelf> {
  bool _past = false;
  String? _no;

  @override
  Widget build(BuildContext context) {
    final meal = ref.watch(mealProvider).value;
    final dishes = ref.watch(dishesProvider).value ?? const <Dish>[];
    final past = ref.watch(pastProvider).value ?? const <Meal>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 10, 24, 0),
          child: Row(
            children: [
              _tab('Dishes', !_past, () => setState(() => _past = false)),
              const SizedBox(width: 22),
              _tab('Past meals', _past, () => setState(() => _past = true)),
              const Spacer(),
              TextAction(label: 'Done', onTap: widget.onClose),
            ],
          ),
        ),
        SizedBox(
          height: 176,
          child: _past
              ? ListView.separated(
                  key: const ValueKey('past'),
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
                  itemCount: past.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 26),
                  itemBuilder: (_, i) => _pastMeal(past[i]),
                )
              : ListView.separated(
                  key: const ValueKey('dishes'),
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                  itemCount: dishes.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 10),
                  itemBuilder: (_, i) => _dish(
                    dishes[i],
                    meal?.dishes.contains(dishes[i]) ?? false,
                  ),
                ),
        ),
        SizedBox(
          height: 26,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 180),
              child: Text(
                _no ?? '',
                key: ValueKey(_no),
                style: type(16, weight: 600, color: Tones.tomato),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _tab(String s, bool on, VoidCallback tap) => Press(
    label: s,
    onTap: tap,
    child: SizedBox(
      height: 48,
      child: Center(
        child: ExcludeSemantics(
          child: Text(
            s,
            style: type(
              20,
              weight: 700,
              color: on ? Tones.ink : Tones.ink.withValues(alpha: .4),
            ),
          ),
        ),
      ),
    ),
  );

  Widget _dish(Dish d, bool on) => Builder(
    builder: (context) => Press(
      label: on ? 'Take ${d.name} off the table' : 'Put ${d.name} on the table',
      onTap: () {
        final no = ref.read(mealProvider.notifier).refuse(d);
        setState(() => _no = no);
        if (no != null) return;
        final box = context.findRenderObject()! as RenderBox;
        widget.onPick(d, box.localToGlobal(Offset(box.size.width / 2, 56)));
      },
      child: SizedBox(
        width: 116,
        child: Column(
          children: [
            AnimatedOpacity(
              opacity: on ? 0.28 : 1,
              duration: const Duration(milliseconds: 180),
              child: Vessel(dish: d.id, size: 112),
            ),
            const SizedBox(height: 6),
            ExcludeSemantics(
              child: Text(d.name, maxLines: 1, style: type(16, weight: 600)),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _pastMeal(Meal m) => Press(
    label: 'Cook ${m.name} again',
    onTap: () {
      ref.read(mealProvider.notifier).again(m);
      widget.onClose();
    },
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 92,
          width: 60.0 + 46 * (m.dishes.length - 1) + 32,
          child: Stack(
            children: [
              for (var i = 0; i < m.dishes.length; i++)
                Positioned(
                  left: i * 46,
                  child: Vessel(dish: m.dishes[i].id, size: 90),
                ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        ExcludeSemantics(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(m.name, style: type(18, weight: 700)),
              Text('For ${m.people}', style: type(15, color: Tones.inkSoft)),
            ],
          ),
        ),
      ],
    ),
  );
}
