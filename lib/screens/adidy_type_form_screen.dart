import 'package:flutter/material.dart';

import '../l10n/mg.dart';
import '../services/presence_service.dart';
import '../services/type_adidy_service.dart';
import '../widgets/save_bar.dart';
import '../widgets/app_title.dart';

/// Création d'un type d'adidy pour ce Toby (ex. « Vary », « Vola »...), avec
/// sa cible annuelle tapée à la main — ou modification d'un type pas encore
/// utilisé ([existing] non null).
class AdidyTypeFormScreen extends StatefulWidget {
  const AdidyTypeFormScreen({
    super.key,
    required this.service,
    required this.pourMpiandry,
    this.existing,
  });

  final TypeAdidyService service;
  final bool pourMpiandry;
  final TypeAdidy? existing;

  @override
  State<AdidyTypeFormScreen> createState() => _AdidyTypeFormScreenState();
}

class _AdidyTypeFormScreenState extends State<AdidyTypeFormScreen> {
  late final _nom = TextEditingController(text: widget.existing?.nom);
  late final _unite = TextEditingController(text: widget.existing?.unite);
  late final _cible =
      TextEditingController(text: widget.existing?.cible.toStringAsFixed(0));
  late String _periodicite =
      widget.existing?.periodicite ?? adidyPeriodicites.first;
  late bool _estArgent = widget.existing?.estArgent ?? false;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_nom, _unite, _cible]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final cible = double.tryParse(_cible.text.trim().replaceAll(',', '.'));
      if (cible == null) throw const ScanException(Mg.adidyCibleInvalid);
      final existing = widget.existing;
      if (existing == null) {
        await widget.service.create(
          nom: _nom.text,
          unite: _unite.text,
          periodicite: _periodicite,
          cible: cible,
          pourMpiandry: widget.pourMpiandry,
          // mensuel = toujours une cible qui se répète chaque mois (ex. 1
          // akoho/mois), jamais une somme annuelle cumulée.
          cibleRepetee: _periodicite == 'mensuel',
          estArgent: _estArgent,
        );
      } else {
        await widget.service.update(
          id: existing.id,
          nom: _nom.text,
          unite: _unite.text,
          periodicite: _periodicite,
          cible: cible,
          cibleRepetee: _periodicite == 'mensuel',
          estArgent: _estArgent,
        );
      }
      if (!mounted) return;
      Navigator.of(context).pop();
    } on ScanException catch (e) {
      setState(() => _error = e.message);
    } catch (e) {
      setState(() => _error = Mg.unexpected(e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  static const _gap = SizedBox(height: 16);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: AppTitle(widget.existing == null ? Mg.newAdidyType : widget.existing!.nom),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _nom,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(labelText: Mg.adidyTypeName),
          ),
          _gap,
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text(Mg.adidyTypeArgent),
            value: _estArgent,
            onChanged: (v) => setState(() => _estArgent = v),
          ),
          // En argent, l'unité est toujours « Ar » (fixée par le service) :
          // rien à taper.
          if (!_estArgent) ...[
            TextField(
              controller: _unite,
              decoration: const InputDecoration(labelText: Mg.adidyTypeUnit),
            ),
            _gap,
          ],
          DropdownButtonFormField<String>(
            initialValue: _periodicite,
            isExpanded: true,
            style: const TextStyle(fontSize: 20, color: Colors.black),
            decoration: const InputDecoration(labelText: Mg.adidyPeriodicite),
            items: [
              for (final p in adidyPeriodicites)
                DropdownMenuItem(value: p, child: Text(Mg.periodiciteLabel(p))),
            ],
            onChanged: (v) => setState(() => _periodicite = v ?? _periodicite),
          ),
          _gap,
          TextField(
            controller: _cible,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: _periodicite == 'mensuel'
                  ? Mg.adidyCibleMensuelle
                  : Mg.adidyCible,
            ),
          ),
        ],
      ),
      bottomNavigationBar: SaveBar(error: _error, onSave: _saving ? null : _save),
    );
  }
}
