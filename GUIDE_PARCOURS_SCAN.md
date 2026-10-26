# Guide approfondi — Parcours complet, ligne par ligne : le scan de présence

> Du tap du gérant sur « Skana karatra » jusqu'à la ligne écrite en SQLite, puis le message affiché à l'écran. **Chaque bloc de code ci-dessous est réel**, copié des fichiers du projet, expliqué ligne par ligne. C'est le cas d'usage le plus central de l'app (tuile mise en avant sur l'accueil) — une fois ce parcours compris en entier, les autres modules (Adidy, Formation...) suivent exactement le même schéma.

Fichiers impliqués, dans l'ordre où ils interviennent :
```
home_screen.dart → scan_screen.dart → qr_parser.dart → presence_scan.dart → presence_service.dart → database_helper.dart
```

---

## Étape 1 — Le gérant tape sur la tuile (`home_screen.dart`)

```dart
HomeTile(
  label: Mg.scanCard,
  highlighted: true,
  onTap: () => _open(ScanScreen(
    title: Mg.scanCard,
    onCode: presenceScanHandler(services.presence),
  )),
),
```
- `onTap:` est appelé au tap. Il appelle `_open(...)`, une méthode de l'écran d'accueil qui pousse un nouvel écran (`Navigator.push`, voir `GUIDE_INTERFACE_FLUTTER.md` §6) et recharge les compteurs de l'accueil au retour.
- `ScanScreen(...)` est construit avec **deux paramètres** :
  - `title: Mg.scanCard` — juste le texte affiché dans l'AppBar.
  - `onCode: presenceScanHandler(services.presence)` — **le point important**. `presenceScanHandler` (qu'on verra à l'étape 5) est appelée **tout de suite** avec le service de présence, et **renvoie une fonction** (pas un résultat) : c'est cette fonction qui sera appelée plus tard, une fois qu'un code aura été lu. `ScanScreen` ne sait donc rien de « présence » en particulier — il reçoit juste une fonction à appeler quand il a un numéro de carte. C'est ce qui permet à `scan_screen.dart` d'être **réutilisé** aussi par les formations et l'Adidy, avec un `onCode` différent à chaque fois.

---

## Étape 2 — L'écran de scan s'ouvre, la caméra démarre (`scan_screen.dart`)

```dart
class _ScanScreenState extends State<ScanScreen> {
  final _controller = MobileScannerController(
    formats: const [BarcodeFormat.qrCode],
    detectionSpeed: DetectionSpeed.noDuplicates,
  );
  bool _busy = false;
  DateTime _ignoreUntil = DateTime.fromMillisecondsSinceEpoch(0);
```
- `MobileScannerController` vient du package `mobile_scanner` (`GUIDE_DEPENDANCES.md`). `formats: [BarcodeFormat.qrCode]` restreint la détection aux QR codes uniquement (pas les codes-barres classiques — plus rapide, moins de faux positifs). `detectionSpeed: DetectionSpeed.noDuplicates` : ne redéclenche pas `onDetect` en boucle tant que la caméra voit le *même* code sans interruption.
- `_busy` et `_ignoreUntil` sont deux garde-fous **en plus** de `noDuplicates` : `_busy` empêche de traiter un deuxième scan pendant que le premier est encore en train d'être traité (requête base de données en cours) ; `_ignoreUntil` ignore tout nouveau scan pendant 1,5 seconde après un traitement, pour éviter de relire la même carte deux fois si elle reste dans le cadre.

```dart
Widget build(BuildContext context) {
  return Scaffold(
    ...
    body: Column(
      children: [
        Expanded(
          child: Stack(
            children: [
              Positioned.fill(
                child: MobileScanner(
                  controller: _controller,
                  onDetect: _onDetect,
                  ...
                ),
              ),
```
`MobileScanner` est le widget qui affiche réellement le flux de la caméra à l'écran. Chaque fois qu'il croit détecter un QR code, il appelle `onDetect: _onDetect`.

---

## Étape 3 — Une détection arrive (`_onDetect`)

```dart
Future<void> _onDetect(BarcodeCapture capture) async {
  if (_busy || DateTime.now().isBefore(_ignoreUntil)) return;
  final raw = capture.barcodes
      .map((b) => b.rawValue)
      .whereType<String>()
      .firstOrNull;
  if (raw == null) return;
  await _handle(() => parseMpiandryQr(raw));
}
```
- Ligne 1 : si on est déjà occupé, ou dans la fenêtre d'1,5 s après le scan précédent, on **ignore** cette détection — sort immédiatement.
- `capture.barcodes` : la caméra peut en théorie détecter plusieurs codes dans une image ; `.map((b) => b.rawValue)` extrait le texte brut de chacun, `.whereType<String>()` jette les `null` (codes illisibles), `.firstOrNull` prend le premier valide (ou `null` s'il n'y en a aucun).
- `_handle(() => parseMpiandryQr(raw))` : passe une **fonction** (pas directement le résultat) à `_handle`, pour que les exceptions levées par `parseMpiandryQr` soient attrapées **à l'intérieur** de `_handle` (voir étape 5).

### La saisie manuelle de secours suit exactement le même chemin

```dart
Future<void> _manualEntry() async {
  if (_busy) return;
  final code = await showDialog<String>(context: context, builder: (_) => const _ManualEntryDialog());
  if (code == null) return;
  await _handle(() => code);
}
```
Seule différence : `() => code` au lieu de `() => parseMpiandryQr(raw)` — la validation du format (`isValidNumCarte`) a déjà eu lieu **dans** `_ManualEntryDialog._submit()` avant que la boîte de dialogue ne se ferme, donc `code` est déjà un numéro de carte valide à ce stade.

---

## Étape 4 — Décoder le QR (`qr_parser.dart`)

```dart
String parseMpiandryQr(String raw) {
  final data = _decode(raw);
  if (data is! Map || data['base_code'] != 'SaFiF') {
    throw const QrFormatException(Mg.qrUnknown);
  }
  final code = data['agent_code'];
  if (code is! String || !isValidNumCarte(code)) {
    throw const QrFormatException(Mg.cardNumberInvalid);
  }
  return code;
}
```
- `_decode(raw)` : le contenu brut du QR est du **Base64** (texte compact) qui encode en réalité du **JSON**. `_decode` fait `base64.decode(...)` puis `utf8.decode(...)` (bytes → texte) puis `jsonDecode(...)` (texte JSON → `Map` Dart). Si une seule de ces étapes échoue (QR corrompu, pas un QR de carte), l'exception est attrapée et relancée comme `QrFormatException(Mg.qrUnknown)` — un message compréhensible plutôt qu'une erreur technique brute.
- `data['base_code'] != 'SaFiF'` : vérifie que c'est bien un QR **de ce système** (généré par `MpiandryController::CartePNG` côté SaFiF, voir le commentaire du fichier) et pas un QR quelconque scanné par erreur.
- `data['agent_code']` est le numéro de carte ; revérifié avec `isValidNumCarte` (le même regex `^\d+/\d+$` que pour la saisie manuelle, ex. `"12/105"`) — **la même règle de format est appliquée aux deux entrées**, QR et clavier, en appelant la même fonction.

---

## Étape 5 — `_handle` orchestre tout, et attrape les erreurs (`scan_screen.dart`)

```dart
Future<void> _handle(String Function() numCarte) async {
  setState(() => _busy = true);
  try {
    final result = await widget.onCode(context, numCarte());
    if (result != null) {
      HapticFeedback.mediumImpact();
      _message(result);
    }
  } on QrFormatException catch (e) {
    _error(e.message);
  } on ScanException catch (e) {
    _error(e.message);
  } catch (e) {
    _error(Mg.unexpected(e));
  } finally {
    _ignoreUntil = DateTime.now().add(const Duration(milliseconds: 1500));
    if (mounted) setState(() => _busy = false);
  }
}
```
- `setState(() => _busy = true)` : verrouille contre les détections simultanées (voir étape 3).
- `numCarte()` **exécute** la fonction reçue — c'est **ici**, à l'intérieur du `try`, que `parseMpiandryQr(raw)` s'exécute réellement, donc qu'une `QrFormatException` éventuelle est attrapée par le `catch` juste en dessous.
- `widget.onCode(context, numCarte())` : appelle **la fonction reçue en paramètre à l'étape 1** — c'est-à-dire la fonction renvoyée par `presenceScanHandler(services.presence)`. On entre dans l'étape 6.
- Trois niveaux de `catch`, du plus spécifique au plus général : `QrFormatException` (QR illisible), `ScanException` (règle métier violée — ex. carte inconnue, déjà présent), puis tout le reste (`Mg.unexpected(e)`, message générique pour ne jamais planter l'app sur un cas imprévu).
- `finally` : **toujours** exécuté, succès ou échec — repose la fenêtre d'1,5 s et relibère `_busy`.

---

## Étape 6 — Identifier le Mpiandry et demander confirmation (`presence_scan.dart`)

```dart
ScanHandler presenceScanHandler(PresenceService presence) {
  return (context, numCarte) async {
    final scan = await presence.lookup(numCarte);
    if (!context.mounted) return null;
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _ResultSheet(scan: scan),
    );
    if (confirmed != true) return null;
    if (scan.isPresent) {
      await presence.checkOut(scan);
      return ScanResult(Mg.exitRecorded(scan.fullName));
    }
    await presence.checkIn(scan);
    return ScanResult(Mg.entryRecorded(scan.fullName));
  };
}
```
- `presenceScanHandler(presence)` **renvoie une fonction anonyme** `(context, numCarte) async { ... }` — c'est exactement le type `ScanHandler` attendu par `ScanScreen.onCode` (étape 1). `presence` (le `PresenceService`) reste accessible à l'intérieur par *closure* — la fonction « se souvient » du service qu'on lui a donné, sans avoir besoin de le recevoir à nouveau à chaque appel.
- `await presence.lookup(numCarte)` : **étape 7**, interroge la base de données.
- `if (!context.mounted) return null` : entre la requête base de données (asynchrone) et la suite, l'écran a pu se fermer — vérification de sécurité avant de toucher à l'interface (même principe que `mounted` vu dans `GUIDE_INTERFACE_FLUTTER.md` §6).
- `showModalBottomSheet<bool>(...)` : affiche `_ResultSheet` (fiche du Mpiandry + bouton « Entrée »/« Sortie » + « Annuler »), et **attend** que l'utilisateur ferme cette feuille. Le `<bool>` dit : la feuille renverra `true` (confirmé), `false` (annulé), ou rien du tout si l'utilisateur ferme en glissant.
- `if (confirmed != true) return null` : annulé → on s'arrête là, rien n'est écrit en base, `_handle` ne montrera aucun message.
- `scan.isPresent` décide **laquelle** des deux actions appeler (RG03, l'alternance automatique entrée/sortie — voir `GUIDE_REGLES_GESTION.md`) : `checkOut` si déjà présent, `checkIn` sinon.
- Le `ScanResult(...)` renvoyé remonte jusqu'à l'étape 5 (`_handle`), qui déclenchera `_message(result)`.

---

## Étape 7 — Retrouver le Mpiandry en base (`presence_service.dart` → `database_helper.dart`)

```dart
Future<MpiandryScan> lookup(String numCarte) async {
  final m = await findCardHolder(db, numCarte);
  final database = await db.database;
  final open = await database.query(
    'presence_mpiandry',
    where: 'id_mpiandry = ? AND date_sortie IS NULL',
    whereArgs: [m['id_mpiandry']],
    orderBy: 'id_presence DESC',
    limit: 1,
  );
  return MpiandryScan(m, open.isEmpty ? null : open.first);
}
```
- `findCardHolder(db, numCarte)` (RG01 — fonction partagée, voir `GUIDE_REGLES_GESTION.md`) :
  ```dart
  Future<Map<String, Object?>> findCardHolder(DatabaseHelper db, String numCarte) async {
    final m = await db.findMpiandryByNumCarte(numCarte);
    if (m == null) throw const ScanException(Mg.mpiandryUnknown);
    return m;
  }
  ```
  qui appelle `DatabaseHelper.findMpiandryByNumCarte` :
  ```dart
  Future<Map<String, Object?>?> findMpiandryByNumCarte(String numCarte) async {
    final db = await database;
    final res = await db.query('mpiandry', where: 'num_carte = ?', whereArgs: [numCarte], limit: 1);
    return res.isEmpty ? null : res.first;
  }
  ```
  **La vraie requête SQL exécutée, en substance** : `SELECT * FROM mpiandry WHERE num_carte = '12/105' LIMIT 1`. Si aucune ligne : `m` est `null`, `findCardHolder` lève `ScanException(Mg.mpiandryUnknown)` — remontée, attrapée à l'étape 5, affichée en rouge à l'écran. (C'est le `index` posé sur `num_carte` dans le schéma, voir `GUIDE_BASE_DE_DONNEES.md` §3.1, qui rend cette recherche rapide même avec 34 000 lignes.)
- Une fois le Mpiandry trouvé, une **deuxième requête** : *« a-t-il une présence ouverte (pas encore de sortie) ? »* — `SELECT * FROM presence_mpiandry WHERE id_mpiandry = ? AND date_sortie IS NULL ORDER BY id_presence DESC LIMIT 1` (RG02 : il ne peut y en avoir qu'une, donc `limit: 1` suffit à la trouver si elle existe).
- `MpiandryScan(m, open.isEmpty ? null : open.first)` : un petit objet qui regroupe la fiche du Mpiandry et sa présence ouverte éventuelle. C'est cet objet que `_ResultSheet` affiche, et que `presenceScanHandler` interroge via `scan.isPresent`.

---

## Étape 8 — Écrire la présence (`presence_service.dart`)

**Cas « entrée »** (`scan.isPresent == false`) :
```dart
Future<void> checkIn(MpiandryScan scan, {DateTime? now}) async {
  final database = await db.database;
  await database.transaction((txn) async {
    final open = await txn.query('presence_mpiandry',
        where: 'id_mpiandry = ? AND date_sortie IS NULL', whereArgs: [scan.id], limit: 1);
    if (open.isNotEmpty) throw const ScanException(Mg.alreadyPresent);
    await txn.insert('presence_mpiandry', {
      'uuid': newUuid(),
      'id_mpiandry': scan.id,
      'date_entree': _stamp(now),
      'is_synced': 0,
    });
  });
}
```
- `database.transaction((txn) async { ... })` : **tout** ce bloc s'exécute comme une seule unité atomique — important ici parce qu'on **revérifie** (RG02) qu'aucune présence ouverte n'existe **juste avant** d'insérer, à l'intérieur de la même transaction, pour éviter qu'un scan presque simultané (rare, mais possible) ne crée deux présences ouvertes.
- `txn.insert('presence_mpiandry', {...})` : la vraie écriture. `uuid: newUuid()` (RG09, identité stable pour la synchronisation — `GUIDE_BASE_DE_DONNEES.md` §6), `id_mpiandry: scan.id`, `date_entree: _stamp(now)` (horodatage UTC, voir ci-dessous), `is_synced: 0` (pas encore envoyée au serveur).
- `_stamp` :
  ```dart
  String _stamp(DateTime? now) => (now ?? DateTime.now()).toUtc().toIso8601String();
  ```
  Toujours enregistré en **UTC**, format ISO 8601 — exactement le format que `SyncController::normalizeDate` sait reconvertir côté serveur (voir `GUIDE_API_CONNEXION.md` §5).

**Cas « sortie »** (`scan.isPresent == true`) :
```dart
Future<void> checkOut(MpiandryScan scan, {DateTime? now}) async {
  final open = scan.openPresence;
  if (open == null) throw const ScanException(Mg.noOpenEntry);
  final database = await db.database;
  final changed = await database.update('presence_mpiandry',
      {'date_sortie': _stamp(now), 'is_synced': 0},
      where: 'id_presence = ? AND date_sortie IS NULL', whereArgs: [open['id_presence']]);
  if (changed == 0) throw const ScanException(Mg.exitAlreadyRecorded);
}
```
Même patron que `RG08`/`RG22` (`GUIDE_REGLES_GESTION.md`) : la clause `WHERE ... AND date_sortie IS NULL` encode la condition, et `changed == 0` détecte le cas où elle ne tenait déjà plus (quelqu'un d'autre a entre-temps enregistré la sortie).

---

## Étape 9 — Le message remonte, l'écran réagit (retour à `scan_screen.dart`)

`ScanResult(Mg.entryRecorded(scan.fullName))` (ou `exitRecorded`) remonte jusqu'à l'étape 5 :
```dart
final result = await widget.onCode(context, numCarte());
if (result != null) {
  HapticFeedback.mediumImpact();
  _message(result);
}
```
```dart
void _message(ScanResult result) {
  if (!mounted) return;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(result.message), duration: const Duration(seconds: 7)));
}
```
- `HapticFeedback.mediumImpact()` : petite vibration de confirmation (retour sensoriel, utile pour des gérants qui ne regardent pas forcément l'écran en scannant).
- `ScaffoldMessenger.of(context)..hideCurrentSnackBar()..showSnackBar(...)` : ferme un message précédent s'il y en avait un encore affiché, puis montre le nouveau, 7 secondes.

**Et voilà le parcours complet** : un tap, une détection caméra, un décodage Base64/JSON, deux requêtes SQL de lecture, une confirmation utilisateur, une transaction SQL d'écriture, un message affiché — chaque étape gérée par un fichier dont c'est la seule responsabilité.

---

## Pour aller plus loin

- `GUIDE_REGLES_GESTION.md` — RG01, RG02, RG03, RG09 sont toutes visibles dans ce parcours.
- `GUIDE_INTERFACE_FLUTTER.md` — `setState`, `mounted`, navigation : les mêmes mécanismes réapparaissent ici.
- `GUIDE_API_CONNEXION.md` — ce qui arrive **ensuite** à cette ligne `presence_mpiandry` (`is_synced: 0`) quand le gérant appuie sur Alefa.
- Le même exercice peut être refait pour n'importe quel autre module (Adidy, Formation, Financement) — le schéma est toujours : écran → service → `DatabaseHelper` → retour. Dis-le-moi si tu veux ce même niveau de détail pour l'un d'eux.
