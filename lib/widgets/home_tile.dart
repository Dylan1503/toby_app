import 'package:flutter/material.dart';

/// Grande tuile de l'accueil : icône, libellé et, si besoin, un nombre.
class HomeTile extends StatelessWidget {
  const HomeTile({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.count,
    this.highlighted = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  /// Nombre affiché en grand sous le libellé (ex. mpiandry présents).
  final int? count;

  /// Action principale : couleur pleine.
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final background = highlighted ? scheme.primary : scheme.primaryContainer;
    final foreground =
        highlighted ? scheme.onPrimary : scheme.onPrimaryContainer;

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
          child: Padding(
            padding: const EdgeInsets.all(12),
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
                      children: [
                        Icon(icon, size: 48, color: foreground),
                        const SizedBox(height: 8),
                        Text(
                          label,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w700,
                            color: foreground,
                          ),
                        ),
                        if (count != null)
                          Text(
                            '$count',
                            style: TextStyle(
                              fontSize: 32,
                              fontWeight: FontWeight.w800,
                              color: foreground,
                            ),
                          ),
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
