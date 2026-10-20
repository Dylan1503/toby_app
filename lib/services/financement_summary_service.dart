import 'package:sqflite/sqflite.dart';

import '../database/database_helper.dart';
import '../utils/dates.dart';

/// Les 3 périodes proposées pour le solde : cumulé depuis toujours, ou borné
/// à l'année/au mois en cours. Pas de plage de dates libre : le reste de
/// Financement (et l'Adidy) raisonne déjà par mois/année, pas en dates
/// arbitraires.
enum FinancementPeriod { tout, anneeEnCours, moisEnCours }

/// Rentrées moins dépenses sur une période donnée.
class FinancementSummary {
  const FinancementSummary({
    required this.totalRentrees,
    required this.totalDepenses,
  });

  final double totalRentrees;
  final double totalDepenses;

  double get solde => totalRentrees - totalDepenses;
}

/// Calcule le solde du Toby : toutes les rentrées (loyers, droits
/// d'admission, dons/cotisations confondus) moins toutes les dépenses.
class FinancementSummaryService {
  FinancementSummaryService(this.db, {DateTime Function()? clock})
      : _clock = clock ?? DateTime.now;

  final DatabaseHelper db;
  final DateTime Function() _clock;

  String today() => dayString(_clock());

  /// Borne basse de la période (incluse), ou `null` pour "depuis toujours" —
  /// aucune borne haute n'est nécessaire, aucune ligne ne peut avoir une date
  /// future (vérifié à l'enregistrement).
  String? _depuis(FinancementPeriod period) {
    final t = today();
    return switch (period) {
      FinancementPeriod.tout => null,
      FinancementPeriod.anneeEnCours => '${t.substring(0, 4)}-01-01',
      FinancementPeriod.moisEnCours => '${t.substring(0, 7)}-01',
    };
  }

  Future<FinancementSummary> summary(FinancementPeriod period) async {
    final database = await db.database;
    final depuis = _depuis(period);
    final rentrees = await _sum(database, 'entree_financiere', depuis);
    final depenses = await _sum(database, 'depense', depuis);
    return FinancementSummary(totalRentrees: rentrees, totalDepenses: depenses);
  }

  Future<double> _sum(Database database, String table, String? depuis) async {
    final rows = await database.query(
      table,
      columns: ['COALESCE(SUM(montant), 0) AS total'],
      where: depuis == null ? null : 'date >= ?',
      whereArgs: depuis == null ? null : [depuis],
    );
    return (rows.first['total'] as num).toDouble();
  }
}
