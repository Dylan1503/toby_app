import 'package:flutter/material.dart';

import '../l10n/mg.dart';
import '../services/adidy_service.dart';
import 'adidy_progress_body.dart';

/// Fiche adidy d'un Mpiandry après scan.
class AdidyMpiandryScreen extends StatelessWidget {
  const AdidyMpiandryScreen({
    super.key,
    required this.adidy,
    required this.idMpiandry,
    required this.fullName,
    this.nomFiangonana = '',
  });

  final AdidyService adidy;
  final int idMpiandry;
  final String fullName;
  final String nomFiangonana;

  @override
  Widget build(BuildContext context) => AdidyProgressBody(
        title: nomFiangonana.isEmpty ? fullName : '$fullName · $nomFiangonana',
        emptyText: Mg.noAdidyForMpiandry,
        load: () => adidy.progressForMpiandry(idMpiandry),
        onVersement: (type, montant, moisConcerne) =>
            adidy.recordVersementMpiandry(
          idTypeAdidy: type.id,
          idMpiandry: idMpiandry,
          montant: montant,
          moisConcerne: moisConcerne,
        ),
      );
}
