import 'package:flutter/material.dart';

import '../l10n/mg.dart';
import '../services/adidy_service.dart';
import '../services/presence_service.dart';
import '../services/type_adidy_service.dart';
import '../widgets/empty_message.dart';
import '../widgets/app_title.dart';

/// Corps commun des fiches adidy (Mpiandry ou Fiangonana) : la progression de
/// chaque type actif (somme des versements de l'année face à la cible), un
/// détail par mois pour les types mensuels, et un versement à ajouter en
/// tapant sur un type.
class AdidyProgressBody extends StatefulWidget {
  const AdidyProgressBody({
    super.key,
    required this.title,
    required this.emptyText,
    required this.load,
    required this.onVersement,
  });

  final String title;
  final String emptyText;
  final Future<List<AdidyProgress>> Function() load;
  final Future<void> Function(TypeAdidy type, double montant, int? moisConcerne)
      onVersement;

  @override
  State<AdidyProgressBody> createState() => _AdidyProgressBodyState();
}

class _AdidyProgressBodyState extends State<AdidyProgressBody> {
  late Future<List<AdidyProgress>> _future = widget.load();

  void _reload() {
    setState(() {
      _future = widget.load();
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

  Future<void> _addVersement(AdidyProgress p) async {
    final input = await showDialog<_VersementInput>(
      context: context,
      builder: (_) => _VersementDialog(type: p.type),
    );
    if (input == null) return;
    try {
      await widget.onVersement(p.type, input.montant, input.moisConcerne);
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
      appBar: AppBar(title: AppTitle(widget.title)),
      body: FutureBuilder<List<AdidyProgress>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final progress = snapshot.data ?? const [];
          if (progress.isEmpty) {
            return EmptyMessage(widget.emptyText);
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: progress.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (_, i) {
              final p = progress[i];
              final ratio = p.type.cibleRepetee
                  ? (p.monthsDone / 12).clamp(0, 1).toDouble()
                  : (p.total / p.type.cible).clamp(0, 1).toDouble();
              return Card(
                margin: EdgeInsets.zero,
                child: InkWell(
                  onTap: () => _addVersement(p),
                  borderRadius: BorderRadius.circular(12),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          p.type.nom,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          p.type.cibleRepetee
                              ? Mg.adidyMonthsDone(p.monthsDone, 12)
                              : Mg.adidyProgress(
                                  p.total.toStringAsFixed(0),
                                  p.type.cible.toStringAsFixed(0),
                                  p.type.unite,
                                ),
                          style: const TextStyle(fontSize: 17),
                        ),
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LinearProgressIndicator(
                            value: ratio,
                            minHeight: 8,
                            color: p.atteint ? Colors.green[700] : null,
                          ),
                        ),
                        if (p.atteint) ...[
                          const SizedBox(height: 6),
                          Text(
                            Mg.adidyReached,
                            style: TextStyle(
                              color: Colors.green[700],
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                        if (p.parMois != null) ...[
                          const SizedBox(height: 10),
                          for (var m = 1; m <= 12; m++)
                            Text(
                              Mg.adidyMonthRow(
                                Mg.months[m - 1],
                                p.parMois![m] ?? 0,
                                p.type.unite,
                              ),
                              style: const TextStyle(fontSize: 15),
                            ),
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
  final int? moisConcerne;
}

class _VersementDialog extends StatefulWidget {
  const _VersementDialog({required this.type});

  final TypeAdidy type;

  @override
  State<_VersementDialog> createState() => _VersementDialogState();
}

class _VersementDialogState extends State<_VersementDialog> {
  final _montant = TextEditingController();
  int? _mois;
  String? _error;

  bool get _isMensuel => widget.type.periodicite == 'mensuel';

  @override
  void dispose() {
    _montant.dispose();
    super.dispose();
  }

  void _submit() {
    final v = double.tryParse(_montant.text.trim().replaceAll(',', '.'));
    if (v == null || v <= 0) {
      setState(() => _error = Mg.adidyMontantInvalid);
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
    return AlertDialog(
      title: Text(widget.type.nom),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _montant,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: const TextStyle(fontSize: 24),
            decoration: InputDecoration(
              labelText: Mg.adidyAmount,
              suffixText: widget.type.unite,
              errorText: _error,
            ),
            onSubmitted: (_) => _submit(),
          ),
          if (_isMensuel) ...[
            const SizedBox(height: 16),
            DropdownButtonFormField<int>(
              initialValue: _mois,
              isExpanded: true,
              style: const TextStyle(fontSize: 20, color: Colors.black),
              decoration: const InputDecoration(labelText: Mg.adidyMonth),
              items: [
                for (var m = 1; m <= 12; m++)
                  DropdownMenuItem(value: m, child: Text(Mg.months[m - 1])),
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
