import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sofra/app.dart';
import 'package:sofra/data/demo_repository.dart';
import 'package:sofra/state/kitchen.dart';

final now = DateTime(2027, 3, 26, 13, 20);

Widget app() => ProviderScope(
  overrides: [
    repositoryProvider.overrideWithValue(DemoRepository(now: now)),
    nowProvider.overrideWithValue(() => now),
  ],
  child: const SofraApp(),
);
