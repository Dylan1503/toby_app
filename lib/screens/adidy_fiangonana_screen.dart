import 'package:flutter/material.dart';

import '../l10n/mg.dart';
import '../services/adidy_service.dart';
import 'adidy_progress_body.dart';

/// Fiche adidy d'une Fiangonana, après sélection par recherche de nom.
class AdidyFiangonanaScreen extends StatelessWidget {
  const AdidyFiangonanaScreen({
    super.key,
    required this.adidy,
    required this.idFiangonana,
    required this.fullName,
  });

  final AdidyService adidy;
  final int idFiangonana;
  final String fullName;

  @override
  Widget build(BuildContext context) => AdidyProgressBody(
        title: fullName,
        emptyText: Mg.noAdidyForFiangonana,
        load: () => adidy.progressForFiangonana(idFiangonana),
        onVersement: (type, montant, moisConcerne) =>
            adidy.recordVersementFiangonana(
          idTypeAdidy: type.id,
          idFiangonana: idFiangonana,
          montant: montant,
          moisConcerne: moisConcerne,
        ),
      );
}
