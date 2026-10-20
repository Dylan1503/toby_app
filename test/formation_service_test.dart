import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:toby_app/database/database_helper.dart';
import 'package:toby_app/l10n/mg.dart';
import 'package:toby_app/services/formation_service.dart';
import 'package:toby_app/services/presence_service.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  late DatabaseHelper db;
  late FormationService service;
  var now = DateTime(2026, 9, 26, 9);

  setUp(() async {
    now = DateTime(2026, 9, 26, 9);
    db = DatabaseHelper(path: inMemoryDatabasePath);
    service = FormationService(db, clock: () => now);
    await db.upsertMpiandry([
      {
        'id_mpiandry': 1,
        'num_carte': '1/100',
        'nom': 'Rakoto',
        'prenom': 'Jean',
        'nom_fiangonana': 'Ilafy',
        'verrouiller': 1,
      },
      {
        'id_mpiandry': 2,
        'num_carte': '1/101',
        'nom': 'Rabe',
        'prenom': 'Paul',
        'verrouiller': 1,
      },
      {
        'id_mpiandry': 3,
        'num_carte': '1/102',
        'nom': 'Non',
        'prenom': 'Verrouille',
        'verrouiller': 0,
      },
    ]);
  });

  // sqflite met en cache les bases par chemin : sans fermeture, la base en
  // mémoire serait partagée d'un test à l'autre.
  tearDown(() async => (await db.database).close());

  Future<Formation> threeDays() => service.create(
        titre: '  Formation des mpiandry ',
        debut: DateTime(2026, 9, 25),
        fin: DateTime(2026, 9, 27),
      );

  group('création', () {
    test('enregistre titre nettoyé et dates jour par jour, à synchroniser',
        () async {
      final f = await threeDays();
      expect(f.titre, 'Formation des mpiandry');
      expect(f.dateDebut, '2026-09-25');
      expect(f.dateFin, '2026-09-27');

      final row = (await (await db.database).query('formation')).single;
      expect(row['is_synced'], 0);
      expect((row['uuid'] as String).length, 36);
    });

    test('une formation d\'un seul jour est acceptée', () async {
      final f = await service.create(
        titre: 'Un jour',
        debut: DateTime(2026, 9, 26),
        fin: DateTime(2026, 9, 26),
      );
      expect(f.isOngoingOn('2026-09-26'), isTrue);
    });

    test('titre vide ou fin avant début : refusé, rien de créé', () async {
      await expectLater(
        service.create(titre: '   ', debut: now, fin: now),
        throwsA(isA<ScanException>()),
      );
      await expectLater(
        service.create(
          titre: 'X',
          debut: DateTime(2026, 9, 27),
          fin: DateTime(2026, 9, 26),
        ),
        throwsA(isA<ScanException>()),
      );
      expect(await service.list(), isEmpty);
    });

    test('liste : plus récente d\'abord, avec le nombre de présences', () async {
      final old = await service.create(
        titre: 'Ancienne',
        debut: DateTime(2026, 1, 10),
        fin: DateTime(2026, 1, 10),
      );
      final recent = await threeDays();
      await service.registerPresence(recent, '1/100');

      final list = await service.list();
      expect(list.map((f) => f.titre), ['Formation des mpiandry', 'Ancienne']);
      expect(list.first.presenceCount, 1);
      expect(list.last.id, old.id);
      expect(list.last.presenceCount, 0);
    });
  });

  group('présence', () {
    test('un scan enregistre la présence du jour', () async {
      final f = await threeDays();
      final r = await service.registerPresence(f, '1/100');

      expect(r.alreadyRecorded, isFalse);
      expect(r.fullName, 'Rakoto Jean');
      expect(r.nomFiangonana, 'Ilafy');
      final row =
          (await (await db.database).query('presence_formation')).single;
      expect(row['date'], '2026-09-26');
      expect(row['is_synced'], 0);
      expect((row['uuid'] as String).length, 36);

      final attendance = await service.attendance(f);
      expect(attendance.single['nom_fiangonana'], 'Ilafy');
    });

    test('même mpiandry, même formation, même jour : pas de doublon',
        () async {
      final f = await threeDays();
      await service.registerPresence(f, '1/100');
      final again = await service.registerPresence(f, '1/100');

      expect(again.alreadyRecorded, isTrue);
      expect(again.id, isNull);
      expect(await (await db.database).query('presence_formation'), hasLength(1));
    });

    test('le lendemain, le même mpiandry peut être enregistré à nouveau',
        () async {
      final f = await threeDays();
      await service.registerPresence(f, '1/100');
      now = DateTime(2026, 9, 27, 8);
      final next = await service.registerPresence(f, '1/100');

      expect(next.alreadyRecorded, isFalse);
      final days = (await service.attendance(f)).map((r) => r['date']).toList();
      expect(days, ['2026-09-27', '2026-09-26']);
    });

    test('deux mpiandry différents le même jour', () async {
      final f = await threeDays();
      await service.registerPresence(f, '1/100');
      await service.registerPresence(f, '1/101');
      expect(await service.attendance(f), hasLength(2));
    });

    test('hors des dates de la formation : refusé', () async {
      final f = await threeDays();
      now = DateTime(2026, 9, 28, 9);
      await expectLater(
        service.registerPresence(f, '1/100'),
        throwsA(isA<ScanException>().having(
            (e) => e.message, 'message', contains('25/09/2026'))),
      );
      now = DateTime(2026, 9, 24, 23, 59);
      await expectLater(
          service.registerPresence(f, '1/100'), throwsA(isA<ScanException>()));
      expect(await service.attendance(f), isEmpty);
    });

    test('mpiandry inconnu : refusé', () async {
      final f = await threeDays();
      await expectLater(
        service.registerPresence(f, '9/999'),
        throwsA(isA<ScanException>()
            .having((e) => e.message, 'message', Mg.mpiandryUnknown)),
      );
      expect(await service.attendance(f), isEmpty);
    });

    test('mpiandry non verrouillé : scannable quand même', () async {
      final f = await threeDays();
      await service.registerPresence(f, '1/102');
      expect(await service.attendance(f), hasLength(1));
    });

    test('la contrainte UNIQUE protège aussi en dernier recours', () async {
      final f = await threeDays();
      await service.registerPresence(f, '1/100');
      await expectLater(
        db.insertLocal('presence_formation', {
          'id_mpiandry': 1,
          'id_formation': f.id,
          'date': '2026-09-26',
        }),
        throwsA(isA<DatabaseException>()),
      );
    });

    test('annuler supprime la présence, sauf si déjà synchronisée', () async {
      final f = await threeDays();
      final r = await service.registerPresence(f, '1/100');
      await service.undo(r.id!);
      expect(await service.attendance(f), isEmpty);

      // après annulation, un nouveau scan le même jour est de nouveau possible
      final again = await service.registerPresence(f, '1/100');
      expect(again.alreadyRecorded, isFalse);

      final row =
          (await (await db.database).query('presence_formation')).single;
      await db.markSynced('presence_formation', [row['uuid'] as String]);
      await service.undo(again.id!);
      expect(await service.attendance(f), hasLength(1));
    });
  });

  test('display et dayString', () {
    expect(FormationService.display('2026-09-05'), '05/09/2026');
    expect(FormationService.dayString(DateTime(2026, 1, 2)), '2026-01-02');
  });

  group('modification', () {
    Future<Formation> future() => service.create(
          titre: 'À venir',
          debut: DateTime(2026, 10, 1),
          fin: DateTime(2026, 10, 3),
        );

    test('canEdit : vrai tant que la formation n\'a pas commencé', () async {
      final f = await future();
      expect(service.canEdit(f), isTrue);
      expect(service.canEdit(await threeDays()), isFalse); // commence déjà
    });

    test('modifie titre et dates avant le début', () async {
      final f = await future();
      final updated = await service.update(
        id: f.id,
        titre: 'Nouveau titre',
        debut: DateTime(2026, 10, 2),
        fin: DateTime(2026, 10, 4),
      );
      expect(updated.titre, 'Nouveau titre');
      expect(updated.dateDebut, '2026-10-02');
      expect(updated.dateFin, '2026-10-04');
    });

    test('titre vide ou fin avant début : refusé', () async {
      final f = await future();
      await expectLater(
        service.update(id: f.id, titre: '  ', debut: now, fin: now),
        throwsA(isA<ScanException>()),
      );
      await expectLater(
        service.update(
          id: f.id,
          titre: 'X',
          debut: DateTime(2026, 10, 5),
          fin: DateTime(2026, 10, 1),
        ),
        throwsA(isA<ScanException>()),
      );
    });

    test('une formation déjà commencée ne peut plus être modifiée', () async {
      final f = await threeDays(); // débute le 25, nous sommes le 26
      await expectLater(
        service.update(
          id: f.id,
          titre: 'Trop tard',
          debut: DateTime(2026, 10, 1),
          fin: DateTime(2026, 10, 1),
        ),
        throwsA(isA<ScanException>()),
      );
    });

    test('une ligne déjà synchronisée est remise à envoyer', () async {
      final f = await future();
      final row = (await (await db.database).query('formation')).single;
      await db.markSynced('formation', [row['uuid'] as String]);
      expect(await db.unsynced('formation'), isEmpty);

      await service.update(
        id: f.id,
        titre: 'Nouveau titre',
        debut: DateTime(2026, 10, 2),
        fin: DateTime(2026, 10, 2),
      );
      expect(await db.unsynced('formation'), hasLength(1));
    });

    test('find retrouve une formation par id, avec son nombre de présences',
        () async {
      final f = await threeDays();
      await service.registerPresence(f, '1/100');
      final found = await service.find(f.id);
      expect(found?.titre, 'Formation des mpiandry');
      expect(found?.presenceCount, 1);
      expect(await service.find(9999), isNull);
    });
  });
}
