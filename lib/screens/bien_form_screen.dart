import 'package:flutter/material.dart';

import '../l10n/mg.dart';
import '../services/bien_service.dart';
import '../services/presence_service.dart';
import '../utils/dates.dart';
import '../widgets/date_picker.dart';
import '../widgets/save_bar.dart';
import '../widgets/app_title.dart';

/// Enregistrement d'un bien, ou modification d'un bien existant ([existing]
/// non null). Permanent : nom, description, date d'acquisition (facultative).
/// Non permanent : nom, description, donateur (texte libre) et date d'entrée.
class BienFormScreen extends StatefulWidget {
  const BienFormScreen({
    super.key,
    required this.service,
    required this.permanent,
    this.existing,
  });

  final BienService service;
  final bool permanent;
  final Bien? existing;

  @override
  State<BienFormScreen> createState() => _BienFormScreenState();
}

class _BienFormScreenState extends State<BienFormScreen> {
  late final _nom = TextEditingController(text: widget.existing?.nom);
  late final _description =
      TextEditingController(text: widget.existing?.description);
  late final _donateur =
      TextEditingController(text: widget.existing?.nomDonateur);

  /// Permanent : facultative (null = non renseignée). Non permanent :
  /// obligatoire, aujourd'hui par défaut.
  late DateTime? _date = () {
    final existing = widget.existing?.date;
    if (existing != null) return parseDay(existing);
    return widget.permanent ? null : _today();
  }();
  bool _saving = false;
  String? _error;

  static DateTime _today() {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }

  @override
  void dispose() {
    _nom.dispose();
    _description.dispose();
    _donateur.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await pickDate(
      context,
      initial: _date ?? _today(),
      first: DateTime(1900),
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
      final existing = widget.existing;
      if (widget.permanent) {
        if (existing == null) {
          await widget.service.createPermanent(
            nom: _nom.text,
            description: _description.text,
            dateAcquisition: _date,
          );
        } else {
          await widget.service.updatePermanent(
            id: existing.id,
            nom: _nom.text,
            description: _description.text,
            dateAcquisition: _date,
          );
        }
      } else {
        if (existing == null) {
          await widget.service.createNonPermanent(
            nom: _nom.text,
            description: _description.text,
            nomDonateur: _donateur.text,
            dateEntree: _date!,
          );
        } else {
          await widget.service.updateNonPermanent(
            id: existing.id,
            nom: _nom.text,
            description: _description.text,
            nomDonateur: _donateur.text,
            dateEntree: _date!,
          );
        }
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
    final permanent = widget.permanent;
    return Scaffold(
      appBar: AppBar(
        title: AppTitle(widget.existing?.nom ??
            (permanent ? Mg.newPermanentGood : Mg.newNonPermanentGood)),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _nom,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(labelText: Mg.goodName),
          ),
          _gap,
          TextField(
            controller: _description,
            minLines: 3,
            maxLines: 6,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(labelText: Mg.goodDescription),
          ),
          if (!permanent) ...[
            _gap,
            TextField(
              controller: _donateur,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: Mg.donor),
            ),
          ],
          _gap,
          Card(
            margin: EdgeInsets.zero,
            child: ListTile(
              title: Text(permanent ? Mg.acquisitionDate : Mg.entryDate),
              subtitle: Text(
                _date == null ? Mg.notProvided : displayDay(dayString(_date!)),
                style:
                    const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
              ),
              trailing: permanent && _date != null
                  ? TextButton(
                      onPressed: () => setState(() => _date = null),
                      child: const Text(Mg.clearDate),
                    )
                  : null,
              onTap: _pickDate,
            ),
          ),
        ],
      ),
      bottomNavigationBar: SaveBar(
        error: _error,
        onSave: _saving ? null : _save,
      ),
    );
  }
}
