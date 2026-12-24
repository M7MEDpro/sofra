import 'package:flutter/foundation.dart';

@immutable
class CookStep {
  const CookStep(
    this.text,
    this.minutes, {
    this.hands = false,
    this.fire = false,
  });

  final String text;
  final int minutes;

  /// Needs the cook. Two of these can't happen at once.
  final bool hands;

  /// Needs a burner.
  final bool fire;

  Map<String, dynamic> toJson() => {
    'text': text,
    'minutes': minutes,
    'hands': hands,
    'fire': fire,
  };

  static CookStep fromJson(Map<String, dynamic> j) => CookStep(
    j['text'] as String,
    j['minutes'] as int,
    hands: j['hands'] as bool,
    fire: j['fire'] as bool,
  );
}

@immutable
class Ingredient {
  const Ingredient(this.name, this.perPerson, this.unit);

  final String name;
  final double perPerson;
  final String unit;

  /// Rounded the way a cook would say it.
  String amount(int people) {
    final v = perPerson * people;
    if (unit == 'g' || unit == 'ml') {
      final r = v >= 100 ? (v / 25).round() * 25 : (v / 5).round() * 5;
      if (r >= 1000) {
        final big = (r / 1000).toStringAsFixed(r % 1000 == 0 ? 0 : 1);
        return '$big ${unit == 'g' ? 'kg' : 'l'}';
      }
      return '$r $unit';
    }
    final half = (v * 2).ceil() / 2;
    final whole = half.floor();
    final n = half == whole ? '$whole' : (whole == 0 ? '½' : '$whole½');
    return unit.isEmpty ? n : '$n $unit';
  }
}

@immutable
class Dish {
  const Dish({
    required this.id,
    required this.name,
    required this.blurb,
    required this.tint,
    required this.steps,
    required this.ingredients,
  });

  final String id;
  final String name;
  final String blurb;

  /// Ribbon colour on the plan, taken from the food.
  final int tint;
  final List<CookStep> steps;
  final List<Ingredient> ingredients;

  bool get usesFire => steps.any((s) => s.fire);
  int get minutes => steps.fold(0, (a, s) => a + s.minutes);

  @override
  bool operator ==(Object other) => other is Dish && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

@immutable
class Meal {
  const Meal({
    required this.name,
    required this.people,
    required this.serveAt,
    required this.dishes,
  });

  final String name;
  final int people;
  final DateTime serveAt;
  final List<Dish> dishes;

  Meal copyWith({
    String? name,
    int? people,
    DateTime? serveAt,
    List<Dish>? dishes,
  }) => Meal(
    name: name ?? this.name,
    people: people ?? this.people,
    serveAt: serveAt ?? this.serveAt,
    dishes: dishes ?? this.dishes,
  );
}
