import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:toby_app/database/database_helper.dart';
import 'package:toby_app/services/dirigeant_service.dart';
import 'package:toby_app/services/presence_service.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  late DatabaseHelper db;
  late DirigeantService service;
  final now = DateTime(2026, 9, 26);

  setUp(() {
    db = DatabaseHelper(path: inMemoryDatabasePath);
    service = DirigeantService(db, clock: () => now);
  });

  tearDown(() async => (await db.database).close());

  group('création', () {
    test('enregistre un dirigeant en cours (sans date de fin), à synchroniser',
        () async {
      final d = await service.create(
        anarana: '  Rakoto Jean ',
        dateDebut: DateTime(2010, 1, 1),
        fitandremana: 'FJKM Ambohimanga',
        contact: '034 00 000 00',
        mpitandrina: true,
      );
      expect(d.anarana, 'Rakoto Jean');
      expect(d.dateDebut, '2010-01-01');
      expect(d.dateFin, isNull);
      expect(d.enCours, isTrue);
      expect(d.mpitandrina, isTrue);
      expect(d.mpiandry, isFalse);

      final row = (await (await db.database).query('dirigeant_toby')).single;
      expect(row['is_synced'], 0);
      expect((row['uuid'] as String).length, 36);
    });

    test('nom vide ou date de début dans le futur : refusé', () async {
      await expectLater(
        service.create(anarana: '  ', dateDebut: now),
        throwsA(isA<ScanException>()),
      );
      await expectLater(
        service.create(anarana: 'X', dateDebut: DateTime(2026, 9, 27)),
        throwsA(isA<ScanException>()),
      );
      expect(await service.list(), isEmpty);
    });

    test('peut aussi être membre du Birao, sans lien technique', () async {
      // Rien à vérifier côté lien : juste que les deux booléens cohabitent.
      final d = await service.create(
        anarana: 'A',
        dateDebut: now,
        mpitandrina: true,
        mpiandry: true,
      );
      expect(d.mpitandrina, isTrue);
      expect(d.mpiandry, isTrue);
    });
  });

  group('liste', () {
    test('les plus récents d\'abord', () async {
      await service.create(anarana: 'Ancien', dateDebut: DateTime(2000, 1, 1));
      await service.create(anarana: 'Récent', dateDebut: DateTime(2020, 1, 1));

      final liste = await service.list();
      expect(liste.map((d) => d.anarana), ['Récent', 'Ancien']);
    });
  });

  group('clôture du mandat', () {
    test('pose la date de fin', () async {
      final d = await service.create(anarana: 'A', dateDebut: DateTime(2010, 1, 1));
      await service.cloturer(d, DateTime(2020, 1, 1));

      final after = (await service.find(d.id))!;
      expect(after.dateFin, '2020-01-01');
      expect(after.enCours, isFalse);
    });

    test('une ligne déjà synchronisée est remise à envoyer', () async {
      final d = await service.create(anarana: 'A', dateDebut: DateTime(2010, 1, 1));
      final row = (await (await db.database).query('dirigeant_toby')).single;
      await db.markSynced('dirigeant_toby', [row['uuid'] as String]);
      expect(await db.unsynced('dirigeant_toby'), isEmpty);

      await service.cloturer(d, DateTime(2020, 1, 1));
      expect(await db.unsynced('dirigeant_toby'), hasLength(1));
    });

    test('avant le début, dans le futur ou deux fois : refusé', () async {
      final d = await service.create(anarana: 'A', dateDebut: DateTime(2010, 1, 1));
      await expectLater(
        service.cloturer(d, DateTime(2009, 12, 31)),
        throwsA(isA<ScanException>()),
      );
      await expectLater(
        service.cloturer(d, DateTime(2026, 9, 27)),
        throwsA(isA<ScanException>()),
      );
      expect((await service.find(d.id))!.enCours, isTrue);

      await service.cloturer(d, DateTime(2020, 1, 1));
      await expectLater(
        service.cloturer(d, DateTime(2021, 1, 1)),
        throwsA(isA<ScanException>()),
      );
    });
  });
}
