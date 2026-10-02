import 'package:flutter/material.dart';

import '../l10n/mg.dart';
import '../services/dirigeant_service.dart';
import '../services/presence_service.dart';
import '../utils/dates.dart';
import '../widgets/big_button.dart';
import '../widgets/date_picker.dart';
import '../widgets/empty_message.dart';
import '../widgets/info_row.dart';
import '../widgets/app_title.dart';

/// Fiche d'un dirigeant (Ray aman-dreny Toby), avec la clôture de son mandat.
class DirigeantDetailScreen extends StatefulWidget {
  const DirigeantDetailScreen({
    super.key,
    required this.service,
    required this.dirigeantId,
  });

  final DirigeantService service;
  final int dirigeantId;

  @override
  State<DirigeantDetailScreen> createState() => _DirigeantDetailScreenState();
}

class _DirigeantDetailScreenState extends State<DirigeantDetailScreen> {
  late Future<DirigeantToby?> _future = widget.service.find(widget.dirigeantId);

  Future<void> _cloturer(DirigeantToby d) async {
    final today = parseDay(widget.service.today())!;
    final debut = parseDay(d.dateDebut) ?? today;
    final picked = await pickDate(
      context,
      help: Mg.leaderEndDate,
      initial: today,
      first: debut,
      last: today,
    );
    if (picked == null) return;
    try {
      await widget.service.cloturer(d, picked);
      if (!mounted) return;
      setState(() {
        _future = widget.service.find(widget.dirigeantId);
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
    return FutureBuilder<DirigeantToby?>(
      future: _future,
      builder: (context, snapshot) {
        final d = snapshot.data;
        return Scaffold(
          appBar: AppBar(title: AppTitle(d?.anarana ?? Mg.leadersTitle)),
          body: snapshot.connectionState != ConnectionState.done
              ? const Center(child: CircularProgressIndicator())
              : d == null
                  ? const EmptyMessage(Mg.leaderNotFound)
                  : ListView(
                      padding: const EdgeInsets.only(bottom: 24),
                      children: [
                        Padding(
                          padding: const EdgeInsets.all(16),
                          child: d.enCours
                              ? BigButton(
                                  label: Mg.closeMandate,
                                  icon: Icons.event_busy,
                                  onPressed: () => _cloturer(d),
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
                                    Mg.ledFromTo(
                                      displayDay(d.dateDebut),
                                      displayDay(d.dateFin!),
                                    ),
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontSize: 21,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                        ),
                        InfoRow(Mg.leaderStartDate, displayDay(d.dateDebut)),
                        InfoRow(Mg.memberChurch, d.fitandremana),
                        InfoRow(Mg.memberContact, d.contact),
                        InfoRow(Mg.memberIsMpitandrina, InfoRow.yesNo(d.mpitandrina)),
                        InfoRow(Mg.memberIsMpiandry, InfoRow.yesNo(d.mpiandry)),
                      ],
                    ),
        );
      },
    );
  }
}
