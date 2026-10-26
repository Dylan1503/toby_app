# Endpoints Laravel pour l'app mobile Toby

Non testé (PHP absent de la machine de dev). Laravel 11.21 sur `https://web.fjkm-safif.mg`.
Ne modifie aucune route existante (`ping`, `login`, `events`, `archive`).

## Installation (sur le serveur, dossier racine du projet Laravel)

1. Copier `MobileController.php` → `app/Http/Controllers/MobileController.php`
2. Copier `MobileApiKey.php` → `app/Http/Middleware/MobileApiKey.php`
3. Ajouter à la fin de `routes/api.php` (sans `->name()`, ce fichier est chargé deux fois) :

   ```php
   use App\Http\Controllers\MobileController;
   use App\Http\Middleware\MobileApiKey;

   Route::middleware(MobileApiKey::class)->prefix('mobile')->group(function () {
       Route::get('toby', [MobileController::class, 'toby']);
       Route::get('mpiandry', [MobileController::class, 'mpiandry']);
       Route::get('fiangonana', [MobileController::class, 'fiangonana']);
   });
   ```
   (les lignes `use` vont en haut du fichier, avec les autres `use`)

4. Dans `.env`, ajouter une clé secrète longue et aléatoire (ne pas la commiter, ne pas la coller dans un chat) :

   ```
   MOBILE_API_KEY=<au moins 32 caractères aléatoires>
   ```

5. Dans `config/services.php`, ajouter dans le tableau retourné :

   ```php
   'mobile' => ['key' => env('MOBILE_API_KEY')],
   ```

6. Si le serveur met la configuration en cache, supprimer `bootstrap/cache/config.php` (ou `php artisan config:clear`).

## Test

```bash
curl -i -H "X-API-Key: <la clé>" "https://web.fjkm-safif.mg/api/mobile/toby"
curl -i -H "X-API-Key: <la clé>" "https://web.fjkm-safif.mg/api/mobile/mpiandry?limit=5"
curl -i "https://web.fjkm-safif.mg/api/mobile/toby"    # doit répondre 401
```

Réponse des listes paginées : `{"data":[...],"next_after_id":<id>|null}` ; l'app rappelle
avec `?after_id=<next_after_id>` jusqu'à `null`.

**2026-10-06** : `MobileController::page()` accepte en plus `?since=<Y-m-d H:i:s>`
(optionnel) pour n'obtenir que les lignes modifiées depuis cette date — sert
à l'actualisation incrémentale après le téléchargement initial, sans toucher
au comportement existant quand le paramètre est absent.

```bash
curl -i -H "X-API-Key: <la clé>" \
  "https://web.fjkm-safif.mg/api/mobile/mpiandry?since=2026-09-26%2000:00:00&limit=5"
```

**Testé en direct le 2026-10-16, bug trouvé et corrigé** : premier test réel
depuis le téléphone (bouton « Fanavaozana ny angona ») — a bien renvoyé des
lignes changées (3), mais relancer tout de suite après renvoyait encore
exactement les 3 mêmes lignes, au lieu de 0. Cause : le filtre utilisait
`updated_at >= since`, et le téléphone stocke comme nouveau repère le plus
grand `updated_at` reçu — donc la ligne qui définit ce maximum repasse le
filtre `>=` indéfiniment à chaque appel suivant. Corrigé en `updated_at >
since` (strict).

**Correctif redéployé et revérifié le 2026-10-16** : après recopie du
fichier corrigé, relancer le rafraîchissement deux fois de suite a bien
donné un résultat puis `0` la seconde fois (bug résolu). Confirmé ensuite de
bout en bout avec un cas réel : une Fiangonana de test créée depuis le site
SaFiF a été récupérée par « Fanavaozana ny angona » puis retrouvée dans
l'app via la recherche Adidy — à condition d'être créée avec le même
`Num_Sinoda` que le Toby de test (sinon elle est bien téléchargée, mais
invisible dans cette recherche précise qui filtre par Sinoda — ce n'est pas
un bug, juste une contrainte à connaître pour refaire ce genre de test).
Ligne de test supprimée ensuite du site.

## Réception des données saisies (`POST /api/mobile/sync`)

1. Exécuter `sync_tables.sql` dans phpMyAdmin, une requête `CREATE TABLE` à la
   fois. Ce sont de nouvelles tables ; aucune table existante n'est modifiée.
2. Copier `SyncController.php` → `app/Http/Controllers/SyncController.php`.
3. Dans `routes/api.php`, ajouter `use App\Http\Controllers\SyncController;` en
   haut, et dans le groupe `mobile` déjà présent :
   ```php
   Route::post('sync', [SyncController::class, 'receive']);
   Route::get('restore', [SyncController::class, 'restore']);
   ```

**Testé en direct le 2026-09-28** (un envoi de test, une ligne par table, avec
un `id_mpiandry` réel). Premier essai en échec : `SQLSTATE[22007]`, MySQL
refusait `2026-09-28T08:00:00Z` (l'app envoie de l'ISO 8601) pour la colonne
`DATETIME` `presence_mpiandry.date_entree`. Corrigé par
`SyncController::normalizeDate`, qui convertit chaque date/heure reçue au
format MySQL avant l'écriture. Après correctif : `200 OK`, les 6 lignes
vérifiées dans phpMyAdmin puis supprimées à la main. La transaction annule
tout en cas d'échec : le premier essai raté n'a laissé aucune ligne orpheline.

Limite connue, non corrigée : une ligne mal formée (mauvais uuid, liste
absente) répond `500`, comme une vraie panne serveur — le téléphone la
retentera donc inutilement au lieu d'abandonner tout de suite. Sans
conséquence tant que l'app envoie des données bien formées, ce qui est le cas.

**2026-10-02** : ajout de trois tables (`mobile_toby_tantara`, `mobile_birao`,
`mobile_dirigeant_toby`) pour l'identité du Toby — histoire, bureau (7 postes
fixes) et dirigeants successifs. Même mécanisme que le reste : exécuter les
nouvelles requêtes `CREATE TABLE` de `sync_tables.sql`, aucun redéploiement de
route nécessaire (`SyncController::TABLES` les reconnaît déjà).

**Testé en direct le 2026-10-02**, d'abord par curl (`id_toby=4`, une ligne
par nouvelle table), puis — fait notable — **premier envoi réel depuis le
téléphone** pour toute la synchronisation (pas seulement ces 3 tables) :
`200 OK`, historique `Voalefa`. Comme le téléphone de test avait accumulé des
données non envoyées depuis les sessions précédentes (malades, formations,
biens, présences), cet envoi les a toutes poussées d'un coup vers le serveur.
Nettoyage à faire (rien de réel n'existe encore pour ce Toby en production) :

```sql
DELETE FROM mobile_malade WHERE id_toby = 4;
DELETE FROM mobile_formation WHERE id_toby = 4;
DELETE FROM mobile_presence_mpiandry WHERE id_toby = 4;
DELETE FROM mobile_presence_formation WHERE id_toby = 4;
DELETE FROM mobile_bien_permanent WHERE id_toby = 4;
DELETE FROM mobile_bien_non_permanent WHERE id_toby = 4;
DELETE FROM mobile_toby_tantara WHERE id_toby = 4;
DELETE FROM mobile_birao WHERE id_toby = 4;
DELETE FROM mobile_dirigeant_toby WHERE id_toby = 4;
```

**2026-10-06** : ajout de deux tables (`mobile_type_adidy`, `mobile_adidy_versement`)
pour l'Adidy des Mpiandry — chaque Toby définit librement ses types (nom,
unité, périodicité purement informative, cible annuelle tapée à la main), et
des versements à n'importe quel rythme s'additionnent vers cette cible.
Même mécanisme que `presence_formation`/`formation_uuid` : un versement envoie
`type_adidy_uuid` (pas d'id local) car le type lié n'a pas forcément encore
d'identifiant serveur au moment de l'envoi. Exécuter les nouvelles requêtes
`CREATE TABLE` de `sync_tables.sql` ; aucun redéploiement de route nécessaire
(`SyncController::TABLES` les reconnaît déjà, comme pour l'identité du Toby).
**Testé en direct le 2026-10-06** (curl, `id_toby=4`, une ligne `type_adidy` +
une ligne `adidy_versement` liée par `type_adidy_uuid`) : `200 OK`, les deux
acceptées, lignes de test supprimées ensuite. `type_adidy` a ensuite reçu deux
colonnes en plus le même jour, chacune testée par curl puis déployée de la
même façon (`ALTER TABLE` + ajout dans `SyncController::TABLES`) :
`mois_concerne` (le mois qu'un versement mensuel couvre, distinct de sa date
de paiement) et `cible_repetee` (une cible mensuelle qui se répète chaque
mois, ex. 1 akoho/mois, au lieu d'une somme annuelle cumulée). L'Adidy côté
Fiangonana a aussi été construit le même jour — mêmes tables, pas de nouvelle
route, juste une recherche par nom côté app au lieu d'un scan QR.

**2026-10-07** : nouveaux champs modifiables côté app pour Marary, Fananana et
Fiofanana (chacun avec sa propre condition de verrouillage — malade sorti,
bien repris, formation déjà commencée) — aucune table ni colonne serveur en
plus, une modification remet simplement la ligne existante à envoyer
(`is_synced = 0`, même `uuid`), donc `SyncController::receive` la traite comme
une mise à jour normale (`updateOrInsert` sur le `uuid`), pas de doublon.

**Premier envoi réel complet depuis le téléphone le 2026-10-07** (14 lignes en
attente, accumulées sur plusieurs sessions de test — malades, biens,
formations, types et versements d'adidy, certains modifiés depuis leur
création) : `200 OK`, historique `Voalefa`. Nettoyage fait (rien de réel
n'existe encore pour ce Toby en production) :

```sql
DELETE FROM mobile_malade WHERE id_toby = 4;
DELETE FROM mobile_bien_permanent WHERE id_toby = 4;
DELETE FROM mobile_bien_non_permanent WHERE id_toby = 4;
DELETE FROM mobile_formation WHERE id_toby = 4;
DELETE FROM mobile_presence_formation WHERE id_toby = 4;
DELETE FROM mobile_presence_mpiandry WHERE id_toby = 4;
DELETE FROM mobile_toby_tantara WHERE id_toby = 4;
DELETE FROM mobile_birao WHERE id_toby = 4;
DELETE FROM mobile_dirigeant_toby WHERE id_toby = 4;
DELETE FROM mobile_adidy_versement WHERE id_toby = 4;
DELETE FROM mobile_type_adidy WHERE id_toby = 4;
```

**2026-10-07** : Financement construit — trois nouvelles tables (`mobile_depense`,
`mobile_type_entree`, `mobile_entree_financiere`). Pas de lien automatique avec
l'Adidy (abandonné en cours de conception : trop dépendant d'une notion « ce
type est de l'argent » qui n'existe pas dans le modèle libre de l'Adidy) —
chaque Toby définit à la place ses propres types de rentrée (`type_entree`,
même principe que `type_adidy` : nom, montant attendu facultatif, et un
`lien` qui fixe comment un versement compte : `malade_mensuel` (loyer, suivi
mois par mois pendant le séjour — pas l'année civile comme pour l'Adidy, le
suivi s'arrête à la sortie du malade), `malade_ponctuel` (droits d'admission,
une fois) ou `libre` (dons, cotisations — pas liés à un malade). Même
mécanisme `*_uuid` que `presence_formation`/`adidy_versement` : un versement
envoie `type_entree_uuid` et, s'il est lié à un malade, `malade_uuid` (le
malade créé sur le téléphone n'a pas forcément encore d'identifiant serveur).
Exécuter les nouvelles requêtes `CREATE TABLE` de `sync_tables.sql` ; aucun
redéploiement de route nécessaire (`SyncController::TABLES` les reconnaît
déjà). **Testé en direct le 2026-10-07** (curl, `id_toby=4`, une ligne par
nouvelle table — `type_entree` + `entree_financiere` liée par
`type_entree_uuid` + `depense`) : `200 OK`, les 3 uuid acceptés, lignes de
test supprimées ensuite.

**2026-10-07 (plus tard, même jour)** : Financement simplifié après retour de
l'utilisateur sur le téléphone de test — le système de « karazany » (`type_entree`,
un type à créer avant de pouvoir enregistrer le moindre don) jugé trop lourd
pour un simple don. `mobile_type_entree` supprimée ; `mobile_entree_financiere`
perd `type_entree_uuid`, sa colonne `source` est renommée `nom`, et elle gagne
`motif` — une rentrée libre s'enregistre directement avec nom (qui) et motif
(pourquoi), comme une dépense. Nouvelle table `mobile_financement_config`
(même principe que `mobile_toby_tantara` : une fiche par Toby) qui remplace
les types liés à un malade par deux montants facultatifs et fixes : loyer
mensuel et droit d'admission — un Toby qui ne remplit ni l'un ni l'autre n'a
simplement rien à suivre côté malade. Exécuter les nouvelles requêtes de
`sync_tables.sql` (un `DROP TABLE`, un `ALTER TABLE`, un `CREATE TABLE`) ;
recopier aussi `SyncController.php` (la liste `TABLES` a changé). Aucune
donnée réelle existante pour ce Toby (lignes de test déjà nettoyées), rien à
migrer. **Testé en direct le 2026-10-07** (curl, `id_toby=4`, une ligne
`entree_financiere` (rentrée libre avec `nom`/`motif`) + une ligne
`financement_config`) : `200 OK`, les 2 uuid acceptés, lignes de test
supprimées ensuite.

## Restauration des données d'un Toby (`GET /api/mobile/restore`)

**2026-10-08** : jusqu'ici, l'app ne retéléchargeait jamais ses propres
données après les avoir envoyées — un téléphone perdu, cassé, ou juste
réinstallé perdait tout l'historique local pour de bon, même ce qui était
déjà bien arrivé sur le serveur. `SyncController::restore()` répond à cette
lacune : pour un `id_toby` donné, renvoie toutes les lignes déjà reçues,
table par table, dans le même format que l'envoi (réutilise directement
`SyncController::TABLES`, aucune liste de colonnes dupliquée). Déclenché à
la main par le gérant (bouton « Restaurer » dans l'écran Alefa de l'app),
jamais automatique ; peut être relancé sans risque de doublon, la restauration
reconnaît par `uuid` ce qui est déjà là localement.

```bash
curl -i -H "X-API-Key: <clé>" \
  "https://web.fjkm-safif.mg/api/mobile/restore?id_toby=4"
```

Réponse : un objet JSON avec une clé par table (`malade`, `formation`,
`presence_mpiandry`, `presence_formation`, `toby_tantara`, `birao`,
`dirigeant_toby`, `type_adidy`, `adidy_versement`, `depense`,
`entree_financiere`, `financement_config`, `bien_permanent`,
`bien_non_permanent`), chacune une liste de lignes avec leur `uuid`.

Point d'attention réglé côté serveur : `presence_mpiandry.date_entree`/
`date_sortie` sont des `DATETIME` MySQL naïfs ("2026-09-28 08:00:00"), alors
que le téléphone les a envoyés — et doit les relire — en ISO 8601 UTC
("2026-09-28T08:00:00Z"). Sans le "Z", Dart interpréterait la valeur comme
une heure locale et non UTC, décalant l'heure affichée. `denormalizeDate()`
reconstruit donc le "Z" pour ces deux colonnes précises avant de répondre
(toutes les autres dates sont de simples `DATE`, sans ce problème).

**Testé en direct le 2026-10-08** : curl (`id_toby=4`, après un envoi de test
avec une ligne `presence_mpiandry` — a confirmé que `denormalizeDate()`
reconstruit bien le "Z" UTC) puis, surtout, **test réel depuis le
téléphone** : un malade et une dépense créés uniquement côté serveur (jamais
vus par ce téléphone) sont apparus correctement après un tap sur
« Restaurer » — nom, date, montant tous corrects, et le solde Financement
recalculé en conséquence. Un premier essai avec un `id_mpiandry` de test
inexistant dans les vraies données de référence du téléphone a levé une
`FOREIGN KEY constraint failed` : la transaction a bien tout annulé (rien
inséré en partie), l'app a affiché l'erreur avec un bouton « Andramo indray »
fonctionnel. Après correction de la donnée de test, la restauration a
réussi. Lignes de test supprimées ensuite des deux côtés.

## Page de consultation web des données reçues (`mobile_*`)

**2026-10-15** : page en lecture seule, un Toby à la fois, pour voir ce que
l'app a déjà envoyé (`mobile_*`) sans passer par phpMyAdmin. Protégée par le
même middleware `auth` que le reste du site, sans `TeamTech`/`TeamSaisie`
(pure consultation, comme `toby.show`). Pas de pagination côté serveur : les
volumes par Toby restent modestes (confirmé par les tests réels jusqu'ici),
à revoir si un Toby accumule un très gros volume un jour.

1. Copier `MobileDataController.php` → `app/Http/Controllers/MobileDataController.php`
2. Copier `toby-mobile.blade.php` → `resources/views/toby/toby-mobile.blade.php`
3. Remplacer entièrement `routes/web.php` par `web.php` (fourni ici, dans ce même dossier — c'est le fichier complet du site, avec une seule ligne ajoutée dans le groupe `TobyController`, juste après `toby.sp`). **Sauvegarder l'original avant de remplacer.**
4. Remplacer entièrement `resources/views/toby/toby-show.blade.php` par `toby-show.blade.php` (fourni ici) — un bouton « Application mobile » ajouté entre « Modifier » et « Retour ». **Sauvegarder l'original avant de remplacer.**
   Attention : cette vue ne reçoit **pas** de variable `$id` (`TobyController::show()` ne passe que `toby` et `route`) — le lien encode donc lui-même `base64_encode($toby->IDS_Toby)`, comme le fait déjà `TobyController::listingData()` pour les liens de la liste. Pas de changement nécessaire côté `TobyController`.

**Testé en direct le 2026-10-15** (`id_toby=4`, le Toby de test) : les 14
requêtes (toutes les tables `mobile_*`, jointures comprises vers
`s_mpiandry`/`s_fiangonana`/`mobile_formation`/`mobile_type_adidy`/
`mobile_malade`) ont fonctionné du premier coup, zéro erreur SQL. Premier
essai en échec : `ParseError` à la compilation de `toby-mobile.blade.php`
(ligne 37), un guillemet échappé (`\"Tenin'Andriamanitra\"`) dans un attribut
de composant Blade déjà entre guillemets — Blade ne « dés-échappe » pas ce
`\"`, ça produit du PHP invalide à cet endroit précis, et l'erreur ne
remonte qu'au prochain `@endif` rencontré (très trompeur : le message
pointait la fin du fichier, pas la vraie ligne fautive). Corrigé en
remplaçant par des apostrophes PHP (`'Tenin\'Andriamanitra'`), seule
occurrence de ce problème dans le fichier. Après correctif : page affichée
avec succès, toutes les sections visibles.

**Vérifiée avec de vraies données le 2026-10-15** : un malade (avec
fiangonana, loyer d'octobre et droit d'admission payés), un don (bien non
permanent avec donateur), une présence de formation (scan d'un vrai Mpiandry
du Sinoda), un versement Adidy Mpiandry et un versement Adidy Fiangonana
(les deux jointures `s_mpiandry`/`s_fiangonana`), et l'identité du Toby
(Tantara — y compris le champ `Tenin'Andriamanitra` à l'origine du bug
corrigé ci-dessus, Birao, un nouveau dirigeant) créés sur le téléphone de
test et envoyés via Alefa (24 lignes, `200 OK`). Affichage confirmé correct
sur la page web. Nettoyage à faire ensuite (comme après chaque test réel) :
supprimer ces lignes de `id_toby=4`.

**2026-10-19** : pagination ajoutée à chaque section qui peut s'accumuler
avec les années (Marary, Fahatongavana Mpiandry, Fiofanana + ses présences,
Fananana, Karazana Adidy, Fandoavana Adidy, Ray aman-dreny, Vola
nivoaka/niditra — 11 sections), 25 lignes par page, chacune avec son propre
paramètre d'URL (`?malades=2`, `?pm=3`...) pour que les pagineurs ne se
gênent pas entre eux sur une même page. Birao (7 postes fixes), Tantara et
la config Financement n'ont jamais besoin de pagination (une seule fiche ou
un nombre de lignes fixe), inchangés. À recopier : `MobileDataController.php`
et `toby-mobile.blade.php` (les deux fichiers, remplacement complet comme
d'habitude). Non testé en conditions réelles (peu de données actuellement
pour le Toby de test — rien à paginer encore), mais le code suit exactement
le même schéma que la pagination déjà en production ailleurs sur le site
(`TobyController::index`, `$toby->links()`), donc risque faible.

**2026-10-19 — heure affichée fausse sur la section Fahatongavan'ny Mpiandry,
corrigé** : `mobile_presence_mpiandry.date_entree`/`date_sortie` sont les
seules colonnes de toute la base à porter une vraie heure (pas juste un
jour), stockées par le téléphone en **UTC pur** (`DateTime.now().toUtc()`,
jamais en heure locale — l'app ne convertit qu'à l'affichage). La page les
affichait brutes, donc en UTC : un scan fait à 11h00 à Madagascar (UTC+3)
apparaissait comme « 08:00 ». Corrigé par `MobileDataController::toMadagascar()`
(`Carbon::parse($valeur, 'UTC')->setTimezone('Indian/Antananarivo')`),
appliqué via `->through()` sur la pagination de cette section uniquement —
les autres sections n'ont que des dates sans heure, pas concernées. À
recopier : `MobileDataController.php` et `toby-mobile.blade.php`.

## Adidy en argent dans le Financement

**2026-10-26** : ce qui avait été abandonné le 2026-10-07 (voir plus haut,
faute de notion « ce type est de l'argent ») est maintenant en place. Un
type d'adidy peut être marqué payé en Ariary (`est_argent`) ; chacun de ses
versements crée sur le téléphone une rentrée `entree_financiere` liée par
`versement_uuid` (une seule par versement, index UNIQUE), qui entre donc
dans le solde, la liste des rentrées et la synchro comme un loyer. Le serveur
ne calcule aucun solde : rien d'autre à changer que la liste des colonnes
et le libellé de la page web.

**Ordre de déploiement — serveur d'abord, application ensuite** : un
téléphone à jour qui envoie vers un serveur pas encore mis à jour verrait
`est_argent` et `versement_uuid` ignorés sans erreur (liste blanche
`TABLES`), puis perdus à la prochaine restauration.

1. Exécuter `adidy_argent.sql` (deux `ALTER TABLE`, aussi reportés à la fin
   de `sync_tables.sql`).
2. Recopier `SyncController.php` (`TABLES` : `est_argent`, `versement_uuid`).
3. Recopier `MobileDataController.php` (« Vola niditra » : libellé
   « Adidy — <type> » pour une rentrée issue d'un versement).
4. Diffuser ensuite la nouvelle version de l'application.

Point d'attention : un téléphone resté sur une **ancienne** version qui
ferait « Restaurer » après l'étape 1 recevrait `est_argent` dans
`type_adidy`, colonne inconnue de sa base locale — la restauration échouerait
entièrement (transaction annulée, rien de perdu). Mettre l'application à jour
sur ce téléphone avant de restaurer.

## À faire ensuite (non inclus)

- **Photos d'identité du Toby** (le lieu/bâtiment, demandé par l'organisme d'accueil le 2026-10-20) : rien de codé. Demanderait un nouveau mécanisme d'envoi de fichiers binaires (`SyncService.push()` actuel ne transporte que du JSON structuré), un espace de stockage dédié côté serveur, et un choix à trancher sur leur prise en charge ou non par `SyncController::restore()`. Reporté faute de temps disponible en fin de stage.
