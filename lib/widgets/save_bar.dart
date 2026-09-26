import 'package:flutter/material.dart';

import '../l10n/mg.dart';
import 'big_button.dart';

/// Barre du bas des formulaires : message d'erreur éventuel et bouton
/// « Tehirizo » toujours visible, sans avoir à faire défiler le formulaire.
class SaveBar extends StatelessWidget {
  const SaveBar({super.key, required this.error, required this.onSave});

  final String? error;
  final VoidCallback? onSave;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  error!,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: Theme.of(context).colorScheme.error,
                  ),
                ),
              ),
            BigButton(label: Mg.save, icon: Icons.check, onPressed: onSave),
          ],
        ),
      ),
    );
  }
}
