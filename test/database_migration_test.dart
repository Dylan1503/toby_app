import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:toby_app/database/database_helper.dart';

/// Un vrai fichier, pas `inMemoryDatabasePath` : une base `:memory:` ne
/// survit pas à `close()` (elle est détruite avec la connexion), donc la
/// réouvrir ensuite déclenche `onCreate` et non `onUpgrade` — ce qui rendrait
/// ces tests de migration incapables de tester autre chose qu'une
/// installation neuve. Voir CLAUDE.md, entrée du 2026-10-26.
String _tempDbPath() =>
    '${Directory.systemTemp.path}/toby_migration_test_'
    '${DateTime.now().microsecondsSinceEpoch}.db';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  // Reproduit le bug trouvé sur le téléphone de test le 2026-10-02 : un
  // téléphone qui avait déjà la base en v1 (avant l'identité du Toby) doit
  // recevoir les 3 nouvelles tables à l'ouverture suivante, sans réinstaller.
  test('un téléphone déjà en v1 reçoit toby_tantara/birao/dirigeant_toby à la mise à jour',
      () async {
    final path = _tempDbPath();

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

  // v3 : adidy_mpiandry/adidy_fiangonana (jamais utilisées) remplacées par
  // type_adidy/adidy_versement ; un téléphone déjà en v2 doit recevoir les
  // nouvelles tables sans réinstaller, même s'il avait déjà des lignes dans
  // les anciennes tables (recréées, aucune perte réelle puisque jamais câblées).
  test('un téléphone déjà en v2 reçoit type_adidy/adidy_versement à la mise à jour',
      () async {
    final path = _tempDbPath();

    final old = await openDatabase(
      path,
      version: 2,
      onCreate: (db, _) async {
        await db.execute('CREATE TABLE malade (id_malade INTEGER PRIMARY KEY)');
        await db.execute('''
          CREATE TABLE adidy_mpiandry (
            id_adidy INTEGER PRIMARY KEY AUTOINCREMENT,
            uuid TEXT NOT NULL UNIQUE,
            id_mpiandry INTEGER NOT NULL,
            type TEXT NOT NULL,
            periode_mois TEXT NOT NULL,
            statut INTEGER NOT NULL DEFAULT 0,
            is_synced INTEGER NOT NULL DEFAULT 0
          )''');
      },
    );
    await old.close();

    final db = DatabaseHelper(path: path);
    final database = await db.database;

    expect(await database.query('type_adidy'), isEmpty);
    expect(await database.query('adidy_versement'), isEmpty);
    expect(await database.query('entree_financiere'), isEmpty);
    // L'ancienne table a bien été remplacée (nouvelle structure, sans id_adidy).
    final cols = await database.rawQuery("PRAGMA table_info(adidy_mpiandry)");
    expect(cols, isEmpty); // la table n'existe plus du tout

    await database.close();
  });

  // v4 : adidy_versement.mois_concerne (mois couvert par le versement, pour
  // les types mensuels) ajoutée par ALTER TABLE sur une base déjà en v3.
  test('un téléphone déjà en v3 reçoit adidy_versement.mois_concerne à la mise à jour',
      () async {
    final path = _tempDbPath();

    final old = await openDatabase(
      path,
      version: 3,
      onCreate: (db, _) async {
        await db.execute('''
          CREATE TABLE type_adidy (
            id_type_adidy INTEGER PRIMARY KEY AUTOINCREMENT,
            uuid TEXT NOT NULL UNIQUE
          )''');
        await db.execute('''
          CREATE TABLE adidy_versement (
            id_versement INTEGER PRIMARY KEY AUTOINCREMENT,
            uuid TEXT NOT NULL UNIQUE,
            id_type_adidy INTEGER NOT NULL,
            montant REAL NOT NULL,
            date TEXT NOT NULL,
            is_synced INTEGER NOT NULL DEFAULT 0
          )''');
      },
    );
    await old.close();

    final db = DatabaseHelper(path: path);
    final database = await db.database;

    final cols = await database.rawQuery("PRAGMA table_info(adidy_versement)");
    expect(cols.map((c) => c['name']), contains('mois_concerne'));
    // v3 → v5 en un bond : les deux ALTER (mois_concerne et cible_repetee)
    // doivent s'appliquer sans se marcher dessus.
    final typeCols = await database.rawQuery("PRAGMA table_info(type_adidy)");
    expect(typeCols.map((c) => c['name']), contains('cible_repetee'));

    await database.close();
  });

  // v5 : type_adidy.cible_repetee (un type mensuel peut viser une cible qui
  // se répète chaque mois, ex. 1 akoho/mois, plutôt qu'une somme annuelle
  // cumulée) ajoutée par ALTER TABLE sur une base déjà en v4.
  test('un téléphone déjà en v4 reçoit type_adidy.cible_repetee à la mise à jour',
      () async {
    final path = _tempDbPath();

    final old = await openDatabase(
      path,
      version: 4,
      onCreate: (db, _) async {
        await db.execute('''
          CREATE TABLE type_adidy (
            id_type_adidy INTEGER PRIMARY KEY AUTOINCREMENT,
            uuid TEXT NOT NULL UNIQUE
          )''');
        await db.execute('''
          CREATE TABLE adidy_versement (
            id_versement INTEGER PRIMARY KEY AUTOINCREMENT,
            uuid TEXT NOT NULL UNIQUE,
            id_type_adidy INTEGER NOT NULL,
            montant REAL NOT NULL,
            date TEXT NOT NULL,
            mois_concerne TEXT,
            is_synced INTEGER NOT NULL DEFAULT 0
          )''');
      },
    );
    await old.close();

    final db = DatabaseHelper(path: path);
    final database = await db.database;

    final cols = await database.rawQuery("PRAGMA table_info(type_adidy)");
    expect(cols.map((c) => c['name']), contains('cible_repetee'));

    await database.close();
  });

  // v7 : Financement simplifié — plus de type_entree (table supprimée),
  // entree_financiere recréée avec nom/motif à la place de id_type_entree,
  // financement_config (nouvelle, une fiche par Toby) remplace les types
  // liés à un malade par deux montants fixes et facultatifs.
  test('un téléphone déjà en v5 reçoit le Financement à la mise à jour',
      () async {
    final path = _tempDbPath();

    final old = await openDatabase(
      path,
      version: 5,
      onCreate: (db, _) async {
        await db.execute('''
          CREATE TABLE malade (
            id_malade INTEGER PRIMARY KEY AUTOINCREMENT,
            uuid TEXT NOT NULL UNIQUE
          )''');
        // Un vrai téléphone en v5 a toujours type_adidy (créée en v3) : la
        // migration v8 y ajoute est_argent par ALTER TABLE.
        await db.execute('''
          CREATE TABLE type_adidy (
            id_type_adidy INTEGER PRIMARY KEY AUTOINCREMENT,
            uuid TEXT NOT NULL UNIQUE
          )''');
        await db.execute('''
          CREATE TABLE entree_financiere (
            id_entree INTEGER PRIMARY KEY AUTOINCREMENT,
            uuid TEXT NOT NULL UNIQUE,
            montant REAL NOT NULL,
            date TEXT NOT NULL,
            source TEXT,
            id_versement INTEGER,
            is_synced INTEGER NOT NULL DEFAULT 0
          )''');
      },
    );
    await old.close();

    final db = DatabaseHelper(path: path);
    final database = await db.database;

    final typeCols =
        (await database.rawQuery("PRAGMA table_info(type_entree)")).toList();
    expect(typeCols, isEmpty); // la table n'existe plus du tout

    final entreeCols =
        (await database.rawQuery("PRAGMA table_info(entree_financiere)"))
            .map((c) => c['name']);
    expect(entreeCols, containsAll(['id_malade', 'mois_concerne', 'nom', 'motif']));
    // id_versement existe de nouveau, mais c'est celui de la v8 (recréé
    // avec la table) : l'ancienne structure v5 (source...) a disparu.
    expect(entreeCols, isNot(contains('source')));
    expect(entreeCols, isNot(contains('id_type_entree')));

    final configCols =
        (await database.rawQuery("PRAGMA table_info(financement_config)"))
            .map((c) => c['name']);
    expect(
      configCols,
      containsAll(['montant_loyer_mensuel', 'montant_droit_admission']),
    );

    await database.close();
  });

  // Reproduit un bug réel trouvé sur le téléphone de test le 2026-10-07 :
  // un téléphone réellement passé par v6 a, contrairement au cas v5 ci-dessus,
  // une vraie table entree_financiere avec `id_type_entree INTEGER NOT NULL
  // REFERENCES type_entree(...)`. PRAGMA foreign_keys = ON (activé par
  // DatabaseHelper) refusait alors `DROP TABLE type_entree` tant que la
  // table enfant (entree_financiere) n'était pas supprimée en premier.
  test('un téléphone déjà en v6 (avec la contrainte FK réelle) migre sans erreur',
      () async {
    final path = _tempDbPath();

    final old = await openDatabase(
      path,
      version: 6,
      onCreate: (db, _) async {
        await db.execute('''
          CREATE TABLE malade (
            id_malade INTEGER PRIMARY KEY AUTOINCREMENT,
            uuid TEXT NOT NULL UNIQUE
          )''');
        // Toujours présente sur un vrai téléphone en v6 (voir le cas v5).
        await db.execute('''
          CREATE TABLE type_adidy (
            id_type_adidy INTEGER PRIMARY KEY AUTOINCREMENT,
            uuid TEXT NOT NULL UNIQUE
          )''');
        await db.execute('''
          CREATE TABLE type_entree (
            id_type_entree INTEGER PRIMARY KEY AUTOINCREMENT,
            uuid TEXT NOT NULL UNIQUE,
            nom TEXT NOT NULL,
            montant REAL,
            lien TEXT NOT NULL,
            actif INTEGER NOT NULL DEFAULT 1,
            is_synced INTEGER NOT NULL DEFAULT 0
          )''');
        await db.execute('''
          CREATE TABLE entree_financiere (
            id_entree INTEGER PRIMARY KEY AUTOINCREMENT,
            uuid TEXT NOT NULL UNIQUE,
            id_type_entree INTEGER NOT NULL REFERENCES type_entree(id_type_entree),
            id_malade INTEGER REFERENCES malade(id_malade),
            mois_concerne TEXT,
            montant REAL NOT NULL,
            date TEXT NOT NULL,
            source TEXT,
            is_synced INTEGER NOT NULL DEFAULT 0
          )''');
      },
    );
    await old.close();

    final db = DatabaseHelper(path: path);
    final database = await db.database; // ne doit pas lever d'exception

    expect(
      (await database.rawQuery("PRAGMA table_info(type_entree)")).toList(),
      isEmpty,
    );
    final entreeCols =
        (await database.rawQuery("PRAGMA table_info(entree_financiere)"))
            .map((c) => c['name']);
    expect(entreeCols, isNot(contains('id_type_entree')));

    await database.close();
  });

  // v8 : adidy en argent. Un téléphone en v7 garde ses rentrées et ses
  // types ; type_adidy reçoit est_argent (0 : aucun type existant ne devient
  // argent tout seul), entree_financiere reçoit id_versement + son index
  // UNIQUE (une seule rentrée par versement).
  test('un téléphone déjà en v7 reçoit est_argent et id_versement sans rien perdre',
      () async {
    final path = _tempDbPath();

    final old = await openDatabase(
      path,
      version: 7,
      onCreate: (db, _) async {
        await db.execute('''
          CREATE TABLE type_adidy (
            id_type_adidy INTEGER PRIMARY KEY AUTOINCREMENT,
            uuid TEXT NOT NULL UNIQUE,
            nom TEXT NOT NULL
          )''');
        await db.execute('''
          CREATE TABLE adidy_versement (
            id_versement INTEGER PRIMARY KEY AUTOINCREMENT,
            uuid TEXT NOT NULL UNIQUE,
            id_type_adidy INTEGER NOT NULL,
            montant REAL NOT NULL,
            date TEXT NOT NULL,
            is_synced INTEGER NOT NULL DEFAULT 0
          )''');
        await db.execute('''
          CREATE TABLE entree_financiere (
            id_entree INTEGER PRIMARY KEY AUTOINCREMENT,
            uuid TEXT NOT NULL UNIQUE,
            id_malade INTEGER,
            mois_concerne TEXT,
            nom TEXT,
            motif TEXT,
            montant REAL NOT NULL,
            date TEXT NOT NULL,
            is_synced INTEGER NOT NULL DEFAULT 0
          )''');
        await db.insert('type_adidy', {'uuid': 't1', 'nom': 'Vola'});
        await db.insert('entree_financiere', {
          'uuid': 'e1',
          'montant': 5000,
          'date': '2026-10-01',
          'is_synced': 1,
        });
      },
    );
    await old.close();

    final db = DatabaseHelper(path: path);
    final database = await db.database;

    final type = (await database.query('type_adidy')).single;
    expect(type['est_argent'], 0);

    final entree = (await database.query('entree_financiere')).single;
    expect(entree['montant'], 5000); // rien de perdu
    expect(entree['id_versement'], isNull);

    final indexes =
        await database.rawQuery("PRAGMA index_list(entree_financiere)");
    final versementIndex = indexes.singleWhere(
        (i) => i['name'] == 'idx_entree_financiere_versement');
    expect(versementIndex['unique'], 1);

    await database.close();
  });

  test('une installation neuve a est_argent et id_versement', () async {
    final db = DatabaseHelper(path: inMemoryDatabasePath);
    final database = await db.database;

    final typeCols = (await database.rawQuery("PRAGMA table_info(type_adidy)"))
        .map((c) => c['name']);
    expect(typeCols, contains('est_argent'));
    final entreeCols =
        (await database.rawQuery("PRAGMA table_info(entree_financiere)"))
            .map((c) => c['name']);
    expect(entreeCols, contains('id_versement'));

    await database.close();
  });

  // v9 : toby_photo. Un téléphone en v8 n'a pas cette table ; elle doit
  // apparaître, vide, sans toucher au reste.
  test('un téléphone déjà en v8 reçoit toby_photo à la mise à jour', () async {
    final path = _tempDbPath();

    final old = await openDatabase(
      path,
      version: 8,
      onCreate: (db, _) async {
        await db.execute('''
          CREATE TABLE malade (
            id_malade INTEGER PRIMARY KEY AUTOINCREMENT,
            uuid TEXT NOT NULL UNIQUE
          )''');
      },
    );
    await old.close();

    final db = DatabaseHelper(path: path);
    final database = await db.database;

    final cols = (await database.rawQuery("PRAGMA table_info(toby_photo)"))
        .map((c) => c['name']);
    expect(cols, containsAll(['uuid', 'chemin_local', 'is_synced']));
    expect(await database.query('toby_photo'), isEmpty);

    await database.close();
  });

  test('une installation neuve a toby_photo', () async {
    final db = DatabaseHelper(path: inMemoryDatabasePath);
    final database = await db.database;

    final cols = (await database.rawQuery("PRAGMA table_info(toby_photo)"))
        .map((c) => c['name']);
    expect(cols, containsAll(['uuid', 'chemin_local', 'is_synced']));

    await database.close();
  });
}
