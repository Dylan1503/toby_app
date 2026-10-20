import 'package:flutter/material.dart';

/// Bouton pleine largeur, haut et lisible. Sans icône, sauf les deux
/// exceptions volontaires (Alefa, Restaurer dans `SyncScreen`) : partout
/// ailleurs, le libellé — et, pour une action irréversible, la couleur via
/// [danger] — suffit à distinguer l'action, sans glyphe superflu.
class BigButton extends StatelessWidget {
  const BigButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.filled = true,
    this.danger = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;

  /// Plein (action principale) ou contour (action secondaire).
  final bool filled;

  /// Action irréversible (ex. désactiver un type d'Adidy) : coloré en rouge
  /// au lieu d'une icône d'avertissement.
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final text = Text(label, textAlign: TextAlign.center);
    final iconWidget = icon == null ? null : Icon(icon, size: 26);
    final scheme = Theme.of(context).colorScheme;
    final dangerStyle = !danger
        ? null
        : filled
            ? FilledButton.styleFrom(
                backgroundColor: scheme.error,
                foregroundColor: scheme.onError,
              )
            : OutlinedButton.styleFrom(
                foregroundColor: scheme.error,
                side: BorderSide(color: scheme.error, width: 2),
              );
    final Widget button = filled
        ? (iconWidget == null
            ? FilledButton(
                style: dangerStyle, onPressed: onPressed, child: text)
            : FilledButton.icon(
                style: dangerStyle,
                onPressed: onPressed,
                icon: iconWidget,
                label: text,
              ))
        : (iconWidget == null
            ? OutlinedButton(
                style: dangerStyle, onPressed: onPressed, child: text)
            : OutlinedButton.icon(
                style: dangerStyle,
                onPressed: onPressed,
                icon: iconWidget,
                label: text,
              ));
    return SizedBox(width: double.infinity, child: button);
  }
}
