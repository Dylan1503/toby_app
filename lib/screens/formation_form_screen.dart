import 'package:flutter/material.dart';

import '../l10n/mg.dart';
import '../services/formation_service.dart';
import '../services/presence_service.dart';
import '../utils/dates.dart';
import '../widgets/date_picker.dart';
import '../widgets/save_bar.dart';
import '../widgets/app_title.dart';

/// Création d'une formation, ou modification d'une formation pas encore
/// commencée ([existing] non null) : titre, date de début, date de fin (une
/// ou plusieurs journées).
class FormationFormScreen extends StatefulWidget {
  const FormationFormScreen({super.key, required this.service, this.existing});

  final FormationService service;
  final Formation? existing;

  @override
  State<FormationFormScreen> createState() => _FormationFormScreenState();
}

class _FormationFormScreenState extends State<FormationFormScreen> {
  late final _titre = TextEditingController(text: widget.existing?.titre);
  late DateTime _debut = widget.existing == null
      ? _dateOnly(DateTime.now())
      : parseDay(widget.existing!.dateDebut)!;
  late DateTime _fin = widget.existing == null
      ? _debut
      : parseDay(widget.existing!.dateFin)!;
  bool _saving = false;
  String? _error;

  static DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  @override
  void dispose() {
    _titre.dispose();
    super.dispose();
  }

  Future<void> _pick({required bool start}) async {
    final picked = await pickDate(
      context,
      initial: start ? _debut : _fin,
      first: DateTime(2020),
      last: DateTime(2100),
    );
    if (picked == null) return;
    setState(() {
      if (start) {
        _debut = picked;
        if (_fin.isBefore(_debut)) _fin = _debut;
      } else {
        _fin = picked;
        if (_fin.isBefore(_debut)) _debut = _fin;
      }
    });
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final existing = widget.existing;
      if (existing == null) {
        await widget.service.create(titre: _titre.text, debut: _debut, fin: _fin);
      } else {
        await widget.service.update(
          id: existing.id,
          titre: _titre.text,
          debut: _debut,
          fin: _fin,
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

  String _show(DateTime d) =>
      FormationService.display(FormationService.dayString(d));

  Widget _dateTile(String label, DateTime value, {required bool start}) {
    return Card(
      margin: const EdgeInsets.only(top: 16),
      child: ListTile(
        title: Text(label),
        subtitle: Text(
          _show(value),
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
        ),
        onTap: () => _pick(start: start),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: AppTitle(widget.existing?.titre ?? Mg.newTraining),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _titre,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(labelText: Mg.trainingTitle),
          ),
          _dateTile(Mg.startDate, _debut, start: true),
          _dateTile(Mg.endDate, _fin, start: false),
        ],
      ),
      bottomNavigationBar: SaveBar(
        error: _error,
        onSave: _saving ? null : _save,
      ),
    );
  }
}
