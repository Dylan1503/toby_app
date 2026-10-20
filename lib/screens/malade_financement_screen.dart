import 'package:flutter/material.dart';

import '../l10n/mg.dart';
import '../services/entree_financiere_service.dart';
import '../services/malade_service.dart';
import '../services/presence_service.dart';
import '../widgets/empty_message.dart';
import '../widgets/app_title.dart';

/// Fiche financière d'un malade : loyer (mois par mois sur la durée du
/// séjour, pas l'année civile) et droit d'admission (une fois), chacun
/// affiché seulement si ce Toby l'a configuré. Reste accessible après la
/// sortie, pour régulariser un mois resté impayé.
class MaladeFinancementScreen extends StatefulWidget {
  const MaladeFinancementScreen({
    super.key,
    required this.service,
    required this.malade,
  });

  final EntreeFinanciereService service;
  final Malade malade;

  @override
  State<MaladeFinancementScreen> createState() => _MaladeFinancementScreenState();
}

/// Un des deux montants suivis (loyer ou droit), mis en forme pour un
/// affichage commun — évite de dupliquer la carte deux fois.
class _Item {
  const _Item({
    required this.title,
    required this.header,
    required this.ratio,
    required this.atteint,
    required this.monthRows,
    required this.onTap,
  });

  final String title;
  final String header;
  final double ratio;
  final bool atteint;

  /// `null` pour le droit d'admission (pas de notion de mois).
  final List<String>? monthRows;
  final VoidCallback onTap;
}

class _MaladeFinancementScreenState extends State<MaladeFinancementScreen> {
  late Future<MaladeFinancementInfo> _future = _load();

  Future<MaladeFinancementInfo> _load() => widget.service.progressForMalade(widget.malade);

  void _reload() {
    setState(() {
      _future = _load();
    });
  }

  void _snack(String text, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(text),
        duration: const Duration(seconds: 5),
        backgroundColor: error ? Theme.of(context).colorScheme.error : null,
      ));
  }

  Future<void> _addLoyer(LoyerProgress p) async {
    final input = await showDialog<_VersementInput>(
      context: context,
      builder: (_) => _VersementDialog(title: Mg.loyerLabel, moisAttendus: p.moisAttendus),
    );
    if (input == null) return;
    try {
      await widget.service.recordLoyer(
        malade: widget.malade,
        montant: input.montant,
        moisConcerne: input.moisConcerne!,
      );
      _reload();
      _snack(Mg.syncSuccess(1));
    } on ScanException catch (e) {
      _snack(e.message, error: true);
    } catch (e) {
      _snack(Mg.unexpected(e), error: true);
    }
  }

  Future<void> _addDroit(DroitProgress p) async {
    final input = await showDialog<_VersementInput>(
      context: context,
      builder: (_) => const _VersementDialog(title: Mg.droitLabel),
    );
    if (input == null) return;
    try {
      await widget.service.recordDroitAdmission(
        malade: widget.malade,
        montant: input.montant,
      );
      _reload();
      _snack(Mg.syncSuccess(1));
    } on ScanException catch (e) {
      _snack(e.message, error: true);
    } catch (e) {
      _snack(Mg.unexpected(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: AppTitle(widget.malade.nom)),
      body: FutureBuilder<MaladeFinancementInfo>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final info = snapshot.data;
          final items = <_Item>[];
          final loyer = info?.loyer;
          if (loyer != null) {
            final ratio =
                loyer.moisAttendus.isEmpty ? 0.0 : loyer.monthsDone / loyer.moisAttendus.length;
            items.add(_Item(
              title: Mg.loyerLabel,
              header: Mg.adidyMonthsDone(loyer.monthsDone, loyer.moisAttendus.length),
              ratio: ratio,
              atteint: loyer.atteint,
              monthRows: [
                for (final mois in loyer.moisAttendus)
                  Mg.adidyMonthRow(Mg.monthYearLabel(mois), loyer.parMois[mois] ?? 0, null),
              ],
              onTap: () => _addLoyer(loyer),
            ));
          }
          final droit = info?.droit;
          if (droit != null) {
            final ratio = (droit.total / droit.montantAttendu).clamp(0, 1).toDouble();
            items.add(_Item(
              title: Mg.droitLabel,
              header: Mg.entreeProgress(
                droit.total.toStringAsFixed(0),
                droit.montantAttendu.toStringAsFixed(0),
              ),
              ratio: ratio,
              atteint: droit.atteint,
              monthRows: null,
              onTap: () => _addDroit(droit),
            ));
          }
          if (items.isEmpty) {
            return const EmptyMessage(Mg.noFinancementConfig);
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (_, i) {
              final item = items[i];
              return Card(
                margin: EdgeInsets.zero,
                child: InkWell(
                  onTap: item.onTap,
                  borderRadius: BorderRadius.circular(12),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.title,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(item.header, style: const TextStyle(fontSize: 17)),
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LinearProgressIndicator(
                            value: item.ratio,
                            minHeight: 8,
                            color: item.atteint ? Colors.green[700] : null,
                          ),
                        ),
                        if (item.atteint) ...[
                          const SizedBox(height: 6),
                          Text(
                            Mg.adidyReached,
                            style: TextStyle(
                              color: Colors.green[700],
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                        if (item.monthRows != null) ...[
                          const SizedBox(height: 10),
                          for (final row in item.monthRows!)
                            Text(row, style: const TextStyle(fontSize: 15)),
                        ],
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _VersementInput {
  const _VersementInput(this.montant, this.moisConcerne);
  final double montant;
  final String? moisConcerne;
}

class _VersementDialog extends StatefulWidget {
  const _VersementDialog({required this.title, this.moisAttendus});

  final String title;

  /// `null` quand pas de notion de mois (droit d'admission).
  final List<String>? moisAttendus;

  @override
  State<_VersementDialog> createState() => _VersementDialogState();
}

class _VersementDialogState extends State<_VersementDialog> {
  final _montant = TextEditingController();
  String? _mois;
  String? _error;

  bool get _isMensuel => widget.moisAttendus != null;

  @override
  void dispose() {
    _montant.dispose();
    super.dispose();
  }

  void _submit() {
    final v = double.tryParse(_montant.text.trim().replaceAll(',', '.'));
    if (v == null || v <= 0) {
      setState(() => _error = Mg.financementMontantInvalid);
      return;
    }
    if (_isMensuel && _mois == null) {
      setState(() => _error = Mg.adidyMonthRequired);
      return;
    }
    Navigator.of(context).pop(_VersementInput(v, _mois));
  }

  @override
  Widget build(BuildContext context) {
    final moisAttendus = widget.moisAttendus ?? const [];
    return AlertDialog(
      title: Text(widget.title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _montant,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: const TextStyle(fontSize: 24),
            decoration: InputDecoration(
              labelText: Mg.financementAmountPaid,
              errorText: _error,
            ),
            onSubmitted: (_) => _submit(),
          ),
          if (_isMensuel) ...[
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: _mois,
              isExpanded: true,
              style: const TextStyle(fontSize: 18, color: Colors.black),
              decoration: const InputDecoration(labelText: Mg.adidyMonth),
              items: [
                for (final mois in moisAttendus)
                  DropdownMenuItem(value: mois, child: Text(Mg.monthYearLabel(mois))),
              ],
              onChanged: (v) => setState(() => _mois = v),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text(Mg.cancel),
        ),
        FilledButton(onPressed: _submit, child: const Text(Mg.ok)),
      ],
    );
  }
}
