import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:toby_app/database/database_helper.dart';
import 'package:toby_app/services/birao_service.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  late DatabaseHelper db;
  late BiraoService service;

  setUp(() {
    db = DatabaseHelper(path: inMemoryDatabasePath);
    service = BiraoService(db);
  });

  tearDown(() async => (await db.database).close());

  test('les 7 postes existent dès la création de la base, vides', () async {
    final membres = await service.list();
    expect(membres, hasLength(7));
    expect(membres.map((m) => m.poste), biraoPostes);
    expect(membres.every((m) => m.estVide), isTrue);
  });

  test('les 7 postes vides ne sont pas à synchroniser (rien à envoyer)',
      () async {
    expect(await db.unsynced('birao'), isEmpty);
  });

  test('mettre à jour un poste ne touche pas les autres', () async {
    await service.update(
      'filoha',
      anarana: '  Rakoto Jean ',
      fitandremana: 'FJKM Ambohimanga',
      contact: '034 00 000 00',
      mpitandrina: true,
      mpiandry: false,
    );

    final membres = await service.list();
    final filoha = membres.firstWhere((m) => m.poste == 'filoha');
    expect(filoha.anarana, 'Rakoto Jean');
    expect(filoha.fitandremana, 'FJKM Ambohimanga');
    expect(filoha.mpitandrina, isTrue);
    expect(filoha.mpiandry, isFalse);
    expect(filoha.estVide, isFalse);

    expect(membres.where((m) => m.poste != 'filoha').every((m) => m.estVide),
        isTrue);
  });

  test('peut être mpitandrina, mpiandry, les deux ou aucun', () async {
    await service.update('filoha_mpanampy', anarana: 'A');
    await service.update('mpanolotsaina_1',
        anarana: 'B', mpitandrina: true, mpiandry: true);

    final membres = await service.list();
    final a = membres.firstWhere((m) => m.poste == 'filoha_mpanampy');
    final b = membres.firstWhere((m) => m.poste == 'mpanolotsaina_1');
    expect(a.mpitandrina, isFalse);
    expect(a.mpiandry, isFalse);
    expect(b.mpitandrina, isTrue);
    expect(b.mpiandry, isTrue);
  });

  test('une mise à jour remet le poste à envoyer', () async {
    await service.update('mpitahiry_vola', anarana: 'C');
    final rows = await db.unsynced('birao');
    expect(rows, hasLength(1));
    expect(rows.single['poste'], 'mpitahiry_vola');
  });
}
