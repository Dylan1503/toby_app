import 'package:flutter/material.dart';

import '../l10n/mg.dart';
import '../services/birao_service.dart';
import '../widgets/save_bar.dart';
import '../widgets/app_title.dart';

/// Modification d'un poste du Birao (les 7 postes existent déjà : on ne fait
/// ici que mettre à jour l'un d'eux).
class BiraoFormScreen extends StatefulWidget {
  const BiraoFormScreen({super.key, required this.service, required this.membre});

  final BiraoService service;
  final MembreBirao membre;

  @override
  State<BiraoFormScreen> createState() => _BiraoFormScreenState();
}

class _BiraoFormScreenState extends State<BiraoFormScreen> {
  late final _anarana = TextEditingController(text: widget.membre.anarana);
  late final _fitandremana =
      TextEditingController(text: widget.membre.fitandremana);
  late final _contact = TextEditingController(text: widget.membre.contact);
  late bool _mpitandrina = widget.membre.mpitandrina;
  late bool _mpiandry = widget.membre.mpiandry;

  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_anarana, _fitandremana, _contact]) {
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
      await widget.service.update(
        widget.membre.poste,
        anarana: _anarana.text,
        fitandremana: _fitandremana.text,
        contact: _contact.text,
        mpitandrina: _mpitandrina,
        mpiandry: _mpiandry,
      );
      if (!mounted) return;
      Navigator.of(context).pop();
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
      appBar: AppBar(title: AppTitle(Mg.biraoPoste(widget.membre.poste))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _anarana,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(labelText: Mg.memberName),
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
