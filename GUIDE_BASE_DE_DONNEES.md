# Guide approfondi — La base de données locale (SQLite)

> Tout est dans un seul fichier : `lib/database/database_helper.dart` (~530 lignes). Ce document explique chaque table, chaque choix de schéma, et l'historique des versions — avec le code exact à l'appui, pas un résumé approximatif.

---

## 1. SQLite, en clair

**SQLite** n'est pas un serveur de base de données (comme MySQL) — c'est une **bibliothèque** qui lit/écrit un **seul fichier** (`toby.db`) directement dans le stockage de l'application, sans processus séparé à lancer, sans connexion réseau. C'est pour ça qu'elle convient à une app qui doit fonctionner **sans Internet** : la base est juste un fichier local, toujours disponible.

Le package `sqflite` (voir `GUIDE_DEPENDANCES.md`) expose cette bibliothèque native (déjà présente dans Android/iOS) à Dart.

```dart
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
```
`PRAGMA foreign_keys = ON` est important à savoir citer : **par défaut, SQLite n'applique pas les contraintes de clé étrangère**, contrairement à MySQL/PostgreSQL — il faut l'activer explicitement à chaque ouverture de connexion. Sans cette ligne, les `REFERENCES ...` du schéma (section 3) ne seraient que de la documentation, jamais vérifiées.

---

## 2. Les trois catégories de tables

| Catégorie | Tables | Caractéristique |
|---|---|---|
| **Téléchargées, lecture seule** | `mpiandry`, `fiangonana` | Remplies par `ReferenceSyncService` (voir `GUIDE_API_CONNEXION.md`), jamais modifiées localement. Pas de `uuid`/`is_synced` : ce sont des données de référence, pas des données saisies. |
| **Locales, synchronisables** | `malade`, `formation`, `presence_mpiandry`, `presence_formation`, `bien_permanent`, `bien_non_permanent`, `type_adidy`, `adidy_versement`, `depense`, `entree_financiere`, `financement_config`, `toby_tantara`, `birao`, `dirigeant_toby` | Portent **`uuid`** (identité stable) et **`is_synced`** (0/1). Listées explicitement dans la constante `syncTables` (ligne 7). |
| **Locale technique** | `synchronisation` | L'historique des tentatives d'envoi (affiché dans `SyncScreen`). N'est elle-même jamais envoyée au serveur — c'est un journal, pas une donnée métier. |

---

## 3. Le schéma complet, table par table

### 3.1. Données de référence

```sql
CREATE TABLE mpiandry (
  id_mpiandry INTEGER PRIMARY KEY,
  numero_mpiandry INTEGER, foibe TEXT, num_carte TEXT, code_sinoda TEXT,
  num_sinoda INTEGER, nom_fiangonana TEXT, nom TEXT, prenom TEXT,
  date_naissance TEXT, lieu_naissance TEXT, pere TEXT, mere TEXT,
  adresse TEXT, telephone TEXT, email TEXT, facebook TEXT, etude TEXT,
  profession TEXT, fiangonana_niaviana TEXT, fiangonana_ivavahana TEXT,
  date_mpandray TEXT, date_mpandray2 TEXT, date_mpiandry TEXT,
  lieu_mpiandry TEXT, date_mpiandry2 TEXT, lieu_mpiandry2 TEXT,
  andraikitra_fiangonana TEXT, andraikitra_safif TEXT, date_mpitoriteny TEXT,
  date_katekista TEXT, fanomezam_pahasoavana TEXT, verrouiller INTEGER,
  updated_at TEXT
)
```
Deux index : `idx_mpiandry_num_carte` (le scan cherche **par carte**, en lecture très fréquente) et `idx_mpiandry_num_sinoda`. `id_mpiandry` est la **clé primaire du serveur elle-même** (`PRIMARY KEY` sans `AUTOINCREMENT`) — le téléphone ne génère jamais ces identifiants, il recopie tels quels ceux reçus de `s_mpiandry` côté SaFiF.

```sql
CREATE TABLE fiangonana (
  id_fiangonana INTEGER PRIMARY KEY,
  num_sinoda INTEGER NOT NULL, nom TEXT NOT NULL, nom_fiangonana TEXT,
  mpitandrina TEXT, contact_mpitandrina TEXT, faritra TEXT, updated_at TEXT
)
```

### 3.2. Présence et activité quotidienne

```sql
CREATE TABLE malade (
  id_malade INTEGER PRIMARY KEY AUTOINCREMENT,
  uuid TEXT NOT NULL UNIQUE,
  nom TEXT NOT NULL, age INTEGER, adresse TEXT, sexe TEXT,
  situation_familiale TEXT, nombre_enfants INTEGER, profession TEXT,
  nom_fiangonana TEXT, mpandray INTEGER NOT NULL DEFAULT 0,
  efa_nanaovana_asa INTEGER NOT NULL DEFAULT 0, dinika_fandraisana TEXT,
  date_entree TEXT NOT NULL, date_sortie TEXT,
  is_synced INTEGER NOT NULL DEFAULT 0
)
```

```sql
CREATE TABLE presence_mpiandry (
  id_presence INTEGER PRIMARY KEY AUTOINCREMENT,
  uuid TEXT NOT NULL UNIQUE,
  id_mpiandry INTEGER NOT NULL REFERENCES mpiandry(id_mpiandry),
  date_entree TEXT NOT NULL, date_sortie TEXT,
  is_synced INTEGER NOT NULL DEFAULT 0
)
```

```sql
CREATE TABLE presence_formation (
  id_presence INTEGER PRIMARY KEY AUTOINCREMENT,
  uuid TEXT NOT NULL UNIQUE,
  id_mpiandry INTEGER NOT NULL REFERENCES mpiandry(id_mpiandry),
  id_formation INTEGER NOT NULL REFERENCES formation(id_formation),
  date TEXT NOT NULL,
  is_synced INTEGER NOT NULL DEFAULT 0,
  UNIQUE (id_mpiandry, id_formation, date)
)
```
**Point à savoir expliquer** : la contrainte `UNIQUE (id_mpiandry, id_formation, date)` applique la règle **RG04** (« une présence de formation ne peut être enregistrée qu'une fois par Mpiandry et par jour ») **directement dans le schéma**, pas seulement dans le code Dart. C'est une défense en profondeur : même si un bug dans `FormationService.registerPresence` laissait passer un doublon, la base elle-même le refuserait (`INSERT` échouerait).

### 3.3. Biens, Adidy, Financement

```sql
CREATE TABLE bien_non_permanent (
  id_bien INTEGER PRIMARY KEY AUTOINCREMENT,
  uuid TEXT NOT NULL UNIQUE,
  nom TEXT NOT NULL, description TEXT, nom_donateur TEXT,
  date_entree TEXT NOT NULL, date_sortie TEXT,
  is_synced INTEGER NOT NULL DEFAULT 0
)
```

```sql
CREATE TABLE type_adidy (
  id_type_adidy INTEGER PRIMARY KEY AUTOINCREMENT,
  uuid TEXT NOT NULL UNIQUE,
  nom TEXT NOT NULL, unite TEXT,
  periodicite TEXT NOT NULL CHECK (periodicite IN ('journalier', 'mensuel', 'annuel')),
  cible REAL NOT NULL, cible_repetee INTEGER NOT NULL DEFAULT 0,
  pour TEXT NOT NULL CHECK (pour IN ('mpiandry', 'fiangonana')),
  actif INTEGER NOT NULL DEFAULT 1,
  is_synced INTEGER NOT NULL DEFAULT 0
)
```

```sql
CREATE TABLE adidy_versement (
  id_versement INTEGER PRIMARY KEY AUTOINCREMENT,
  uuid TEXT NOT NULL UNIQUE,
  id_type_adidy INTEGER NOT NULL REFERENCES type_adidy(id_type_adidy),
  id_mpiandry INTEGER REFERENCES mpiandry(id_mpiandry),
  id_fiangonana INTEGER REFERENCES fiangonana(id_fiangonana),
  montant REAL NOT NULL, date TEXT NOT NULL, mois_concerne TEXT,
  is_synced INTEGER NOT NULL DEFAULT 0,
  CHECK (id_mpiandry IS NULL OR id_fiangonana IS NULL)
)
```
**Autre exemple de règle de gestion imposée par le schéma** : `CHECK (id_mpiandry IS NULL OR id_fiangonana IS NULL)` interdit en base qu'un versement soit lié **aux deux à la fois** — toujours l'un, l'autre, ou aucun (jamais les deux ensemble), ce qui correspond à la remarque du modèle conceptuel (§5.6 du mémoire).

```sql
CREATE TABLE financement_config (
  id_config INTEGER PRIMARY KEY AUTOINCREMENT,
  uuid TEXT NOT NULL UNIQUE,
  montant_loyer_mensuel REAL, montant_droit_admission REAL,
  is_synced INTEGER NOT NULL DEFAULT 0
)
```

```sql
CREATE TABLE entree_financiere (
  id_entree INTEGER PRIMARY KEY AUTOINCREMENT,
  uuid TEXT NOT NULL UNIQUE,
  id_malade INTEGER REFERENCES malade(id_malade),
  mois_concerne TEXT, nom TEXT, motif TEXT,
  montant REAL NOT NULL, date TEXT NOT NULL,
  is_synced INTEGER NOT NULL DEFAULT 0
)
```
**Comment une seule table distingue trois cas** (voir le commentaire du code ligne 385-391) :
- **Loyer** : `id_malade` **et** `mois_concerne` renseignés.
- **Droit d'admission** : `id_malade` seul (`mois_concerne` NULL).
- **Rentrée libre** : `id_malade` NULL (`nom`/`motif` utilisés à la place).

Pas de colonne `type` explicite — le cas se déduit des colonnes remplies. C'est exactement la logique reprise côté serveur dans `MobileDataController::index()` pour afficher le bon libellé (voir `GUIDE_TECHNIQUE.md` §9).

### 3.4. Identité du Toby

```sql
CREATE TABLE birao (
  id_birao INTEGER PRIMARY KEY AUTOINCREMENT,
  uuid TEXT NOT NULL UNIQUE,
  poste TEXT NOT NULL UNIQUE,
  anarana TEXT, fitandremana TEXT, contact TEXT,
  mpitandrina INTEGER NOT NULL DEFAULT 0, mpiandry INTEGER NOT NULL DEFAULT 0,
  is_synced INTEGER NOT NULL DEFAULT 0
)
```
**Détail malin à connaître** : à la création de la base, le code insère **tout de suite** les 7 lignes (une par poste de `biraoPostes`), vides, avec **`is_synced = 1`** :
```dart
for (final poste in biraoPostes) {
  batch.insert('birao', {'uuid': newUuid(), 'poste': poste, 'mpitandrina': 0, 'mpiandry': 0, 'is_synced': 1});
}
```
Pourquoi `is_synced = 1` dès le départ, et pas `0` ? Parce qu'une ligne **encore vide** n'a rien d'utile à envoyer au serveur — la marquer « déjà synchronisée » évite qu'Alefa l'envoie inutilement. Dès que le gérant remplit un poste, `BiraoService.update()` la repasse à `is_synced = 0` (voir `markDirty`-like logique directement dans l'`UPDATE`), et elle part au prochain Alefa.

---

## 4. L'historique des versions (v1 → v7) — une vraie leçon de migration

`_dbVersion = 7` aujourd'hui. Chaque montée de version est gérée dans `_onUpgrade(db, oldVersion, newVersion)`, qui compare `oldVersion` à chaque palier :

- **v2** : ajout de l'identité du Toby (`toby_tantara`, `birao`, `dirigeant_toby`).
- **v3** : `adidy_mpiandry`/`adidy_fiangonana` (une première modélisation, jamais reliée à un écran) **supprimées** et remplacées par `type_adidy` + `adidy_versement`, une fois les vraies règles de l'Adidy mieux comprises.
- **v4** : `adidy_versement.mois_concerne` ajoutée (le mois qu'un versement *couvre*, distinct de sa date réelle de paiement).
- **v5** : `type_adidy.cible_repetee` ajoutée (cible annuelle cumulée **ou** cible qui se répète chaque mois).
- **v6** puis **v7** : le Financement redessiné **deux fois** — v6 introduit un système de « catégories à créer avant de pouvoir enregistrer un don », jugé trop lourd à l'usage réel, et v7 le simplifie en deux montants fixes facultatifs (`financement_config`) + des colonnes qui parlent d'elles-mêmes sur `entree_financiere`.

**Pourquoi c'est un bon exemple à citer en soutenance** : ça montre que le schéma n'a **pas été figé dès le départ** mais a évolué par itérations, en observant l'usage réel — et que chaque évolution a été faite **sans jamais perdre les données déjà sur le téléphone d'un gérant**, via `_onUpgrade`. Un piège classique à éviter : écrire une colonne seulement dans `_onCreate` en oubliant `_onUpgrade` — ça marcherait sur une base neuve mais romprait silencieusement sur un téléphone qui a déjà l'app (c'est littéralement écrit en commentaire dans le code, lignes 69-71, comme rappel permanent).

**Un piège technique réel rencontré, à savoir expliquer** : en v7, `entree_financiere` (table « enfant », avec une contrainte vers `type_entree`) doit être supprimée **avant** `type_entree` (table « parente ») :
```dart
if (oldVersion < 7) {
  batch.execute('DROP TABLE IF EXISTS entree_financiere');
  batch.execute('DROP TABLE IF EXISTS type_entree');
  ...
}
```
Avec `PRAGMA foreign_keys = ON` actif, supprimer la table parente en premier aurait échoué — SQLite refuse de supprimer une table encore référencée par une contrainte de clé étrangère active.

---

## 5. Le mécanisme anti-doublon, en détail

### `uuid` : généré une fois, jamais régénéré

`lib/utils/uuid.dart` (`newUuid()`) génère un identifiant unique dès la création d'une ligne locale, via `insertLocal` :
```dart
Future<int> insertLocal(String table, Map<String, Object?> values) async {
  assert(syncTables.contains(table));
  final db = await database;
  return db.insert(table, {...values, 'uuid': newUuid(), 'is_synced': 0});
}
```
C'est cet `uuid`, pas l'`id` auto-incrémenté local (qui n'a aucun sens hors du téléphone), qui sert de clé de réconciliation côté serveur — revoir `GUIDE_API_CONNEXION.md` §4 (`updateOrInsert(['uuid' => ...], $data)`).

### `is_synced` : le drapeau qui pilote Alefa

- `unsynced(table)` → toutes les lignes `WHERE is_synced = 0`, ce qu'`SyncService.push()` envoie.
- `markSynced(table, uuids)` → repasse ces lignes à `1`, **seulement après** confirmation `200 OK` du serveur.
- `markDirty(table, uuid)` → repasse une ligne précise à `0` — appelée chaque fois qu'un service modifie une ligne déjà potentiellement envoyée (ex. poser la date de sortie d'un malade), pour qu'elle reparte au prochain Alefa.

### Le téléchargement de référence : `INSERT OR IGNORE` + `UPDATE`, pas `REPLACE`

```dart
Future<void> _upsert(String table, String pk, List<Map<String, Object?>> rows) async {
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
```
**Pourquoi ces deux opérations plutôt qu'un simple `REPLACE INTO`** (le réflexe le plus naturel pour « insérer ou mettre à jour ») : `REPLACE` **supprime la ligne existante puis en réinsère une nouvelle** avec le même contenu. Pour `mpiandry`, ça n'a l'air de rien — mais si une contrainte `ON DELETE CASCADE` existait (ou était ajoutée un jour) sur les tables qui référencent `mpiandry(id_mpiandry)` (`presence_mpiandry`, `adidy_versement`...), cette suppression-réinsertion **effacerait en cascade** les présences et versements liés à ce Mpiandry, à chaque rafraîchissement ! `INSERT OR IGNORE` (ne fait rien si la ligne existe déjà) suivi d'un `UPDATE` explicite évite ce risque par construction — la ligne existante n'est jamais supprimée, seulement modifiée sur place.

---

## 6. Questions probables de soutenance — réponses courtes

- **« Pourquoi SQLite et pas un fichier JSON/texte brut ? »** — Besoin de requêtes (filtrer, trier, chercher par carte), de contraintes d'intégrité (`UNIQUE`, `CHECK`, `REFERENCES`) vérifiées par le moteur lui-même, et d'un format transposable depuis le schéma MySQL du serveur — un fichier plat n'offre rien de tout ça.
- **« Que se passe-t-il si on désinstalle l'app ? »** — Le fichier `toby.db` est supprimé avec elle (stockage privé de l'app) ; tout ce qui n'a pas encore été envoyé au serveur est perdu. C'est précisément pour ce scénario que la **restauration** existe (`GUIDE_API_CONNEXION.md` §4) — mais seulement pour ce qui a déjà été synchronisé au moins une fois.
- **« Les contraintes `CHECK`/`REFERENCES`, c'est vraiment utile si le code Dart vérifie déjà les règles ? »** — Oui : défense en profondeur. Le code applique les règles métier avec des messages d'erreur compréhensibles pour le gérant ; le schéma les applique en dernier recours, même en cas de bug ailleurs dans le code.
- **« Pourquoi ne pas avoir utilisé un ORM (comme Drift/Floor) plutôt que du SQL brut avec `sqflite` ? »** — Cohérent avec le choix d'une architecture volontairement simple (§2 de `GUIDE_TECHNIQUE.md`) : moins de dépendances, schéma qui reste un miroir direct et lisible du schéma MySQL serveur, sans couche de génération de code supplémentaire à maintenir.

---

## Pour aller plus loin

- `GUIDE_TECHNIQUE.md` — vue d'ensemble, notamment la section 3 (résumé de ce document).
- `GUIDE_API_CONNEXION.md` — comment ces tables se remplissent et se vident via le réseau.
- `MEMOIRE_CONTENU.md` §5.2 (dictionnaire de données) et §5.3 (règles de gestion RG01-RG23) — la justification métier de chaque colonne et contrainte.
