import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:toby_app/database/database_helper.dart';
import 'package:toby_app/services/depense_service.dart';
import 'package:toby_app/services/entree_financiere_service.dart';
import 'package:toby_app/services/financement_summary_service.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  late DatabaseHelper db;
  late FinancementSummaryService service;
  late EntreeFinanciereService entrees;
  late DepenseService depenses;
  final now = DateTime(2026, 10, 7);

  setUp(() {
    db = DatabaseHelper(path: inMemoryDatabasePath);
    service = FinancementSummaryService(db, clock: () => now);
    entrees = EntreeFinanciereService(db, clock: () => now);
    depenses = DepenseService(db, clock: () => now);
  });

  tearDown(() async => (await db.database).close());

  test('solde = rentrées - dépenses, sur toute la durée', () async {
    await entrees.recordFidirana(montant: 50000, date: DateTime(2025, 1, 10));
    await entrees.recordFidirana(montant: 30000, date: DateTime(2026, 10, 1));
    await depenses.create(montant: 20000, date: DateTime(2026, 9, 1));

    final s = await service.summary(FinancementPeriod.tout);
    expect(s.totalRentrees, 80000);
    expect(s.totalDepenses, 20000);
    expect(s.solde, 60000);
  });

  test('année en cours : exclut les lignes des années précédentes', () async {
    await entrees.recordFidirana(montant: 50000, date: DateTime(2025, 12, 31));
    await entrees.recordFidirana(montant: 30000, date: DateTime(2026, 1, 1));
    await depenses.create(montant: 5000, date: DateTime(2025, 6, 1));
    await depenses.create(montant: 10000, date: DateTime(2026, 10, 5));

    final s = await service.summary(FinancementPeriod.anneeEnCours);
    expect(s.totalRentrees, 30000);
    expect(s.totalDepenses, 10000);
  });

  test('mois en cours : exclut les mois précédents', () async {
    await entrees.recordFidirana(montant: 50000, date: DateTime(2026, 9, 30));
    await entrees.recordFidirana(montant: 30000, date: DateTime(2026, 10, 1));

    final s = await service.summary(FinancementPeriod.moisEnCours);
    expect(s.totalRentrees, 30000);
  });

  test('aucune donnée : solde à zéro, pas d\'erreur', () async {
    final s = await service.summary(FinancementPeriod.tout);
    expect(s.totalRentrees, 0);
    expect(s.totalDepenses, 0);
    expect(s.solde, 0);
  });
}
