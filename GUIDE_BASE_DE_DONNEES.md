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
  est_argent INTEGER NOT NULL DEFAULT 0,
  pour TEXT NOT NULL CHECK (pour IN ('mpiandry', 'fiangonana')),
  actif INTEGER NOT NULL DEFAULT 1,
  is_synced INTEGER NOT NULL DEFAULT 0
)
```

**Chaque colonne, en détail** (`lib/services/type_adidy_service.dart`) :

| Colonne | Sens | Remarque |
|---|---|---|
| `id_type_adidy` | Clé primaire locale, auto-incrémentée | N'a aucun sens côté serveur — purement interne au téléphone, jamais envoyée telle quelle (voir `GUIDE_BASE_DE_DONNEES.md` §7.2 : c'est l'`uuid` qui circule). |
| `uuid` | Identité stable pour la synchronisation | Anti-doublon (RG09), généré une fois à la création (`insertLocal`). |
| `nom` | Nom du type, texte libre choisi par le gérant | Ex. « Vary », « Vola », « Akoho ». Obligatoire (`NOT NULL` en base **et** vérifié dans `create()`/`update()` — `ScanException(Mg.adidyTypeNameRequired)` si vide après `trim()`). |
| `unite` | Unité de mesure, facultative | Ex. « kg », « Ar ». Purement informative, n'intervient dans **aucun** calcul de progression. |
| `periodicite` | Rythme de la contribution | `'journalier'` / `'mensuel'` / `'annuel'` — contrainte par `CHECK` en base **et** par `adidyPeriodicites.contains(periodicite)` côté Dart. Purement informative elle aussi (le suivi reste une somme annuelle cumulée, sauf cas `cible_repetee` ci-dessous) — ça ne déclenche aucune alerte, aucun rappel. |
| `cible` | Objectif visé | Doit être `> 0` (vérifié dans `create()`/`update()`, `ScanException(Mg.adidyCibleInvalid)` sinon — le `NOT NULL` seul en base n'empêcherait pas un `0` ou un négatif). Cumulée sur l'année, sauf si `cible_repetee = 1`. |
| `cible_repetee` | 0/1 — la cible se répète chaque mois au lieu d'être une somme annuelle | **N'a de sens que si `periodicite = 'mensuel'`** (RG18) — mais rien dans le schéma ne l'impose : c'est une règle **uniquement applicative**, pas une contrainte SQL. La preuve, dans `create()` et `update()` : `cibleRepetee && periodicite == 'mensuel' ? 1 : 0` — même si on passait `cibleRepetee: true` avec une périodicité `'annuel'`, le code le réécrit silencieusement en `0` avant d'écrire en base. Un bon exemple de règle de gestion imposée par le **code**, pas par le **schéma**, à l'inverse du `CHECK (id_mpiandry IS NULL OR id_fiangonana IS NULL)` vu plus bas pour `adidy_versement`. |
| `est_argent` | 0/1 — le type est payé en Ariary (v8) | RG25 : chaque versement d'un tel type crée aussi sa ligne dans `entree_financiere`, donc entre dans le solde. `unite` est alors forcée à « Ar » par `create()`/`update()`/`markArgent()`. Modifiable dans les deux sens tant que le type n'a aucun versement ; ensuite seulement passable de 0 à 1 (`markArgent`), jamais l'inverse. |
| `pour` | Destinataire : `'mpiandry'` ou `'fiangonana'` | Contrainte par `CHECK` en base. Un type est **soit** pour les Mpiandry, **soit** pour les Fiangonana, jamais les deux — deux listes totalement séparées (`TypeAdidyService.list(pourMpiandry: ...)`). |
| `actif` | 0/1 — le type est-il encore proposé | RG16 : `deactivate()` ne fait **jamais** de `DELETE`, seulement `UPDATE ... SET actif = 0`. Un type désactivé disparaît des listes (`list(activeOnly: true)`, le défaut) et du scan, mais son historique de versements reste intact et consultable (`list(activeOnly: false)`). Le commentaire du code précise même *pourquoi* un vrai `DELETE` serait de toute façon refusé : la contrainte `adidy_versement.id_type_adidy REFERENCES type_adidy(...)` bloquerait la suppression d'un type déjà utilisé. |
| `is_synced` | Standard à toutes les tables synchronisables | Voir §5. Repassé à `0` par `update()`/`deactivate()`, même si la ligne avait déjà été envoyée. |

Et `canEdit(idTypeAdidy)` (RG14) n'est pas une colonne mais mérite d'être cité ici : un simple `SELECT COUNT(*) FROM adidy_versement WHERE id_type_adidy = ?` — s'il existe ne serait-ce qu'un seul versement, `update()` échoue (`WHERE ... AND NOT EXISTS (...)` dans la requête SQL elle-même, pas juste une vérification Dart avant) et lève `ScanException(Mg.adidyTypeLocked)`.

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
  id_versement INTEGER REFERENCES adidy_versement(id_versement),
  mois_concerne TEXT, nom TEXT, motif TEXT,
  montant REAL NOT NULL, date TEXT NOT NULL,
  is_synced INTEGER NOT NULL DEFAULT 0
)
CREATE UNIQUE INDEX idx_entree_financiere_versement ON entree_financiere(id_versement)
```
**Comment une seule table distingue quatre cas** (voir le commentaire de `_createFinancementTables`) :
- **Loyer** : `id_malade` **et** `mois_concerne` renseignés.
- **Droit d'admission** : `id_malade` seul (`mois_concerne` NULL).
- **Adidy en argent** (v8) : `id_versement` renseigné — ligne créée automatiquement avec le versement (RG25) ; le type et le payeur se lisent par jointure, rien n'est recopié. L'index UNIQUE garantit une seule rentrée par versement (plusieurs NULL restent permis).
- **Rentrée libre** : `id_malade` et `id_versement` NULL (`nom`/`motif` utilisés à la place).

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

## 4. Distinctions à ne pas confondre entre tables proches

Plusieurs paires de tables se ressemblent par leur nom ou leur sujet, mais répondent à des questions différentes. Mal les distinguer est une source fréquente d'erreur de compréhension — voici chaque paire, clairement opposée.

### 4.1. `type_adidy` vs `adidy_versement` — le catalogue, et les paiements

`type_adidy` est **la configuration** : une ligne par type de contribution que le Toby a décidé de suivre (« Vary », « Vola »...), avec son unité, sa périodicité, sa cible. `adidy_versement` est **le journal des paiements réels** : une ligne par versement effectivement fait, avec son propre montant et sa propre date, qui pointe vers le type auquel il se rattache (`id_type_adidy`). Un type peut exister sans aucun versement (cible définie, personne n'a encore payé) ; un versement n'existe jamais sans son type (`NOT NULL REFERENCES`).

*Type = « quoi suivre, et jusqu'où » (configuré une fois). Versement = « qui a payé combien, et quand » (une ligne par paiement).*

### 4.2. `financement_config` vs `entree_financiere` — le tarif, et les encaissements

Exactement le même principe que 4.1, appliqué au Financement. `financement_config` est **une fiche unique** par Toby : juste deux montants facultatifs (loyer mensuel, droit d'admission) — le tarif, s'il y en a un. `entree_financiere` est **le journal des encaissements réels** : une ligne par paiement reçu (loyer d'un mois précis, droit d'admission, ou don libre), avec son propre montant tapé à la main. Pour le loyer uniquement, un garde-fou existe (RG24, `GUIDE_REGLES_GESTION.md`) : un montant inférieur au tarif est normal (paiement en plusieurs fois), mais un montant supérieur au double est refusé — sans imposer d'égalité stricte avec le tarif configuré.

*Config = « combien devrait-on payer » (un tarif, configuré une fois). Entrée = « qu'est-ce qui a été payé, concrètement » (l'historique réel, une ligne par encaissement).*

### 4.3. `birao` vs `dirigeant_toby` — la composition actuelle, et l'historique complet

Les deux parlent des responsables du Toby, mais pas de la même chose. `birao` a **toujours exactement 7 lignes** (une par poste fixe, pré-créées dès l'installation, jamais ajoutées ni supprimées) et ne montre que **qui occupe chaque poste en ce moment** — la remplacer, c'est juste écraser `anarana`/`contact` sur la ligne du poste concerné (`BiraoService.update(poste, ...)`), sans garder trace du précédent titulaire. `dirigeant_toby`, à l'inverse, **accumule une ligne par mandat**, avec `date_debut`/`date_fin` : tous les dirigeants passés et le ou les dirigeants actuels (`date_fin IS NULL`) y restent visibles pour toujours.

Le commentaire du code le dit explicitement : *« Une même personne peut aussi être membre du Birao : les deux listes n'ont aucun lien technique entre elles »* — une personne peut très bien apparaître dans les deux tables à la fois, sans qu'aucune colonne ne les relie.

*Birao = « qui occupe chaque poste fixe, là maintenant » (7 lignes, toujours remplacées). Dirigeant = « qui a dirigé le Toby, et quand » (l'historique complet, une ligne par mandat, jamais effacée).*

### 4.4. `bien_permanent` vs `bien_non_permanent` — ce qui reste, et ce qu'on pourrait reprendre

`bien_permanent` (matériel acheté ou possédé durablement par le Toby) **reste toujours modifiable** (RG22 — aucune clause de verrouillage dans son `UPDATE`) et n'a pas de notion de sortie : une fois là, il y reste. `bien_non_permanent` (un don) a un donateur (`nom_donateur`) et peut être **« repris »** par lui (`date_sortie` posée, RG08) — et devient alors verrouillé en modification, comme un malade sorti.

*Permanent = la propriété du Toby, jamais repris, toujours modifiable. Non permanent = un don, modifiable tant qu'il n'a pas été repris par son donateur, verrouillé ensuite.*

### 4.5. `presence_mpiandry` vs `presence_formation` — présent au Toby, et présent à une formation

`presence_mpiandry` suit la présence **générale** d'un Mpiandry au Toby (RG02/RG03) : une entrée, puis une sortie sur la même ligne, un seul séjour ouvert à la fois. `presence_formation` suit sa présence **à une formation précise** (RG04/RG05) : un simple scan, une date, pas d'entrée/sortie à apparier — et ça n'a aucun lien avec le fait qu'il soit par ailleurs « présent » au Toby au sens de `presence_mpiandry` (un Mpiandry pourrait en théorie assister à une formation un jour où il n'a pas scanné son entrée générale).

*Mpiandry = présence générale au Toby, un séjour à la fois (entrée + sortie). Formation = présence ponctuelle à une session précise, indépendante du séjour général.*

---

## 5. L'historique des versions (v1 → v8) — une vraie leçon de migration

`_dbVersion = 8` aujourd'hui. Chaque montée de version est gérée dans `_onUpgrade(db, oldVersion, newVersion)`, qui compare `oldVersion` à chaque palier :

- **v2** : ajout de l'identité du Toby (`toby_tantara`, `birao`, `dirigeant_toby`).
- **v3** : `adidy_mpiandry`/`adidy_fiangonana` (une première modélisation, jamais reliée à un écran) **supprimées** et remplacées par `type_adidy` + `adidy_versement`, une fois les vraies règles de l'Adidy mieux comprises.
- **v4** : `adidy_versement.mois_concerne` ajoutée (le mois qu'un versement *couvre*, distinct de sa date réelle de paiement).
- **v5** : `type_adidy.cible_repetee` ajoutée (cible annuelle cumulée **ou** cible qui se répète chaque mois).
- **v6** puis **v7** : le Financement redessiné **deux fois** — v6 introduit un système de « catégories à créer avant de pouvoir enregistrer un don », jugé trop lourd à l'usage réel, et v7 le simplifie en deux montants fixes facultatifs (`financement_config`) + des colonnes qui parlent d'elles-mêmes sur `entree_financiere`.
- **v8** : les Adidy en argent alimentent le Financement — `type_adidy.est_argent` et `entree_financiere.id_versement` (+ index UNIQUE). Par `ALTER TABLE` seulement pour les bases qui ont déjà ces tables (`oldVersion >= 3` pour `type_adidy`, `oldVersion >= 7` pour `entree_financiere`) : une base plus ancienne vient de les (re)créer plus haut dans le même `_onUpgrade`, colonne comprise. SQLite n'accepte pas `UNIQUE` dans un `ADD COLUMN` — l'unicité passe donc par un `CREATE UNIQUE INDEX` séparé.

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

## 6. Le mécanisme anti-doublon, en détail

### `uuid` : généré une fois, jamais régénéré

`lib/utils/uuid.dart` (`newUuid()`) génère un identifiant unique dès la création d'une ligne locale, via `insertLocal` :
```dart
Future<int> insertLocal(String table, Map<String, Object?> values,
    {DatabaseExecutor? txn}) async {
  assert(syncTables.contains(table));
  final db = txn ?? await database;
  return db.insert(table, {...values, 'uuid': newUuid(), 'is_synced': 0});
}
```
`txn` (facultatif, v8) permet d'écrire plusieurs lignes liées en un seul tout ou rien — c'est ce qu'utilise un versement d'Adidy en argent pour créer sa rentrée du Financement dans la même transaction (RG25).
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

## 7. Les jointures (`JOIN`)

La plupart des requêtes du projet n'ont pas besoin de jointure (`DatabaseHelper` ne fait que des `WHERE` simples sur une seule table). Il existe cependant **6 vraies jointures SQL**, dans 3 fichiers, pour **deux raisons différentes** — à bien distinguer si on te pose la question.

### 7.1. Jointures pour l'affichage : retrouver un nom à partir d'un id

Les tables locales (`presence_mpiandry`, `presence_formation`) ne stockent que `id_mpiandry`, un entier — jamais le nom du Mpiandry. Pour l'afficher à l'écran, il faut joindre avec la table de référence `mpiandry` téléchargée (§3.1).

**`PresenceService.currentlyPresent()`** (`lib/services/presence_service.dart`) :
```sql
SELECT p.id_presence, p.date_entree, m.nom, m.prenom, m.num_carte, m.nom_fiangonana
FROM presence_mpiandry p
JOIN mpiandry m ON m.id_mpiandry = p.id_mpiandry
WHERE p.date_sortie IS NULL
ORDER BY p.date_entree DESC
```

**`PresenceService.history()`** : même jointure, sans le `WHERE` (tous les séjours, pas seulement les présents).

**`FormationService.attendance()`** (`lib/services/formation_service.dart`) :
```sql
SELECT p.id_presence, p.date, m.nom, m.prenom, m.num_carte, m.nom_fiangonana
FROM presence_formation p
JOIN mpiandry m ON m.id_mpiandry = p.id_mpiandry
WHERE p.id_formation = ?
ORDER BY p.date DESC, p.id_presence DESC
```

Dans les trois cas, `JOIN` simple (pas `LEFT JOIN`) : `id_mpiandry` est `NOT NULL` dans ces deux tables (§3.2), une présence sans Mpiandry n'a jamais de sens — pas besoin de prévoir le cas où la jointure ne trouverait rien.

### 7.2. Jointures pour l'envoi : résoudre un id local en `uuid`

Trois autres jointures, dans `SyncService._pendingRows()` (`lib/services/sync_service.dart`), répondent à un problème différent : quand une ligne « enfant » référence une ligne « parente » par son **id local** (ex. `presence_formation.id_formation`), cet id n'a **aucun sens côté serveur** si la formation elle-même n'a pas encore été envoyée — le serveur ne connaît que des `uuid`, jamais les ids auto-incrémentés du téléphone. Il faut donc remplacer l'id local par l'`uuid` de la ligne parente **au moment de l'envoi** :

```sql
-- presence_formation : résout id_formation -> formation_uuid
SELECT pf.*, f.uuid AS formation_uuid
FROM presence_formation pf
JOIN formation f ON f.id_formation = pf.id_formation
WHERE pf.is_synced = 0
```
```sql
-- adidy_versement : résout id_type_adidy -> type_adidy_uuid
SELECT v.*, t.uuid AS type_adidy_uuid
FROM adidy_versement v
JOIN type_adidy t ON t.id_type_adidy = v.id_type_adidy
WHERE v.is_synced = 0
```
```sql
-- entree_financiere : résout id_malade -> malade_uuid (LEFT JOIN : facultatif)
SELECT e.*, m.uuid AS malade_uuid
FROM entree_financiere e
LEFT JOIN malade m ON m.id_malade = e.id_malade
WHERE e.is_synced = 0
```

**Pourquoi un `LEFT JOIN` seulement pour la dernière** : `entree_financiere.id_malade` est **nullable** (RG21 — une rentrée libre, type don ou cotisation, n'est liée à aucun malade, voir `GUIDE_REGLES_GESTION.md`). Un `JOIN` normal (« inner join ») aurait **fait disparaître ces rentrées libres du résultat entier**, puisqu'il ne garde que les lignes où la jointure trouve une correspondance des deux côtés — une rentrée sans malade n'en trouve aucune. `LEFT JOIN` garde la ligne `entree_financiere` même quand il n'y a rien à joindre côté `malade`, et `malade_uuid` vaut simplement `NULL` dans ce cas. `presence_formation.id_formation` et `adidy_versement.id_type_adidy`, eux, sont `NOT NULL` (§3.2/3.3) — un `JOIN` simple suffit, pas de risque de perdre une ligne.

Ce mécanisme répond exactement à **RG23** (`GUIDE_REGLES_GESTION.md`) côté envoi ; `RestoreService` doit faire le travail inverse à la restauration (retrouver l'id local à partir de l'`uuid` reçu).

### 7.3. Et côté serveur ?

`laravel_api/MobileDataController.php` (la page de consultation web) fait le même genre de jointures, mais en SQL Laravel/MySQL plutôt qu'en SQLite, et vers les tables serveur `s_mpiandry`/`s_fiangonana` plutôt que vers `mpiandry`/`fiangonana` locales — même logique, bases différentes. Détail complet dans `GUIDE_TECHNIQUE.md` §9.

---

## 8. Questions probables de soutenance — réponses courtes

- **« Pourquoi SQLite et pas un fichier JSON/texte brut ? »** — Besoin de requêtes (filtrer, trier, chercher par carte), de contraintes d'intégrité (`UNIQUE`, `CHECK`, `REFERENCES`) vérifiées par le moteur lui-même, et d'un format transposable depuis le schéma MySQL du serveur — un fichier plat n'offre rien de tout ça.
- **« Que se passe-t-il si on désinstalle l'app ? »** — Le fichier `toby.db` est supprimé avec elle (stockage privé de l'app) ; tout ce qui n'a pas encore été envoyé au serveur est perdu. C'est précisément pour ce scénario que la **restauration** existe (`GUIDE_API_CONNEXION.md` §4) — mais seulement pour ce qui a déjà été synchronisé au moins une fois.
- **« Les contraintes `CHECK`/`REFERENCES`, c'est vraiment utile si le code Dart vérifie déjà les règles ? »** — Oui : défense en profondeur. Le code applique les règles métier avec des messages d'erreur compréhensibles pour le gérant ; le schéma les applique en dernier recours, même en cas de bug ailleurs dans le code.
- **« Pourquoi ne pas avoir utilisé un ORM (comme Drift/Floor) plutôt que du SQL brut avec `sqflite` ? »** — Cohérent avec le choix d'une architecture volontairement simple (§2 de `GUIDE_TECHNIQUE.md`) : moins de dépendances, schéma qui reste un miroir direct et lisible du schéma MySQL serveur, sans couche de génération de code supplémentaire à maintenir.

---

## Pour aller plus loin

- `GUIDE_TECHNIQUE.md` — vue d'ensemble, notamment la section 3 (résumé de ce document).
- `GUIDE_API_CONNEXION.md` — comment ces tables se remplissent et se vident via le réseau.
- `MEMOIRE_CONTENU.md` §5.2 (dictionnaire de données) et §5.3 (règles de gestion RG01-RG25) — la justification métier de chaque colonne et contrainte.
