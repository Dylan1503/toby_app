import 'package:flutter/material.dart';

import '../services/adidy_service.dart';
import '../services/presence_service.dart';
import 'adidy_mpiandry_screen.dart';
import 'scan_screen.dart';

/// Scan d'un Mpiandry pour ouvrir sa fiche adidy (mêmes règles de validité
/// que le scan de présence : carte verrouillée et connue).
ScanHandler adidyMpiandryScanHandler(
  PresenceService presence,
  AdidyService adidy,
) {
  return (context, numCarte) async {
    final m = await findCardHolder(presence.db, numCarte);
    if (!context.mounted) return null;
    final fullName = '${m['nom'] ?? ''} ${m['prenom'] ?? ''}'.trim();
    final nomFiangonana = (m['nom_fiangonana'] as String?) ?? '';
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => AdidyMpiandryScreen(
        adidy: adidy,
        idMpiandry: m['id_mpiandry'] as int,
        fullName: fullName,
        nomFiangonana: nomFiangonana,
      ),
    ));
    // La confirmation de versement s'affiche sur AdidyMpiandryScreen lui-même.
    return null;
  };
}
