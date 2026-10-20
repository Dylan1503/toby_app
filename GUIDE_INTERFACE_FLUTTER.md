# Guide approfondi — Comment l'interface est construite (Flutter)

> Ce document explique les mécanismes Flutter que le projet utilise **partout**, avec de vrais écrans du projet comme exemples — pas des exemples génériques trouvés sur Internet. Si on te demande en soutenance « comment un écran affiche-t-il ses données ? » ou « pourquoi pas de `provider`/`bloc` ? », les réponses sont ici.

---

## 1. Les deux types de widgets, et comment choisir

En Flutter, **tout** ce qui s'affiche est un **widget**. Il en existe deux familles :

- **`StatelessWidget`** — n'a pas de mémoire propre ; son affichage ne dépend que des valeurs qu'on lui donne à sa création. Exemple dans le projet : `EmptyMessage`, `HomeTile` (lib/widgets/) — on leur donne un texte, ils l'affichent, point final.
- **`StatefulWidget`** — a une mémoire propre (son **état**, le `State<T>` associé) qui peut changer **pendant que l'écran est affiché** sans recréer tout l'écran depuis zéro. **Tous les écrans du projet** (`lib/screens/`) sont des `StatefulWidget`, parce qu'un écran a toujours quelque chose qui peut changer en cours d'usage : une liste qui se charge, un filtre qu'on change, un champ qu'on remplit.

```dart
class MaladesScreen extends StatefulWidget {          // la "coquille", immuable
  const MaladesScreen({super.key, required this.services});
  final AppServices services;
  @override
  State<MaladesScreen> createState() => _MaladesScreenState();
}

class _MaladesScreenState extends State<MaladesScreen> {   // la mémoire vivante
  _Filter _filter = _Filter.presents;    // ex. : quel filtre est actif
  ...
}
```

**Point important à savoir expliquer** : `MaladesScreen` lui-même ne change jamais après sa création (`widget.services` est `final`) — c'est `_MaladesScreenState` qui porte tout ce qui est modifiable (`_filter`, `_query`, `_future`...).

---

## 2. `setState` — comment l'écran sait qu'il doit se redessiner

Flutter ne redessine **jamais** automatiquement un écran juste parce qu'une variable a changé. Il faut le lui dire explicitement, avec `setState(() { ... })` :

```dart
void _reload() {
  setState(() {
    _future = _load();   // on change l'état...
  });                     // ...et setState() dit à Flutter : "redessine-toi"
}
```

`setState` fait deux choses : (1) exécute le code qu'on lui donne (qui modifie une ou plusieurs variables d'état), (2) programme un nouvel appel à `build()` pour que l'écran reflète ces nouvelles valeurs. **Sans `setState`, la variable changerait bien en mémoire, mais rien à l'écran ne bougerait.**

Exemple très simple, un interrupteur (`MaladeFormScreen`) :
```dart
SwitchListTile(
  value: _mpandray,
  onChanged: (v) => setState(() => _mpandray = v),
)
```

---

## 3. `FutureBuilder` — afficher une donnée qui arrive de façon asynchrone

Presque toutes les données de l'app viennent de la base de données locale, et `sqflite` est **asynchrone** (ses méthodes renvoient un `Future`, pas la valeur tout de suite — voir `GUIDE_BASE_DE_DONNEES.md`). Un écran ne peut donc jamais afficher une liste de malades *immédiatement* à l'ouverture ; il doit afficher quelque chose pendant que la requête SQL s'exécute, puis la vraie liste une fois prête.

**C'est exactement le rôle de `FutureBuilder`** :

```dart
late Future<List<Malade>> _future = _load();   // lancé une fois, à la création de l'écran

FutureBuilder<List<Malade>>(
  future: _future,
  builder: (context, snapshot) {
    if (snapshot.connectionState != ConnectionState.done) {
      return const Center(child: CircularProgressIndicator());   // en cours de chargement
    }
    final malades = _filtered(snapshot.data ?? const []);        // chargé, on affiche
    if (malades.isEmpty) return const EmptyMessage(Mg.noSick);
    return ListView.separated(...);
  },
)
```

Trois états possibles, toujours gérés : **en chargement** (roue qui tourne), **vide** (`EmptyMessage`), **rempli** (la vraie liste). `home_screen.dart` fait la même chose en **cascade** (deux `FutureBuilder` imbriqués, un pour le nombre de présents, un pour le nombre d'éléments en attente d'envoi) — chacun se charge indépendamment.

**Pourquoi recharger un `Future` recrée tout (`_future = _load()`) plutôt que d'ajouter juste une ligne à une liste déjà en mémoire ?** Plus simple et plus sûr à écrire pour une app dont les listes restent petites (un Toby, pas des millions de lignes) : on redemande toujours la vérité à la base de données plutôt que de maintenir soi-même une copie en mémoire qui pourrait se désynchroniser du vrai contenu de la base.

---

## 4. `TextEditingController` — lire et préremplir un champ de texte

Un `TextField` seul n'a pas de mémoire ; pour lire ce que l'utilisateur tape (ou préremplir une valeur existante), il faut lui associer un **contrôleur** :

```dart
late final _nom = TextEditingController(text: widget.existing?.nom);
...
TextField(controller: _nom, decoration: const InputDecoration(labelText: Mg.sickName)),
...
// à la sauvegarde :
await widget.service.create(nom: _nom.text, ...);
```

`widget.existing?.nom` préremplit le champ **en modification** (`existing` non nul) ; en création, `existing` est `null`, donc le champ démarre vide. **Chaque contrôleur doit être libéré** (`dispose()`) quand l'écran se ferme, sinon il reste en mémoire inutilement :
```dart
@override
void dispose() {
  for (final c in [_nom, _age, _adresse, _enfants, _profession, _eglise, _dinika]) {
    c.dispose();
  }
  super.dispose();
}
```

---

## 5. Le patron complet d'un écran de liste (`MaladesScreen`)

Tout ce qui précède assemblé, avec un filtre (`ChoiceChip`) et une recherche en plus :

```dart
class _MaladesScreenState extends State<MaladesScreen> {
  _Filter _filter = _Filter.presents;
  final _query = TextEditingController();
  late Future<List<Malade>> _future = _load();

  Future<List<Malade>> _load() => widget.services.malade.list(
        present: switch (_filter) {
          _Filter.presents => true,
          _Filter.sortis => false,
          _Filter.tous => null,
        },
      );

  void _reload() => setState(() => _future = _load());

  List<Malade> _filtered(List<Malade> malades) {
    final q = _query.text.trim().toLowerCase();
    if (q.isEmpty) return malades;
    return malades.where((m) => m.nom.toLowerCase().contains(q)).toList();
  }
```

**Détail à savoir expliquer** : la recherche par nom **ne relance pas de requête SQL à chaque frappe** — elle filtre en mémoire (`_filtered`) la liste déjà chargée. Le changement de *filtre* (présents/sortis/tous), lui, **relance** une vraie requête (`_reload()` → `_load()`), parce que ça change la clause `WHERE` côté base de données. Le commentaire du code justifie ce choix : « la liste des malades d'un Toby reste petite et est déjà chargée en mémoire, pas besoin d'une requête SQL par frappe ».

---

## 6. Naviguer entre écrans, et recharger au retour

```dart
Future<void> _open(Widget screen) async {
  await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
  if (mounted) _reload();
}
```
`Navigator.of(context).push(...)` empile un nouvel écran par-dessus l'actuel (avec l'animation standard, flèche de retour automatique). Le `await` **met en pause** cette fonction jusqu'à ce que l'utilisateur revienne (appui sur retour, ou `Navigator.pop()` après une sauvegarde — voir `MaladeFormScreen._save()`, `Navigator.of(context).pop()`). Une fois revenu, `_reload()` redemande les données à jour — si l'utilisateur vient de créer un malade, il apparaît tout de suite dans la liste, sans geste supplémentaire.

**`if (mounted)`** : vérifie que l'écran est toujours affiché avant d'appeler `setState` — après un `await`, l'utilisateur a pu fermer l'écran entre-temps (ex. en revenant en arrière très vite) ; appeler `setState` sur un écran qui n'existe plus provoquerait une erreur.

---

## 7. Le patron complet d'un écran de formulaire (`MaladeFormScreen`)

Même écran sert à **créer** et à **modifier** (`existing` nul ou non) :

```dart
class MaladeFormScreen extends StatefulWidget {
  const MaladeFormScreen({super.key, required this.service, this.existing});
  final MaladeService service;
  final Malade? existing;     // null = création, non-null = modification
  ...
}
```

```dart
Future<void> _save() async {
  setState(() { _saving = true; _error = null; });
  try {
    if (widget.existing == null) {
      await widget.service.create(nom: _nom.text, ...);
    } else {
      await widget.service.update(id: widget.existing!.id, nom: _nom.text, ...);
    }
    if (!mounted) return;
    Navigator.of(context).pop();
  } on ScanException catch (e) {
    setState(() => _error = e.message);          // message métier, affiché tel quel
  } catch (e) {
    setState(() => _error = Mg.unexpected(e));    // erreur imprévue, message générique
  } finally {
    if (mounted) setState(() => _saving = false);
  }
}
```

- **`_saving`** désactive le bouton pendant l'enregistrement (`onSave: _saving ? null : _save` dans `SaveBar`) — évite un double-appui qui créerait deux fois la même ligne.
- **Deux types d'erreurs distingués** : `ScanException` (levée volontairement par les services pour une règle métier violée — ex. « le nom est obligatoire », voir `GUIDE_TECHNIQUE.md` §4) affiche son message directement, compréhensible pour le gérant ; toute autre exception (bug imprévu) affiche un message générique (`Mg.unexpected`) plutôt que de faire planter l'app.
- **`SaveBar`** (`lib/widgets/save_bar.dart`) affiche ce message d'erreur et le bouton « Tehirizo », toujours visible en bas de l'écran, sans dépendre du défilement du formulaire.

---

## 8. Pourquoi aucune gestion d'état externe (`provider`, `bloc`, `riverpod`...) ?

Parce que `setState` + `FutureBuilder` **suffisent** pour ce projet, et que l'architecture en couches (voir `GUIDE_TECHNIQUE.md` §2) place déjà toute la logique métier dans les **services**, pas dans les écrans. Les écrans n'ont besoin de retenir que :
- l'état d'un chargement en cours (`Future` + `FutureBuilder`),
- l'état d'un formulaire pas encore sauvegardé (`TextEditingController`, variables simples),
- un filtre/une sélection temporaire (ex. `_filter`).

Rien de tout ça n'a besoin d'être partagé entre plusieurs écrans en même temps (pas de panier d'achat global, pas de session utilisateur à synchroniser partout) — chaque écran redemande simplement la vérité aux services/à la base quand il en a besoin. Un package de gestion d'état existe pour partager un état complexe entre de nombreux widgets éloignés ; ce besoin ne s'est jamais présenté ici.

---

## 9. Questions probables de soutenance — réponses courtes

- **« `setState` ne force-t-il pas à redessiner tout l'écran, même ce qui n'a pas changé ? »** — Si, techniquement `build()` est rappelé en entier, mais Flutter compare l'arbre de widgets résultant à l'ancien (*diffing*, via les `Element`) et ne touche réellement à l'écran physique que ce qui a changé. Appeler `setState` souvent, sur des écrans de cette taille, n'est pas un problème de performance.
- **« Que se passe-t-il si on appelle `setState` après que l'écran a été fermé ? »** — Flutter lève une erreur (`setState() called after dispose()`). D'où la vérification `if (mounted)` systématique après un `await` dans ce projet.
- **« Pourquoi `late Future<...> _future = _load();` et pas directement dans `initState()` ? »** — Les deux sont possibles ; le projet utilise l'initialiseur de champ `late` directement, plus court, exécuté au même moment que l'aurait été `initState()` (à la création du `State`).
- **« Comment un écran sait-il qu'il doit se rafraîchir si une donnée a changé ailleurs ? »** — Il ne le sait pas automatiquement : c'est `_reload()` après un `Navigator.push` qui s'en charge explicitement (section 6). Il n'y a pas de mécanisme global de notification entre écrans — cohérent avec l'absence de gestion d'état partagée (section 8).

---

## Pour aller plus loin

- `GUIDE_TECHNIQUE.md` §2 et §5 — l'architecture générale et l'organisation des écrans.
- `GUIDE_BASE_DE_DONNEES.md` — pourquoi tout est asynchrone (`Future`) côté données.
- `lib/screens/malades_screen.dart` et `lib/screens/malade_form_screen.dart` — les deux fichiers sources complets cités ici.
