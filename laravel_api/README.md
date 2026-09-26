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

## À faire ensuite (non inclus)

- Endpoint de réception `POST /api/mobile/sync` (dépend de la conception de l'adidy et des `uuid`).
- Mises à jour ultérieures des données de référence (colonne `updated_at` disponible).
