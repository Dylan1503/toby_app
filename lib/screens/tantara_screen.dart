import 'package:flutter/material.dart';

import '../l10n/mg.dart';
import '../services/presence_service.dart';
import '../services/tantara_service.dart';
import '../utils/dates.dart';
import '../widgets/date_picker.dart';
import '../widgets/save_bar.dart';
import '../widgets/app_title.dart';

/// Fiche unique d'histoire du Toby (Tantara), modifiable à tout moment.
class TantaraScreen extends StatefulWidget {
  const TantaraScreen({super.key, required this.service});

  final TantaraService service;

  @override
  State<TantaraScreen> createState() => _TantaraScreenState();
}

class _TantaraScreenState extends State<TantaraScreen> {
  final _anarana = TextEditingController();
  final _teny = TextEditingController();
  final _isanKeritaona = TextEditingController();
  final _mampiavaka = TextEditingController();

  DateTime? _niorenana;
  bool _loading = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    // En cas d'erreur (ex. base pas encore à jour), le formulaire s'ouvre
    // simplement vide plutôt que de rester bloqué sur le chargement.
    Tantara? t;
    try {
      t = await widget.service.get();
    } catch (_) {
      t = null;
    }
    if (!mounted) return;
    setState(() {
      _anarana.text = t?.anarana ?? '';
      _teny.text = t?.teninAndriamanitra ?? '';
      _isanKeritaona.text = t?.isanKeritaona ?? '';
      _mampiavaka.text = t?.mampiavaka ?? '';
      _niorenana = t?.niorenana == null ? null : parseDay(t!.niorenana!);
      _loading = false;
    });
  }

  @override
  void dispose() {
    for (final c in [_anarana, _teny, _isanKeritaona, _mampiavaka]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickNiorenana() async {
    final now = DateTime.now();
    final picked = await pickDate(
      context,
      initial: _niorenana ?? now,
      first: DateTime(1900),
      last: now,
      help: Mg.foundedDate,
    );
    if (picked != null) setState(() => _niorenana = picked);
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.service.save(
        niorenana: _niorenana,
        anarana: _anarana.text,
        teninAndriamanitra: _teny.text,
        isanKeritaona: _isanKeritaona.text,
        mampiavaka: _mampiavaka.text,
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
      appBar: AppBar(title: const AppTitle(Mg.historyTitle)),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  margin: EdgeInsets.zero,
                  child: ListTile(
                    title: const Text(Mg.foundedDate),
                    subtitle: Text(
                      _niorenana == null
                          ? Mg.notProvided
                          : displayDay(dayString(_niorenana!)),
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    trailing: const Icon(Icons.calendar_month, size: 32),
                    onTap: _pickNiorenana,
                  ),
                ),
                _gap,
                TextField(
                  controller: _anarana,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(labelText: Mg.tobyAppellation),
                ),
                _gap,
                TextField(
                  controller: _teny,
                  minLines: 1,
                  maxLines: 3,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(labelText: Mg.bibleWord),
                ),
                _gap,
                TextField(
                  controller: _isanKeritaona,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: Mg.feastDate,
                    hintText: Mg.feastDateHint,
                  ),
                ),
                _gap,
                TextField(
                  controller: _mampiavaka,
                  minLines: 4,
                  maxLines: 10,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(labelText: Mg.distinction),
                ),
                const SizedBox(height: 8),
              ],
            ),
      bottomNavigationBar: _loading
          ? null
          : SaveBar(error: _error, onSave: _saving ? null : _save),
    );
  }
}
