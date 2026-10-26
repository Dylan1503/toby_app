# Guide technique — Toby App

> Ce document explique le code réel du projet, fichier par fichier et brique par brique, pour que tu puisses t'approprier tout ce qui a été construit — y compris la partie serveur. Il complète `MEMOIRE_CONTENU.md` (qui explique le *pourquoi*, en UML, pour le mémoire) et `CLAUDE.md` (qui garde l'historique détaillé de chaque décision et correctif). Ici, l'objectif est différent : comprendre *comment* le code fonctionne, concrètement, pour pouvoir le expliquer et le modifier toi-même.

---

## 1. Vue d'ensemble

Toby App a deux parties, dans deux dossiers séparés de ce projet :

- **`lib/`** — l'application mobile Flutter, celle que le gérant utilise sur son téléphone. C'est le cœur du projet.
- **`laravel_api/`** — des fichiers PHP à copier sur le serveur existant de SaFiF (`web.fjkm-safif.mg`). Ce n'est **pas** un projet Laravel complet : juste les quelques fichiers que ce stage a ajoutés ou modifiés sur un site qui existait déjà avant, pour que l'app mobile puisse lui parler.

Le principe général : l'app mobile fonctionne **entièrement hors ligne** avec sa propre base de données locale (SQLite). Elle ne contacte le serveur que pour quatre gestes précis, déclenchés à la main par le gérant — jamais en arrière-plan. Ces quatre gestes sont expliqués en détail à la section 6.

---

## 2. Architecture générale de l'app mobile

Pas de `provider`, pas de `bloc`, pas de `riverpod` — aucun framework de gestion d'état. Trois couches simples :

```
Écrans (lib/screens/)  →  Services (lib/services/)  →  Données (lib/database/ + ApiClient)
```

- **Les écrans** sont des `StatefulWidget`/`StatelessWidget` ordinaires. Chaque écran appelle directement les méthodes d'un service et gère lui-même son état avec `setState`/`FutureBuilder` — pas de couche ViewModel séparée.
- **Les services** (16 classes dans `lib/services/`) portent toute la logique métier : une classe par domaine (présence, formations, malades...). Ce sont elles qui parlent à la base de données ou au réseau.
- **`AppServices`** (`lib/app_services.dart`) est la *racine de composition* : elle construit les 16 services une seule fois au démarrage (`AppServices.create()`) et les transmet aux écrans par leur constructeur. Pas d'injection de dépendances automatique — tout le câblage est visible en un seul endroit, dans ce fichier.

### 2.1. Démarrage (`lib/main.dart`)

```dart
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final services = await AppServices.create();
  runApp(MyApp(services: services));
}
```

`MyApp._startScreen()` décide quel écran afficher en premier, selon l'état déjà connu en local (dans `SettingsStore`, via `SharedPreferences`) :
- Aucun Toby choisi → `ConfigScreen` (premier lancement).
- Toby choisi mais téléchargement de référence pas terminé → `DownloadScreen` (reprise).
- Tout prêt → `HomeScreen`.

`MyApp` fixe aussi le thème (`theme.dart`), la langue (uniquement `mg`, malgache — pas d'autre langue supportée), et force le texte entre 115 % et 160 % de la taille système (pensé pour des gérants âgés, voir le `builder:` dans `MaterialApp`).

---

## 3. La base de données locale (`lib/database/database_helper.dart`)

Fichier central, ~530 lignes. Deux types de tables :

- **Téléchargées depuis le serveur, lecture seule** : `mpiandry`, `fiangonana` — les données de référence du Sinoda.
- **Locales, créées sur le téléphone** : `malade`, `formation`, `presence_mpiandry`, `presence_formation`, `bien_permanent`, `bien_non_permanent`, `depense`, `synchronisation`, `toby_tantara`, `birao`, `dirigeant_toby`, `type_adidy`, `adidy_versement`, `financement_config`, `entree_financiere`.

### Le mécanisme anti-doublon

Chaque table locale destinée à être envoyée porte deux colonnes :
- **`uuid`** — identifiant unique généré sur le téléphone à la création (voir `lib/utils/uuid.dart`), jamais régénéré. C'est la clé qui permet au serveur de reconnaître « j'ai déjà reçu cette ligne » même après une coupure réseau et un nouvel essai.
- **`is_synced`** — 0/1. Repasse à 0 dès qu'une ligne déjà envoyée est modifiée, pour qu'elle reparte au prochain Alefa.

### Le schéma évolue par versions

`_dbVersion` (actuellement **8**) + `_onCreate` (nouvelle installation) + `_onUpgrade` (téléphone déjà utilisé, migre sans perte de données). **Règle absolue à chaque changement de schéma : toute nouvelle table/colonne doit être ajoutée aux deux**, sinon un téléphone qui a déjà l'app ne la reçoit jamais (seul `_onCreate` s'exécute sur une base neuve).

### Méthodes génériques réutilisées par (presque) tous les services

- `insertLocal(table, values)` — insère une ligne locale, génère `uuid` automatiquement.
- `unsynced(table)` / `markSynced(table, uuids)` — utilisées par `SyncService`.
- `markDirty(table, uuid)` — remet `is_synced = 0` sur une ligne précise.
- `upsertMpiandry(rows)` / `upsertFiangonana(rows)` — utilisées par `ReferenceSyncService` (téléchargement et rafraîchissement).
- `findMpiandryByNumCarte(numCarte)` — le cœur du scan (voir `presence_service.dart`).
- `searchFiangonana(query, numSinoda)` — recherche par nom, **filtrée par Sinoda** (détail important, voir l'encadré section 6.2).
- `count(table)` — utilisée pour la barre de progression du téléchargement.

---

## 4. Les services (`lib/services/`) — un par domaine

Chaque service prend `DatabaseHelper db` (et parfois `ApiClient api`, `SettingsStore settings`) par constructeur. Voici ce que fait chacun, concrètement :

| Service | Rôle |
|---|---|
| `PresenceService` | Scan d'un Mpiandry : `lookup` identifie la carte, `checkIn`/`checkOut` posent entrée/sortie selon l'état courant. `currentlyPresent()` et `historyGroups()` pour les écrans de consultation. |
| `FormationService` | Créer/modifier une formation (verrouillée dès qu'elle a commencé), `registerPresence` (anti-doublon un scan par jour/formation), `undo` (annuler un scan récent). |
| `MaladeService` | Créer/modifier un malade (verrouillé dès la sortie), `recordSortie`, listes filtrées présents/sortis. |
| `BienService` | Biens permanents et non permanents (dons), `recordReprise` pour un don repris par son donateur. |
| `TypeAdidyService` | Types de contribution (Mpiandry ou Fiangonana) ; `canEdit` refuse la modification dès qu'un versement existe ; `deactivate` ne supprime jamais, juste `actif = 0`. |
| `AdidyService` | Enregistre les versements (`recordVersementMpiandry`/`recordVersementFiangonana`), calcule la progression vers la cible (`progressForMpiandry`/`progressForFiangonana`). S'appuie sur `TypeAdidyService` (champ `types`, injecté). Pour un type en argent (`est_argent`), écrit aussi la rentrée du Financement dans la même transaction (RG25). |
| `FinancementConfigService` | La fiche unique « loyer mensuel / droit d'admission » du Toby. |
| `EntreeFinanciereService` | Loyer et droit d'admission d'un malade (`recordLoyer`, `recordDroitAdmission`) + rentrées libres (`recordFidirana`). S'appuie sur `FinancementConfigService`. |
| `DepenseService` | Dépenses du Toby, simple création + liste. |
| `FinancementSummaryService` | Calcule le solde (tout / année / mois) à partir des entrées et dépenses. |
| `TantaraService` | La fiche d'histoire du Toby (une seule, créée puis toujours mise à jour). |
| `BiraoService` | Les 7 postes fixes du bureau (jamais créés ni supprimés, juste `update(poste, ...)`). |
| `DirigeantService` | Historique des dirigeants (Ray aman-dreny) : `create`, `cloturer` (pose la date de fin). |
| `ReferenceSyncService` | **Détail en section 6.1 et 6.2** — téléchargement initial et rafraîchissement incrémental des Mpiandry/Fiangonana. |
| `SyncService` | **Détail en section 6.3** — envoi des données saisies (bouton Alefa). |
| `RestoreService` | **Détail en section 6.4** — récupération des données déjà envoyées, sur un téléphone neuf/réinitialisé. |

`SettingsStore` et `ApiClient` ne sont pas des services métier à proprement parler : `SettingsStore` enveloppe `SharedPreferences` (config du téléphone), `ApiClient` enveloppe les appels HTTP bruts (`getJson`/`postJson`) utilisés par `ReferenceSyncService`, `SyncService` et `RestoreService`.

---

## 5. Les écrans (`lib/screens/`) — organisés par module

Une quarantaine de fichiers, mais un seul patron répété pour chaque module métier (formations, malades, biens...) :

- `<module>s_screen.dart` — la liste (ex. `malades_screen.dart`).
- `<module>_form_screen.dart` — création **et** modification, même formulaire (ex. `malade_form_screen.dart`).
- `<module>_detail_screen.dart` — la fiche d'un élément (ex. `malade_detail_screen.dart`).

Exceptions/cas particuliers à connaître :
- `scan_screen.dart` — l'écran de scan générique (caméra QR + saisie manuelle de secours), réutilisé par `presence_scan.dart`, `formation_scan.dart` et `adidy_mpiandry_scan.dart` (chacun un petit fichier qui branche le résultat du scan sur le bon service).
- `home_screen.dart` — l'accueil : bandeau + grille de 7 tuiles (modules quotidiens) + menu latéral (identité du Toby, Alefa, rafraîchissement — les actions plus occasionnelles).
- `config_screen.dart` / `download_screen.dart` — premier lancement uniquement.
- `sync_screen.dart` — l'écran Alefa/Restaurer, avec historique des tentatives.
- `toby_info_screen.dart` — point d'entrée vers `tantara_screen.dart`, `birao_screen.dart`, `dirigeants_screen.dart`.
- `adidy_home_screen.dart` — point d'entrée vers `adidy_mpiandry_screen.dart`, `adidy_fiangonana_screen.dart` (+ sa recherche, `adidy_fiangonana_search.dart`) et `adidy_types_screen.dart`. `adidy_progress_body.dart` est le widget partagé qui affiche la progression (réutilisé par Mpiandry et Fiangonana).
- `financement_home_screen.dart` — point d'entrée vers `financement_config_screen.dart`, `malade_financement_screen.dart` (fiche financière d'un malade, accessible aussi depuis sa fiche), `fidirana_screen.dart`/`fidirana_form_screen.dart` (rentrées libres), `depense_screen.dart`/`depense_form_screen.dart`.

---

## 6. La synchronisation de bout en bout — les 4 gestes

C'est le cœur technique du projet. Chaque geste est déclenché à la main par le gérant, jamais automatiquement.

### 6.1. Téléchargement initial (`ReferenceSyncService.downloadReference`)

Au premier lancement, après avoir choisi son Toby (`ConfigScreen`), l'app télécharge **toute** la liste des Mpiandry puis des Fiangonana du Sinoda (~34 000 + ~5 000 lignes), page par page (curseur `after_id`, voir `DownloadScreen`). Reprenable : le curseur est sauvegardé après chaque page (`SettingsStore.setCursor`), donc une coupure réseau ne fait pas tout recommencer.

### 6.2. Rafraîchissement incrémental (`ReferenceSyncService.refreshReference`)

Une fois la liste complète déjà là, cet écran (`RefreshReferenceScreen`, « Fanavaozana ny angona ») ne retélécharge que ce qui a changé depuis la dernière fois, via `?since=<date>` côté serveur. Le téléphone garde la trace de son dernier point (`SettingsStore.lastRefreshAt`) et ne l'avance que si des lignes ont vraiment été reçues.

> **Bug trouvé et corrigé le 2026-10-16** : côté serveur, le filtre utilisait `updated_at >= since`. Comme le téléphone stocke le plus grand `updated_at` reçu comme prochain point de départ, la ligne qui définissait ce maximum repassait le filtre indéfiniment — le rafraîchissement redonnait toujours les mêmes lignes au lieu de 0. Corrigé en `>` strict (`laravel_api/MobileController.php`). Détail complet dans `CLAUDE.md`.

> **Limite connue, jamais corrigée** : ni le téléchargement ni le rafraîchissement ne savent détecter une suppression côté serveur. Une Mpiandry/Fiangonana supprimée sur SaFiF reste indéfiniment en local sur le téléphone — rien dans le protocole actuel ne permet de la repérer.

> **Piège si tu retestes ça un jour** : `DatabaseHelper.searchFiangonana(query, numSinoda)` filtre par le Sinoda du Toby. Une Fiangonana de test créée dans le *mauvais* Sinoda est bien téléchargée, mais invisible dans cette recherche précise — pas un bug, juste à savoir.

### 6.3. Envoi — Alefa (`SyncService.push`)

Regroupe **toutes** les tables en attente (`is_synced = 0`) dans **une seule requête HTTP** (`POST /mobile/sync`) — succès ou échec touche le lot entier, jamais une partie synchronisée et le reste perdu. Historique de chaque tentative stocké dans la table locale `synchronisation`. En cas d'échec, rien n'est marqué envoyé ; nouvel essai possible (avec reprise automatique à délai croissant).

### 6.4. Restauration (`RestoreService.restore`)

Pour un téléphone perdu/cassé/réinitialisé : retélécharge **tout** ce que ce Toby a déjà envoyé par le passé (`GET /mobile/restore?id_toby=...`), et le réconcilie en local par `uuid` (jamais de doublon, répétable sans risque). Tout ou rien (transaction) : en cas d'échec, rien n'est modifié localement.

---

## 7. Widgets réutilisables (`lib/widgets/`)

| Widget | Rôle |
|---|---|
| `HomeTile` | Grande tuile de l'accueil (libellé + nombre optionnel). Pas d'icône — convention volontaire du projet (le texte seul porte le sens). |
| `BigButton` | Bouton d'action principal, haut et espacé (accessibilité). |
| `AppTitle` | Titre d'AppBar sur 2 lignes max, pour qu'un nom de Toby/formation long ne soit pas coupé. |
| `SaveBar` | Barre « Tehirizo » toujours visible en bas d'un formulaire, sans dépendre du défilement. |
| `AppBarTextAction` | Bouton texte dans l'AppBar (remplace une icône) — utilisé uniquement pour « Jiro » (torche) dans `scan_screen.dart`. |
| `EmptyMessage` | Message centré quand une liste est vide. |
| `InfoRow` | Ligne « libellé / valeur » d'une fiche de consultation. |
| `date_picker.dart` | Sélecteur de date uniforme, réutilisé par tous les formulaires. |

---

## 8. Utilitaires et traduction

- `lib/utils/dates.dart` — conversions de dates (format jour `YYYY-MM-DD` ↔ affichage `JJ/MM/AAAA`).
- `lib/utils/uuid.dart` — génération des `uuid` locaux.
- `lib/utils/qr_parser.dart` — extraction du numéro de carte depuis le contenu scanné.
- `lib/l10n/mg.dart` — **toutes** les chaînes de l'interface, en malgache, centralisées dans une seule classe (`Mg.xxx`). C'est la référence à consulter avant d'ajouter du texte n'importe où ailleurs dans le code, pour ne jamais dupliquer une traduction.
- `lib/theme.dart` — couleurs (`SafifColors`) et thème Material (`buildTheme()`), pensé gros contrastes/gros boutons pour des utilisateurs âgés.

---

## 9. Côté serveur (`laravel_api/`)

Rappel : **ce ne sont que des fichiers à copier** sur le vrai site Laravel existant (pas un projet autonome). Chaque fichier porte en commentaire son chemin de destination exact.

| Fichier | Rôle |
|---|---|
| `MobileController.php` | Endpoints **lecture seule** : `/mobile/toby`, `/mobile/mpiandry`, `/mobile/fiangonana`. Pagination par curseur (`after_id`) + filtre optionnel `?since=` pour le rafraîchissement incrémental. |
| `MobileApiKey.php` | Middleware : vérifie l'en-tête `X-API-Key` sur toutes les routes `/mobile/*`. |
| `SyncController.php` | `receive()` reçoit l'envoi (Alefa, upsert par `uuid`), `restore()` renvoie tout ce qui a déjà été reçu pour un Toby. |
| `sync_tables.sql` | Le schéma des 14 tables `mobile_*` côté serveur (miroir des tables locales du téléphone, voir section 3). |
| `MobileDataController.php` | **Nouveau** : la page de consultation web (lecture seule) des données déjà envoyées par un Toby. Interroge les tables `mobile_*` filtrées par `id_toby`, avec les jointures nécessaires vers les vraies tables Mpiandry/Fiangonana (`s_mpiandry`, `s_fiangonana`) pour afficher des noms plutôt que des identifiants. Pagine les sections qui peuvent grossir (25 lignes/page, un nom de paramètre d'URL distinct par section pour que les pagineurs ne se gênent pas). |
| `toby-mobile.blade.php` | La vue associée — une carte par module, tableaux Tailwind pour les listes. |
| `web.php` | Fichier complet du site, avec une seule ligne ajoutée : la route `toby.mobile`. |
| `toby-show.blade.php` | Fichier complet de la fiche Toby existante, avec un bouton « Application mobile » ajouté entre « Modifier » et « Retour ». |

### Conventions du site existant qu'il a fallu respecter

- Tout passe par `Route::middleware('auth')` ; `TeamTech`/`TeamSaisie` ne protègent que les écritures (jamais `index`/`show`) — la page de consultation étant purement lecture, elle utilise `auth` seul.
- Les identifiants sont encodés en **base64** dans les URL (`base64_encode($toby->IDS_Toby)`), pas en clair.
- Tailwind + Font Awesome, composants Blade anonymes (`@props`) comme `x-layout-base`, `x-card-borderLeft`, `x-listing-show`, `x-secondary-button`.
- Suppression d'une ressource = redemande le mot de passe du compte connecté (`validateWithBag('userDeletion', ['password' => ...])`), pas un mot de passe propre à la ressource.

---

## 10. Tests (`test/`)

219 tests automatisés. Deux éléments à connaître si tu dois en écrire un nouveau :
- `test/support/fakes.dart` — les fakes partagés (un `Fake*Service` par service réel) et `pumpScreen` (affiche un écran avec le vrai thème, en largeur téléphone 360dp, texte agrandi à 1.15).
- `test/layout_test.dart` — teste listes/formulaires à texte agrandi 1.6 pour vérifier qu'aucun titre n'est écrasé ; à faire passer un nouvel écran dedans.

L'architecture orientée services (plutôt qu'un modèle de domaine riche) existe précisément pour que ces fakes soient simples à écrire — substituer un `Fake*Service` à un écran ne nécessite jamais d'ouvrir une vraie base de données.

---

## 11. Pour aller plus loin

- **`MEMOIRE_CONTENU.md`** — tous les diagrammes UML (cas d'utilisation, séquence, classes), les règles de gestion numérotées (RG01 à RG25), le dictionnaire de données complet. C'est le document à relire pour expliquer le *pourquoi* des choix de conception.
- **`CLAUDE.md`** — le journal détaillé, daté, de chaque décision, bug trouvé et correctif, y compris ceux évoqués ici en une ligne. À consulter si une section de ce guide te semble trop résumée.
