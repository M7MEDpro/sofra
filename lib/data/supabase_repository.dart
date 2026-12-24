import 'package:supabase_flutter/supabase_flutter.dart';

import 'demo_repository.dart';
import 'models.dart';
import 'repository.dart';

/// Talks to the schema in `supabase/migrations`. Nobody should have to make an
/// account to cook lunch, so sessions are anonymous.
class SupabaseRepository implements SofraRepository {
  SupabaseRepository(this._db);

  final SupabaseClient _db;
  String? _mealId;

  Future<void> _session() async {
    if (_db.auth.currentUser == null) await _db.auth.signInAnonymously();
  }

  static const _dish = '*, dish_steps(*), dish_ingredients(*)';

  Dish _toDish(Map<String, dynamic> r) {
    List<Map<String, dynamic>> rows(String key) =>
        (r[key] as List).cast<Map<String, dynamic>>()
          ..sort((a, b) => (a['position'] as int) - (b['position'] as int));
    return Dish(
      id: r['id'] as String,
      name: r['name'] as String,
      blurb: r['blurb'] as String,
      tint: int.parse(r['tint'] as String, radix: 16) | 0xFF000000,
      steps: [for (final s in rows('dish_steps')) CookStep.fromJson(s)],
      ingredients: [
        for (final i in rows('dish_ingredients'))
          Ingredient(
            i['name'] as String,
            (i['per_person'] as num).toDouble(),
            i['unit'] as String,
          ),
      ],
    );
  }

  Meal _toMeal(Map<String, dynamic> r) => Meal(
    name: r['name'] as String,
    people: r['people'] as int,
    serveAt: DateTime.parse(r['serve_at'] as String).toLocal(),
    dishes: [
      for (final d
          in (r['meal_dishes'] as List).cast<Map<String, dynamic>>()
            ..sort((a, b) => (a['position'] as int) - (b['position'] as int)))
        _toDish(d['dish'] as Map<String, dynamic>),
    ],
  );

  static const _mealQuery = '*, meal_dishes(position, dish:dishes($_dish))';

  @override
  Future<List<Dish>> dishes() async {
    await _session();
    final rows = await _db.from('dishes').select(_dish).order('position');
    return rows.map(_toDish).toList();
  }

  @override
  Future<Meal> meal() async {
    await _session();
    final row = await _db
        .from('meals')
        .select(_mealQuery)
        .isFilter('served_at', null)
        .order('created_at', ascending: false)
        .limit(1)
        .maybeSingle();
    if (row != null) {
      _mealId = row['id'] as String;
      final m = _toMeal(row);
      // A plan left over from another day keeps its dishes, not its clock.
      if (m.serveAt.isAfter(DateTime.now())) return m;
      return m.copyWith(serveAt: (await DemoRepository().meal()).serveAt);
    }
    final first = await DemoRepository().meal();
    await save(first);
    return first;
  }

  @override
  Future<void> save(Meal meal) async {
    await _session();
    _mealId = await _db.rpc<String>(
      'save_meal',
      params: {
        'p_id': _mealId,
        'p_name': meal.name,
        'p_people': meal.people,
        'p_serve_at': meal.serveAt.toUtc().toIso8601String(),
        'p_dishes': [for (final d in meal.dishes) d.id],
      },
    );
  }

  @override
  Future<void> served(Meal meal) async {
    if (_mealId == null) await save(meal);
    await _db
        .from('meals')
        .update({'served_at': DateTime.now().toUtc().toIso8601String()})
        .eq('id', _mealId!);
    _mealId = null;
  }

  @override
  Future<List<Meal>> past() async {
    await _session();
    final rows = await _db
        .from('meals')
        .select(_mealQuery)
        .not('served_at', 'is', null)
        .order('served_at', ascending: false)
        .limit(20);
    return rows.map(_toMeal).toList();
  }
}
