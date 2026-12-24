import 'package:flutter/widgets.dart';

/// The room is quiet so the food can be the only saturated thing in it.
abstract final class Tones {
  /// The table. A soft butter, low enough in chroma to sit behind text.
  static const butter = Color(0xFFF4E6B8);
  static const butterDeep = Color(0xFFE7D494);

  /// The stove. Dusty slate rather than black: long cooks, tired eyes.
  static const slate = Color(0xFF3A5470);
  static const slateDeep = Color(0xFF2D435B);
  static const slateSoft = Color(0xFFC3D0DB);

  static const enamel = Color(0xFFF7F6F1);
  static const rim = Color(0xFF4A6A8C);
  static const ink = Color(0xFF22384F);
  static const inkSoft = Color(0xFF5A6570);

  /// Reserved for one meaning: this needs you.
  static const tomato = Color(0xFFB8432F);
  static const flame = Color(0xFFF3B24A);
}

TextStyle type(
  double size, {
  double weight = 400,
  Color color = Tones.ink,
  double height = 1.2,
  double tracking = 0,
}) {
  return TextStyle(
    fontFamily: 'Gabarito',
    fontSize: size,
    height: height,
    letterSpacing: tracking,
    color: color,
    decoration: TextDecoration.none,
    fontWeight: FontWeight.values[((weight / 100).round() - 1).clamp(0, 8)],
    fontVariations: [FontVariation('wght', weight.clamp(400, 900))],
    fontFeatures: const [FontFeature.tabularFigures()],
  );
}
