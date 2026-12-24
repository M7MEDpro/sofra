import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sofra/data/cookbook.dart';

/// The app's built-in cookbook is the source; `seed.sql` is written from it.
/// Run with `--dart-define=WRITE=true` after changing a dish.
void main() {
  String q(String s) => "'${s.replaceAll("'", "''")}'";

  String seed() {
    final d = <String>[], s = <String>[], g = <String>[];
    for (final (i, dish) in cookbook.indexed) {
      final tint = (dish.tint & 0xFFFFFF)
          .toRadixString(16)
          .toUpperCase()
          .padLeft(6, '0');
      d.add(
        '(${q(dish.id)}, ${i + 1}, ${q(dish.name)}, ${q(dish.blurb)}, ${q(tint)})',
      );
      for (final (j, x) in dish.steps.indexed) {
        s.add(
          '(${q(dish.id)}, ${j + 1}, ${q(x.text)}, ${x.minutes}, ${x.hands}, ${x.fire})',
        );
      }
      for (final (j, x) in dish.ingredients.indexed) {
        g.add(
          '(${q(dish.id)}, ${j + 1}, ${q(x.name)}, ${x.perPerson}, ${q(x.unit)})',
        );
      }
    }
    return '-- Written from lib/data/cookbook.dart by test/seed_test.dart.\n\n'
        'insert into dishes (id, position, name, blurb, tint) values\n  ${d.join(',\n  ')};\n\n'
        'insert into dish_steps (dish_id, position, text, minutes, hands, fire) values\n  ${s.join(',\n  ')};\n\n'
        'insert into dish_ingredients (dish_id, position, name, per_person, unit) values\n  ${g.join(',\n  ')};\n';
  }

  test('seed.sql matches the cookbook', () {
    final f = File('supabase/seed.sql');
    if (const bool.fromEnvironment('WRITE')) f.writeAsStringSync(seed());
    expect(f.readAsStringSync().replaceAll('\r\n', '\n'), seed());
  });
}
