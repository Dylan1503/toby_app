import 'package:flutter/material.dart';

import '../l10n/mg.dart';
import '../services/malade_service.dart';
import '../services/presence_service.dart';
import '../utils/dates.dart';
import '../widgets/date_picker.dart';
import '../widgets/save_bar.dart';
import '../widgets/app_title.dart';

/// Valeurs enregistrées (en français) ; l'affichage passe par [Mg.storedValue].
const _sexes = ['Homme', 'Femme'];
const _situations = ['Célibataire', 'Marié(e)', 'Divorcé(e)', 'Veuf(ve)'];

/// Enregistrement d'un malade à son arrivée, ou modification d'un malade
/// encore présent ([existing] non null). Seuls le nom et la date d'arrivée
/// sont obligatoires : les autres informations peuvent manquer.
class MaladeFormScreen extends StatefulWidget {
  const MaladeFormScreen({super.key, required this.service, this.existing});

  final MaladeService service;
  final Malade? existing;

  @override
  State<MaladeFormScreen> createState() => _MaladeFormScreenState();
}

class _MaladeFormScreenState extends State<MaladeFormScreen> {
  late final _nom = TextEditingController(text: widget.existing?.nom);
  late final _age =
      TextEditingController(text: widget.existing?.age?.toString());
  late final _adresse = TextEditingController(text: widget.existing?.adresse);
  late final _enfants = TextEditingController(
      text: widget.existing?.nombreEnfants?.toString());
  late final _profession =
      TextEditingController(text: widget.existing?.profession);
  late final _eglise =
      TextEditingController(text: widget.existing?.nomFiangonana);
  late final _dinika =
      TextEditingController(text: widget.existing?.dinikaFandraisana);

  late String? _sexe = widget.existing?.sexe;
  late String? _situation = widget.existing?.situationFamiliale;
  late bool _mpandray = widget.existing?.mpandray ?? false;
  late bool _efaNanaovanaAsa = widget.existing?.efaNanaovanaAsa ?? false;
  late DateTime _entree = () {
    final existing = widget.existing?.dateEntree;
    if (existing != null) return parseDay(existing)!;
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }();
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_nom, _age, _adresse, _enfants, _profession, _eglise, _dinika]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickEntree() async {
    final picked = await pickDate(
      context,
      initial: _entree,
      first: DateTime(2020),
      last: DateTime.now(),
      help: Mg.sickArrival.replaceAll(' *', ''),
    );
    if (picked != null) setState(() => _entree = picked);
  }

  /// Champ numérique facultatif : vide → null ; illisible → erreur.
  int? _int(TextEditingController c, String message) {
    final t = c.text.trim();
    if (t.isEmpty) return null;
    final v = int.tryParse(t);
    if (v == null) throw ScanException(message);
    return v;
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final existing = widget.existing;
      if (existing == null) {
        await widget.service.create(
          nom: _nom.text,
          dateEntree: _entree,
          age: _int(_age, Mg.ageInvalid),
          adresse: _adresse.text,
          sexe: _sexe,
          situationFamiliale: _situation,
          nombreEnfants: _int(_enfants, Mg.childrenInvalid),
          profession: _profession.text,
          nomFiangonana: _eglise.text,
          mpandray: _mpandray,
          efaNanaovanaAsa: _efaNanaovanaAsa,
          dinikaFandraisana: _dinika.text,
        );
      } else {
        await widget.service.update(
          id: existing.id,
          nom: _nom.text,
          dateEntree: _entree,
          age: _int(_age, Mg.ageInvalid),
          adresse: _adresse.text,
          sexe: _sexe,
          situationFamiliale: _situation,
          nombreEnfants: _int(_enfants, Mg.childrenInvalid),
          profession: _profession.text,
          nomFiangonana: _eglise.text,
          mpandray: _mpandray,
          efaNanaovanaAsa: _efaNanaovanaAsa,
          dinikaFandraisana: _dinika.text,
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
        title: AppTitle(widget.existing == null ? Mg.newSick : widget.existing!.nom),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _nom,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(labelText: Mg.sickName),
          ),
          _gap,
          Card(
            margin: EdgeInsets.zero,
            child: ListTile(
              title: const Text(Mg.sickArrival),
              subtitle: Text(
                displayDay(dayString(_entree)),
                style:
                    const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
              ),
              onTap: _pickEntree,
            ),
          ),
          _gap,
          TextField(
            controller: _age,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: Mg.sickAge),
          ),
          _gap,
          TextField(
            controller: _adresse,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(labelText: Mg.sickAddress),
          ),
          _gap,
          DropdownButtonFormField<String>(
            initialValue: _sexe,
            isExpanded: true,
            style: const TextStyle(fontSize: 20, color: Colors.black),
            decoration: const InputDecoration(labelText: Mg.sickSex),
            items: [
              for (final s in _sexes)
                DropdownMenuItem(value: s, child: Text(Mg.storedValue(s))),
            ],
            onChanged: (v) => setState(() => _sexe = v),
          ),
          _gap,
          DropdownButtonFormField<String>(
            initialValue: _situation,
            isExpanded: true,
            style: const TextStyle(fontSize: 20, color: Colors.black),
            decoration: const InputDecoration(labelText: Mg.sickFamily),
            items: [
              for (final s in _situations)
                DropdownMenuItem(value: s, child: Text(Mg.storedValue(s))),
            ],
            onChanged: (v) => setState(() => _situation = v),
          ),
          _gap,
          TextField(
            controller: _enfants,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: Mg.sickChildren),
          ),
          _gap,
          TextField(
            controller: _profession,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(labelText: Mg.sickJob),
          ),
          _gap,
          TextField(
            controller: _eglise,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(labelText: Mg.sickChurch),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text(Mg.sickMpandray),
            value: _mpandray,
            onChanged: (v) => setState(() => _mpandray = v),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text(Mg.sickDidService),
            value: _efaNanaovanaAsa,
            onChanged: (v) => setState(() => _efaNanaovanaAsa = v),
          ),
          _gap,
          TextField(
            controller: _dinika,
            minLines: 3,
            maxLines: 6,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(labelText: Mg.sickPlan),
          ),
          const SizedBox(height: 8),
        ],
      ),
      bottomNavigationBar: SaveBar(
        error: _error,
        onSave: _saving ? null : _save,
      ),
    );
  }
}
