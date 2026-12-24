import 'models.dart';

abstract interface class SofraRepository {
  Future<List<Dish>> dishes();
  Future<Meal> meal();
  Future<void> save(Meal meal);

  /// Called when everyone sits down.
  Future<void> served(Meal meal);
  Future<List<Meal>> past();
}
