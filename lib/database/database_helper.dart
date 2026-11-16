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
  'type_adidy',
  'adidy_versement',
  'depense',
  'entree_financiere',
  'financement_config',
  'toby_tantara',
  'birao',
  'dirigeant_toby',
  'toby_photo',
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
  // v3 : adidy_mpiandry/adidy_fiangonana (jamais câblés à un écran) remplacés
  // par type_adidy + adidy_versement ; entree_financiere pointe maintenant
  // sur adidy_versement (recréée, elle aussi jamais câblée jusqu'ici).
  // v4 : adidy_versement.mois_concerne (le mois qu'un versement couvre,
  // distinct de `date` qui reste la date réelle du paiement — un versement
  // de mars peut couvrir l'adidy de janvier), pour les types mensuels.
  // v5 : type_adidy.cible_repetee — un type mensuel peut viser une cible
  // cumulée sur l'année (ex. 24 kg de vary, payés en plusieurs fois) OU une
  // cible qui se répète identique chaque mois (ex. 1 akoho/mois : le mois de
  // janvier ne « complète » pas celui de février, chacun est vérifié seul).
  // v6 : Financement — type_entree (catégories de rentrées d'argent, libres
  // par Toby) ; entree_financiere (jamais câblée jusqu'ici) recréée avec un
  // vrai lien : « malade_mensuel » (loyer, suivi mois par mois pendant le
  // séjour), « malade_ponctuel » (droits d'admission, une fois) ou « libre »
  // (dons, cotisations — pas lié à un malade). L'ancien id_versement
  // (lien automatique avec l'Adidy, jamais utilisé) est abandonné : le
  // gérant choisit lui-même le motif « Adidy » s'il y a lieu.
  // v7 : Financement simplifié après retour utilisateur sur le téléphone de
  // test — le système de « karazany » (créer un type avant de pouvoir
  // enregistrer quoi que ce soit) jugé trop lourd pour un simple don.
  // type_entree supprimée. entree_financiere perd id_type_entree, gagne
  // nom + motif (une rentrée libre s'enregistre directement, comme une
  // dépense). financement_config (nouvelle, une fiche par Toby, même
  // principe que toby_tantara) remplace les types liés à un malade par deux
  // montants facultatifs et fixes : loyer mensuel et droit d'admission —
  // un Toby qui ne remplit ni l'un ni l'autre n'a simplement rien à suivre.
  // v8 : les adidy en argent alimentent le Financement. type_adidy.est_argent
  // marque un type payé en Ariary ; chacun de ses versements crée, dans la
  // même transaction, sa rentrée dans entree_financiere
  // (entree_financiere.id_versement, UNIQUE : une seule rentrée par
  // versement, jamais comptée deux fois). Le solde ne somme toujours que
  // entree_financiere, jamais adidy_versement.
  // v9 : toby_photo — photos du Toby, prises ou choisies sur le téléphone.
  // Contrairement à toutes les autres tables synchronisables, une ligne n'est
  // jamais marquée `is_synced = 1` et conservée : une fois son envoi réussi,
  // elle est supprimée entièrement (fichier local compris) — la galerie
  // complète vit sur le serveur/le site, pas sur le téléphone. `is_synced`
  // reste présent (toujours à 0) uniquement pour réutiliser `insertLocal` /
  // `unsynced`, les mêmes méthodes génériques que pour les autres tables.
  // Toute nouvelle table doit être créée à la fois dans _onCreate (nouvelle
  // installation) et dans _onUpgrade (téléphone qui avait déjà la base) :
  // _onCreate seul ne s'exécute jamais sur une base existante.
  static const _dbVersion = 9;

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
    final batch = db.batch();
    if (oldVersion < 2) {
      _createTobyIdentityTables(batch);
    }
    if (oldVersion < 3) {
      // adidy_mpiandry/adidy_fiangonana n'ont jamais été câblées à un écran :
      // rien à conserver, on peut les supprimer.
      batch.execute('DROP TABLE IF EXISTS adidy_mpiandry');
      batch.execute('DROP TABLE IF EXISTS adidy_fiangonana');
      _createAdidyTables(batch);
    }
    // oldVersion < 3 : adidy_versement vient d'être (re)créée ci-dessus par
    // _createAdidyTables, qui inclut déjà mois_concerne — ALTER ferait doublon.
    if (oldVersion >= 3 && oldVersion < 4) {
      batch.execute('ALTER TABLE adidy_versement ADD COLUMN mois_concerne TEXT');
    }
    // Même raisonnement : oldVersion < 3 recrée déjà type_adidy avec la
    // colonne via _createAdidyTables ci-dessus.
    if (oldVersion >= 3 && oldVersion < 5) {
      batch.execute(
          'ALTER TABLE type_adidy ADD COLUMN cible_repetee INTEGER NOT NULL DEFAULT 0');
    }
    // v7 remplace entièrement le Financement v6 (jamais câblé à un écran
    // jusqu'à v6, et les quelques lignes de test sur le téléphone ont déjà
    // été nettoyées côté serveur) : on peut toujours tout recréer, quelle
    // que soit la version de départ. entree_financiere (la table enfant,
    // avec REFERENCES type_entree) doit être supprimée avant type_entree
    // (la table parente) : PRAGMA foreign_keys = ON refuse sinon de
    // supprimer une table encore référencée par une contrainte existante.
    if (oldVersion < 7) {
      batch.execute('DROP TABLE IF EXISTS entree_financiere');
      batch.execute('DROP TABLE IF EXISTS type_entree');
      batch.execute('DROP TABLE IF EXISTS financement_config');
      _createFinancementTables(batch);
    }
    // oldVersion < 3 : type_adidy vient d'être créée par _createAdidyTables,
    // qui inclut déjà est_argent — ALTER ferait doublon.
    if (oldVersion >= 3 && oldVersion < 8) {
      batch.execute(
          'ALTER TABLE type_adidy ADD COLUMN est_argent INTEGER NOT NULL DEFAULT 0');
    }
    // oldVersion < 7 : entree_financiere vient d'être recréée par
    // _createFinancementTables, avec id_versement et son index. SQLite
    // n'accepte pas UNIQUE dans un ADD COLUMN : l'unicité passe par l'index.
    if (oldVersion >= 7 && oldVersion < 8) {
      batch.execute('ALTER TABLE entree_financiere '
          'ADD COLUMN id_versement INTEGER REFERENCES adidy_versement(id_versement)');
      batch.execute(_entreeVersementIndex);
    }
    if (oldVersion < 9) {
      _createTobyPhotoTable(batch);
    }
    await batch.commit(noResult: true);
  }

  /// Une seule rentrée par versement d'adidy (plusieurs NULL restent permis :
  /// loyers, droits d'admission et rentrées libres n'ont pas de versement).
  static const _entreeVersementIndex = 'CREATE UNIQUE INDEX '
      'idx_entree_financiere_versement ON entree_financiere(id_versement)';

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

    // --- Catégorie 2bis : adidy (type configuré par Toby + versements) ---
    _createAdidyTables(batch);

    batch.execute('''
      CREATE TABLE depense (
        id_depense INTEGER PRIMARY KEY AUTOINCREMENT,
        uuid TEXT NOT NULL UNIQUE,
        montant REAL NOT NULL,
        motif TEXT,
        date TEXT NOT NULL,
        is_synced INTEGER NOT NULL DEFAULT 0
      )''');

    _createFinancementTables(batch);

    // --- Catégorie 3 : identité du Toby (histoire, bureau, dirigeants) ---
    _createTobyIdentityTables(batch);
    _createTobyPhotoTable(batch);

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

  /// Photos du Toby, ajoutées en v9 — voir la remarque sur `_dbVersion` :
  /// une ligne ne reste que le temps d'être envoyée, jamais conservée
  /// ensuite.
  void _createTobyPhotoTable(Batch batch) {
    batch.execute('''
      CREATE TABLE toby_photo (
        id_photo INTEGER PRIMARY KEY AUTOINCREMENT,
        uuid TEXT NOT NULL UNIQUE,
        chemin_local TEXT NOT NULL,
        is_synced INTEGER NOT NULL DEFAULT 0
      )''');
  }

  /// Adidy en v3 : un type configuré librement par Toby (nom, unité,
  /// périodicité purement informative, cible annuelle tapée à la main, pour
  /// Mpiandry ou Fiangonana) + des versements qui s'additionnent vers cette
  /// cible, à n'importe quel rythme.
  void _createAdidyTables(Batch batch) {
    batch.execute('''
      CREATE TABLE type_adidy (
        id_type_adidy INTEGER PRIMARY KEY AUTOINCREMENT,
        uuid TEXT NOT NULL UNIQUE,
        nom TEXT NOT NULL,
        unite TEXT,
        periodicite TEXT NOT NULL
          CHECK (periodicite IN ('journalier', 'mensuel', 'annuel')),
        cible REAL NOT NULL,
        cible_repetee INTEGER NOT NULL DEFAULT 0,
        est_argent INTEGER NOT NULL DEFAULT 0,
        pour TEXT NOT NULL CHECK (pour IN ('mpiandry', 'fiangonana')),
        actif INTEGER NOT NULL DEFAULT 1,
        is_synced INTEGER NOT NULL DEFAULT 0
      )''');

    // Un versement ne peut être lié qu'à l'un des deux (jamais les deux).
    batch.execute('''
      CREATE TABLE adidy_versement (
        id_versement INTEGER PRIMARY KEY AUTOINCREMENT,
        uuid TEXT NOT NULL UNIQUE,
        id_type_adidy INTEGER NOT NULL REFERENCES type_adidy(id_type_adidy),
        id_mpiandry INTEGER REFERENCES mpiandry(id_mpiandry),
        id_fiangonana INTEGER REFERENCES fiangonana(id_fiangonana),
        montant REAL NOT NULL,
        date TEXT NOT NULL,
        mois_concerne TEXT,
        is_synced INTEGER NOT NULL DEFAULT 0,
        CHECK (id_mpiandry IS NULL OR id_fiangonana IS NULL)
      )''');
  }

  /// Financement en v7 : chaque ligne de `entree_financiere` est l'un de
  /// trois cas, distingués par ses colonnes plutôt que par un type à
  /// configurer au préalable :
  /// - loyer (id_malade + mois_concerne renseignés) : un mois du séjour.
  /// - droit d'admission (id_malade seul) : payé une fois.
  /// - rentrée libre (id_malade NULL) : don, cotisation... avec nom (qui) et
  ///   motif (pourquoi), tous deux facultatifs.
  /// - adidy en argent (v8, id_versement renseigné) : créée automatiquement
  ///   avec son versement ; le type et le payeur se lisent par jointure.
  /// `financement_config` est la fiche unique par Toby (comme toby_tantara)
  /// qui fixe si ce Toby fait payer un loyer et/ou un droit d'admission, et
  /// combien — les deux facultatifs, pour les Toby qui ne font payer personne.
  void _createFinancementTables(Batch batch) {
    batch.execute('''
      CREATE TABLE financement_config (
        id_config INTEGER PRIMARY KEY AUTOINCREMENT,
        uuid TEXT NOT NULL UNIQUE,
        montant_loyer_mensuel REAL,
        montant_droit_admission REAL,
        is_synced INTEGER NOT NULL DEFAULT 0
      )''');

    batch.execute('''
      CREATE TABLE entree_financiere (
        id_entree INTEGER PRIMARY KEY AUTOINCREMENT,
        uuid TEXT NOT NULL UNIQUE,
        id_malade INTEGER REFERENCES malade(id_malade),
        id_versement INTEGER REFERENCES adidy_versement(id_versement),
        mois_concerne TEXT,
        nom TEXT,
        motif TEXT,
        montant REAL NOT NULL,
        date TEXT NOT NULL,
        is_synced INTEGER NOT NULL DEFAULT 0
      )''');
    batch.execute(_entreeVersementIndex);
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

  /// Recherche une Fiangonana par nom, dans le Sinoda du Toby (une Fiangonana
  /// d'un autre Sinoda n'a rien à faire dans l'adidy de ce Toby).
  Future<List<Map<String, Object?>>> searchFiangonana(
    String query, {
    required int numSinoda,
  }) async {
    final db = await database;
    final like = '%${query.trim()}%';
    return db.query(
      'fiangonana',
      where: 'num_sinoda = ? AND (nom LIKE ? OR nom_fiangonana LIKE ?)',
      whereArgs: [numSinoda, like, like],
      orderBy: 'COALESCE(nom_fiangonana, nom)',
      limit: 50,
    );
  }

  // ---------- Écriture locale générique ----------

  /// Insère dans une table synchronisable : fixe `uuid` et `is_synced = 0`.
  /// [txn] : pour écrire plusieurs lignes liées en un seul tout ou rien (ex.
  /// un versement d'adidy en argent et sa rentrée du Financement).
  Future<int> insertLocal(
    String table,
    Map<String, Object?> values, {
    DatabaseExecutor? txn,
  }) async {
    assert(syncTables.contains(table));
    final db = txn ?? await database;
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
