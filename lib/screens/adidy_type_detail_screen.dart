import 'package:flutter/material.dart';

import '../l10n/mg.dart';
import '../services/type_adidy_service.dart';
import '../widgets/big_button.dart';
import '../widgets/info_row.dart';
import '../widgets/app_title.dart';
import 'adidy_type_form_screen.dart';

/// Détail d'un type d'adidy : modification (tant qu'aucun versement n'existe
/// encore dessus, voir `TypeAdidyService.canEdit`) et suppression — qui
/// n'efface jamais l'historique, juste une désactivation.
class AdidyTypeDetailScreen extends StatefulWidget {
  const AdidyTypeDetailScreen({
    super.key,
    required this.service,
    required this.type,
  });

  final TypeAdidyService service;
  final TypeAdidy type;

  @override
  State<AdidyTypeDetailScreen> createState() => _AdidyTypeDetailScreenState();
}

class _AdidyTypeDetailScreenState extends State<AdidyTypeDetailScreen> {
  late TypeAdidy _type = widget.type;
  late Future<bool> _canEdit = widget.service.canEdit(_type.id);
  bool _removing = false;
  bool _marking = false;

  Future<void> _edit() async {
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => AdidyTypeFormScreen(
        service: widget.service,
        pourMpiandry: _type.pourMpiandry,
        existing: _type,
      ),
    ));
    if (!mounted) return;
    final updated = await widget.service.find(_type.id);
    if (!mounted || updated == null) return;
    setState(() {
      _type = updated;
      _canEdit = widget.service.canEdit(_type.id);
    });
  }

  Future<void> _confirmRemove() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(Mg.adidyTypeRemoveConfirmTitle),
        content: const Text(Mg.adidyTypeRemoveConfirmBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text(Mg.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text(Mg.ok),
          ),
        ],
      ),
    );
    if (confirmed == true) _remove();
  }

  /// Passer en argent reste permis sur un type déjà utilisé (voir
  /// `TypeAdidyService.markArgent`), mais sans retour : d'où la confirmation.
  Future<void> _confirmMarkArgent() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(Mg.adidyTypeMarkArgentConfirmTitle),
        content: const Text(Mg.adidyTypeMarkArgentConfirmBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text(Mg.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text(Mg.ok),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    setState(() => _marking = true);
    try {
      final updated = await widget.service.markArgent(_type.id);
      if (!mounted) return;
      setState(() => _type = updated);
    } finally {
      if (mounted) setState(() => _marking = false);
    }
  }

  Future<void> _remove() async {
    setState(() => _removing = true);
    try {
      await widget.service.deactivate(_type.id);
      if (!mounted) return;
      Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _removing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = _type;
    return Scaffold(
      appBar: AppBar(
        title: AppTitle(t.nom),
        actions: [
          FutureBuilder<bool>(
            future: _canEdit,
            builder: (context, snapshot) {
              if (snapshot.data != true) return const SizedBox.shrink();
              return IconButton(
                tooltip: Mg.edit,
                icon: const Icon(Icons.edit),
                onPressed: _edit,
              );
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          InfoRow(Mg.adidyPeriodicite, Mg.periodiciteLabel(t.periodicite)),
          InfoRow(
            t.cibleRepetee ? Mg.adidyCibleMensuelleLabel : Mg.adidyCibleLabel,
            '${t.cible.toStringAsFixed(0)}${t.unite == null ? '' : ' ${t.unite}'}',
          ),
          if (t.unite != null) InfoRow(Mg.adidyTypeUnit, t.unite),
          if (t.estArgent) const InfoRow(Mg.adidyTypeArgent, Mg.yes),
          const SizedBox(height: 16),
          if (!t.estArgent) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: BigButton(
                label: Mg.adidyTypeMarkArgent,
                filled: false,
                onPressed: _marking ? null : _confirmMarkArgent,
              ),
            ),
            const SizedBox(height: 12),
          ],
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: BigButton(
              label: Mg.adidyTypeRemove,
              icon: Icons.visibility_off,
              filled: false,
              danger: true,
              onPressed: _removing ? null : _confirmRemove,
            ),
          ),
        ],
      ),
    );
  }
}
