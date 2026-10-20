import 'package:flutter/material.dart';

/// Grande tuile de l'accueil : libellé et, si besoin, un nombre. Pas
/// d'icône — le texte, en grand, porte seul le sens de chaque tuile ; seule
/// l'action principale ([highlighted]) se distingue, par la couleur pleine,
/// des autres tuiles neutres.
class HomeTile extends StatelessWidget {
  const HomeTile({
    super.key,
    required this.label,
    required this.onTap,
    this.count,
    this.highlighted = false,
  });

  final String label;
  final VoidCallback onTap;

  /// Nombre affiché en grand sous le libellé (ex. mpiandry présents).
  final int? count;

  /// Action principale : couleur pleine au lieu d'une carte neutre.
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final background = highlighted ? scheme.primary : Colors.white;
    final foreground = highlighted ? scheme.onPrimary : scheme.onSurface;
    final border = highlighted
        ? null
        : Border.all(color: scheme.outline.withValues(alpha: 0.4));

    return Semantics(
      button: true,
      label: count == null ? label : '$label $count',
      excludeSemantics: true,
      child: Material(
        color: background,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: border,
            ),
            padding: const EdgeInsets.all(16),
            // Le contenu rétrécit au lieu de déborder si le texte est très
            // agrandi ; la largeur fixée permet au libellé de passer à la ligne.
            child: LayoutBuilder(
              builder: (context, box) => Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: SizedBox(
                    width: box.maxWidth,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          label,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.w700,
                            color: foreground,
                          ),
                        ),
                        if (count != null) ...[
                          const SizedBox(height: 6),
                          Text(
                            '$count',
                            style: TextStyle(
                              fontSize: 34,
                              fontWeight: FontWeight.w800,
                              color: foreground,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
