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

**2026-10-27 — tableaux éclatés en une page par section, et colonne « Iza »
corrigée sur Vola niditra.** Deux retours directs d'un test sur téléphone :

1. *Surcharge visuelle sur petit écran* : les 11 sections paginées (Ray
   aman-dreny, Marary, Fahatongavan'ny Mpiandry, Fiofanana + ses présences,
   Fananana maharitra, Fanomezana, Karazana Adidy, Fandoavana Adidy, Vola
   nivoaka, Vola niditra) étaient toutes affichées en même temps sur la page
   `toby-mobile`, chacune avec son tableau complet — illisible sur téléphone
   (colonnes tronquées au bord de l'écran, scroll horizontal peu visible).
   Remplacé par une carte-lien par section (icône, titre, badge de comptage)
   vers une page dédiée, une seule table à la fois. `Birao`, `Tantara` et la
   config Financement restent sur la page principale (ni des tableaux, ni
   volumineux). Les définitions (requête + colonnes) vivent une seule fois
   dans `MobileDataController::sections()`, utilisées à la fois pour les
   compteurs de la page principale et le contenu de la page détail — plus de
   paramètres de pagination par section (`?malades=2`...), chaque page détail
   a la sienne par défaut (`?page=2`).
2. *Colonne « Iza » vide pour une rentrée d'Adidy en argent* : la requête de
   `Vola niditra` joignait déjà `mobile_adidy_versement`/`mobile_type_adidy`
   pour le libellé du type (« Adidy — Vola »), mais jamais `s_mpiandry`/
   `s_fiangonana` pour le payeur — alors que l'app calcule déjà cette valeur
   côté Flutter (`EntreeFinanciereService.listFidirana`, jointure identique).
   Corrigé en ajoutant ces deux jointures et en calculant `qui` dans le
   `transform` de la section (payeur pour une rentrée d'Adidy, `nom` pour une
   rentrée libre, vide pour loyer/droit d'admission — liés à un malade déjà
   affiché dans sa propre colonne).

À recopier : `MobileDataController.php` (remplacement complet),
`toby-mobile.blade.php` (remplacement complet), `toby-mobile-detail.blade.php`
(**nouveau fichier**, dans `resources/views/toby/`), et `web.php`
(remplacement complet — une route ajoutée, `toby.mobile.detail`, juste après
`toby.mobile`).

**Testé en direct le 2026-10-27** : la colonne « Iza » affiche bien le payeur
(« RAKOTONJANAHARY Pascal ») sur une ligne Adidy — Vola. Deux lignes
Hofan-trano affichaient toujours « — » dans « Marary mifandray », alors que
la section Marary de la page principale indique 0 malade pour ce Toby :
`malade_uuid` est renseigné sur ces deux lignes mais pointe vers un malade
qui n'existe plus côté serveur (données de test orphelines, probablement
d'avant une réinstallation de l'app qui a réinitialisé la base locale — pas
un bug de jointure). Corrigé en fusionnant « Marary mifandray » et « Iza » en
une seule colonne « Mifandray amin'ny » (une rentrée n'est jamais les deux à
la fois), qui reste simplement « — » pour un malade introuvable plutôt que
d'avoir deux colonnes à moitié vides pour les lignes Adidy/libres. À
recopier à nouveau : `MobileDataController.php`.

**Testé en direct le 2026-10-27 (suite)** : « Mifandray amin'ny » affiche bien
MANOVOSOA sur une ligne Hofan-trano et RAKOTONJANAHARY Pascal sur la ligne
Adidy — Vola ; une ligne Hofan-trano reste à « — », confirmant l'hypothèse
des données de test orphelines (pas un bug). Nouveau retour sur ces mêmes
captures : sur téléphone, le tableau de la page détail restait illisible
même seul sur sa page — une valeur à plusieurs mots (« Hofan-trano —
2026-10 ») se coupe au milieu dans une colonne trop étroite. Remplacé par une
fiche par ligne (« libellé : valeur » empilés verticalement) dans
`toby-mobile-detail.blade.php`, qui sert les 11 sections : correctif
appliqué partout d'un coup. À recopier : `toby-mobile-detail.blade.php`.

**2026-10-27 — présences aux formations regroupées sous leur formation.**
Demandé en direct : la section « Fahatongavana amin'ny Fiofanana » listait
chaque présence à plat (Fiofanana, Mpiandry, Daty), répétant le titre de la
formation sur chaque ligne. Remplacé par un lien sur chaque formation (dans
la section « Fiofanana ») vers la liste de ses seuls présents — plus de
section globale à part. Mécanique générique ajoutée pour ça : une section
peut définir `rowLink` (en plus de `query`/`columns`/`transform`), une
fonction `($row, $id) => url`, appliquée après `transform` dans `detail()` ;
la vue `toby-mobile-detail` rend alors la fiche entière comme un lien plutôt
qu'un `<div>`. Nouvelle méthode `MobileDataController::formationPresences()`
+ route `toby.mobile.formation.presences` (`/toby/{id}/mobile/formations/
{formationUuid}/presences`), construites à la main (pas via `sections()`,
puisqu'il faut un paramètre en plus de l'id du Toby). Le bouton Retour de la
page détail suit maintenant `$backUrl` (passé par le contrôleur : la page
principale pour les sections normales, la liste des formations pour la liste
de présents d'une formation) au lieu de toujours revenir à la page
principale. À recopier : `MobileDataController.php`,
`toby-mobile-detail.blade.php`, `web.php` (remplacement complet — une route
ajoutée).

**2026-10-27 — fiches trop hautes sur les sections à beaucoup de colonnes.**
Confirmé en direct : Fiofanana (devenue liste de formations + lien vers les
présents) est bonne, n'y plus toucher. Mais le format « un champ par ligne »
des autres sections prend beaucoup de place dès que la section a 5+ colonnes
(Karazana Adidy en a 7). Remplacé par un format titre + détails dans
`toby-mobile-detail.blade.php` : la première colonne de chaque section (déjà
la plus identifiante — nom, mpiandry, type de rentrée...) sert de titre en
gras, le reste tient sur une seule ligne grise séparée par « · ». Rien de
caché, juste plus compact (ex. Karazana Adidy : 7 lignes → 2 lignes par
fiche). À recopier : `toby-mobile-detail.blade.php`.

**2026-10-27 — retour au tableau, mais large plutôt que contraint à
l'écran.** Après deux essais écartés en direct (tableau 100% large : colonnes
tassées, texte coupé au milieu ; fiches empilées : lisible mais trop long),
demandé de revenir à un tableau classique en acceptant le défilement
horizontal, à condition que le contenu ne soit plus tassé. Corrigé en
retirant `w-full` sur `<table>` et en ajoutant `white-space: nowrap` sur les
cellules : le tableau n'est plus contraint à la largeur de l'écran, chaque
colonne garde sa largeur naturelle, `overflow-x-auto` (déjà utilisé ailleurs
sur ce site) ajoute le défilement horizontal à la place de la compression.
Le clic sur une formation (vers ses présents) passe d'une fiche enveloppée
dans `<a>` à un `onclick` sur `<tr>` (`<a>` ne peut pas envelopper une
ligne de tableau en HTML valide). À recopier : `toby-mobile-detail.blade.php`.

**2026-10-27 — retour au format titre + détails.** Le tableau large à
défilement horizontal ci-dessus touchait aussi Fiofanana (vue partagée) alors
que cette section avait été validée telle quelle juste avant ; retour
demandé au format précédent (titre en gras + détails sur une ligne grise)
pour toutes les sections. À recopier : `toby-mobile-detail.blade.php`.

**2026-10-27 — Fahatongavan'ny Mpiandry regroupée par séjour, comme l'app.**
Demandé en direct : afficher cette section comme le fait déjà l'app
(`PresenceService.groupStays`/`historyGroups`,
`lib/screens/presents_screen.dart`) — un groupe par (jour d'arrivée, jour de
départ) plutôt qu'une ligne par mpiandry. `MobileDataController::detail()`
redirige maintenant ce cas particulier vers `presencesMpiandryGrouped()`
(même logique de regroupement, même format de titre « 26/10/2026 → Mbola
eto » ou « 26/10/2026 → 28/10/2026 », même tri — plus récent d'abord, en
cours avant terminé) et une vue dédiée, `toby-mobile-presences.blade.php`
(pas le même gabarit que `toby-mobile-detail.blade.php` : ici chaque groupe a
son titre et sa propre liste de membres). Pas de pagination, comme l'app
elle-même n'en a pas sur cet écran. La carte-lien de la page principale (et
son compteur) ne changent pas. À recopier : `MobileDataController.php`
(remplacement complet) et le nouveau fichier `toby-mobile-presences.blade.php`
(dans `resources/views/toby/`). Non testé en conditions réelles à l'écriture
de cette note.

**Testé en direct le 2026-10-27** : `ParseError` à la compilation de
`toby-mobile-presences.blade.php` — même piège déjà rencontré et corrigé le
2026-10-15 sur `toby-mobile.blade.php` (voir plus haut) : un guillemet
échappé (`:titre="\"Fahatongavan'ny Mpiandry\""`) dans un attribut de
composant Blade déjà entre guillemets. L'erreur ne remonte qu'au prochain
`@endif` rencontré (trompeur : le message pointait la fin du fichier, pas la
vraie ligne fautive). Corrigé en utilisant des apostrophes PHP à la place
(`:titre="'Fahatongavan\'ny Mpiandry'"`). À recopier :
`toby-mobile-presences.blade.php`.

**2026-10-27 — Marary : liste allégée au nom seul, fiche complète en lien.**
Demandé en direct, même logique que Fiofanana→présents : la liste "Marary"
n'affiche plus que le nom (`columns` réduit à `Anarana`), chaque ligne est un
lien (`rowLink`) vers `MobileDataController::maladeDetail()` — une fiche
complète, mêmes champs et mêmes libellés que l'app (`MaladeDetailScreen`,
`lib/l10n/mg.dart` `Mg.storedValue` pour Lahy/Vavy/Tsy manambady...). Statut
en tête de fiche : « Mbola eto » (encore présent) ou « Nivoaka ny
{date} » — même mapping que `PresenceGroup`/`exitedOn` côté app. Lecture
seule, pas de bouton « enregistrer sortie » (cette page est de la
consultation). Nouveau fichier `toby-mobile-malade.blade.php` + méthode
`maladeDetail()` + helper `storedValueLabel()` dans `MobileDataController.php`
+ route `toby.mobile.malade` (`/toby/{id}/mobile/malades/{maladeUuid}`) dans
`web.php`. À recopier : `MobileDataController.php` (remplacement complet),
`web.php` (remplacement complet), et le nouveau fichier
`toby-mobile-malade.blade.php` (dans `resources/views/toby/`). Non testé en
conditions réelles à l'écriture de cette note.

**2026-10-28 — Ray aman-dreny et Birao : même traitement que Marary.**
Demandé en direct : deux champs invisibles côté web jusqu'ici — Contact/
Mpitandrina/Mpiandry pour un dirigeant, et carrément toute la fiche d'un
poste du Birao en dehors de Poste/Anarana/Fiangonana/Contact.
- **Ray aman-dreny** : liste réduite à nom + statut en une phrase
  ("Nanomboka ny {date}" ou "{début} - {fin}", comme `DirigeantsScreen`),
  clic → fiche complète (`dirigeantDetail()`, mêmes champs que
  `DirigeantDetailScreen`). Généricité du gabarit `toby-mobile-detail.blade.php`
  étendue : un libellé de colonne vide n'affiche plus de « : » devant (le
  statut est déjà une phrase complète).
- **Birao** : plus un tableau sur la page principale — poste + nom du
  titulaire (ou « Mbola tsy voafeno. »), comme `BiraoScreen`, toujours les
  7 postes dans l'ordre fixe de l'app même sans ligne reçue. Clic → fiche du
  poste (`biraoDetail()`, mêmes champs que `BiraoFormScreen`, en lecture
  seule). Nouvelle constante `BIRAO_POSTES`.

Nouveaux fichiers : `toby-mobile-dirigeant.blade.php`,
`toby-mobile-birao.blade.php`. Nouvelles routes : `toby.mobile.dirigeant`,
`toby.mobile.birao`. À recopier : `MobileDataController.php`
(remplacement complet), `web.php` (remplacement complet),
`toby-mobile.blade.php` (remplacement complet),
`toby-mobile-detail.blade.php` (remplacement complet), et les deux nouveaux
fichiers ci-dessus.

**2026-10-28 — Karazana Adidy : même traitement, flag "Vola" enfin visible.**
Même logique que Marary/Ray aman-dreny : liste réduite à nom + un résumé en
une phrase (périodicité · cible, comme `AdidyTypesScreen`), clic → fiche
complète (`typeAdidyDetail()`, mêmes champs conditionnels que
`AdidyTypeDetailScreen` — Singa affiché seulement si renseigné, "Vola
(Ariary)" seulement si `est_argent`). Le flag RG25 (`est_argent`), en place
côté base et app depuis le 2026-10-26 mais jamais affiché sur le web
jusqu'ici, est enfin visible. Ajout web-only, sans équivalent app : "Mbola
mihatra" (actif/inactif), que l'app montre seulement via la présence du
bouton "Esory", absent sur cette page de consultation. Nouveau fichier
`toby-mobile-type-adidy.blade.php`, nouvelle route `toby.mobile.type-adidy`.
À recopier : `MobileDataController.php` (remplacement complet), `web.php`
(remplacement complet), et le nouveau fichier ci-dessus. Non testé en
conditions réelles à l'écriture de cette note.

**2026-10-28 — Tantara : juste un lien sur la page principale.** Même
remarque que pour les autres sections : tout afficher d'entrée (5 champs)
surchargeait la page principale. La page principale ne montre plus qu'une
carte-lien "Tantara" (+ l'état vide si rien n'a encore été envoyé), tous les
champs vivent sur `tantaraDetail()` / `toby-mobile-tantara.blade.php`
(nouveau fichier), route `toby.mobile.tantara`. **Piège d'ordre de routes à
retenir** : cette route (`/toby/{id}/mobile/tantara`) doit être déclarée
**avant** la route générique `/toby/{id}/mobile/{section}` dans `web.php`,
sinon Laravel matche la générique en premier (son motif `[a-z-]+` couvre
aussi "tantara") et `detail()` répond 404, puisque "tantara" n'existe pas
comme clé dans `sections()` — repéré avant déploiement en relisant l'ordre
du fichier, pas en le testant en prod. À recopier : `MobileDataController.php`
(remplacement complet), `web.php` (remplacement complet), et le nouveau
fichier `toby-mobile-tantara.blade.php`. Non testé en conditions réelles à
l'écriture de cette note.

**2026-10-28 — Fahatongavan'ny Mpiandry : résumé seulement, détail du
séjour sur sa propre page.** Demandé en direct, des deux côtés (app et
site) : la liste des groupes ne montre plus que la date + le nombre de
mpiandry ; la liste des membres d'un séjour vit sur sa propre page. Côté
app : `_GroupCard` (`lib/screens/presents_screen.dart`) devient une ligne
cliquable, nouveau `PresenceGroupDetailScreen`
(`lib/screens/presence_group_detail_screen.dart`) affiche les membres —
244 tests passent, `flutter analyze` clean, non testé sur le téléphone à
l'écriture de cette note. Côté site : extrait la construction des groupes
dans `presenceGroupsFor()` (partagée par `presencesMpiandryGrouped()`,
résumés, et la nouvelle `presencesMpiandryGroupDetail()`, un seul groupe en
détail) — un groupe n'a pas d'identifiant stocké (recalculé à chaque
requête, comme `formationPresences()`), donc l'URL encode directement
`(entryDay, exitDay)`, `exitDay` valant le mot réservé `mbola-eto` pour un
séjour en cours. Nouveau fichier :
`toby-mobile-presences-group.blade.php`. Nouvelle route :
`toby.mobile.presences.group`. À recopier (site) :
`MobileDataController.php` (remplacement complet), `web.php` (remplacement
complet), `toby-mobile-presences.blade.php` (remplacement complet), et le
nouveau fichier ci-dessus. Non testé en conditions réelles à l'écriture de
cette note.

**2026-10-28 — Noms de Mpiandry cliquables vers leur fiche du site.** Demandé
en direct : dans Fahatongavan'ny Mpiandry (détail d'un séjour) et
Fahatongavana amin'ny Fiofanana (présents d'une formation), le nom d'un
Mpiandry mène maintenant à sa fiche (`mpiandry.show`, celle déjà utilisée par
le système de présence existant du site) — même convention d'id en base64
que partout ailleurs, confirmée dans `MpiandryController::show()`
(`base64_decode($id)`) avant d'écrire le lien, pour ne pas répéter l'erreur
« `$id` absent de la vue » déjà rencontrée par le passé sur ce projet (voir
plus haut). `toby-mobile-detail.blade.php` gagne un flag optionnel par
colonne, `raw` : son `render` construit lui-même du HTML sûr (le lien,
échappé à la main avec `e()` dans le contrôleur) au lieu d'un texte à
échapper automatiquement — utilisé par `formationPresences()` pour sa
colonne Mpiandry. `presenceGroupsFor()` ajoute un lien par membre, rendu
dans `toby-mobile-presences-group.blade.php`.

**Testé en direct le 2026-10-28** : `ParseError` à la compilation de
`toby-mobile-detail.blade.php:68`, "unexpected token else" — plusieurs
`@if`/`@else`/`@endif` (le choix raw/échappé, plus le `:` conditionnel du
libellé) condensés sur une seule ligne. Corrigé en résolvant le HTML de
chaque colonne (raw ou échappé via `e()`) dans un bloc `@php` avant de
l'afficher avec un seul `{!! !!}`, plutôt que d'enchaîner plusieurs
directives sur une ligne — plus robuste, et revient au même résultat pour
les colonnes non-`raw` (`e()` fait la même chose que l'échappement
automatique de `{{ }}`). À recopier : `MobileDataController.php`
(remplacement complet), `toby-mobile-detail.blade.php` (remplacement
complet), `toby-mobile-presences-group.blade.php` (remplacement complet).

**2026-10-28 — noms de Mpiandry en boutons, pas en liens texte bleus.**
Demandé en direct : même style que les boutons déjà présents sur le site
(ex. "Retour"), pas un lien texte souligné. Dans
`toby-mobile-presences-group.blade.php` (pure Blade), le nom est
maintenant enveloppé dans le vrai composant `<x-secondary-button>` —
aucune supposition sur son rendu, il est réutilisé tel quel. Dans
`formationPresences()` (construit en PHP, où un composant Blade ne peut
pas s'invoquer), reproduit à la main les classes exactes du composant
(collées depuis `resources/views/components/secondary-button.blade.php`,
fourni par l'utilisateur) : `inline-flex items-center px-4 py-2 bg-white
border border-gray-300 rounded-md font-semibold text-xs text-gray-700
uppercase tracking-widest shadow-sm hover:bg-gray-50 focus:outline-none
focus:ring-2 focus:ring-indigo-500 focus:ring-offset-2 disabled:opacity-25
transition ease-in-out duration-150` — déjà compilées puisque ce fichier de
composant est lui-même scanné par Tailwind, donc aucun risque de purge
contrairement à une classe utilitaire inventée. À recopier :
`MobileDataController.php` (remplacement complet),
`toby-mobile-presences-group.blade.php` (remplacement complet). Non testé
en conditions réelles à l'écriture de cette note.

**2026-10-28 — `toby-show.blade.php` : débordement des 3 boutons du footer
corrigé.** Signalé par l'utilisateur (déjà repéré sur une capture
antérieure) : la rangée « Modifier / Application mobile / Retour » utilisait
`flex items-center space-x-5`, sans `flex-wrap` — sur petit écran, les 3
boutons débordaient au lieu de passer à la ligne (« Retour » coupé en
« Retou »). Corrigé en `flex flex-wrap items-center gap-3` (remplace
`space-x-5`, qui n'espace pas correctement à la verticale une fois les
boutons repassés à la ligne) — `flex-wrap`/`gap-3` déjà utilisés ailleurs
sur le site (`toby-mobile.blade.php`), donc déjà dans le CSS compilé. À
recopier : `toby-show.blade.php` (remplacement complet). Non testé en
conditions réelles à l'écriture de cette note.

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

## Photos du Toby

**2026-10-27** : ce qui était reporté le 2026-10-20 (voir ancienne entrée
« À faire ensuite » ci-dessous) est maintenant en place. Chaque Toby a sa
galerie de quelques photos (caméra ou galerie du téléphone), gérable aussi
bien depuis le téléphone (ajout, et suppression/remplacement *avant* envoi
seulement) que depuis le site (ajout/suppression/remplacement à tout moment,
réservé à `TeamTech`) — les deux écrivent dans la même table, mais le
téléphone ne retélécharge jamais ce qui est fait côté site.

Différence volontaire avec le reste de la synchro : une photo envoyée avec
succès disparaît **entièrement** du téléphone (fichier et ligne), au lieu de
rester marquée « synchronisée » comme toutes les autres tables — la galerie
complète vit uniquement sur le serveur. Conséquence directe : rien à changer
dans `SyncController::restore()`, puisqu'il n'y a par construction jamais
rien à restaurer côté `toby_photo` (la table locale du téléphone est toujours
vide hors d'un envoi en cours).

Fichiers binaires, donc hors du mécanisme `TABLES`/JSON habituel : un
nouvel endpoint dédié, en `multipart/form-data`.

1. Exécuter `toby_photo.sql` (nouvelle table `mobile_toby_photo`).
2. Copier `TobyPhotoController.php` → `app/Http/Controllers/TobyPhotoController.php`.
3. Recopier `SyncController.php` (nouvelle méthode `uploadPhoto`).
4. Recopier `MobileDataController.php` (section `$photos` + méthode `photo`)
   et `toby-mobile.blade.php` (galerie + formulaires).
5. Recopier `web.php` (3 nouvelles routes `toby.photos.*`, protégées
   `TeamTech`, + `toby.photo.file` pour servir une image).
6. Dans `routes/api.php`, dans le groupe `mobile` déjà présent, ajouter :
   ```php
   Route::post('toby-photo', [SyncController::class, 'uploadPhoto']);
   ```

**Testé en direct le 2026-10-27, bug trouvé et corrigé** : premier essai
(stockage dans `public/toby-photos/<id_toby>/`, servi par `asset($chemin)`
comme un fichier statique) — l'envoi fonctionnait (ligne créée dans
`mobile_toby_photo`, confirmé par les requêtes SQL du débogueur), mais
l'image restait introuvable à l'affichage. `vendor/flasher/flasher.min.js`
(une ressource du site sans rapport) renvoyait aussi un 404 au même moment,
signe que le dossier réellement servi par `https://web.fjkm-safif.mg` ne
correspond pas forcément à ce que Laravel appelle `public/` en interne
(`public_path()`) sur cet hébergement précis — un décalage qu'on ne peut pas
vérifier ni corriger sans accès shell. Corrigé en arrêtant complètement de
dépendre de `public/` : les photos sont maintenant stockées dans
`storage/app/toby-photos/<id_toby>/` (jamais accessible par une URL directe,
quelle que soit l'organisation du document racine) et servies par une vraie
route Laravel (`toby.photo.file` → `MobileDataController::photo()`, qui lit
le fichier et le renvoie), plutôt que comme un fichier statique — le routage
du site fonctionne déjà, donc cette approche ne dépend d'aucune hypothèse sur
l'hébergement. Avantage supplémentaire : plus besoin du `.htaccess`
anti-exécution envisagé un temps pour `public/toby-photos/` (`storage/`
n'étant de toute façon jamais exposé).

À revérifier après ce correctif : envoyer une photo depuis le téléphone
(Alefa), confirmer qu'elle disparaît du téléphone et s'affiche correctement
sur `toby.mobile` ; ajouter/remplacer/supprimer une photo depuis le site et
confirmer que le téléphone n'en est pas informé (attendu).

**2026-10-28 — Design de la galerie Sary refait.** Demandé en direct : rendre
la section vraiment soignée, pas juste fonctionnelle. Toujours du style en
ligne (contrainte Tailwind pré-compilé déjà documentée ci-dessus), mais :
- Vignettes en grille CSS responsive (`grid-template-columns:
  repeat(auto-fill, minmax(100px, 1fr))`, `aspect-ratio:1/1`) au lieu d'une
  largeur fixe en `flex-wrap` — s'adapte à la largeur réelle de l'écran
  plutôt qu'une taille figée.
- Soloy/Fafao : icônes rondes (`fa-pen`/`fa-trash`) superposées en bas de
  chaque vignette sur un dégradé sombre, plutôt que des liens texte
  soulignés en dessous — plus discret, plus proche d'une vraie galerie
  photo, et cible tactile plus grande.
- Ombre + léger agrandissement au survol sur chaque vignette (`.sarytTile`,
  seule classe CSS ajoutée dans un `<style>` — un survol n'est pas exprimable
  en style inline, mais une classe custom (jamais scannée par Tailwind) ne
  pose pas le même problème que d'inventer une classe utilitaire Tailwind).
- Le formulaire d'ajout, auparavant séparé sous la grille, devient sa propre
  tuile (bordure pointillée, icône "+") à la fin de la grille — même principe
  d'auto-envoi au choix du fichier que Soloy, pas de bouton en plus à cliquer.
- Bandeaux de statut (succès/erreur) : icône ajoutée, coins plus arrondis.
- Visualiseur plein écran : léger fondu à l'ouverture/fermeture (`opacity`
  animée en plus du `display`), auparavant un basculement sec.

À recopier : `toby-mobile.blade.php` (remplacement complet). Non testé en
conditions réelles à l'écriture de cette note.

**2026-10-28 — Fandoavana Adidy regroupée par payeur.** Demandé en direct :
beaucoup de monde va payer son Adidy au fil du temps, et une ligne par
versement grossirait sans fin — contrairement aux autres sections converties
ce jour-là, le problème ici n'était pas le nombre de colonnes mais le volume.
Remplacé par une liste des payeurs (Mpiandry/Fiangonana), un par ligne avec
le nombre de versements, clic → historique complet de cette personne (réutilise
le gabarit générique `toby-mobile-detail.blade.php`, comme
`formationPresences()`). **Différence volontaire avec l'app** : l'app
(`AdidyProgressBody`) ne montre jamais qu'une barre de progression de
l'année en cours par personne, jamais les années passées — cette page web
sert justement à consulter tout l'historique, donc tous les versements de
toutes les années restent visibles, juste groupés par payeur plutôt qu'en
vrac. Pas de total en Ariary dans le résumé par payeur : un même payeur peut
verser sur des types d'unités différentes (Ar, kg...), les additionner
n'aurait pas de sens. Nouveau fichier
`toby-mobile-versements-payers.blade.php`, nouvelle route
`toby.mobile.versements.payer`. À recopier : `MobileDataController.php`
(remplacement complet), `web.php` (remplacement complet), et le nouveau
fichier ci-dessus. Non testé en conditions réelles à l'écriture de cette
note.

**2026-10-28 — Sary : plus aucun bouton visible sur les vignettes.** Demandé
en direct : la grille devait "attirer l'œil comme sur un vrai site", et les
icônes Modifier/Supprimer toujours visibles sur chaque vignette donnaient un
look "panneau d'administration" plutôt qu'une galerie. Retirées des
vignettes (qui deviennent une grille pure, sans aucun contrôle visible, juste
plus grande — `minmax(130px, 1fr)` au lieu de 100px) et déplacées dans le
visualiseur plein écran : deux icônes (crayon/poubelle) à côté du bouton
fermer, qui déclenchent le formulaire caché (`sarytEditForm{i}`/
`sarytDeleteForm{i}`) de la photo actuellement affichée
(`sarytTriggerEdit()`/`sarytTriggerDelete()`). Modifier/Supprimer restent
accessibles en un clic (ouvrir la photo) sans jamais encombrer la grille.
À recopier : `toby-mobile.blade.php` (remplacement complet). Non testé en
conditions réelles à l'écriture de cette note.

**2026-11-18 — faute d'orthographe corrigée : "Mbola tsy voafenoina" →
"Mbola tsy voafeno".** Signalé par l'utilisateur. Corrigé à la source,
`Mg.bureauEmpty` (`lib/l10n/mg.dart`), et dans les deux endroits du site qui
l'avaient recopiée telle quelle (`toby-mobile.blade.php`, poste vide dans la
liste Birao ; `toby-mobile-birao.blade.php`, même texte sur la fiche d'un
poste). À recopier : `toby-mobile.blade.php` (remplacement complet),
`toby-mobile-birao.blade.php` (remplacement complet).

## À faire ensuite (non inclus)

*(aucun point en attente pour l'instant)*
