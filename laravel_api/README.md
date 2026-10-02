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

## Réception des données saisies (`POST /api/mobile/sync`)

1. Exécuter `sync_tables.sql` dans phpMyAdmin, une requête `CREATE TABLE` à la
   fois. Ce sont de nouvelles tables ; aucune table existante n'est modifiée.
2. Copier `SyncController.php` → `app/Http/Controllers/SyncController.php`.
3. Dans `routes/api.php`, ajouter `use App\Http\Controllers\SyncController;` en
   haut, et dans le groupe `mobile` déjà présent :
   ```php
   Route::post('sync', [SyncController::class, 'receive']);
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

## À faire ensuite (non inclus)

- Adidy (dépend d'une décision sur les doublons entre deux Toby du même Sinoda).
- Mises à jour ultérieures des données de référence (colonne `updated_at` disponible).
- Page de consultation web des données reçues (`mobile_*`), filtrée par Toby.
