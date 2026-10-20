import 'package:flutter/material.dart';

import '../l10n/mg.dart';
import '../services/financement_config_service.dart';
import '../services/presence_service.dart';
import '../widgets/save_bar.dart';
import '../widgets/app_title.dart';

/// Montants de loyer et de droit d'admission que ce Toby fait payer aux
/// malades, les deux facultatifs — certains Toby ne font payer ni l'un ni
/// l'autre, et la fiche financière d'un malade ne montre alors rien.
class FinancementConfigScreen extends StatefulWidget {
  const FinancementConfigScreen({super.key, required this.service});

  final FinancementConfigService service;

  @override
  State<FinancementConfigScreen> createState() =>
      _FinancementConfigScreenState();
}

class _FinancementConfigScreenState extends State<FinancementConfigScreen> {
  final _loyer = TextEditingController();
  final _droit = TextEditingController();
  bool _saving = false;
  bool _loaded = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final config = await widget.service.get();
    if (!mounted) return;
    setState(() {
      _loyer.text = config?.montantLoyerMensuel?.toStringAsFixed(0) ?? '';
      _droit.text = config?.montantDroitAdmission?.toStringAsFixed(0) ?? '';
      _loaded = true;
    });
  }

  @override
  void dispose() {
    _loyer.dispose();
    _droit.dispose();
    super.dispose();
  }

  double? _parse(String text) {
    final t = text.trim();
    return t.isEmpty ? null : double.tryParse(t.replaceAll(',', '.'));
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final loyerText = _loyer.text.trim();
      final droitText = _droit.text.trim();
      final loyer = _parse(loyerText);
      final droit = _parse(droitText);
      if ((loyerText.isNotEmpty && loyer == null) ||
          (droitText.isNotEmpty && droit == null)) {
        throw const ScanException(Mg.financementMontantInvalid);
      }
      await widget.service.save(
        montantLoyerMensuel: loyer,
        montantDroitAdmission: droit,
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
      appBar: AppBar(title: const AppTitle(Mg.financementConfigTitle)),
      body: !_loaded
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                TextField(
                  controller: _loyer,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: Mg.loyerMensuelLabel),
                ),
                _gap,
                TextField(
                  controller: _droit,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: Mg.droitAdmissionLabel),
                ),
              ],
            ),
      bottomNavigationBar: SaveBar(error: _error, onSave: _saving ? null : _save),
    );
  }
}
