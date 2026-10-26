# Guide approfondi — Les règles de gestion (RG01 à RG25), avec le code exact

> `MEMOIRE_CONTENU.md` §5.3 liste ces 25 règles pour la partie analyse du mémoire. Ici, pour chacune, le **code précis** qui l'applique — pour pouvoir répondre « oui, et voilà où c'est écrit » si le jury demande à voir.

---

## Présence des Mpiandry (RG01, RG02, RG03)

**RG01 — Scannable même non verrouillé.** `PresenceService`, `FormationService` et `AdidyService` identifient tous un Mpiandry via la même fonction partagée, `findCardHolder` (`lib/services/presence_service.dart`) :
```dart
Future<Map<String, Object?>> findCardHolder(DatabaseHelper db, String numCarte) async {
  final m = await db.findMpiandryByNumCarte(numCarte);
  if (m == null) throw const ScanException(Mg.mpiandryUnknown);
  return m;
}
```
Aucune vérification de `verrouiller` — le commentaire juste au-dessus le confirme explicitement : *« Scannable que le mpiandry soit verrouillé ou non (confirmé par l'encadreur le 2026-10-08) »*. Un seul endroit à modifier si cette règle changeait un jour, puisque les trois services passent par cette même fonction.

**RG02 — Une seule présence ouverte à la fois.** `PresenceService.checkIn()` vérifie avant d'insérer :
```dart
final open = await txn.query('presence_mpiandry',
    where: 'id_mpiandry = ? AND date_sortie IS NULL', whereArgs: [scan.id], limit: 1);
if (open.isNotEmpty) throw const ScanException(Mg.alreadyPresent);
```

**RG03 — Alternance automatique entrée/sortie.** `PresenceService.lookup()` renvoie un `MpiandryScan` avec `isPresent` (calculé depuis `openPresence`) ; l'écran de scan (`presence_scan.dart`) choisit `checkIn` ou `checkOut` selon cette valeur — le gérant ne choisit jamais lui-même « entrée » ou « sortie », un seul scan suffit.

---

## Formations (RG04, RG05, RG06)

**RG04 — Anti-doublon par jour.** Doublement garanti : en base, `UNIQUE (id_mpiandry, id_formation, date)` sur `presence_formation` (voir `GUIDE_BASE_DE_DONNEES.md` §3.2) ; en code, `FormationService.registerPresence()` vérifie d'abord si la ligne existe et renvoie `alreadyRecorded: true` plutôt que de dupliquer :
```dart
final exists = await txn.query('presence_formation',
    where: 'id_mpiandry = ? AND id_formation = ? AND date = ?',
    whereArgs: [m['id_mpiandry'], formation.id, day], limit: 1);
if (exists.isNotEmpty) return FormationPresence(id: null, ..., alreadyRecorded: true);
```

**RG05 — Seulement pendant la période.** `Formation.isOngoingOn(day)` (`day.compareTo(dateDebut) >= 0 && day.compareTo(dateFin) <= 0`), vérifié en premier dans `registerPresence` :
```dart
if (!formation.isOngoingOn(day)) throw ScanException(Mg.notOngoing(...));
```

**RG06 — Annulation possible.** `FormationService.undo(presenceId)` :
```dart
await database.delete('presence_formation', where: 'id_presence = ? AND is_synced = 0', whereArgs: [presenceId]);
```
Le vrai verrou technique est **`is_synced = 0`** — une présence déjà envoyée au serveur ne peut plus être annulée localement (ça créerait une incohérence avec le serveur). La fenêtre « quelques secondes » est une convention d'interface (le bouton Annuler ne reste affiché que brièvement après le scan), pas un minuteur vérifié côté service.

---

## Malades et biens (RG07, RG08, RG22)

**RG07 — Présent tant que pas de sortie.** `Malade.isPresent => dateSortie == null`, une simple propriété calculée (`lib/services/malade_service.dart`).

**RG08 — Reprise d'un don non déjà repris.** `BienService.recordReprise()` :
```dart
if (bien.permanent) throw const ScanException(Mg.permanentCannotReturn);
...
final changed = await database.update('bien_non_permanent', {'date_sortie': sortie, 'is_synced': 0},
    where: 'id_bien = ? AND date_sortie IS NULL', whereArgs: [bien.id]);
if (changed == 0) throw const ScanException(Mg.returnAlready);
```
`changed == 0` signifie que la clause `WHERE` n'a trouvé aucune ligne correspondante — donc que le bien était déjà repris (ou qu'il n'existe pas).

**RG22 — Verrouillage en modification.** Même patron répété dans chaque service, la clause `WHERE` du `UPDATE` encode directement la condition de modifiabilité :
- `MaladeService.update()` → `WHERE id_malade = ? AND date_sortie IS NULL`
- `BienService.updateNonPermanent()` → `WHERE id_bien = ? AND date_sortie IS NULL`
- `BienService.updatePermanent()` → **pas de condition de verrouillage** (`WHERE id_bien = ?` seul) — toujours modifiable, conformément à la règle.
- `FormationService.update()` → `WHERE id_formation = ? AND date_debut > ?` (today) — refuse si déjà commencée.

Dans chaque cas, `changed == 0` → `ScanException` (`sickLocked`, `goodLocked`, `trainingLocked`). Aucun de ces éléments n'est jamais **supprimable**, seulement verrouillé en modification — il n'existe tout simplement aucune méthode `delete`/`remove` sur ces services.

---

## Synchronisation (RG09, RG10, RG11, RG23)

**RG09 — `uuid` anti-doublon.** `DatabaseHelper.insertLocal()` attribue un `uuid` (`newUuid()`) à la création ; côté serveur, `SyncController::receive()` fait `updateOrInsert(['uuid' => ...], $data)`. Détail complet : `GUIDE_API_CONNEXION.md` §4, `GUIDE_BASE_DE_DONNEES.md` §6.

**RG10 — Tout ou rien.** `SyncController::receive()` : `DB::beginTransaction()` … `DB::commit()` / `DB::rollBack()` dans le `catch`. Côté téléphone, `SyncService.push()` n'appelle `db.markSynced(table, uuids)` **qu'après** une réponse `200` du serveur pour **tout** le lot — un échec HTTP ne marque rien.

**RG11 — Réessai à délai croissant.** `ApiClient.retryDelays = [2s, 5s, 10s, 20s]`, utilisés par `_sendWithRetry` seulement pour les erreurs réseau/5xx (jamais 4xx). Détail complet : `GUIDE_API_CONNEXION.md` §6.

**RG23 — Restauration réconciliée par `uuid`, avec deux exceptions.** `RestoreService.restore()` (et `SyncController::restore()` côté serveur) réconcilient chaque table par son `uuid` — **sauf** :
- `birao` : réconciliée par **`poste`** (`UNIQUE` sur cette colonne, voir `GUIDE_BASE_DE_DONNEES.md` §3.4), puisque les 7 postes existent déjà localement dès la création de la base, avant même toute restauration.
- Les tables dont une colonne pointe vers une autre ligne locale par son `uuid` plutôt que par son `id` (`presence_formation.formation_uuid`, `adidy_versement.type_adidy_uuid`, `entree_financiere.malade_uuid`) : la restauration doit d'abord retrouver/recréer la ligne parente, récupérer **son nouvel `id` local**, puis l'utiliser pour la ligne enfant — jamais recopier l'ancien `id` du téléphone d'origine (qui n'a aucune raison de correspondre sur le nouveau téléphone).

---

## Données de référence partagées (RG12, RG13)

**RG12 — Mpiandry/Fiangonana appartiennent au Sinoda, pas au Toby.** Preuve structurelle simple : les tables `mpiandry` et `fiangonana` (`GUIDE_BASE_DE_DONNEES.md` §3.1) n'ont **aucune colonne `id_toby`**, seulement `num_sinoda`. Techniquement impossible de les rattacher à un seul Toby.

**RG13 — Pas de détection de doublon inter-Toby nécessaire.** Conséquence directe de RG12 : comme `adidy_versement.id_mpiandry`/`id_fiangonana` référencent des données de portée Sinoda, et qu'un téléphone ne connaît que les données de **son** Toby (jamais celles d'un autre), la question d'un doublon entre deux Toby différents ne se pose techniquement jamais — aucun code à écrire pour ça.

---

## Adidy (RG14, RG16, RG17, RG18)

**RG14 — Verrouillage dès le premier versement.** `TypeAdidyService.canEdit(id)` interroge s'il existe au moins un `adidy_versement` pour ce type ; `update()` refuse si `canEdit` renvoie faux. Seule exception : `markArgent(id)` (RG25), permis même sur un type verrouillé puisqu'il ne touche pas à la cible.

**RG16 — Désactivation, jamais suppression.** `TypeAdidyService.deactivate(id)` :
```dart
UPDATE type_adidy SET actif = 0 WHERE ...
```
Jamais de `DELETE`. Les versements déjà enregistrés restent intacts et consultables ; le type disparaît seulement des listes de sélection actives (`list(pourMpiandry, activeOnly: true)`).

**RG17 — `mois_concerne` distinct de la date réelle.** Colonne séparée sur `adidy_versement` (`GUIDE_BASE_DE_DONNEES.md` §3.3) — `date` reste toujours la date réelle du paiement, `mois_concerne` (texte libre `"2026-01"`) le mois que ce paiement couvre.

**RG18 — Cible cumulée ou cible répétée.** `type_adidy.cible_repetee` (0/1). `AdidyService.progressForMpiandry`/`progressForFiangonana` calculent `AdidyProgress` différemment selon ce drapeau : cumulée → somme de tous les versements comparée à `cible` ; répétée → chaque mois comparé **indépendamment** à `cible` (champ `parMois` de `AdidyProgress`, un dictionnaire mois → montant versé ce mois-là).

---

## Financement (RG19, RG20, RG21, RG24, RG25)

**RG19 — Loyer/droit facultatifs.** `financement_config.montant_loyer_mensuel`/`montant_droit_admission` sont tous deux `REAL` **nullable** (`GUIDE_BASE_DE_DONNEES.md` §3.3) — aucune contrainte `NOT NULL`. Un Toby qui laisse les deux vides ne fait payer personne, sans ligne supplémentaire à créer pour l'exprimer.

**RG20 — Borné par le séjour réel, pas l'année civile.** `EntreeFinanciereService` calcule les mois de loyer dus à partir de `malade.dateEntree` jusqu'à `malade.dateSortie` **ou** aujourd'hui s'il est encore présent — jamais du 1er janvier au 31 décembre. Un mois resté impayé reste réglable même après la sortie du malade (pas de verrouillage de `entree_financiere` lié au statut du malade).

**RG21 — Rentrée libre directe.** `EntreeFinanciereService.recordFidirana(...)` insère directement avec `nom`/`motif` facultatifs — **aucune** création de catégorie au préalable, à l'inverse de l'Adidy qui exige un `TypeAdidy` créé d'abord. C'est précisément la simplification apportée en v7 du schéma (voir `GUIDE_BASE_DE_DONNEES.md` §5) après retour d'usage réel.

**RG24 — Montant du loyer plafonné, pas figé.** Trouvée en discutant du projet, pas présente dès la conception : `EntreeFinanciereService.recordLoyer()` ne comparait le montant saisi à rien — un versement de 400 000 Ar passait sans erreur pour un loyer configuré à 20 000 Ar. Corrigé **sans imposer d'égalité stricte** (un versement partiel, inférieur au montant mensuel, reste un cas normal — paiement en plusieurs fois, voir `LoyerProgress.monthsDone`) : seul un montant `> montantLoyerMensuel * 2` est refusé (`ScanException(Mg.loyerMontantTropEleve(...))`), pour attraper une faute de frappe manifeste sans bloquer une avance ou un dépassement raisonnable.

**RG25 — Adidy en argent = rentrée du Financement.** `type_adidy.est_argent` (0/1). Pour un tel type, `AdidyService._recordVersement` écrit le versement **et** sa ligne `entree_financiere` (`id_versement`, même `montant`, même `date` — la date réelle du paiement, pas `mois_concerne`) dans **une seule transaction** (`database.transaction` + `insertLocal(..., txn: txn)`). Pas de double comptage possible : le solde (`FinancementSummaryService`) ne somme que `entree_financiere`, jamais `adidy_versement`, et un index UNIQUE sur `entree_financiere.id_versement` interdit une deuxième rentrée pour le même versement. `TypeAdidyService.markArgent(id)` déclare un type déjà utilisé comme argent, sans retour possible (une rentrée déjà envoyée ne peut pas être supprimée côté serveur) et sans reprise des anciens versements (ils ont pu être saisis à la main en rentrée libre).

---

## Confidentialité (RG15)

**RG15 — Aucune donnée personnelle du gérant.** Preuve par absence : aucune table `utilisateur`/`gerant` dans tout le schéma (`GUIDE_BASE_DE_DONNEES.md` §3), aucun écran de connexion dans `lib/screens/` — `ConfigScreen` ne demande qu'un choix de **Toby**, jamais un nom ou un mot de passe de personne. `SettingsStore` (`SharedPreferences`) ne stocke que `idToby`, `numSinoda`, `nomToby` et des repères techniques de synchronisation — rien qui identifie le gérant lui-même.

---

## Tableau récapitulatif — où chercher chaque règle dans le code

| Règle(s) | Fichier principal |
|---|---|
| RG01, RG02, RG03 | `lib/services/presence_service.dart` |
| RG04, RG05, RG06 | `lib/services/formation_service.dart` |
| RG07, RG22 (malade) | `lib/services/malade_service.dart` |
| RG08, RG22 (biens) | `lib/services/bien_service.dart` |
| RG09, RG23 | `lib/database/database_helper.dart`, `lib/services/restore_service.dart`, `laravel_api/SyncController.php` |
| RG10, RG11 | `lib/services/sync_service.dart`, `lib/services/api_client.dart`, `laravel_api/SyncController.php` |
| RG12, RG13 | `lib/database/database_helper.dart` (schéma `mpiandry`/`fiangonana`) |
| RG14, RG16 | `lib/services/type_adidy_service.dart` |
| RG17, RG18 | `lib/services/adidy_service.dart` |
| RG25 | `lib/services/adidy_service.dart`, `lib/services/type_adidy_service.dart` (`markArgent`), `lib/database/database_helper.dart` (index UNIQUE) |
| RG19, RG20, RG21, RG24 | `lib/services/financement_config_service.dart`, `lib/services/entree_financiere_service.dart` |
| RG15 | Absence de table/écran (voir ci-dessus) |

---

## Pour aller plus loin

- `MEMOIRE_CONTENU.md` §5.3 — la formulation officielle de chaque règle, pour le mémoire.
- `GUIDE_BASE_DE_DONNEES.md` — les contraintes de schéma (`UNIQUE`, `CHECK`) qui appliquent certaines de ces règles en dernier recours.
- `GUIDE_TECHNIQUE.md` §4 — le rôle général de chaque service.
