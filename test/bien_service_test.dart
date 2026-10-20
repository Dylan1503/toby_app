import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:toby_app/database/database_helper.dart';
import 'package:toby_app/services/bien_service.dart';
import 'package:toby_app/services/presence_service.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  late DatabaseHelper db;
  late BienService service;
  final now = DateTime(2026, 9, 26, 9);

  setUp(() {
    db = DatabaseHelper(path: inMemoryDatabasePath);
    service = BienService(db, clock: () => now);
  });

  // sqflite met en cache les bases par chemin : sans fermeture, la base en
  // mémoire serait partagée d'un test à l'autre.
  tearDown(() async => (await db.database).close());

  group('bien permanent', () {
    test('enregistre nom nettoyé, description et date, à synchroniser',
        () async {
      final b = await service.createPermanent(
        nom: '  Chapelle ',
        description: 'Construite en briques',
        dateAcquisition: DateTime(2015, 3, 2),
      );
      expect(b.permanent, isTrue);
      expect(b.nom, 'Chapelle');
      expect(b.description, 'Construite en briques');
      expect(b.date, '2015-03-02');
      expect(b.nomDonateur, isNull);
      expect(b.dateSortie, isNull);

      final row = (await (await db.database).query('bien_permanent')).single;
      expect(row['is_synced'], 0);
      expect((row['uuid'] as String).length, 36);
    });

    test('la date d\'acquisition et la description sont facultatives',
        () async {
      final b = await service.createPermanent(nom: 'Table', description: '  ');
      expect(b.date, isNull);
      expect(b.description, isNull);
    });

    test('nom vide ou acquisition dans le futur : refusé', () async {
      await expectLater(service.createPermanent(nom: ' '),
          throwsA(isA<ScanException>()));
      await expectLater(
        service.createPermanent(nom: 'X', dateAcquisition: DateTime(2026, 9, 27)),
        throwsA(isA<ScanException>()),
      );
      expect(await service.list(permanent: true), isEmpty);
    });

    test('liste : acquisitions récentes d\'abord, sans date en dernier',
        () async {
      await service.createPermanent(nom: 'Sans date');
      await service.createPermanent(
          nom: 'Ancien', dateAcquisition: DateTime(2010, 1, 1));
      await service.createPermanent(
          nom: 'Récent', dateAcquisition: DateTime(2024, 5, 5));
      expect((await service.list(permanent: true)).map((b) => b.nom),
          ['Récent', 'Ancien', 'Sans date']);
    });

    test('un bien permanent ne peut pas être repris', () async {
      final b = await service.createPermanent(nom: 'Chapelle');
      await expectLater(service.recordReprise(b, now),
          throwsA(isA<ScanException>()));
    });

    test('modification : toujours possible, pas de notion de sortie',
        () async {
      final b = await service.createPermanent(nom: 'Chapelle');
      final updated = await service.updatePermanent(
        id: b.id,
        nom: 'Chapelle rénovée',
        description: 'Nouveau toit',
        dateAcquisition: DateTime(2015, 3, 2),
      );
      expect(updated.nom, 'Chapelle rénovée');
      expect(updated.description, 'Nouveau toit');
      expect(updated.date, '2015-03-02');
    });

    test('modification : nom vide ou acquisition dans le futur refusée',
        () async {
      final b = await service.createPermanent(nom: 'Chapelle');
      await expectLater(
        service.updatePermanent(id: b.id, nom: ' '),
        throwsA(isA<ScanException>()),
      );
      await expectLater(
        service.updatePermanent(
            id: b.id, nom: 'X', dateAcquisition: DateTime(2026, 9, 27)),
        throwsA(isA<ScanException>()),
      );
    });
  });

  group('bien non permanent', () {
    Future<Bien> don({DateTime? entree}) => service.createNonPermanent(
          nom: 'Sacs de riz',
          description: '10 sacs de 50 kg',
          nomDonateur: '  Rakoto Jean ',
          dateEntree: entree ?? DateTime(2026, 9, 20),
        );

    test('enregistre le donateur en texte libre et la date d\'entrée',
        () async {
      final b = await don();
      expect(b.permanent, isFalse);
      expect(b.nomDonateur, 'Rakoto Jean');
      expect(b.date, '2026-09-20');
      expect(b.isRepris, isFalse);

      final row =
          (await (await db.database).query('bien_non_permanent')).single;
      expect(row['is_synced'], 0);
      expect((row['uuid'] as String).length, 36);
    });

    test('donateur facultatif ; nom vide ou entrée dans le futur : refusé',
        () async {
      final b = await service.createNonPermanent(nom: 'Chaises', dateEntree: now);
      expect(b.nomDonateur, isNull);

      await expectLater(
        service.createNonPermanent(nom: ' ', dateEntree: now),
        throwsA(isA<ScanException>()),
      );
      await expectLater(
        service.createNonPermanent(nom: 'X', dateEntree: DateTime(2026, 9, 27)),
        throwsA(isA<ScanException>()),
      );
      expect(await service.list(permanent: false), hasLength(1));
    });

    test('liste : ceux encore au Toby d\'abord, puis par date d\'entrée',
        () async {
      final ancien = await service.createNonPermanent(
          nom: 'Repris', dateEntree: DateTime(2026, 9, 25));
      await service.createNonPermanent(
          nom: 'Vieux', dateEntree: DateTime(2026, 9, 1));
      await service.createNonPermanent(
          nom: 'Récent', dateEntree: DateTime(2026, 9, 10));
      await service.recordReprise(ancien, DateTime(2026, 9, 26));

      expect((await service.list(permanent: false)).map((b) => b.nom),
          ['Récent', 'Vieux', 'Repris']);
    });

    test('reprise : pose la date de sortie', () async {
      final b = await don();
      await service.recordReprise(b, DateTime(2026, 9, 24));

      final after = (await service.find(permanent: false, id: b.id))!;
      expect(after.dateSortie, '2026-09-24');
      expect(after.isRepris, isTrue);
    });

    test('une ligne déjà synchronisée est remise à envoyer', () async {
      final b = await don();
      final row =
          (await (await db.database).query('bien_non_permanent')).single;
      await db.markSynced('bien_non_permanent', [row['uuid'] as String]);
      expect(await db.unsynced('bien_non_permanent'), isEmpty);

      await service.recordReprise(b, DateTime(2026, 9, 24));
      expect(await db.unsynced('bien_non_permanent'), hasLength(1));
    });

    test('reprise avant l\'entrée, dans le futur ou deux fois : refusée',
        () async {
      final b = await don(entree: DateTime(2026, 9, 20));
      await expectLater(service.recordReprise(b, DateTime(2026, 9, 19)),
          throwsA(isA<ScanException>()));
      await expectLater(service.recordReprise(b, DateTime(2026, 9, 27)),
          throwsA(isA<ScanException>()));
      expect((await service.find(permanent: false, id: b.id))!.isRepris, isFalse);

      // reprise le jour même de l'entrée : autorisée
      await service.recordReprise(b, DateTime(2026, 9, 20));
      await expectLater(service.recordReprise(b, DateTime(2026, 9, 21)),
          throwsA(isA<ScanException>()));
      expect((await service.find(permanent: false, id: b.id))!.dateSortie,
          '2026-09-20');
    });

    test('modification : possible tant que non repris', () async {
      final b = await don();
      final updated = await service.updateNonPermanent(
        id: b.id,
        nom: 'Sacs de riz (2)',
        dateEntree: DateTime(2026, 9, 21),
        nomDonateur: 'Rabe Paul',
      );
      expect(updated.nom, 'Sacs de riz (2)');
      expect(updated.date, '2026-09-21');
      expect(updated.nomDonateur, 'Rabe Paul');
    });

    test('modification : refusée une fois le bien repris', () async {
      final b = await don();
      await service.recordReprise(b, DateTime(2026, 9, 24));
      await expectLater(
        service.updateNonPermanent(
          id: b.id,
          nom: 'Sacs de riz (2)',
          dateEntree: DateTime(2026, 9, 20),
        ),
        throwsA(isA<ScanException>()),
      );
    });

    test('modification : une ligne déjà synchronisée est remise à envoyer',
        () async {
      final b = await don();
      final row =
          (await (await db.database).query('bien_non_permanent')).single;
      await db.markSynced('bien_non_permanent', [row['uuid'] as String]);
      expect(await db.unsynced('bien_non_permanent'), isEmpty);

      await service.updateNonPermanent(
        id: b.id,
        nom: 'Sacs de riz (2)',
        dateEntree: DateTime(2026, 9, 20),
      );
      expect(await db.unsynced('bien_non_permanent'), hasLength(1));
    });
  });
}
