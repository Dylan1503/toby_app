import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:toby_app/database/database_helper.dart';
import 'package:toby_app/services/presence_service.dart';
import 'package:toby_app/services/toby_photo_service.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  late DatabaseHelper db;
  late TobyPhotoService service;

  setUp(() {
    db = DatabaseHelper(path: inMemoryDatabasePath);
    service = TobyPhotoService(db);
  });

  tearDown(() async => (await db.database).close());

  /// Insère directement une ligne en attente (sans passer par `add()`, qui a
  /// besoin d'un vrai sélecteur d'image) — avec un fichier réel sur disque
  /// pour pouvoir vérifier sa suppression.
  Future<TobyPhoto> seedPending() async {
    final file = await File(
      '${Directory.systemTemp.path}/toby_photo_test_'
      '${DateTime.now().microsecondsSinceEpoch}.jpg',
    ).create();
    await file.writeAsBytes([0]);
    final id = await db.insertLocal('toby_photo', {'chemin_local': file.path});
    final rows = await db.unsynced('toby_photo');
    return TobyPhoto.fromRow(rows.firstWhere((r) => r['id_photo'] == id));
  }

  test('list : les photos en attente, avec leur chemin', () async {
    final photo = await seedPending();
    final list = await service.list();
    expect(list, hasLength(1));
    expect(list.single.uuid, photo.uuid);
    expect(list.single.cheminLocal, photo.cheminLocal);
  });

  test('delete : supprime le fichier et la ligne', () async {
    final photo = await seedPending();
    expect(await File(photo.cheminLocal).exists(), isTrue);

    await service.delete(photo);

    expect(await File(photo.cheminLocal).exists(), isFalse);
    expect(await service.list(), isEmpty);
  });

  test('maxPending atteint : refusé avant même d\'ouvrir la caméra/galerie',
      () async {
    for (var i = 0; i < TobyPhotoService.maxPending; i++) {
      await seedPending();
    }
    expect(await service.list(), hasLength(TobyPhotoService.maxPending));

    await expectLater(
      service.add(ImageSource.gallery),
      throwsA(isA<ScanException>()),
    );
    // Rien de nouveau n'a été ajouté.
    expect(await service.list(), hasLength(TobyPhotoService.maxPending));
  });
}
