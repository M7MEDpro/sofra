import 'package:flutter/widgets.dart';

import 'press.dart';
import 'tones.dart';

class BigButton extends StatelessWidget {
  const BigButton({
    super.key,
    required this.label,
    this.onTap,
    this.color = Tones.ink,
    this.ink = Tones.enamel,
  });

  final String label;
  final VoidCallback? onTap;
  final Color color;
  final Color ink;

  @override
  Widget build(BuildContext context) {
    final off = onTap == null;
    return Press(
      onTap: onTap,
      label: label,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        height: 62,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: off ? color.withValues(alpha: 0.14) : color,
          borderRadius: BorderRadius.circular(31),
        ),
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          child: ExcludeSemantics(
            key: ValueKey(label),
            child: Text(
              label,
              style: type(
                20,
                weight: 700,
                color: off ? color.withValues(alpha: 0.62) : ink,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class TextAction extends StatelessWidget {
  const TextAction({
    super.key,
    required this.label,
    required this.onTap,
    this.color = Tones.ink,
  });

  final String label;
  final VoidCallback? onTap;
  final Color color;

  @override
  Widget build(BuildContext context) => Press(
    onTap: onTap,
    label: label,
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Center(
        widthFactor: 1,
        heightFactor: 1,
        child: ExcludeSemantics(
          child: Text(label, style: type(18, weight: 600, color: color)),
        ),
      ),
    ),
  );
}
