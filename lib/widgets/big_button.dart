import 'package:flutter/material.dart';

/// Bouton pleine largeur, haut et lisible, avec icône facultative.
class BigButton extends StatelessWidget {
  const BigButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.filled = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;

  /// Plein (action principale) ou contour (action secondaire).
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final text = Text(label, textAlign: TextAlign.center);
    final iconWidget = icon == null ? null : Icon(icon, size: 28);
    final Widget button = filled
        ? (iconWidget == null
            ? FilledButton(onPressed: onPressed, child: text)
            : FilledButton.icon(
                onPressed: onPressed,
                icon: iconWidget,
                label: text,
              ))
        : (iconWidget == null
            ? OutlinedButton(onPressed: onPressed, child: text)
            : OutlinedButton.icon(
                onPressed: onPressed,
                icon: iconWidget,
                label: text,
              ));
    return SizedBox(width: double.infinity, child: button);
  }
}
