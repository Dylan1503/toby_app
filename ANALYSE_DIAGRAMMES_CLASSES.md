# Analyse : modélisation du domaine (5.6), classe par cas d'utilisation (6.3) et classe de conception globale (6.4)

Document de travail, **séparé du mémoire** (rien n'est modifié dans `MEMOIRE_CONTENU.md`). Objectif : vérifier précisément, classe par classe et en confrontant au code réel, comment ces trois diagrammes se recouvrent (ou pas) entre eux, pour pouvoir le défendre si la question est posée en soutenance.

## 1. Ce que chaque diagramme représente réellement

Ce ne sont pas trois versions successives (conceptuelle, intermédiaire, technique) du **même** ensemble de classes qui s'empilent proprement. Ce sont des objets différents, qui ne se recouvrent que partiellement :

- **5.6 — Modélisation du domaine** : les *concepts métier* qui existent dans la réalité du Toby, indépendamment de tout logiciel (un Sinoda, un Mpiandry, un Malade...). Attributs et associations uniquement, aucune méthode, aucune classe technique — c'est la règle en UML pour un domain model.
- **6.4 — Diagramme de classe de conception globale** : l'**architecture logicielle en couche service** décrite au 6.1. Il ne montre que les 16 services + 3 classes techniques (`DatabaseHelper`, `ApiClient`, `SettingsStore`). Les classes de données qu'ils manipulent n'y apparaissent qu'en texte, dans les signatures de méthode (`+create(...) Malade`) — jamais comme boîte.
- **6.3 — Diagramme de classe de conception pour chaque cas d'utilisation** : présenté dans le mémoire comme un « extrait » de 6.4, mais en réalité plus riche que lui — chaque diagramme reprend le ou les services de 6.4 concernés par le cas d'utilisation, **et y ajoute en vraie boîte (attributs + méthodes) la classe de données que 6.4 ne faisait que citer en texte**. C'est **ici**, et seulement ici, que les classes du domaine réapparaissent comme de vraies boîtes de classe au niveau conception.

Consequence directe, vérifiable juste en comparant les blocs `classDiagram` du `.md` : **aucune des 19 classes de 5.6 n'est reprise comme boîte de classe dans 6.4**, et réciproquement. Les deux listes de boîtes de 5.6 et 6.4 restent disjointes à 100 %. C'est **6.3 qui fait le pont** entre les deux — mais de façon inégale selon la classe (voir §2 et §7).

## 2. Tableau classe par classe — trace textuelle dans 6.4 et existence réelle dans le code

Vérifié par grep sur `lib/` (pas par relecture du mémoire — les vraies classes Dart) :

| Classe du domaine (5.6) | Trace textuelle dans 6.4 ? | Boîte complète dans 6.3 ? | Classe Dart réelle dans le code ? |
|---|---|---|---|
| `Malade` | Oui, exacte — `MaladeService +create(...) Malade` | **Oui** — `class Malade { id, nom, age, sexe, dateEntree, dateSortie, +isPresent bool }` (« Gérer les malades ») | Oui — `class Malade` (`malade_service.dart`) |
| `Formation` | Oui, exacte — `FormationService +create(...) Formation` | **Oui** — `class Formation { ..., presenceCount, +isOngoingOn(day) bool }` (« Gérer les formations ») | Oui — `class Formation` (`formation_service.dart`) |
| `TypeAdidy` | Oui, exacte — `TypeAdidyService +create(...) TypeAdidy` | **Oui** — boîte identique à 5.6 (« Gérer les Adidy ») | Oui — `class TypeAdidy` (`type_adidy_service.dart`) |
| `FinancementConfig` | Oui, exacte — `FinancementConfigService +get() FinancementConfig` | **Oui** — boîte identique à 5.6 (« Gérer le Financement ») | Oui — `class FinancementConfig` (`financement_config_service.dart`) |
| `Depense` | Oui, exacte — `DepenseService +list() List~Depense~` | **Non** — pas de diagramme 6.3 dédié aux dépenses (regroupées avec Financement, mais la classe `Depense` n'y est pas dessinée) | Oui — `class Depense` (`depense_service.dart`) |
| `DirigeantToby` | Oui, exacte — `DirigeantService +create(...) DirigeantToby` | **Oui** — boîte avec `+enCours bool` ajouté (« Gérer l'identité du Toby ») | Oui — `class DirigeantToby` (`dirigeant_service.dart`) |
| `TobyTantara` | Partielle, **renommée** `Tantara` — `TantaraService +get() Tantara` | **Oui**, sous le nom `Tantara` (« Gérer l'identité du Toby ») | Oui, mais sous le nom `Tantara` — `class Tantara` (`tantara_service.dart`) |
| `Birao` | Partielle, **renommée** `MembreBirao` (le nom `Birao` ne survit que dans `BiraoService`) | **Oui**, sous le nom `MembreBirao`, avec `+estVide bool` ajouté (« Gérer l'identité du Toby ») | Oui, mais sous le nom `MembreBirao` — `class MembreBirao` (`birao_service.dart`) |
| `BienPermanent` | Partielle, **fusionnée** dans `Bien` (champ `permanent: bool`) | **Oui**, sous le nom fusionné `Bien`, avec `+isRepris bool` ajouté (« Gérer les biens ») | Oui, mais fusionnée — `class Bien` (`bien_service.dart`), pas de classe séparée |
| `BienNonPermanent` | Partielle, **fusionnée** dans `Bien` | Idem — même boîte `Bien` | Idem — même classe `Bien` |
| `Mpiandry` | Indirecte seulement — dans les noms de méthode `upsertMpiandry`, `findMpiandryByNumCarte` (classe `DatabaseHelper`), et comme sous-chaîne de `MpiandryScan` | **Non, pas seul** — ses attributs (`numCarte`, `nom`, `prenom`, `verrouiller`) ne sont jamais dessinés ; seule la classe dérivée `MpiandryScan` apparaît (« Scanner une présence ») | **Non** — jamais de classe `Mpiandry` ; uniquement une `Map<String, Object?>` brute, enveloppée (sans être remplacée) dans `MpiandryScan` |
| `Fiangonana` | Indirecte seulement — dans les noms de méthode `upsertFiangonana`, `searchFiangonana` (classe `DatabaseHelper`) | **Non** — jamais dessinée, même indirectement, dans aucun des 11 diagrammes de 6.3 | **Non** — uniquement une `Map<String, Object?>` brute |
| `Toby` | Indirecte seulement — porté par les méthodes de `SettingsStore` (`saveToby(idToby, numSinoda)`) | **Non, pas seul** — remplacé par la classe dérivée `TobyInfo` (id, nom, numSinoda, nomSinoda) en « Configurer le Toby », qui n'est pas la même chose qu'un `Toby` (c'est une fiche de sélection, pas l'entité) | **Non** — pas de classe, juste 3 champs scalaires dans `SharedPreferences` via `SettingsStore` |
| `Sinoda` | **Aucune** — ni classe, ni méthode, ni sous-chaîne, nulle part dans 6.4 | **Non** — jamais dessinée ; seul son champ `nomSinoda`/`numSinoda` survit comme attribut d'autres classes dérivées (`TobyInfo`, `PresenceStay`) | **Non** — uniquement une `Map<String, Object?>` brute |
| `PresenceMpiandry` | **Aucune** trace du nom (seul `PresenceService` partage un préfixe) | **Non, pas en tant que telle** — remplacée par des classes dérivées (`PresenceStay`, `PresenceGroup`) en « Consulter les présents » | **Non** — lignes SQL brutes lues directement dans `PresenceService` |
| `PresenceFormation` | **Aucune** trace du nom | **Non, pas en tant que telle** — remplacée par la classe dérivée `FormationPresence` en « Gérer les formations » | **Non** — lignes SQL brutes |
| `AdidyVersement` | **Aucune** trace du nom (les méthodes d'`AdidyService` n'ont pas de type de retour annoté dans le diagramme) | **Non, pas en tant que telle** — remplacée par la classe agrégée `AdidyProgress` en « Gérer les Adidy » | **Non** — `Map<String, Object?>` brute |
| `EntreeFinanciere` | **Aucune** trace du nom | **Non, pas en tant que telle** — remplacée par la classe agrégée `MaladeFinancementInfo` en « Gérer le Financement » | **Non** — `Map<String, Object?>` brute |
| `Synchronisation` | **Aucune** trace du nom (`SyncService.history()` n'a pas de type de retour annoté) | **Non** — le diagramme « Synchroniser (Alefa) » de 6.3 ne dessine aucune classe de données, seulement les 3 dépendances du service | **Non** — `Map<String, Object?>` brute |

## 3. Pourquoi c'est précisément Sinoda et Fiangonana qui "sautent aux yeux"

Ton intuition identifie le bon phénomène, mais la frontière réelle n'est pas "tout sauf Sinoda/Fiangonana" — elle est plus fine. En relisant ligne par ligne, il y a en réalité **trois niveaux**, pas deux :

1. **6 classes du domaine ont une vraie classe Dart et un nom identique** dans les deux diagrammes (`Malade`, `Formation`, `TypeAdidy`, `FinancementConfig`, `Depense`, `DirigeantToby`) — ce sont elles qui donnent l'impression de "presque tout" retrouver.
2. **3 classes ont une vraie classe Dart mais sous un nom différent ou fusionné** (`TobyTantara`→`Tantara`, `Birao`→`MembreBirao`, `BienPermanent`+`BienNonPermanent`→`Bien`) — reconnaissables si on connaît le code, invisibles si on ne regarde que les libellés.
3. **9 classes n'ont jamais été matérialisées en classe Dart** — elles restent de simples lignes de `Map<String, Object?>` lues/écrites directement par `DatabaseHelper` : `Toby`, `Mpiandry`, `Sinoda`, `Fiangonana`, `PresenceMpiandry`, `PresenceFormation`, `AdidyVersement`, `EntreeFinanciere`, `Synchronisation`.

Dans ce troisième groupe, **`Sinoda` et `Fiangonana` sont les deux seules qui n'ont *aucune* trace, même indirecte**, dans 6.4 : contrairement à `Toby` (porté par `SettingsStore`) et `Mpiandry` (au moins enveloppé dans `MpiandryScan` et cité dans deux noms de méthode), `Sinoda` et `Fiangonana` n'ont ni service dédié, ni wrapper, ni la moindre mention explicite de leur propre nom en dehors des méthodes génériques de `DatabaseHelper`. C'est cohérent avec leur rôle dans l'architecture : ce sont les deux seules tables de **pure référence téléchargée** (lecture seule, jamais créées ni modifiées depuis le téléphone, consultées via des méthodes génériques `upsertX`/`findX`/`searchX` plutôt que par un service métier qui leur serait propre) — voir `GUIDE_BASE_DE_DONNEES.md` §2.

## 4. Le sens inverse : les classes de 6.4 absentes de 5.6

C'est la deuxième moitié de ton observation : `ApiClient`, `DatabaseHelper`, `SettingsStore`, et les 16 services (`SyncService`, `RestoreService`, `ReferenceSyncService`...) n'apparaissent jamais dans 5.6.

Ce n'est pas une omission — c'est la règle normale d'un domain model en UML. 5.6 répond à la question *"qu'est-ce qui existe dans la réalité du métier Toby, avec ou sans logiciel ?"* — un Sinoda, un Mpiandry, un Malade existent indépendamment de toute application. `DatabaseHelper` ou `SyncService` n'existent **que parce que** le logiciel existe : ce sont des solutions techniques à des problèmes d'implémentation (stocker en SQLite, parler HTTP au serveur), pas des concepts du domaine métier. Un domain model qui contiendrait une classe `ApiClient` serait un domain model mal fait — il mélangerait analyse et conception. Donc cette absence est correcte et volontaire, pas une faille.

## 5. Dans l'autre sens : des classes de 6.4 sans équivalent conceptuel dans 5.6

Deux classes de 6.4 n'ont même pas d'équivalent renommé dans 5.6 — elles sont nées à l'implémentation, pas dans l'analyse métier :

- **`MpiandryScan`** (`presence_service.dart`) : combine un `Mpiandry` (Map brute) et sa présence ouverte éventuelle (`PresenceMpiandry` Map brute ou `null`). C'est une **vue calculée** utile à l'écran de scan (faut-il proposer "entrée" ou "sortie" ?), pas un concept métier en soi — le métier ne "pense" pas en `MpiandryScan`, l'écran de scan en a juste besoin.
- **`FinancementSummary`** (`financement_summary_service.dart`) : agrège `EntreeFinanciere` + `Depense` + `FinancementConfig` sur une période pour produire un solde. Même logique : c'est un résultat de calcul pour le tableau de solde, pas une entité du domaine.

Ces deux classes sont la preuve que 6.4 ne cherche pas à "re-dessiner" 5.6 avec plus de détails — il documente une couche logicielle qui a ses propres besoins (classes de résultat, DTO), distincts du vocabulaire métier.

## 7. Le rôle du 6.3 : où les classes de 5.6 et 6.4 se rencontrent réellement

Le mémoire présente 6.3 comme un « extrait » de 6.4 (ligne d'intro du §6.3). Ce n'est vrai que pour la moitié de chaque diagramme : la partie *service* (le service concerné, ses dépendances `o--` vers `DatabaseHelper`/`ApiClient`/`SettingsStore`/un autre service) est effectivement un sous-ensemble fidèle de ce qui est dessiné en 6.4. Mais chaque diagramme de 6.3 **ajoute aussi une ou plusieurs classes de données en boîte complète**, qui n'existent dans 6.4 qu'à l'état de texte (nom de type après une méthode). 6.3 n'est donc pas un extrait au sens strict — c'est un extrait de 6.4 **enrichi** des classes de données que 6.4 compresse en texte pour rester lisible à l'échelle globale.

C'est précisément ce mécanisme qui explique ta question : pour les classes de domaine qui ont été promues en vraie classe Dart (`Malade`, `Formation`, `TypeAdidy`, `FinancementConfig`, `Bien`, `Tantara`, `MembreBirao`, `DirigeantToby`), c'est **en 6.3** qu'elles redeviennent visibles comme boîte à part entière — avec, en plus par rapport à 5.6, les méthodes calculées propres à la conception (`+isPresent`, `+isRepris`, `+estVide`, `+enCours`, `+isOngoingOn(day)`). C'est exactement la relation attendue entre un modèle conceptuel et sa conception détaillée : même structure de données, méthodes ajoutées — sauf que dans ce mémoire, cette relation ne se joue pas entre 5.6 et 6.4, elle se joue entre **5.6 et 6.3**.

Pour les 9 classes jamais matérialisées en Dart (groupe 3 du §2), 6.3 ne les fait pas réapparaître non plus : il les remplace systématiquement par une classe *dérivée*, construite pour le besoin exact de l'écran plutôt que pour représenter l'entité elle-même — `TobyInfo` au lieu de `Toby`, `MpiandryScan` au lieu de `Mpiandry` seul, `PresenceStay`/`PresenceGroup` au lieu de `PresenceMpiandry`, `FormationPresence` au lieu de `PresenceFormation`, `AdidyProgress` au lieu de `AdidyVersement`, `MaladeFinancementInfo` au lieu de `EntreeFinanciere`. `Sinoda`, `Fiangonana` et `Synchronisation` n'ont même pas ce traitement : aucun diagramme de 6.3 ne leur consacre de classe dérivée, à aucun titre — elles restent, du premier au dernier diagramme du mémoire, de simples lignes `Map` jamais nommées.

## 8. Conclusion — faut-il changer quelque chose ?

Non, rien à corriger dans le mémoire : l'asymétrie est méthodologiquement correcte (domain model = concepts métier purs ; diagramme de conception globale = architecture technique de la couche service), et elle reflète fidèlement un choix d'architecture réel et assumé (6.1) : les entités restent de simples porteurs de données (`Map` ou classes anémiques sans logique), toute l'intelligence vit dans les services. Un diagramme 6.4 qui aurait réintégré les 19 entités comme classes enrichies de méthodes aurait été redondant avec 5.6 et 6.3 sans rien apporter de nouveau — alors que 6.4, tel qu'il est, montre exactement ce que 5.6 et 6.3 ne montrent pas : la vue d'ensemble de qui dépend de qui pour accéder aux données et au réseau, sans le détail des classes de données qui alourdirait un diagramme censé rester lisible globalement.

Si la question tombe en soutenance ("pourquoi vos classes du domaine ne sont-elles pas dans votre diagramme de classe global ?"), la réponse tient en deux phrases : *5.6 modélise le métier, 6.4 modélise l'architecture logicielle qui le sert à l'échelle globale — ce sont deux systèmes de classes différents par nature. C'est le 6.3, diagramme par cas d'utilisation, qui réunit les deux : il reprend le service concerné de 6.4 et y ajoute, en boîte complète, la classe de données que 6.4 ne faisait que citer en texte — la même relation qu'en UML classique entre un modèle conceptuel et sa conception détaillée, simplement portée par un diagramme différent de celui qu'on attendrait.*
