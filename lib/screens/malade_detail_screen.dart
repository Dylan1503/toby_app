import 'package:flutter/material.dart';

import '../l10n/mg.dart';
import '../services/malade_service.dart';
import '../services/presence_service.dart';
import '../utils/dates.dart';
import '../widgets/big_button.dart';
import '../widgets/date_picker.dart';
import '../widgets/empty_message.dart';
import '../widgets/info_row.dart';
import '../widgets/app_title.dart';

/// Fiche d'un malade, avec l'enregistrement de sa sortie (guérison).
class MaladeDetailScreen extends StatefulWidget {
  const MaladeDetailScreen({
    super.key,
    required this.service,
    required this.maladeId,
  });

  final MaladeService service;
  final int maladeId;

  @override
  State<MaladeDetailScreen> createState() => _MaladeDetailScreenState();
}

class _MaladeDetailScreenState extends State<MaladeDetailScreen> {
  late Future<Malade?> _future = widget.service.find(widget.maladeId);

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
          appBar: AppBar(title: AppTitle(m?.nom ?? Mg.sick)),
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
                                  icon: Icons.logout,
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
