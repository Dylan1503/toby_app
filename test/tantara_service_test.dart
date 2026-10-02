import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:toby_app/database/database_helper.dart';
import 'package:toby_app/services/tantara_service.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  late DatabaseHelper db;
  late TantaraService service;

  setUp(() {
    db = DatabaseHelper(path: inMemoryDatabasePath);
    service = TantaraService(db);
  });

  tearDown(() async => (await db.database).close());

  test('vide au départ', () async {
    expect(await service.get(), isNull);
  });

  test('premier enregistrement : crée la fiche unique, à synchroniser',
      () async {
    final t = await service.save(
      niorenana: DateTime(1985, 3, 12),
      anarana: '  Toby Ambohimanga ',
      teninAndriamanitra: "Jesosy no fanantenana",
      isanKeritaona: "2e dimanche d'octobre",
      mampiavaka: 'Toby be mpianatra',
    );
    expect(t.niorenana, '1985-03-12');
    expect(t.anarana, 'Toby Ambohimanga');
    expect(t.teninAndriamanitra, "Jesosy no fanantenana");

    final row = (await (await db.database).query('toby_tantara')).single;
    expect(row['is_synced'], 0);
    expect((row['uuid'] as String).length, 36);
  });

  test('un deuxième enregistrement met à jour la même ligne (pas de doublon)',
      () async {
    await service.save(anarana: 'Premier nom');
    await service.save(anarana: 'Nom corrigé');

    final rows = await (await db.database).query('toby_tantara');
    expect(rows, hasLength(1));
    expect((await service.get())!.anarana, 'Nom corrigé');
  });

  test('texte vide nettoyé en null', () async {
    final t = await service.save(anarana: '   ', mampiavaka: '');
    expect(t.anarana, isNull);
    expect(t.mampiavaka, isNull);
  });

  test('une modification remet la ligne à envoyer même après synchro',
      () async {
    await service.save(anarana: 'A');
    final row = (await (await db.database).query('toby_tantara')).single;
    await db.markSynced('toby_tantara', [row['uuid'] as String]);
    expect(await db.unsynced('toby_tantara'), isEmpty);

    await service.save(anarana: 'B');
    expect(await db.unsynced('toby_tantara'), hasLength(1));
  });
}
