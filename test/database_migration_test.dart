import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:toby_app/database/database_helper.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  // Reproduit le bug trouvé sur le téléphone de test le 2026-10-02 : un
  // téléphone qui avait déjà la base en v1 (avant l'identité du Toby) doit
  // recevoir les 3 nouvelles tables à l'ouverture suivante, sans réinstaller.
  test('un téléphone déjà en v1 reçoit toby_tantara/birao/dirigeant_toby à la mise à jour',
      () async {
    final path = inMemoryDatabasePath;

    // Simule une base v1 : une seule table, sans les tables d'identité.
    final old = await openDatabase(
      path,
      version: 1,
      onCreate: (db, _) =>
          db.execute('CREATE TABLE malade (id_malade INTEGER PRIMARY KEY)'),
    );
    await old.close();

    final db = DatabaseHelper(path: path);
    final database = await db.database;

    final tantaraRows = await database.query('toby_tantara');
    expect(tantaraRows, isEmpty);

    final biraoRows = await database.query('birao');
    expect(biraoRows, hasLength(7));
    expect(biraoRows.map((r) => r['poste']), biraoPostes);

    final dirigeantRows = await database.query('dirigeant_toby');
    expect(dirigeantRows, isEmpty);

    await database.close();
  });
}
