import 'package:flutter/material.dart';

import '../l10n/mg.dart';
import '../services/entree_financiere_service.dart';
import '../services/financement_config_service.dart';
import '../services/malade_service.dart';
import '../services/presence_service.dart';
import '../utils/dates.dart';
import '../widgets/big_button.dart';
import '../widgets/date_picker.dart';
import '../widgets/empty_message.dart';
import '../widgets/info_row.dart';
import '../widgets/app_title.dart';
import 'malade_financement_screen.dart';
import 'malade_form_screen.dart';

/// Fiche d'un malade, avec l'enregistrement de sa sortie (guérison).
class MaladeDetailScreen extends StatefulWidget {
  const MaladeDetailScreen({
    super.key,
    required this.service,
    required this.entreeFinanciere,
    required this.maladeId,
  });

  final MaladeService service;
  final EntreeFinanciereService entreeFinanciere;
  final int maladeId;

  @override
  State<MaladeDetailScreen> createState() => _MaladeDetailScreenState();
}

class _MaladeDetailScreenState extends State<MaladeDetailScreen> {
  late Future<Malade?> _future = widget.service.find(widget.maladeId);

  /// Le bouton de financement n'a de sens que si ce Toby a configuré un
  /// loyer et/ou un droit d'admission : certains Toby ne font payer personne.
  late final Future<FinancementConfig?> _financementConfig =
      widget.entreeFinanciere.config.get();

  Future<void> _sortie(Malade m) async {
    final today = parseDay(widget.service.today())!;
    final entree = parseDay(m.dateEntree) ?? today;
    final picked = await pickDate(
      context,
      help: Mg.exitDate,
      initial: today,
      first: entree,
      last: today,
    );
    if (picked == null) return;
    try {
      await widget.service.recordSortie(m, picked);
      if (!mounted) return;
      setState(() {
        _future = widget.service.find(widget.maladeId);
      });
    } on ScanException catch (e) {
      _error(e.message);
    }
  }

  Future<void> _edit(Malade m) async {
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => MaladeFormScreen(service: widget.service, existing: m),
    ));
    if (!mounted) return;
    setState(() {
      _future = widget.service.find(widget.maladeId);
    });
  }

  Future<void> _financement(Malade m) async {
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => MaladeFinancementScreen(
        service: widget.entreeFinanciere,
        malade: m,
      ),
    ));
  }

  void _error(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(text),
        duration: const Duration(seconds: 7),
        backgroundColor: Theme.of(context).colorScheme.error,
      ));
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Malade?>(
      future: _future,
      builder: (context, snapshot) {
        final m = snapshot.data;
        return Scaffold(
          appBar: AppBar(
            title: AppTitle(m?.nom ?? Mg.sick),
            actions: [
              if (m != null && m.isPresent)
                IconButton(
                  tooltip: Mg.edit,
                  icon: const Icon(Icons.edit),
                  onPressed: () => _edit(m),
                ),
            ],
          ),
          body: snapshot.connectionState != ConnectionState.done
              ? const Center(child: CircularProgressIndicator())
              : m == null
                  ? const EmptyMessage(Mg.sickNotFound)
                  : ListView(
                      padding: const EdgeInsets.only(bottom: 24),
                      children: [
                        Padding(
                          padding: const EdgeInsets.all(16),
                          child: m.isPresent
                              ? BigButton(
                                  label: Mg.recordExit,
                                  onPressed: () => _sortie(m),
                                )
                              : Container(
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .secondaryContainer,
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Text(
                                    Mg.exitedOn(displayDay(m.dateSortie!)),
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontSize: 21,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                        ),
                        FutureBuilder<FinancementConfig?>(
                          future: _financementConfig,
                          builder: (context, configSnapshot) {
                            final hasFinancement =
                                configSnapshot.data?.actif ?? false;
                            if (!hasFinancement) return const SizedBox.shrink();
                            return Padding(
                              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                              child: BigButton(
                                label: Mg.maladeFinancement,
                                onPressed: () => _financement(m),
                              ),
                            );
                          },
                        ),
                        InfoRow(Mg.arrivedOnLabel, displayDay(m.dateEntree)),
                        InfoRow(Mg.sickAge, m.age?.toString()),
                        InfoRow(Mg.sickSex, Mg.storedValue(m.sexe)),
                        InfoRow(Mg.sickAddress, m.adresse),
                        InfoRow(Mg.sickFamily, Mg.storedValue(m.situationFamiliale)),
                        InfoRow(Mg.sickChildren, m.nombreEnfants?.toString()),
                        InfoRow(Mg.sickJob, m.profession),
                        InfoRow(Mg.sickChurch, m.nomFiangonana),
                        InfoRow(Mg.sickMpandray, InfoRow.yesNo(m.mpandray)),
                        InfoRow(
                          Mg.sickDidService,
                          InfoRow.yesNo(m.efaNanaovanaAsa),
                        ),
                        InfoRow(Mg.sickPlan, m.dinikaFandraisana),
                      ],
                    ),
        );
      },
    );
  }
}
