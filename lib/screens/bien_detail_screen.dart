import 'package:flutter/material.dart';

import '../l10n/mg.dart';
import '../services/bien_service.dart';
import '../services/presence_service.dart';
import '../utils/dates.dart';
import '../widgets/big_button.dart';
import '../widgets/date_picker.dart';
import '../widgets/empty_message.dart';
import '../widgets/info_row.dart';
import '../widgets/app_title.dart';

/// Fiche d'un bien ; pour un don (non permanent), enregistrement de sa reprise.
class BienDetailScreen extends StatefulWidget {
  const BienDetailScreen({super.key, required this.service, required this.bien});

  final BienService service;
  final Bien bien;

  @override
  State<BienDetailScreen> createState() => _BienDetailScreenState();
}

class _BienDetailScreenState extends State<BienDetailScreen> {
  late Future<Bien?> _future = _load();

  Future<Bien?> _load() => widget.service.find(
        permanent: widget.bien.permanent,
        id: widget.bien.id,
      );

  Future<void> _reprise(Bien b) async {
    final today = parseDay(widget.service.today())!;
    final entree = b.date == null ? null : parseDay(b.date!);
    final picked = await pickDate(
      context,
      help: Mg.returnDate,
      initial: today,
      first: entree ?? DateTime(1900),
      last: today,
    );
    if (picked == null) return;
    try {
      await widget.service.recordReprise(b, picked);
      if (!mounted) return;
      setState(() {
        _future = _load();
      });
    } on ScanException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
          content: Text(e.message),
          duration: const Duration(seconds: 7),
          backgroundColor: Theme.of(context).colorScheme.error,
        ));
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Bien?>(
      future: _future,
      builder: (context, snapshot) {
        final b = snapshot.data;
        return Scaffold(
          appBar: AppBar(title: AppTitle(b?.nom ?? widget.bien.nom)),
          body: snapshot.connectionState != ConnectionState.done
              ? const Center(child: CircularProgressIndicator())
              : b == null
                  ? const EmptyMessage(Mg.goodNotFound)
                  : ListView(
                      padding: const EdgeInsets.only(bottom: 24),
                      children: [
                        if (!b.permanent)
                          Padding(
                            padding: const EdgeInsets.all(16),
                            child: b.isRepris
                                ? Container(
                                    padding: const EdgeInsets.all(14),
                                    decoration: BoxDecoration(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .secondaryContainer,
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: Text(
                                      Mg.returnedOn(displayDay(b.dateSortie!)),
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        fontSize: 21,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  )
                                : BigButton(
                                    label: Mg.recordReturn,
                                    icon: Icons.undo,
                                    onPressed: () => _reprise(b),
                                  ),
                          ),
                        InfoRow(
                          Mg.typeLabel,
                          b.permanent ? Mg.permanent : Mg.nonPermanent,
                        ),
                        InfoRow(Mg.goodDescription, b.description),
                        if (!b.permanent) InfoRow(Mg.donor, b.nomDonateur),
                        InfoRow(
                          b.permanent
                              ? Mg.acquisitionDate
                              : Mg.entryDateLabel,
                          b.date == null ? null : displayDay(b.date!),
                        ),
                      ],
                    ),
        );
      },
    );
  }
}
