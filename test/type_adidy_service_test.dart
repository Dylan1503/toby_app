import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:toby_app/database/database_helper.dart';
import 'package:toby_app/services/presence_service.dart';
import 'package:toby_app/services/type_adidy_service.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  late DatabaseHelper db;
  late TypeAdidyService service;

  setUp(() {
    db = DatabaseHelper(path: inMemoryDatabasePath);
    service = TypeAdidyService(db);
  });

  tearDown(() async => (await db.database).close());

  /// Insère un versement de test, en s'assurant d'abord que le mpiandry
  /// référencé existe bien (contrainte de clé étrangère).
  Future<void> addVersement(int idTypeAdidy) async {
    await db.upsertMpiandry([
      {'id_mpiandry': 1, 'num_carte': '1/1', 'nom': 'X', 'verrouiller': 1},
    ]);
    await db.insertLocal('adidy_versement', {
      'id_type_adidy': idTypeAdidy,
      'id_mpiandry': 1,
      'montant': 500,
      'date': '2026-09-26',
    });
  }

  test('crée un type pour les Mpiandry, à synchroniser', () async {
    final t = await service.create(
      nom: '  Vola ',
      unite: 'Ar',
      periodicite: 'journalier',
      cible: 18250,
      pourMpiandry: true,
    );
    expect(t.nom, 'Vola');
    expect(t.unite, 'Ar');
    expect(t.periodicite, 'journalier');
    expect(t.cible, 18250);
    expect(t.pourMpiandry, isTrue);
    expect(t.actif, isTrue);

    final row = (await (await db.database).query('type_adidy')).single;
    expect(row['is_synced'], 0);
    expect((row['uuid'] as String).length, 36);
  });

  test('nom vide, périodicité inconnue ou cible <= 0 : refusé', () async {
    for (final bad in <Future<TypeAdidy> Function()>[
      () => service.create(nom: '  ', periodicite: 'annuel', cible: 10, pourMpiandry: true),
      () => service.create(nom: 'X', periodicite: 'hebdo', cible: 10, pourMpiandry: true),
      () => service.create(nom: 'X', periodicite: 'annuel', cible: 0, pourMpiandry: true),
      () => service.create(nom: 'X', periodicite: 'annuel', cible: -5, pourMpiandry: true),
    ]) {
      await expectLater(bad(), throwsA(isA<ScanException>()));
    }
    expect(await service.list(pourMpiandry: true), isEmpty);
  });

  test('list() filtre par destinataire', () async {
    await service.create(nom: 'Vola', periodicite: 'annuel', cible: 1, pourMpiandry: true);
    await service.create(nom: 'Vary', periodicite: 'annuel', cible: 1, pourMpiandry: false);

    expect((await service.list(pourMpiandry: true)).map((t) => t.nom), ['Vola']);
    expect((await service.list(pourMpiandry: false)).map((t) => t.nom), ['Vary']);
  });

  group('modification et suppression', () {
    test('canEdit : vrai tant qu\'aucun versement n\'existe dessus', () async {
      final t = await service.create(
        nom: 'Vola',
        periodicite: 'annuel',
        cible: 1000,
        pourMpiandry: true,
      );
      expect(await service.canEdit(t.id), isTrue);

      await addVersement(t.id);
      expect(await service.canEdit(t.id), isFalse);
    });

    test('update() modifie un type pas encore utilisé', () async {
      final t = await service.create(
        nom: 'Vola',
        unite: 'Ar',
        periodicite: 'annuel',
        cible: 1000,
        pourMpiandry: true,
      );
      final updated = await service.update(
        id: t.id,
        nom: '  Vola isan-taona ',
        unite: 'Ariary',
        periodicite: 'mensuel',
        cible: 2000,
        cibleRepetee: true,
      );
      expect(updated.nom, 'Vola isan-taona');
      expect(updated.unite, 'Ariary');
      expect(updated.periodicite, 'mensuel');
      expect(updated.cible, 2000);
      // mensuel => toujours une cible qui se répète chaque mois.
      expect(updated.cibleRepetee, isTrue);

      final row = (await (await db.database)
              .query('type_adidy', where: 'id_type_adidy = ?', whereArgs: [t.id]))
          .single;
      expect(row['is_synced'], 0);
    });

    test('update() refusé dès qu\'un versement existe dessus', () async {
      final t = await service.create(
        nom: 'Vola',
        periodicite: 'annuel',
        cible: 1000,
        pourMpiandry: true,
      );
      await addVersement(t.id);

      await expectLater(
        service.update(id: t.id, nom: 'Nouveau nom', periodicite: 'annuel', cible: 5000),
        throwsA(isA<ScanException>()),
      );
      // rien n'a changé
      final again = await service.find(t.id);
      expect(again!.nom, 'Vola');
      expect(again.cible, 1000);
    });

    test('update() : mêmes validations que create()', () async {
      final t = await service.create(
        nom: 'Vola',
        periodicite: 'annuel',
        cible: 1000,
        pourMpiandry: true,
      );
      await expectLater(
        service.update(id: t.id, nom: ' ', periodicite: 'annuel', cible: 1000),
        throwsA(isA<ScanException>()),
      );
      await expectLater(
        service.update(id: t.id, nom: 'X', periodicite: 'annuel', cible: 0),
        throwsA(isA<ScanException>()),
      );
    });

    test('deactivate() : disparaît des listes mais l\'historique reste',
        () async {
      final t = await service.create(
        nom: 'Vola',
        periodicite: 'annuel',
        cible: 1000,
        pourMpiandry: true,
      );
      await addVersement(t.id);

      await service.deactivate(t.id);

      expect(await service.list(pourMpiandry: true), isEmpty);
      final still = await service.find(t.id);
      expect(still!.actif, isFalse);
      expect(
        await (await db.database).query('adidy_versement'),
        hasLength(1),
      ); // l'historique n'a pas bougé
    });
  });

  group('type en argent', () {
    test('create() : est_argent posé et unité forcée à « Ar »', () async {
      final t = await service.create(
        nom: 'Vola',
        unite: 'kg', // ignorée : un type en argent compte en Ariary
        periodicite: 'annuel',
        cible: 1000,
        pourMpiandry: true,
        estArgent: true,
      );
      expect(t.estArgent, isTrue);
      expect(t.unite, uniteArgent);
    });

    test('par défaut, un type n\'est pas de l\'argent', () async {
      final t = await service.create(
        nom: 'Vary',
        unite: 'kg',
        periodicite: 'annuel',
        cible: 24,
        pourMpiandry: true,
      );
      expect(t.estArgent, isFalse);
      expect(t.unite, 'kg');
    });

    test('update() sans versement : est_argent change dans les deux sens',
        () async {
      final t = await service.create(
        nom: 'Vola',
        periodicite: 'annuel',
        cible: 1000,
        pourMpiandry: true,
        estArgent: true,
      );
      final off = await service.update(
        id: t.id,
        nom: 'Vola',
        unite: 'kg',
        periodicite: 'annuel',
        cible: 1000,
      );
      expect(off.estArgent, isFalse);
      expect(off.unite, 'kg');
    });

    test('markArgent() : permis même sur un type verrouillé, remis à envoyer',
        () async {
      final t = await service.create(
        nom: 'Vola',
        unite: 'ariary',
        periodicite: 'annuel',
        cible: 1000,
        pourMpiandry: true,
      );
      await addVersement(t.id);
      expect(await service.canEdit(t.id), isFalse);
      await db.markSynced('type_adidy', [
        (await (await db.database).query('type_adidy')).single['uuid'] as String,
      ]);

      final marked = await service.markArgent(t.id);

      expect(marked.estArgent, isTrue);
      expect(marked.unite, uniteArgent);
      expect(marked.cible, 1000); // la cible ne bouge pas
      expect(await db.unsynced('type_adidy'), hasLength(1));
    });
  });
}
