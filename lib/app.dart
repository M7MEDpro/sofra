import 'package:flutter/material.dart';

import 'core/tones.dart';
import 'kitchen/kitchen_screen.dart';

class SofraApp extends StatelessWidget {
  const SofraApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Sofra',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      fontFamily: 'Gabarito',
      scaffoldBackgroundColor: Tones.butter,
      splashFactory: NoSplash.splashFactory,
      colorScheme: ColorScheme.fromSeed(
        seedColor: Tones.slate,
        primary: Tones.ink,
        surface: Tones.enamel,
      ),
    ),
    home: const KitchenScreen(),
  );
}
