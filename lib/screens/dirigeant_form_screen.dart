import 'package:flutter/material.dart';

import '../l10n/mg.dart';
import '../services/dirigeant_service.dart';
import '../services/presence_service.dart';
import '../utils/dates.dart';
import '../widgets/date_picker.dart';
import '../widgets/save_bar.dart';
import '../widgets/app_title.dart';

/// Ajout d'un nouveau dirigeant (Ray aman-dreny Toby) à l'historique.
class DirigeantFormScreen extends StatefulWidget {
  const DirigeantFormScreen({super.key, required this.service});

  final DirigeantService service;

  @override
  State<DirigeantFormScreen> createState() => _DirigeantFormScreenState();
}

class _DirigeantFormScreenState extends State<DirigeantFormScreen> {
  final _anarana = TextEditingController();
  final _fitandremana = TextEditingController();
  final _contact = TextEditingController();
  bool _mpitandrina = false;
  bool _mpiandry = false;
  DateTime _dateDebut = () {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }();
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_anarana, _fitandremana, _contact]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDebut() async {
    final picked = await pickDate(
      context,
      initial: _dateDebut,
      first: DateTime(1900),
      last: DateTime.now(),
      help: Mg.leaderStartDate.replaceAll(' *', ''),
    );
    if (picked != null) setState(() => _dateDebut = picked);
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.service.create(
        anarana: _anarana.text,
        dateDebut: _dateDebut,
        fitandremana: _fitandremana.text,
        contact: _contact.text,
        mpitandrina: _mpitandrina,
        mpiandry: _mpiandry,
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
      appBar: AppBar(title: const AppTitle(Mg.newLeader)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _anarana,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(labelText: Mg.memberName),
          ),
          _gap,
          Card(
            margin: EdgeInsets.zero,
            child: ListTile(
              title: const Text(Mg.leaderStartDate),
              subtitle: Text(
                displayDay(dayString(_dateDebut)),
                style:
                    const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
              ),
              trailing: const Icon(Icons.calendar_month, size: 32),
              onTap: _pickDebut,
            ),
          ),
          _gap,
          TextField(
            controller: _fitandremana,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(labelText: Mg.memberChurch),
          ),
          _gap,
          TextField(
            controller: _contact,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(labelText: Mg.memberContact),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text(Mg.memberIsMpitandrina),
            value: _mpitandrina,
            onChanged: (v) => setState(() => _mpitandrina = v),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text(Mg.memberIsMpiandry),
            value: _mpiandry,
            onChanged: (v) => setState(() => _mpiandry = v),
          ),
        ],
      ),
      bottomNavigationBar: SaveBar(error: _error, onSave: _saving ? null : _save),
    );
  }
}
