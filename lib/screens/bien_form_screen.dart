import 'package:flutter/material.dart';

import '../l10n/mg.dart';
import '../services/bien_service.dart';
import '../services/presence_service.dart';
import '../utils/dates.dart';
import '../widgets/date_picker.dart';
import '../widgets/save_bar.dart';
import '../widgets/app_title.dart';

/// Enregistrement d'un bien. Permanent : nom, description, date d'acquisition
/// (facultative). Non permanent : nom, description, donateur (texte libre) et
/// date d'entrée.
class BienFormScreen extends StatefulWidget {
  const BienFormScreen({
    super.key,
    required this.service,
    required this.permanent,
  });

  final BienService service;
  final bool permanent;

  @override
  State<BienFormScreen> createState() => _BienFormScreenState();
}

class _BienFormScreenState extends State<BienFormScreen> {
  final _nom = TextEditingController();
  final _description = TextEditingController();
  final _donateur = TextEditingController();

  /// Permanent : facultative (null = non renseignée). Non permanent :
  /// obligatoire, aujourd'hui par défaut.
  late DateTime? _date = widget.permanent ? null : _today();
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
      if (widget.permanent) {
        await widget.service.createPermanent(
          nom: _nom.text,
          description: _description.text,
          dateAcquisition: _date,
        );
      } else {
        await widget.service.createNonPermanent(
          nom: _nom.text,
          description: _description.text,
          nomDonateur: _donateur.text,
          dateEntree: _date!,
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
    final permanent = widget.permanent;
    return Scaffold(
      appBar: AppBar(
        title: AppTitle(permanent ? Mg.newPermanentGood : Mg.newNonPermanentGood),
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
                  ? IconButton(
                      tooltip: Mg.clearDate,
                      icon: const Icon(Icons.clear, size: 30),
                      onPressed: () => setState(() => _date = null),
                    )
                  : const Icon(Icons.calendar_month, size: 32),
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
