import 'package:flutter/material.dart';

import '../app_services.dart';
import '../l10n/mg.dart';
import '../services/formation_service.dart';
import '../widgets/big_button.dart';
import '../widgets/empty_message.dart';
import '../widgets/app_title.dart';
import 'formation_form_screen.dart';
import 'formation_scan.dart';
import 'scan_screen.dart';

/// Détail d'une formation : scan des présences et liste par jour.
class FormationDetailScreen extends StatefulWidget {
  const FormationDetailScreen({
    super.key,
    required this.services,
    required this.formation,
  });

  final AppServices services;
  final Formation formation;

  @override
  State<FormationDetailScreen> createState() => _FormationDetailScreenState();
}

class _FormationDetailScreenState extends State<FormationDetailScreen> {
  late Formation _formation = widget.formation;
  late Future<List<Map<String, Object?>>> _attendance = _load();

  Future<List<Map<String, Object?>>> _load() =>
      widget.services.formation.attendance(_formation);

  Future<void> _scan() async {
    final service = widget.services.formation;
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => ScanScreen(
        title: _formation.titre,
        onCode: formationScanHandler(service, _formation),
      ),
    ));
    if (!mounted) return;
    setState(() {
      _attendance = _load();
    });
  }

  Future<void> _edit() async {
    final service = widget.services.formation;
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => FormationFormScreen(service: service, existing: _formation),
    ));
    if (!mounted) return;
    final updated = await service.find(_formation.id);
    if (!mounted || updated == null) return;
    setState(() {
      _formation = updated;
      _attendance = _load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final f = _formation;
    final service = widget.services.formation;
    final ongoing = f.isOngoingOn(service.today());
    final days = f.dateDebut == f.dateFin
        ? Mg.onDay(FormationService.display(f.dateDebut))
        : Mg.fromTo(
            FormationService.display(f.dateDebut),
            FormationService.display(f.dateFin),
          );

    return Scaffold(
      appBar: AppBar(
        title: AppTitle(f.titre),
        actions: [
          if (service.canEdit(f))
            IconButton(
              tooltip: Mg.edit,
              icon: const Icon(Icons.edit),
              onPressed: _edit,
            ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  days,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 12),
                BigButton(
                  label: Mg.scanAttendance,
                  onPressed: ongoing ? _scan : null,
                ),
                if (!ongoing)
                  const Padding(
                    padding: EdgeInsets.only(top: 10),
                    child: Text(
                      Mg.scanOnlyDuring,
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 17),
                    ),
                  ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: FutureBuilder<List<Map<String, Object?>>>(
              future: _attendance,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                final rows = snapshot.data ?? const [];
                if (rows.isEmpty) return const EmptyMessage(Mg.noAttendance);
                return ListView(children: _grouped(rows));
              },
            ),
          ),
        ],
      ),
    );
  }

  /// Présences regroupées par jour, avec le nombre de participants.
  List<Widget> _grouped(List<Map<String, Object?>> rows) {
    final byDay = <String, List<Map<String, Object?>>>{};
    for (final r in rows) {
      byDay.putIfAbsent(r['date'] as String, () => []).add(r);
    }
    final widgets = <Widget>[];
    for (final entry in byDay.entries) {
      widgets.add(Container(
        color: Theme.of(context).colorScheme.secondaryContainer,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Text(
          Mg.dayHeader(FormationService.display(entry.key), entry.value.length),
          style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
        ),
      ));
      for (final r in entry.value) {
        final nomFiangonana = (r['nom_fiangonana'] as String?) ?? '';
        widgets.add(ListTile(
          title: Text('${r['nom'] ?? ''} ${r['prenom'] ?? ''}'.trim()),
          subtitle: Text(
            nomFiangonana.isEmpty
                ? Mg.card('${r['num_carte']}')
                : '${Mg.card('${r['num_carte']}')} · $nomFiangonana',
          ),
        ));
      }
    }
    return widgets;
  }
}
