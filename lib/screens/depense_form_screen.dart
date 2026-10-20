import 'package:flutter/material.dart';

import '../l10n/mg.dart';
import '../services/depense_service.dart';
import '../services/presence_service.dart';
import '../utils/dates.dart';
import '../widgets/date_picker.dart';
import '../widgets/save_bar.dart';
import '../widgets/app_title.dart';

/// Enregistrement d'une dépense : montant, motif (facultatif), date.
class DepenseFormScreen extends StatefulWidget {
  const DepenseFormScreen({super.key, required this.service});

  final DepenseService service;

  @override
  State<DepenseFormScreen> createState() => _DepenseFormScreenState();
}

class _DepenseFormScreenState extends State<DepenseFormScreen> {
  final _montant = TextEditingController();
  final _motif = TextEditingController();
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
      await widget.service.create(montant: montant, motif: _motif.text, date: _date);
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
      appBar: AppBar(title: const AppTitle(Mg.newDepense)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _montant,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: Mg.depenseMontant),
          ),
          _gap,
          TextField(
            controller: _motif,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(labelText: Mg.depenseMotif),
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
