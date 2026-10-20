import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:toby_app/database/database_helper.dart';
import 'package:toby_app/services/depense_service.dart';
import 'package:toby_app/services/presence_service.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  late DatabaseHelper db;
  late DepenseService service;
  final now = DateTime(2026, 9, 26);

  setUp(() {
    db = DatabaseHelper(path: inMemoryDatabasePath);
    service = DepenseService(db, clock: () => now);
  });

  tearDown(() async => (await db.database).close());

  test('enregistre montant, motif nettoyé et date, à synchroniser', () async {
    final d = await service.create(
      montant: 15000,
      motif: '  Vokatra ho an\'ny lakozia ',
      date: DateTime(2026, 9, 20),
    );
    expect(d.montant, 15000);
    expect(d.motif, 'Vokatra ho an\'ny lakozia');
    expect(d.date, '2026-09-20');

    final row = (await (await db.database).query('depense')).single;
    expect(row['is_synced'], 0);
    expect((row['uuid'] as String).length, 36);
  });

  test('motif facultatif', () async {
    final d = await service.create(montant: 5000, date: now);
    expect(d.motif, isNull);
  });

  test('montant <= 0 ou date dans le futur : refusé', () async {
    await expectLater(
      service.create(montant: 0, date: now),
      throwsA(isA<ScanException>()),
    );
    await expectLater(
      service.create(montant: 10, date: DateTime(2026, 9, 27)),
      throwsA(isA<ScanException>()),
    );
    expect(await service.list(), isEmpty);
  });

  test('liste : les plus récentes d\'abord', () async {
    await service.create(montant: 1, date: DateTime(2026, 9, 1));
    await service.create(montant: 2, date: DateTime(2026, 9, 20));
    await service.create(montant: 3, date: DateTime(2026, 9, 10));
    expect((await service.list()).map((d) => d.montant), [2, 3, 1]);
  });
}
