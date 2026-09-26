import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:toby_app/database/database_helper.dart';
import 'package:toby_app/l10n/mg.dart';
import 'package:toby_app/services/presence_service.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  late DatabaseHelper db;
  late PresenceService service;

  setUp(() async {
    db = DatabaseHelper(path: inMemoryDatabasePath);
    service = PresenceService(db);
    await db.upsertMpiandry([
      {
        'id_mpiandry': 1,
        'num_carte': '1/100',
        'nom': 'Rakoto',
        'prenom': 'Jean',
        'nom_fiangonana': 'Ilafy',
        'num_sinoda': 1,
        'verrouiller': 1,
      },
      {
        'id_mpiandry': 2,
        'num_carte': '1/101',
        'nom': 'Rabe',
        'prenom': 'Paul',
        'num_sinoda': 1,
        'verrouiller': 0,
      },
    ]);
  });

  // sqflite met en cache les bases par chemin : sans fermeture, la base en
  // mémoire serait partagée d'un test à l'autre.
  tearDown(() async => (await db.database).close());

  test('numéro inconnu : erreur, rien de créé', () async {
    await expectLater(
      service.lookup('9/999'),
      throwsA(isA<ScanException>()
          .having((e) => e.message, 'message', Mg.mpiandryUnknown)),
    );
    expect(await service.currentlyPresent(), isEmpty);
  });

  test('mpiandry non verrouillé : refusé', () async {
    await expectLater(service.lookup('1/101'), throwsA(isA<ScanException>()));
  });

  test('premier scan = entrée, second scan = sortie sur le même enregistrement',
      () async {
    var scan = await service.lookup('1/100');
    expect(scan.isPresent, isFalse);
    expect(scan.fullName, 'Rakoto Jean');

    await service.checkIn(scan, now: DateTime.utc(2026, 9, 26, 8));
    scan = await service.lookup('1/100');
    expect(scan.isPresent, isTrue);
    expect(scan.presentSince, DateTime.utc(2026, 9, 26, 8).toLocal());
    expect(await service.currentlyPresent(), hasLength(1));

    await service.checkOut(scan, now: DateTime.utc(2026, 9, 27, 17));
    final rows = await (await db.database).query('presence_mpiandry');
    expect(rows, hasLength(1)); // même enregistrement, séjour sur plusieurs jours
    expect(rows.single['date_entree'], '2026-09-26T08:00:00.000Z');
    expect(rows.single['date_sortie'], '2026-09-27T17:00:00.000Z');
    expect(await service.currentlyPresent(), isEmpty);

    // un nouveau scan après la sortie ouvre un nouveau séjour
    scan = await service.lookup('1/100');
    expect(scan.isPresent, isFalse);
    await service.checkIn(scan);
    expect(await (await db.database).query('presence_mpiandry'), hasLength(2));
  });

  test('double entrée refusée', () async {
    final scan = await service.lookup('1/100');
    await service.checkIn(scan);
    await expectLater(service.checkIn(scan), throwsA(isA<ScanException>()));
    expect(await (await db.database).query('presence_mpiandry'), hasLength(1));
  });

  test('double sortie refusée', () async {
    await service.checkIn(await service.lookup('1/100'));
    final scan = await service.lookup('1/100');
    await service.checkOut(scan);
    await expectLater(service.checkOut(scan), throwsA(isA<ScanException>()));
  });

  test('entrée et sortie sont marquées à synchroniser avec un uuid', () async {
    await service.checkIn(await service.lookup('1/100'));
    final scan = await service.lookup('1/100');
    await service.checkOut(scan);

    final row = (await (await db.database).query('presence_mpiandry')).single;
    expect(row['is_synced'], 0);
    expect((row['uuid'] as String).length, 36);

    await db.markSynced('presence_mpiandry', [row['uuid'] as String]);
    expect((await db.unsynced('presence_mpiandry')), isEmpty);
  });
}
