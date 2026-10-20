# Guide approfondi — API et connexion au serveur

> Ce document répond en détail à la question qu'un jury pose presque toujours : « comment votre app communique-t-elle avec le serveur ? ». Il part des concepts de base (API, endpoint, HTTP) puis descend jusqu'au code réel, ligne par ligne si besoin. Lis-le dans l'ordre : chaque section s'appuie sur la précédente.

---

## 1. Les concepts de base, en clair

### C'est quoi une API ?

**API** = Application Programming Interface. Concrètement : un **contrat** qui permet à deux programmes séparés — ici, l'app Flutter sur le téléphone, et le serveur Laravel — de communiquer, **sans que l'un ait besoin de connaître le code interne de l'autre**.

L'app ne sait pas comment le serveur stocke ses données en MySQL, ni comment il est programmé en PHP. Elle sait juste : « si j'envoie telle requête à telle adresse, je reçois telle réponse, dans tel format ». C'est tout le contrat. C'est exactement comme un restaurant : le client (l'app) ne va pas en cuisine (le code PHP, la base de données) — il passe commande au serveur (au sens humain du mot, ici c'est un hasard amusant que « serveur » désigne les deux) via un menu (l'API), et reçoit un plat (la réponse JSON) sans savoir comment il a été préparé.

### C'est quoi un endpoint ?

Un **endpoint**, c'est **une adresse précise + une action précise**. Dans notre projet :

```
GET  /api/mobile/mpiandry   →  « donne-moi la liste des Mpiandry »
POST /api/mobile/sync       →  « voici des données, enregistre-les »
```

Chaque endpoint fait **une seule chose**. Notre API a exactement **5 endpoints** (liste complète en section 4).

### C'est quoi HTTP, et pourquoi GET et POST ?

**HTTP** (HyperText Transfer Protocol) est le protocole — le langage — utilisé pour transporter les requêtes sur Internet. Chaque requête HTTP a une **méthode** qui indique l'intention :

- **GET** : « donne-moi quelque chose », sans rien modifier côté serveur. Utilisé pour `toby`, `mpiandry`, `fiangonana`, `restore` — on *lit*.
- **POST** : « voici des données, fais quelque chose avec ». Utilisé pour `sync` — on *envoie*.

Une requête HTTP a aussi des **en-têtes** (*headers*, des métadonnées comme « quel format j'accepte en retour », « voici ma clé d'accès ») et, pour POST, un **corps** (*body*, les données elles-mêmes).

### C'est quoi JSON, et pourquoi ce format ?

**JSON** (JavaScript Object Notation) est un format de texte simple pour représenter des données structurées — des listes, des objets avec des champs nommés :

```json
{"data": [{"id_mpiandry": 12, "nom": "RAKOTO", "prenom": "Jean"}], "next_after_id": 12}
```

On l'utilise parce qu'il est **lisible, léger, et compris nativement par Dart (`jsonDecode`/`jsonEncode`) comme par PHP (`json_decode`/`response()->json()`)** — aucune des deux parties n'a besoin d'une bibliothèque exotique.

### Pourquoi une clé API, et pas un vrai système de connexion (login) ?

Rappel du choix de conception (§3.2.2 du mémoire, RG15) : **il n'y a aucun compte utilisateur sur le téléphone**. Le gérant n'entre ni identifiant ni mot de passe. L'accès est protégé par la possession physique de l'appareil.

Mais le serveur, lui, doit quand même refuser les requêtes qui ne viennent pas vraiment de l'app — sinon n'importe qui sur Internet pourrait télécharger toute la base des Mpiandry. D'où la **clé API** (`X-API-Key`) : une longue chaîne secrète, fixe, connue uniquement du serveur et de l'app compilée. Ce n'est pas un identifiant *personnel* (ça n'identifie pas le gérant), c'est un identifiant *de l'application elle-même*.

---

## 2. Le trajet complet d'une requête, étape par étape

Prenons un exemple concret : l'écran de téléchargement demande la première page de Mpiandry.

```
┌─────────────────────┐                                      ┌──────────────────────┐
│   TÉLÉPHONE          │                                      │   SERVEUR              │
│   (Flutter / Dart)   │                                      │   (Laravel / PHP)      │
└─────────────────────┘                                      └──────────────────────┘
```

**Étape 1 — Le service appelle `ApiClient`**
`ReferenceSyncService._fetchPages()` (`lib/services/reference_sync_service.dart`) appelle :
```dart
await api.getJson('/mpiandry', {'after_id': '0', 'limit': '500'});
```

**Étape 2 — `ApiClient` construit la vraie requête HTTP** (`lib/services/api_client.dart`)
```dart
final uri = Uri.parse('$baseUrl$path').replace(queryParameters: query);
return _sendWithRetry(() => _client.get(uri, headers: _headers()));
```
`baseUrl` vaut `https://web.fjkm-safif.mg/api/mobile` (`lib/config/api_config.dart`). L'URL finale devient :
```
GET https://web.fjkm-safif.mg/api/mobile/mpiandry?after_id=0&limit=500
```
avec les en-têtes :
```
X-API-Key: <la clé, injectée à la compilation>
Accept: application/json
```

**Étape 3 — La requête traverse Internet (HTTPS)** jusqu'au serveur `web.fjkm-safif.mg`.

**Étape 4 — Laravel route la requête**
Dans `routes/api.php` (fichier du site existant, pas dans ce dépôt — seul l'extrait à y ajouter est documenté dans `laravel_api/README.md`) :
```php
Route::middleware(MobileApiKey::class)->prefix('mobile')->group(function () {
    Route::get('toby', [MobileController::class, 'toby']);
    Route::get('mpiandry', [MobileController::class, 'mpiandry']);
    Route::get('fiangonana', [MobileController::class, 'fiangonana']);
});
```
Laravel préfixe automatiquement tout `routes/api.php` par `/api` — d'où `/api/mobile/mpiandry`.

**Étape 5 — Le middleware vérifie la clé** (`laravel_api/MobileApiKey.php`) **avant** que le contrôleur ne s'exécute :
```php
$expected = (string) config('services.mobile.key');   // vient de .env : MOBILE_API_KEY
$given = (string) $request->header('X-API-Key');
if ($expected === '' || !hash_equals($expected, $given)) {
    return response()->json(['message' => 'Unauthorized'], 401);
}
return $next($request);
```
`hash_equals()` (et pas `===`) est utilisé volontairement : une comparaison de chaînes normale s'arrête au premier caractère différent, ce qui peut théoriquement laisser deviner la clé caractère par caractère en mesurant le temps de réponse (*timing attack*). `hash_equals()` compare toujours en temps constant.

**Étape 6 — Le contrôleur s'exécute** (`laravel_api/MobileController.php::mpiandry()` → `page()`) : interroge MySQL (`DB::table('s_mpiandry')...`), construit la réponse.

**Étape 7 — Laravel renvoie une réponse HTTP** : code `200`, corps JSON :
```json
{"data": [...500 lignes...], "next_after_id": 500}
```

**Étape 8 — `ApiClient` reçoit et décode la réponse** (`_sendWithRetry`) :
```dart
if (res.statusCode == 200) {
  final decoded = jsonDecode(utf8.decode(res.bodyBytes));
  return decoded;   // un Map<String, dynamic>
}
```

**Étape 9 — Le service traite les données reçues** : `_fetchPages` insère chaque ligne en local (`db.upsertMpiandry(rows)`), note `next_after_id` pour la page suivante.

C'est ce même trajet, avec un contrôleur et des données différentes, pour les 4 autres endpoints.

---

## 3. L'authentification en détail

- La clé n'est **jamais écrite dans le code source** (donc jamais sur GitHub). Elle est injectée **au moment de la compilation** :
  ```bash
  flutter run --dart-define=TOBY_API_KEY=<la_clé>
  ```
  récupérée côté Dart par :
  ```dart
  static const apiKey = String.fromEnvironment('TOBY_API_KEY');
  ```
  (`lib/config/api_config.dart`). Si on compile sans ce paramètre, `apiKey` vaut une chaîne vide, et `ApiClient._sendWithRetry` refuse même d'essayer (`if (apiKey.isEmpty) throw ApiException(...)`) — on ne découvre pas l'erreur seulement au niveau du serveur.
- Côté serveur, la clé vit dans `.env` (`MOBILE_API_KEY=...`), jamais committée non plus, lue via `config('services.mobile.key')` (déclaré dans `config/services.php`).
- Une seule clé pour toute l'app, partagée par tous les Toby — ce n'est **pas** un système d'identité individuelle, juste une porte fermée pour le grand public.

---

## 4. Les 5 endpoints, un par un

| Méthode | Chemin | Fichier / méthode PHP | Rôle |
|---|---|---|---|
| `GET` | `/api/mobile/toby` | `MobileController::toby()` | Liste des Toby (écran de configuration, premier lancement). Pas de pagination : liste courte. |
| `GET` | `/api/mobile/mpiandry` | `MobileController::mpiandry()` → `page()` | Liste des Mpiandry du Sinoda, paginée par curseur. |
| `GET` | `/api/mobile/fiangonana` | `MobileController::fiangonana()` → `page()` | Liste des Fiangonana du Sinoda, paginée par curseur. |
| `POST` | `/api/mobile/sync` | `SyncController::receive()` | Reçoit toutes les données saisies hors ligne (bouton Alefa). |
| `GET` | `/api/mobile/restore` | `SyncController::restore()` | Renvoie tout ce qu'un Toby a déjà envoyé (bouton Restaurer). |

### La pagination par curseur (`mpiandry`/`fiangonana`/`page()`)

Pourquoi pas une pagination classique « page 1, page 2 » ? Parce qu'une pagination par **numéro de page** se décale si des lignes sont ajoutées entre deux appels (la ligne qui était en page 2 passe en page 3). Une pagination par **curseur** (`after_id`) évite ça : « donne-moi tout ce dont l'identifiant est supérieur à X ». Le prochain appel utilise le plus grand identifiant déjà reçu.

```php
// MobileController::page()
$query = DB::table($table)->where($pk, '>', $after);
if ($since) {
    $query->where('updated_at', '>', $since);   // voir section 5
}
$rows = $query->orderBy($pk)->limit($limit)->get($columns);
$next = $rows->count() === $limit ? $rows->last()->{$idAlias} : null;
```
`next_after_id` vaut `null` quand la page reçue est plus petite que `$limit` — signe qu'on a atteint la fin. Côté Dart, `_fetchPages` boucle tant que `next != null`.

### L'envoi (`POST /mobile/sync`, `SyncController::receive()`)

Le corps de la requête contient, par table, une liste de lignes :
```json
{"id_toby": 4, "malade": [{"uuid": "...", "nom": "...", ...}], "formation": [...], ...}
```
Points importants à savoir expliquer :
- **`TABLES`** est une liste *fermée* de colonnes acceptées par table — impossible d'injecter une colonne arbitraire depuis le téléphone.
- Chaque `uuid` est validé par une expression régulière stricte (format UUID) **avant** toute écriture.
- **`updateOrInsert(['uuid' => ...], $data)`** : si la ligne existe déjà (même `uuid`), elle est mise à jour, sinon créée — c'est ce qui rend un renvoi après coupure réseau **sans danger**, jamais de doublon.
- **Tout est dans une transaction** (`DB::beginTransaction()` / `commit()` / `rollBack()`) : si une seule ligne est invalide, **rien** n'est enregistré, et le serveur répond `500` — le téléphone comprend qu'il doit réessayer plus tard sans qu'aucune donnée n'ait été à moitié écrite.

### La restauration (`GET /mobile/restore`, `SyncController::restore()`)

Relit les mêmes tables `TABLES`, filtrées par `id_toby`, et les renvoie telles quelles (après avoir reconverti les dates, voir section 5). Le téléphone les réconcilie localement par `uuid` — relancer « Restaurer » plusieurs fois ne crée jamais de doublon.

---

## 5. Le casse-tête des dates (ISO 8601 ↔ MySQL)

C'est un point technique que le jury peut trouver intéressant car ce n'est pas évident au premier abord.

- **Le téléphone** envoie ses dates au format **ISO 8601 UTC** : `"2026-09-28T08:00:00Z"` (standard international, le `Z` signifie « heure UTC »).
- **MySQL** attend un format `DATETIME`/`DATE` **sans fuseau horaire** : `"2026-09-28 08:00:00"`.

Sans conversion, MySQL refuse d'écrire la valeur (erreur SQL constatée et documentée dans `laravel_api/README.md`, 2026-09-28). D'où deux fonctions symétriques dans `SyncController.php` :

```php
// À l'envoi : ISO 8601 → format MySQL
private function normalizeDate(...) {
    $parsed = Carbon::parse($value);
    return $isDateTimeColumn ? $parsed->format('Y-m-d H:i:s') : $parsed->format('Y-m-d');
}

// À la restauration : format MySQL → ISO 8601, en remettant le "Z"
private function denormalizeDate(...) {
    return str_replace(' ', 'T', (string) $value) . 'Z';
}
```

**Pourquoi remettre le "Z" est indispensable** : sans lui, Dart interprète une date comme `"2026-09-28 08:00:00"` comme une **heure locale** du téléphone, pas UTC — l'heure affichée serait décalée (de l'équivalent du fuseau horaire de Madagascar). C'est documenté comme point corrigé le 2026-10-08 dans `laravel_api/README.md`.

---

## 6. La gestion des pannes côté client (`ApiClient._sendWithRetry`)

Le serveur mutualisé est décrit comme « lent et instable » (commentaire du code). `ApiClient` distingue deux familles d'erreurs :

- **Erreurs réseau/5xx** (coupure, timeout, serveur en panne) → **réessayées automatiquement**, à délai croissant : 2 s, 5 s, 10 s, 20 s (`retryDelays`). Raisonnement : une panne serveur est *temporaire*, ça vaut le coup d'insister.
- **Erreurs 4xx** (401 clé invalide, 422 données incorrectes) → **jamais réessayées**, l'erreur remonte immédiatement. Raisonnement : si la clé est fausse, la retenter 4 fois ne la rendra pas vraie — c'est une erreur *permanente* qu'il faut signaler tout de suite.

```dart
final retryable = e is _Retryable || e is TimeoutException ||
    e is SocketException || e is http.ClientException || e is FormatException;
if (!retryable || attempt >= retryDelays.length) {
  throw ApiException(Mg.unreachable);
}
```

**Limite connue, assumée** (documentée dans `laravel_api/README.md`) : une ligne mal formée dans `SyncController::receive()` répond aussi `500` — comme une vraie panne serveur — donc le téléphone la retente inutilement au lieu d'abandonner. Sans conséquence tant que l'app n'envoie que des données bien formées (ce qui est le cas), mais c'est une imprécision à reconnaître si on te pose la question, plutôt qu'à cacher.

---

## 7. Le bug du rafraîchissement incrémental, expliqué en profondeur

C'est un très bon exemple à citer en soutenance : un vrai bug trouvé en testant en conditions réelles, compris, corrigé, revérifié — ça illustre une vraie démarche d'ingénierie, pas juste « ça marchait du premier coup ».

**Le principe du `since`** : plutôt que retélécharger 34 000 Mpiandry à chaque fois, on ne demande que ceux modifiés après un certain point :
```
GET /api/mobile/mpiandry?since=2026-10-02 10:00:44
```
Le téléphone retient, après chaque rafraîchissement, le plus grand `updated_at` reçu (`maxUpdatedAt` dans `ReferenceSyncService._fetchPages`), et l'utilise comme `since` la fois suivante.

**Le bug** : le filtre serveur était `updated_at >= $since`. Si une ligne a été modifiée exactement à `10:00:44`, et que `10:00:44` devient le nouveau `since`, alors au prochain appel cette même ligne vérifie encore `updated_at >= 10:00:44` (elle est *égale*, donc ça reste vrai) — elle revient indéfiniment, au lieu d'être reconnue comme « déjà reçue ».

**La correction** : `updated_at > $since` (strict). Maintenant la ligne à `10:00:44` ne matche plus un `since` de `10:00:44`.

**Pourquoi ce n'est pas risqué de perdre une ligne avec `>` strict** : si deux lignes partagent exactement le même `updated_at` à la milliseconde près, elles sont de toute façon récupérées **ensemble**, dans le même appel (`_fetchPages` boucle sur toutes les pages jusqu'à épuisement avant de retourner) — aucune des deux n'est donc jamais coupée en deux appels séparés par erreur.

**Comment on l'a détecté** : test réel sur le téléphone — premier `Avaozy` a renvoyé 3 lignes (plausible, de vraies modifications), le second `Avaozy` juste après a **redonné les 3 mêmes lignes** au lieu de 0. Ce test de répétition immédiate (lancer deux fois de suite) est la méthode à retenir et à savoir expliquer : c'est ce qui révèle ce genre de bug, pas un seul appel isolé.

---

## 8. Récapitulatif flash — questions probables et réponses courtes

- **« C'est quoi une API REST ? »** — Notre API n'est pas du REST à la lettre (pas de verbes HTTP PUT/PATCH/DELETE, pas de ressources individuelles adressables par id dans l'URL), mais elle en reprend l'esprit : JSON, sans état (chaque requête est indépendante, le serveur ne retient aucune session), GET pour lire / POST pour écrire.
- **« Pourquoi pas WebSocket/temps réel ? »** — L'app est hors-ligne par principe ; une connexion persistante n'aurait aucun sens, la synchronisation est un geste ponctuel et volontaire du gérant.
- **« Que se passe-t-il si deux téléphones envoient la même donnée ? »** — Chaque `uuid` est généré localement, unique, et l'écriture serveur est un `updateOrInsert` par `uuid` : pas de conflit possible, c'est idempotent.
- **« Pourquoi la clé API et pas OAuth/JWT ? »** — Parce qu'il n'y a pas d'utilisateur à authentifier individuellement (RG15), juste l'application elle-même à autoriser. Un système d'utilisateur aurait été disproportionné pour ce besoin.
- **« Que se passe-t-il en cas de coupure réseau pendant l'envoi ? »** — Rien n'est perdu : soit la requête échoue avant d'arriver (retenue localement, `is_synced` reste à 0), soit elle arrive mais le serveur échoue en cours de traitement (transaction annulée côté serveur, rien d'écrit) — dans les deux cas, un nouvel Alefa renvoie tout, sans doublon grâce aux `uuid`.

---

## Pour aller plus loin

- `GUIDE_TECHNIQUE.md` — vue d'ensemble de tout le reste du code (services, écrans, base locale).
- `MEMOIRE_CONTENU.md` §6.2 — les diagrammes de séquence de conception correspondant à chacun de ces échanges.
- `laravel_api/README.md` — l'historique daté de chaque endpoint, avec les tests réels effectués et les correctifs.
