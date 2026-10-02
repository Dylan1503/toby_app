import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../utils/uuid.dart';

/// Tables locales synchronisables (portent `uuid` + `is_synced`).
const syncTables = <String>[
  'malade',
  'formation',
  'presence_mpiandry',
  'presence_formation',
  'bien_permanent',
  'bien_non_permanent',
  'adidy_mpiandry',
  'adidy_fiangonana',
  'depense',
  'entree_financiere',
  'toby_tantara',
  'birao',
  'dirigeant_toby',
];

/// Postes fixes du Birao, dans l'ordre d'affichage (une ligne par poste,
/// pré-remplie vide à la création de la base).
const biraoPostes = <String>[
  'filoha',
  'filoha_mpanampy',
  'sekreterin_fivoriana',
  'sekreterin_vola',
  'mpitahiry_vola',
  'mpanolotsaina_1',
  'mpanolotsaina_2',
];

class DatabaseHelper {
  /// [path] : chemin de la base ; `inMemoryDatabasePath` dans les tests.
  DatabaseHelper({this.path});
  static final DatabaseHelper instance = DatabaseHelper();

  static const _dbName = 'toby.db';
  // v2 : ajout de l'identité du Toby (toby_tantara, birao, dirigeant_toby).
  // Toute nouvelle table doit être créée à la fois dans _onCreate (nouvelle
  // installation) et dans _onUpgrade (téléphone qui avait déjà la base) :
  // _onCreate seul ne s'exécute jamais sur une base existante.
  static const _dbVersion = 2;

  final String? path;
  Database? _db;

  Future<Database> get database async => _db ??= await _open();

  Future<Database> _open() async {
    final dbPath = path ?? p.join(await getDatabasesPath(), _dbName);
    return openDatabase(
      dbPath,
      version: _dbVersion,
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      final batch = db.batch();
      _createTobyIdentityTables(batch);
      await batch.commit(noResult: true);
    }
  }

  Future<void> _onCreate(Database db, int version) async {
    final batch = db.batch();

    // --- Catégorie 1 : téléchargées, lecture seule ---
    batch.execute('''
      CREATE TABLE mpiandry (
        id_mpiandry INTEGER PRIMARY KEY,
        numero_mpiandry INTEGER,
        foibe TEXT,
        num_carte TEXT,
        code_sinoda TEXT,
        num_sinoda INTEGER,
        nom_fiangonana TEXT,
        nom TEXT,
        prenom TEXT,
        date_naissance TEXT,
        lieu_naissance TEXT,
        pere TEXT,
        mere TEXT,
        adresse TEXT,
        telephone TEXT,
        email TEXT,
        facebook TEXT,
        etude TEXT,
        profession TEXT,
        fiangonana_niaviana TEXT,
        fiangonana_ivavahana TEXT,
        date_mpandray TEXT,
        date_mpandray2 TEXT,
        date_mpiandry TEXT,
        lieu_mpiandry TEXT,
        date_mpiandry2 TEXT,
        lieu_mpiandry2 TEXT,
        andraikitra_fiangonana TEXT,
        andraikitra_safif TEXT,
        date_mpitoriteny TEXT,
        date_katekista TEXT,
        fanomezam_pahasoavana TEXT,
        verrouiller INTEGER,
        updated_at TEXT
      )''');
    batch.execute('CREATE INDEX idx_mpiandry_num_carte ON mpiandry(num_carte)');
    batch.execute(
        'CREATE INDEX idx_mpiandry_num_sinoda ON mpiandry(num_sinoda)');

    batch.execute('''
      CREATE TABLE fiangonana (
        id_fiangonana INTEGER PRIMARY KEY,
        num_sinoda INTEGER NOT NULL,
        nom TEXT NOT NULL,
        nom_fiangonana TEXT,
        mpitandrina TEXT,
        contact_mpitandrina TEXT,
        faritra TEXT,
        updated_at TEXT
      )''');
    batch.execute(
        'CREATE INDEX idx_fiangonana_num_sinoda ON fiangonana(num_sinoda)');

    // --- Catégorie 2 : locales (uuid = clé d'idempotence pour la synchro) ---
    batch.execute('''
      CREATE TABLE malade (
        id_malade INTEGER PRIMARY KEY AUTOINCREMENT,
        uuid TEXT NOT NULL UNIQUE,
        nom TEXT NOT NULL,
        age INTEGER,
        adresse TEXT,
        sexe TEXT,
        situation_familiale TEXT,
        nombre_enfants INTEGER,
        profession TEXT,
        nom_fiangonana TEXT,
        mpandray INTEGER NOT NULL DEFAULT 0,
        efa_nanaovana_asa INTEGER NOT NULL DEFAULT 0,
        dinika_fandraisana TEXT,
        date_entree TEXT NOT NULL,
        date_sortie TEXT,
        is_synced INTEGER NOT NULL DEFAULT 0
      )''');

    batch.execute('''
      CREATE TABLE formation (
        id_formation INTEGER PRIMARY KEY AUTOINCREMENT,
        uuid TEXT NOT NULL UNIQUE,
        titre TEXT NOT NULL,
        date_debut TEXT NOT NULL,
        date_fin TEXT NOT NULL,
        is_synced INTEGER NOT NULL DEFAULT 0
      )''');

    batch.execute('''
      CREATE TABLE presence_mpiandry (
        id_presence INTEGER PRIMARY KEY AUTOINCREMENT,
        uuid TEXT NOT NULL UNIQUE,
        id_mpiandry INTEGER NOT NULL REFERENCES mpiandry(id_mpiandry),
        date_entree TEXT NOT NULL,
        date_sortie TEXT,
        is_synced INTEGER NOT NULL DEFAULT 0
      )''');

    batch.execute('''
      CREATE TABLE presence_formation (
        id_presence INTEGER PRIMARY KEY AUTOINCREMENT,
        uuid TEXT NOT NULL UNIQUE,
        id_mpiandry INTEGER NOT NULL REFERENCES mpiandry(id_mpiandry),
        id_formation INTEGER NOT NULL REFERENCES formation(id_formation),
        date TEXT NOT NULL,
        is_synced INTEGER NOT NULL DEFAULT 0,
        UNIQUE (id_mpiandry, id_formation, date)
      )''');

    batch.execute('''
      CREATE TABLE bien_permanent (
        id_bien INTEGER PRIMARY KEY AUTOINCREMENT,
        uuid TEXT NOT NULL UNIQUE,
        nom TEXT NOT NULL,
        description TEXT,
        date_acquisition TEXT,
        is_synced INTEGER NOT NULL DEFAULT 0
      )''');

    batch.execute('''
      CREATE TABLE bien_non_permanent (
        id_bien INTEGER PRIMARY KEY AUTOINCREMENT,
        uuid TEXT NOT NULL UNIQUE,
        nom TEXT NOT NULL,
        description TEXT,
        nom_donateur TEXT,
        date_entree TEXT NOT NULL,
        date_sortie TEXT,
        is_synced INTEGER NOT NULL DEFAULT 0
      )''');

    batch.execute('''
      CREATE TABLE adidy_mpiandry (
        id_adidy INTEGER PRIMARY KEY AUTOINCREMENT,
        uuid TEXT NOT NULL UNIQUE,
        id_mpiandry INTEGER NOT NULL REFERENCES mpiandry(id_mpiandry),
        type TEXT NOT NULL CHECK (type IN ('riz', 'argent')),
        periode_mois TEXT NOT NULL,
        statut INTEGER NOT NULL DEFAULT 0,
        is_synced INTEGER NOT NULL DEFAULT 0,
        UNIQUE (id_mpiandry, periode_mois)
      )''');

    batch.execute('''
      CREATE TABLE adidy_fiangonana (
        id_adidy INTEGER PRIMARY KEY AUTOINCREMENT,
        uuid TEXT NOT NULL UNIQUE,
        id_fiangonana INTEGER NOT NULL REFERENCES fiangonana(id_fiangonana),
        type TEXT NOT NULL CHECK (type IN ('riz', 'argent')),
        periode_annee TEXT NOT NULL,
        statut INTEGER NOT NULL DEFAULT 0,
        is_synced INTEGER NOT NULL DEFAULT 0,
        UNIQUE (id_fiangonana, periode_annee)
      )''');

    batch.execute('''
      CREATE TABLE depense (
        id_depense INTEGER PRIMARY KEY AUTOINCREMENT,
        uuid TEXT NOT NULL UNIQUE,
        montant REAL NOT NULL,
        motif TEXT,
        date TEXT NOT NULL,
        is_synced INTEGER NOT NULL DEFAULT 0
      )''');

    // Un adidy ne peut être lié qu'à l'un des deux (jamais les deux).
    batch.execute('''
      CREATE TABLE entree_financiere (
        id_entree INTEGER PRIMARY KEY AUTOINCREMENT,
        uuid TEXT NOT NULL UNIQUE,
        montant REAL NOT NULL,
        date TEXT NOT NULL,
        source TEXT,
        id_adidy_mpiandry INTEGER REFERENCES adidy_mpiandry(id_adidy),
        id_adidy_fiangonana INTEGER REFERENCES adidy_fiangonana(id_adidy),
        is_synced INTEGER NOT NULL DEFAULT 0,
        CHECK (id_adidy_mpiandry IS NULL OR id_adidy_fiangonana IS NULL)
      )''');

    // --- Catégorie 3 : identité du Toby (histoire, bureau, dirigeants) ---
    _createTobyIdentityTables(batch);

    batch.execute('''
      CREATE TABLE synchronisation (
        id_sync INTEGER PRIMARY KEY AUTOINCREMENT,
        date_creation_locale TEXT NOT NULL,
        date_envoi_serveur TEXT,
        statut TEXT NOT NULL DEFAULT 'EnAttente'
          CHECK (statut IN ('EnAttente', 'Envoye', 'Echec')),
        nombre_tentatives INTEGER NOT NULL DEFAULT 0
      )''');

    await batch.commit(noResult: true);
  }

  /// Tables d'identité du Toby, ajoutées en v2. Appelée depuis `_onCreate`
  /// (nouvelle installation) et `_onUpgrade` (téléphone déjà en v1).
  void _createTobyIdentityTables(Batch batch) {
    batch.execute('''
      CREATE TABLE toby_tantara (
        id_tantara INTEGER PRIMARY KEY AUTOINCREMENT,
        uuid TEXT NOT NULL UNIQUE,
        niorenana TEXT,
        anarana TEXT,
        tenin_andriamanitra TEXT,
        isan_keritaona TEXT,
        mampiavaka TEXT,
        is_synced INTEGER NOT NULL DEFAULT 0
      )''');

    batch.execute('''
      CREATE TABLE birao (
        id_birao INTEGER PRIMARY KEY AUTOINCREMENT,
        uuid TEXT NOT NULL UNIQUE,
        poste TEXT NOT NULL UNIQUE,
        anarana TEXT,
        fitandremana TEXT,
        contact TEXT,
        mpitandrina INTEGER NOT NULL DEFAULT 0,
        mpiandry INTEGER NOT NULL DEFAULT 0,
        is_synced INTEGER NOT NULL DEFAULT 0
      )''');
    // Les 7 postes sont fixes : une ligne vide par poste dès la création de la
    // base, pour ne jamais avoir à créer/supprimer une ligne de Birao.
    // is_synced=1 : une ligne encore vide n'a rien à envoyer ; `update()` la
    // remet à 0 dès qu'un gérant la renseigne.
    for (final poste in biraoPostes) {
      batch.insert('birao', {
        'uuid': newUuid(),
        'poste': poste,
        'mpitandrina': 0,
        'mpiandry': 0,
        'is_synced': 1,
      });
    }

    batch.execute('''
      CREATE TABLE dirigeant_toby (
        id_dirigeant INTEGER PRIMARY KEY AUTOINCREMENT,
        uuid TEXT NOT NULL UNIQUE,
        anarana TEXT NOT NULL,
        fitandremana TEXT,
        contact TEXT,
        mpitandrina INTEGER NOT NULL DEFAULT 0,
        mpiandry INTEGER NOT NULL DEFAULT 0,
        date_debut TEXT NOT NULL,
        date_fin TEXT,
        is_synced INTEGER NOT NULL DEFAULT 0
      )''');
  }

  // ---------- Données de référence (téléchargées) ----------

  /// Insère ou met à jour une page de mpiandry (une transaction par page).
  Future<void> upsertMpiandry(List<Map<String, Object?>> rows) =>
      _upsert('mpiandry', 'id_mpiandry', rows);

  Future<void> upsertFiangonana(List<Map<String, Object?>> rows) =>
      _upsert('fiangonana', 'id_fiangonana', rows);

  /// INSERT OR IGNORE puis UPDATE, et non REPLACE : REPLACE supprime puis
  /// réinsère la ligne (vérifié : sans erreur avec les FK actuelles), ce qui
  /// supprimerait en cascade les présences/adidy si un `ON DELETE CASCADE`
  /// était ajouté un jour. Rejouer une page reste sans danger.
  Future<void> _upsert(
    String table,
    String pk,
    List<Map<String, Object?>> rows,
  ) async {
    final db = await database;
    await db.transaction((txn) async {
      final batch = txn.batch();
      for (final r in rows) {
        batch.insert(table, r, conflictAlgorithm: ConflictAlgorithm.ignore);
        batch.update(table, r, where: '$pk = ?', whereArgs: [r[pk]]);
      }
      await batch.commit(noResult: true);
    });
  }

  Future<int> count(String table) async {
    final db = await database;
    return Sqflite.firstIntValue(
            await db.rawQuery('SELECT COUNT(*) FROM $table')) ??
        0;
  }

  /// Recherche un mpiandry par `num_carte` (colonne indexée ; aucun doublon
  /// constaté sur les 34 070 mpiandry verrouillés au 2026-09-26).
  Future<Map<String, Object?>?> findMpiandryByNumCarte(String numCarte) async {
    final db = await database;
    final res = await db.query(
      'mpiandry',
      where: 'num_carte = ?',
      whereArgs: [numCarte],
      limit: 1,
    );
    return res.isEmpty ? null : res.first;
  }

  // ---------- Écriture locale générique ----------

  /// Insère dans une table synchronisable : fixe `uuid` et `is_synced = 0`.
  Future<int> insertLocal(String table, Map<String, Object?> values) async {
    assert(syncTables.contains(table));
    final db = await database;
    return db.insert(table, {
      ...values,
      'uuid': newUuid(),
      'is_synced': 0,
    });
  }

  // ---------- Synchronisation ----------

  Future<List<Map<String, Object?>>> unsynced(String table) async {
    assert(syncTables.contains(table));
    final db = await database;
    return db.query(table, where: 'is_synced = 0');
  }

  Future<void> markSynced(String table, List<String> uuids) async {
    assert(syncTables.contains(table));
    if (uuids.isEmpty) return;
    final db = await database;
    final marks = List.filled(uuids.length, '?').join(',');
    await db.update(
      table,
      {'is_synced': 1},
      where: 'uuid IN ($marks)',
      whereArgs: uuids,
    );
  }

  /// Toute modification d'une ligne déjà envoyée doit la remettre à envoyer
  /// (ex. `date_sortie` posée après une première synchro).
  Future<void> markDirty(String table, String uuid) async {
    assert(syncTables.contains(table));
    final db = await database;
    await db.update(table, {'is_synced': 0},
        where: 'uuid = ?', whereArgs: [uuid]);
  }
}
