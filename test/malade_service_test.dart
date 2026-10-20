import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:toby_app/database/database_helper.dart';
import 'package:toby_app/services/malade_service.dart';
import 'package:toby_app/services/presence_service.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  late DatabaseHelper db;
  late MaladeService service;
  final now = DateTime(2026, 9, 26, 9);

  setUp(() {
    db = DatabaseHelper(path: inMemoryDatabasePath);
    service = MaladeService(db, clock: () => now);
  });

  // sqflite met en cache les bases par chemin : sans fermeture, la base en
  // mémoire serait partagée d'un test à l'autre.
  tearDown(() async => (await db.database).close());

  Future<Malade> rakoto({DateTime? entree}) => service.create(
        nom: '  Rakoto Jean ',
        dateEntree: entree ?? DateTime(2026, 9, 20),
        age: 42,
        adresse: 'Ilafy',
        sexe: 'Homme',
        situationFamiliale: 'Marié(e)',
        nombreEnfants: 3,
        profession: 'Cultivateur',
        nomFiangonana: 'FJKM Ambohimanga',
        mpandray: true,
        efaNanaovanaAsa: false,
        dinikaFandraisana: 'Accueil en chambre 2',
      );

  group('création', () {
    test('enregistre tous les champs, présent, à synchroniser avec un uuid',
        () async {
      final m = await rakoto();
      expect(m.nom, 'Rakoto Jean');
      expect(m.age, 42);
      expect(m.sexe, 'Homme');
      expect(m.nombreEnfants, 3);
      expect(m.mpandray, isTrue);
      expect(m.efaNanaovanaAsa, isFalse);
      expect(m.dinikaFandraisana, 'Accueil en chambre 2');
      expect(m.dateEntree, '2026-09-20');
      expect(m.dateSortie, isNull);
      expect(m.isPresent, isTrue);

      final row = (await (await db.database).query('malade')).single;
      expect(row['is_synced'], 0);
      expect((row['uuid'] as String).length, 36);
    });

    test('seuls le nom et la date d\'arrivée sont obligatoires', () async {
      final m = await service.create(nom: 'Rabe', dateEntree: now, adresse: '  ');
      expect(m.age, isNull);
      expect(m.adresse, isNull); // texte vide → null
      expect(m.mpandray, isFalse);
    });

    test('nom vide, âge, enfants ou date d\'arrivée invalides : refusé',
        () async {
      for (final bad in <Future<Malade> Function()>[
        () => service.create(nom: '  ', dateEntree: now),
        () => service.create(nom: 'X', dateEntree: now, age: -1),
        () => service.create(nom: 'X', dateEntree: now, age: 121),
        () => service.create(nom: 'X', dateEntree: now, nombreEnfants: -2),
        () => service.create(nom: 'X', dateEntree: now, nombreEnfants: 31),
        () => service.create(nom: 'X', dateEntree: DateTime(2026, 9, 27)),
      ]) {
        await expectLater(bad(), throwsA(isA<ScanException>()));
      }
      expect(await service.list(), isEmpty);
    });
  });

  group('liste', () {
    test('présents / sortis / tous, arrivées récentes d\'abord', () async {
      final a = await service.create(nom: 'A', dateEntree: DateTime(2026, 9, 1));
      await service.create(nom: 'B', dateEntree: DateTime(2026, 9, 10));
      await service.create(nom: 'C', dateEntree: DateTime(2026, 9, 5));
      await service.recordSortie(a, DateTime(2026, 9, 15));

      expect((await service.list(present: true)).map((m) => m.nom), ['B', 'C']);
      expect((await service.list(present: false)).map((m) => m.nom), ['A']);
      expect((await service.list()).map((m) => m.nom), ['B', 'C', 'A']);
      expect(await service.countPresent(), 2);
    });
  });

  group('sortie', () {
    test('pose la date de sortie et sort le malade des présents', () async {
      final m = await rakoto();
      await service.recordSortie(m, DateTime(2026, 9, 25));

      final after = (await service.find(m.id))!;
      expect(after.dateSortie, '2026-09-25');
      expect(after.isPresent, isFalse);
      expect(await service.list(present: true), isEmpty);
    });

    test('une ligne déjà synchronisée est remise à envoyer', () async {
      final m = await rakoto();
      final row = (await (await db.database).query('malade')).single;
      await db.markSynced('malade', [row['uuid'] as String]);
      expect(await db.unsynced('malade'), isEmpty);

      await service.recordSortie(m, DateTime(2026, 9, 25));
      expect(await db.unsynced('malade'), hasLength(1));
    });

    test('avant l\'arrivée, dans le futur ou deux fois : refusé', () async {
      final m = await rakoto(entree: DateTime(2026, 9, 20));
      await expectLater(service.recordSortie(m, DateTime(2026, 9, 19)),
          throwsA(isA<ScanException>()));
      await expectLater(service.recordSortie(m, DateTime(2026, 9, 27)),
          throwsA(isA<ScanException>()));
      expect((await service.find(m.id))!.isPresent, isTrue);

      // sortie le jour même de l'arrivée : autorisée
      await service.recordSortie(m, DateTime(2026, 9, 20));
      await expectLater(service.recordSortie(m, DateTime(2026, 9, 21)),
          throwsA(isA<ScanException>()));
      expect((await service.find(m.id))!.dateSortie, '2026-09-20');
    });
  });

  group('modification', () {
    test('modifie les champs d\'un malade encore présent', () async {
      final m = await rakoto();
      final updated = await service.update(
        id: m.id,
        nom: 'Rakoto Jean II',
        dateEntree: DateTime(2026, 9, 21),
        age: 43,
        adresse: 'Antananarivo',
      );
      expect(updated.nom, 'Rakoto Jean II');
      expect(updated.dateEntree, '2026-09-21');
      expect(updated.age, 43);
      expect(updated.adresse, 'Antananarivo');
      // champs non repassés : repartent de zéro, comme create()
      expect(updated.profession, isNull);
    });

    test('une ligne déjà synchronisée est remise à envoyer', () async {
      final m = await rakoto();
      final row = (await (await db.database).query('malade')).single;
      await db.markSynced('malade', [row['uuid'] as String]);
      expect(await db.unsynced('malade'), isEmpty);

      await service.update(id: m.id, nom: 'Rakoto Jean II', dateEntree: now);
      expect(await db.unsynced('malade'), hasLength(1));
    });

    test('nom vide, âge invalide ou date dans le futur : refusé', () async {
      final m = await rakoto();
      for (final bad in <Future<Malade> Function()>[
        () => service.update(id: m.id, nom: '  ', dateEntree: now),
        () => service.update(id: m.id, nom: 'X', dateEntree: now, age: 121),
        () => service.update(
            id: m.id, nom: 'X', dateEntree: DateTime(2026, 9, 27)),
      ]) {
        await expectLater(bad(), throwsA(isA<ScanException>()));
      }
      expect((await service.find(m.id))!.nom, 'Rakoto Jean'); // inchangé
    });

    test('un malade déjà sorti ne peut plus être modifié', () async {
      final m = await rakoto();
      await service.recordSortie(m, DateTime(2026, 9, 25));
      await expectLater(
        service.update(id: m.id, nom: 'Rakoto Jean II', dateEntree: now),
        throwsA(isA<ScanException>()),
      );
      expect((await service.find(m.id))!.nom, 'Rakoto Jean'); // inchangé
    });
  });
}
