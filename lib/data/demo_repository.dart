import 'cookbook.dart';
import 'models.dart';
import 'repository.dart';

/// In-memory kitchen, used when no backend is configured.
class DemoRepository implements SofraRepository {
  DemoRepository({DateTime? now}) : _now = now ?? DateTime.now() {
    final t = _now.add(const Duration(minutes: 72));
    _meal = Meal(
      name: 'Friday lunch',
      people: 6,
      serveAt: DateTime(t.year, t.month, t.day, t.hour, t.minute ~/ 5 * 5),
      dishes: [
        dishById('molokhia'),
        dishById('rice'),
        dishById('bamia'),
        dishById('salad'),
      ],
    );
  }

  final DateTime _now;
  late Meal _meal;
  late final _past = <Meal>[
    Meal(
      name: 'Tuesday supper',
      people: 3,
      serveAt: _now.subtract(const Duration(days: 3)),
      dishes: [dishById('shakshuka'), dishById('salad')],
    ),
    Meal(
      name: 'Grandma visiting',
      people: 8,
      serveAt: _now.subtract(const Duration(days: 9)),
      dishes: [
        dishById('kofta'),
        dishById('rice'),
        dishById('lentil'),
        dishById('salad'),
      ],
    ),
  ];

  @override
  Future<List<Dish>> dishes() async => cookbook;

  @override
  Future<Meal> meal() async => _meal;

  @override
  Future<void> save(Meal meal) async => _meal = meal;

  @override
  Future<void> served(Meal meal) async => _past.insert(0, meal);

  @override
  Future<List<Meal>> past() async => List.unmodifiable(_past);
}
