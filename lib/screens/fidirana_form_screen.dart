import 'package:flutter/material.dart';

import '../l10n/mg.dart';
import '../services/entree_financiere_service.dart';
import '../services/presence_service.dart';
import '../utils/dates.dart';
import '../widgets/date_picker.dart';
import '../widgets/save_bar.dart';
import '../widgets/app_title.dart';

/// Enregistrement d'une rentrée libre (don, cotisation...), pas liée à un
/// malade : montant, motif et qui a donné, les deux derniers facultatifs.
class FidiranaFormScreen extends StatefulWidget {
  const FidiranaFormScreen({super.key, required this.service});

  final EntreeFinanciereService service;

  @override
  State<FidiranaFormScreen> createState() => _FidiranaFormScreenState();
}

class _FidiranaFormScreenState extends State<FidiranaFormScreen> {
  final _montant = TextEditingController();
  final _motif = TextEditingController();
  final _nom = TextEditingController();
  DateTime _date = _today();
  bool _saving = false;
  String? _error;

  static DateTime _today() {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }

  @override
  void dispose() {
    _montant.dispose();
    _motif.dispose();
    _nom.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await pickDate(
      context,
      initial: _date,
      first: DateTime(2020),
      last: DateTime.now(),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final montant = double.tryParse(_montant.text.trim().replaceAll(',', '.'));
      if (montant == null) throw const ScanException(Mg.financementMontantInvalid);
      await widget.service.recordFidirana(
        montant: montant,
        nom: _nom.text,
        motif: _motif.text,
        date: _date,
      );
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
      appBar: AppBar(title: const AppTitle(Mg.newFidirana)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _montant,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: Mg.fidiranaMontant),
          ),
          _gap,
          TextField(
            controller: _motif,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(labelText: Mg.fidiranaMotif),
          ),
          _gap,
          TextField(
            controller: _nom,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(labelText: Mg.fidiranaNom),
          ),
          _gap,
          Card(
            margin: EdgeInsets.zero,
            child: ListTile(
              title: const Text(Mg.depenseDate),
              subtitle: Text(
                displayDay(dayString(_date)),
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
              ),
              onTap: _pickDate,
            ),
          ),
        ],
      ),
      bottomNavigationBar: SaveBar(error: _error, onSave: _saving ? null : _save),
    );
  }
}
