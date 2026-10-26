import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:toby_app/database/database_helper.dart';
import 'package:toby_app/services/adidy_service.dart';
import 'package:toby_app/services/entree_financiere_service.dart';
import 'package:toby_app/services/financement_summary_service.dart';
import 'package:toby_app/services/presence_service.dart';
import 'package:toby_app/services/type_adidy_service.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  late DatabaseHelper db;
  late TypeAdidyService types;
  late AdidyService service;
  final now = DateTime(2026, 10, 6);

  setUp(() async {
    db = DatabaseHelper(path: inMemoryDatabasePath);
    types = TypeAdidyService(db);
    service = AdidyService(db, types: types, clock: () => now);
    // adidy_versement.id_mpiandry référence mpiandry : il faut des lignes.
    await db.upsertMpiandry([
      {'id_mpiandry': 1, 'num_carte': '1/1', 'nom': 'A', 'verrouiller': 1},
      {'id_mpiandry': 2, 'num_carte': '1/2', 'nom': 'B', 'verrouiller': 1},
    ]);
    // adidy_versement.id_fiangonana référence fiangonana : il faut des lignes.
    await db.upsertFiangonana([
      {'id_fiangonana': 1, 'num_sinoda': 19, 'nom': 'FJKM Analakely'},
      {'id_fiangonana': 2, 'num_sinoda': 19, 'nom': 'FJKM Ambohimanga'},
    ]);
  });

  tearDown(() async => (await db.database).close());

  test('la progression additionne tous les versements de l\'année, peu importe le rythme',
      () async {
    final vola = await types.create(
      nom: 'Vola',
      periodicite: 'journalier',
      cible: 150,
      pourMpiandry: true,
    );

    await service.recordVersementMpiandry(
      idTypeAdidy: vola.id,
      idMpiandry: 1,
      montant: 50,
      date: DateTime(2026, 10, 1),
    );
    await service.recordVersementMpiandry(
      idTypeAdidy: vola.id,
      idMpiandry: 1,
      montant: 100,
      date: DateTime(2026, 10, 5),
    );

    final progress = await service.progressForMpiandry(1);
    expect(progress, hasLength(1));
    expect(progress.single.total, 150);
    expect(progress.single.atteint, isTrue);
  });

  test('ne mélange pas les versements de deux Mpiandry différents', () async {
    final vary = await types.create(
      nom: 'Vary',
      unite: 'kg',
      periodicite: 'mensuel',
      cible: 24,
      pourMpiandry: true,
    );
    await service.recordVersementMpiandry(
      idTypeAdidy: vary.id,
      idMpiandry: 1,
      montant: 10,
      moisConcerne: 10,
    );
    await service.recordVersementMpiandry(
      idTypeAdidy: vary.id,
      idMpiandry: 2,
      montant: 3,
      moisConcerne: 10,
    );

    expect((await service.progressForMpiandry(1)).single.total, 10);
    expect((await service.progressForMpiandry(2)).single.total, 3);
  });

  test('ne compte que l\'année demandée', () async {
    final vola = await types.create(
      nom: 'Vola',
      periodicite: 'annuel',
      cible: 1000,
      pourMpiandry: true,
    );
    await service.recordVersementMpiandry(
      idTypeAdidy: vola.id,
      idMpiandry: 1,
      montant: 500,
      date: DateTime(2025, 12, 31),
    );
    await service.recordVersementMpiandry(
      idTypeAdidy: vola.id,
      idMpiandry: 1,
      montant: 200,
      date: DateTime(2026, 1, 1),
    );

    expect((await service.progressForMpiandry(1, annee: 2025)).single.total, 500);
    expect((await service.progressForMpiandry(1, annee: 2026)).single.total, 200);
  });

  test('montant <= 0 ou date dans le futur : refusé', () async {
    final vola = await types.create(
      nom: 'Vola',
      periodicite: 'annuel',
      cible: 100,
      pourMpiandry: true,
    );
    await expectLater(
      service.recordVersementMpiandry(idTypeAdidy: vola.id, idMpiandry: 1, montant: 0),
      throwsA(isA<ScanException>()),
    );
    await expectLater(
      service.recordVersementMpiandry(
        idTypeAdidy: vola.id,
        idMpiandry: 1,
        montant: 10,
        date: DateTime(2026, 10, 7),
      ),
      throwsA(isA<ScanException>()),
    );
    expect((await service.progressForMpiandry(1)).single.total, 0);
  });

  test('un versement est à synchroniser', () async {
    final vola = await types.create(
      nom: 'Vola',
      periodicite: 'annuel',
      cible: 100,
      pourMpiandry: true,
    );
    await service.recordVersementMpiandry(idTypeAdidy: vola.id, idMpiandry: 1, montant: 10);
    expect(await db.unsynced('adidy_versement'), hasLength(1));
  });

  group('mensuel : mois concerné distinct de la date de paiement', () {
    test('le mois concerné est obligatoire pour un type mensuel', () async {
      final vary = await types.create(
        nom: 'Vary',
        periodicite: 'mensuel',
        cible: 24,
        pourMpiandry: true,
      );
      await expectLater(
        service.recordVersementMpiandry(idTypeAdidy: vary.id, idMpiandry: 1, montant: 2),
        throwsA(isA<ScanException>()),
      );
      expect(await db.unsynced('adidy_versement'), isEmpty);
    });

    test('payé en mars pour janvier : compte pour janvier, pas pour mars',
        () async {
      final vary = await types.create(
        nom: 'Vary',
        periodicite: 'mensuel',
        cible: 24,
        pourMpiandry: true,
      );
      await service.recordVersementMpiandry(
        idTypeAdidy: vary.id,
        idMpiandry: 1,
        montant: 2,
        date: DateTime(2026, 3, 15), // payé en mars...
        moisConcerne: 1, // ...pour janvier
      );

      final progress = (await service.progressForMpiandry(1)).single;
      expect(progress.total, 2);
      expect(progress.parMois, {1: 2.0});
    });

    test('parMois détaille le total par mois, les autres types restent null',
        () async {
      final vary = await types.create(
        nom: 'Vary',
        periodicite: 'mensuel',
        cible: 24,
        pourMpiandry: true,
      );
      final vola = await types.create(
        nom: 'Vola',
        periodicite: 'annuel',
        cible: 100,
        pourMpiandry: true,
      );
      await service.recordVersementMpiandry(
        idTypeAdidy: vary.id,
        idMpiandry: 1,
        montant: 2,
        moisConcerne: 1,
      );
      await service.recordVersementMpiandry(
        idTypeAdidy: vary.id,
        idMpiandry: 1,
        montant: 2,
        moisConcerne: 1,
      );
      await service.recordVersementMpiandry(
        idTypeAdidy: vary.id,
        idMpiandry: 1,
        montant: 3,
        moisConcerne: 3,
      );
      await service.recordVersementMpiandry(idTypeAdidy: vola.id, idMpiandry: 1, montant: 10);

      final progress = await service.progressForMpiandry(1);
      final varyProgress = progress.firstWhere((p) => p.type.nom == 'Vary');
      expect(varyProgress.total, 7);
      expect(varyProgress.parMois, {1: 4.0, 3: 3.0});

      final volaProgress = progress.firstWhere((p) => p.type.nom == 'Vola');
      expect(volaProgress.parMois, isNull);
    });
  });

  group('cible répétée (mensuel seulement) : chaque mois compte seul', () {
    test('1 akoho/mois : un seul mois payé n\'atteint pas la cible globale',
        () async {
      final akoho = await types.create(
        nom: 'Akoho',
        unite: 'akoho',
        periodicite: 'mensuel',
        cible: 1,
        pourMpiandry: true,
        cibleRepetee: true,
      );
      await service.recordVersementMpiandry(
        idTypeAdidy: akoho.id,
        idMpiandry: 1,
        montant: 1,
        moisConcerne: 1,
      );

      final progress = (await service.progressForMpiandry(1)).single;
      expect(progress.monthsDone, 1);
      expect(progress.atteint, isFalse); // il reste 11 mois à faire
    });

    test('les 12 mois payés : la cible répétée est atteinte', () async {
      final akoho = await types.create(
        nom: 'Akoho',
        periodicite: 'mensuel',
        cible: 1,
        pourMpiandry: true,
        cibleRepetee: true,
      );
      for (var m = 1; m <= 12; m++) {
        await service.recordVersementMpiandry(
          idTypeAdidy: akoho.id,
          idMpiandry: 1,
          montant: 1,
          moisConcerne: m,
        );
      }

      final progress = (await service.progressForMpiandry(1)).single;
      expect(progress.monthsDone, 12);
      expect(progress.atteint, isTrue);
    });

    test('un mois payé en dessous de la cible ne compte pas comme fait',
        () async {
      final akoho = await types.create(
        nom: 'Akoho',
        periodicite: 'mensuel',
        cible: 2, // 2 akoho par mois
        pourMpiandry: true,
        cibleRepetee: true,
      );
      await service.recordVersementMpiandry(
        idTypeAdidy: akoho.id,
        idMpiandry: 1,
        montant: 1, // seulement 1 sur les 2 demandés
        moisConcerne: 1,
      );

      final progress = (await service.progressForMpiandry(1)).single;
      expect(progress.monthsDone, 0);
    });

    test('cibleRepetee est ignoré hors mensuel', () async {
      final vola = await types.create(
        nom: 'Vola',
        periodicite: 'annuel',
        cible: 100,
        pourMpiandry: true,
        cibleRepetee: true, // sans effet : pas mensuel
      );
      expect(vola.cibleRepetee, isFalse);
    });
  });

  group('Fiangonana : même modèle, isolé des Mpiandry', () {
    test('progression et versement suivent le même modèle que Mpiandry',
        () async {
      final vola = await types.create(
        nom: 'Vola',
        periodicite: 'annuel',
        cible: 100,
        pourMpiandry: false,
      );
      await service.recordVersementFiangonana(
        idTypeAdidy: vola.id,
        idFiangonana: 1,
        montant: 40,
      );

      expect((await service.progressForFiangonana(1)).single.total, 40);
      expect((await service.progressForFiangonana(2)).single.total, 0);
      // un type « pour Fiangonana » n'apparaît pas pour un Mpiandry
      expect(await service.progressForMpiandry(1), isEmpty);
    });

    test('searchFiangonana filtre par Sinoda et par nom', () async {
      final results = await service.searchFiangonana('Analakely', numSinoda: 19);
      expect(results, hasLength(1));
      expect(results.single['nom'], 'FJKM Analakely');

      expect(
        await service.searchFiangonana('Analakely', numSinoda: 20),
        isEmpty,
      );
    });
  });

  group('adidy en argent : alimente le Financement', () {
    Future<List<Map<String, Object?>>> entrees() async =>
        (await db.database).query('entree_financiere');

    test('chaque versement crée sa rentrée, à la date du paiement', () async {
      final vola = await types.create(
        nom: 'Vola',
        periodicite: 'mensuel',
        cible: 1000,
        pourMpiandry: true,
        estArgent: true,
      );
      // payé le 5 octobre pour le mois de janvier : la caisse bouge en octobre.
      await service.recordVersementMpiandry(
        idTypeAdidy: vola.id,
        idMpiandry: 1,
        montant: 1000,
        date: DateTime(2026, 10, 5),
        moisConcerne: 1,
      );

      final versement =
          (await (await db.database).query('adidy_versement')).single;
      final entree = (await entrees()).single;
      expect(entree['id_versement'], versement['id_versement']);
      expect(entree['montant'], 1000);
      expect(entree['date'], '2026-10-05');
      expect(entree['id_malade'], isNull);
      expect(entree['mois_concerne'], isNull);
      expect(await db.unsynced('entree_financiere'), hasLength(1));
    });

    test('le solde compte le versement une seule fois', () async {
      final vola = await types.create(
        nom: 'Vola',
        periodicite: 'annuel',
        cible: 5000,
        pourMpiandry: true,
        estArgent: true,
      );
      await service.recordVersementMpiandry(
          idTypeAdidy: vola.id, idMpiandry: 1, montant: 2000);
      await service.recordVersementMpiandry(
          idTypeAdidy: vola.id, idMpiandry: 2, montant: 500);

      final summary = await FinancementSummaryService(db, clock: () => now)
          .summary(FinancementPeriod.tout);
      expect(summary.totalRentrees, 2500);
    });

    test('un type qui n\'est pas de l\'argent ne touche pas au Financement',
        () async {
      final vary = await types.create(
        nom: 'Vary',
        unite: 'kg',
        periodicite: 'annuel',
        cible: 24,
        pourMpiandry: true,
      );
      await service.recordVersementMpiandry(
          idTypeAdidy: vary.id, idMpiandry: 1, montant: 5);

      expect(await entrees(), isEmpty);
    });

    test('une seule rentrée possible par versement (index UNIQUE)', () async {
      final vola = await types.create(
        nom: 'Vola',
        periodicite: 'annuel',
        cible: 5000,
        pourMpiandry: true,
        estArgent: true,
      );
      await service.recordVersementMpiandry(
          idTypeAdidy: vola.id, idMpiandry: 1, montant: 2000);
      final idVersement = (await entrees()).single['id_versement'];

      await expectLater(
        db.insertLocal('entree_financiere', {
          'id_versement': idVersement,
          'montant': 2000,
          'date': '2026-10-06',
        }),
        throwsA(isA<DatabaseException>()),
      );
    });

    test('type marqué argent après coup : seuls les versements suivants comptent',
        () async {
      final vola = await types.create(
        nom: 'Vola',
        periodicite: 'annuel',
        cible: 5000,
        pourMpiandry: true,
      );
      await service.recordVersementMpiandry(
          idTypeAdidy: vola.id, idMpiandry: 1, montant: 300);

      await types.markArgent(vola.id);
      await service.recordVersementMpiandry(
          idTypeAdidy: vola.id, idMpiandry: 1, montant: 700);

      final rows = await entrees();
      expect(rows, hasLength(1)); // l'ancien versement n'est pas rattrapé
      expect(rows.single['montant'], 700);
    });

    test('Fiangonana : la rentrée apparaît dans la liste avec type et payeur',
        () async {
      final vola = await types.create(
        nom: 'Vola fanampiana',
        periodicite: 'annuel',
        cible: 100000,
        pourMpiandry: false,
        estArgent: true,
      );
      await service.recordVersementFiangonana(
          idTypeAdidy: vola.id, idFiangonana: 1, montant: 40000);

      final list = await EntreeFinanciereService(db, clock: () => now)
          .listFidirana();
      expect(list.single['adidy_type'], 'Vola fanampiana');
      expect(list.single['adidy_payeur'], 'FJKM Analakely');
      expect(list.single['montant'], 40000);
    });
  });
}
