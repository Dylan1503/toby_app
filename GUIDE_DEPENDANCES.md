# Guide approfondi — Les dépendances du projet

> « Dépendance » = un bout de code écrit par quelqu'un d'autre, publié sur **pub.dev** (l'équivalent, pour Dart/Flutter, de ce qu'est npm pour JavaScript ou Packagist pour PHP), qu'on déclare dans `pubspec.yaml` pour ne pas le réécrire soi-même. Quand tu lances `flutter pub get`, Flutter télécharge ces packages et leurs propres dépendances dans un cache local (`PUB_CACHE`), et génère `pubspec.lock` qui fige les versions exactes utilisées — pour que le projet compile pareil sur toutes les machines.

Ce document explique **chaque** dépendance du projet : pourquoi elle a été choisie (pas une autre), et **où précisément** elle est utilisée dans le code — vérifié par recherche dans les fichiers, pas deviné.

---

## 1. Dépendances d'exécution (`dependencies:`)

Ce sont celles qui partent **dans l'app installée** sur le téléphone du gérant.

### `flutter` (le SDK lui-même)

Pas un package comme les autres : c'est le framework Flutter lui-même (widgets, moteur de rendu, `MaterialApp`...). Tout le projet en dépend, évidemment.

### `sqflite: ^2.3.3` — la base de données locale

**Rôle** : accès à SQLite, le moteur de base de données embarqué dans le téléphone (pas de serveur de base de données à installer, le fichier `.db` vit directement dans le stockage de l'app).

**Où dans le code** : `lib/database/database_helper.dart` (ouverture de la base, `_onCreate`/`_onUpgrade`, toutes les requêtes), et directement dans certains services qui ont besoin de requêtes plus complexes que ce que `DatabaseHelper` expose déjà (`lib/services/financement_summary_service.dart`, `lib/services/restore_service.dart` — tous deux importent `package:sqflite/sqflite.dart` pour utiliser directement l'objet `Database`, par exemple pour une transaction).

**Pourquoi SQLite et pas autre chose** (comparatif déjà fait au §4.3.2 du mémoire, résumé ici) : le schéma local devait rester le **miroir fidèle** des tables MySQL du serveur SaFiF (mêmes colonnes, mêmes types) pour simplifier la synchronisation — une base relationnelle classique s'imposait, face à des alternatives NoSQL embarquées comme Hive ou ObjectBox qui n'auraient pas eu de notion de table/colonne directement transposable.

### `path: ^1.9.0` — construire un chemin de fichier proprement

**Rôle** : package utilitaire minuscule (quelques fonctions) pour construire des chemins de fichiers de façon portable (Android, iOS, etc. n'utilisent pas forcément le même séparateur `/` ou `\`).

**Où dans le code** : une seule utilisation, dans `database_helper.dart` (`import 'package:path/path.dart' as p;`), pour construire le chemin complet du fichier `.db` à partir du dossier de données de l'app.

### `mobile_scanner: ^5.2.3` — lire un QR code avec la caméra

**Rôle** : ouvre la caméra, détecte et décode les QR codes en direct.

**Où dans le code** : `lib/screens/scan_screen.dart` — l'écran de scan générique, réutilisé par trois écrans différents (`presence_scan.dart`, `formation_scan.dart`, `adidy_mpiandry_scan.dart`) qui branchent chacun le résultat du scan sur le bon service métier.

**Détail à savoir pour la soutenance** : un incident réel a eu lieu avec ce package. En version **release** (optimisée, celle qu'on distribuerait vraiment), l'outil de minification du code Android (R8) supprimait des classes de `mobile_scanner`/ML Kit parce qu'elles ne sont utilisées que par réflexion (donc R8 ne voit pas qu'elles servent) — la caméra plantait avec une erreur générique. Corrigé en désactivant la minification pour ce projet (`isMinifyEnabled = false` dans `android/app/build.gradle.kts`) plutôt que de chasser des règles ProGuard package par package — justifié ici car la taille de l'APK n'est pas un enjeu (pas de distribution sur un store). Détail complet dans `CLAUDE.md`, entrée du 2026-10-02.

### `http: ^1.2.2` — les appels réseau

**Rôle** : le package HTTP officiel de l'équipe Dart — construire et envoyer des requêtes GET/POST, lire la réponse.

**Où dans le code** : une seule porte d'entrée, `lib/services/api_client.dart` (`ApiClient`) — **tout** le reste de l'app passe par cette classe pour parler au serveur, jamais d'appel HTTP direct ailleurs. Voir `GUIDE_API_CONNEXION.md` pour le détail complet de son fonctionnement (réessais, délais, gestion des erreurs).

### `shared_preferences: ^2.3.2` — petite configuration persistante

**Rôle** : stockage clé-valeur simple (pas une base de données), pour de petites informations qui doivent survivre à la fermeture de l'app — un peu comme les cookies d'un navigateur, mais local à l'appareil.

**Où dans le code** : `lib/services/settings_store.dart` uniquement (`SettingsStore`), qui l'enveloppe entièrement — le reste de l'app ne connaît que `SettingsStore`, jamais `shared_preferences` directement. Ce qui y est stocké : le Toby choisi (`idToby`, `numSinoda`, `nomToby`), l'état du téléchargement de référence (`referenceReady`, curseurs de pagination `cursor_<table>`), et les repères du rafraîchissement incrémental (`last_refresh_<table>`, voir `GUIDE_API_CONNEXION.md` §7).

### `cupertino_icons: ^1.0.8` — **non utilisé**

Ajouté par défaut par le gabarit Flutter standard (`flutter create`), fournit la police d'icônes de style iOS (`CupertinoIcons`). **Vérifié dans le code : zéro utilisation dans `lib/`.** Cohérent avec le choix délibéré du projet de n'avoir quasiment aucune icône dans l'interface (convention « le texte seul porte le sens », voir `HomeTile`). N'a jamais été retiré de `pubspec.yaml` — sans risque (juste quelques Ko inutilisés dans l'app), mais à mentionner honnêtement si on te demande d'auditer les dépendances.

### `connectivity_plus: ^6.0.5` — **non utilisé, décision assumée**

Censé détecter si le téléphone a une connexion Internet. **Vérifié : zéro utilisation dans `lib/`** — aucun indicateur de statut réseau dans l'interface actuellement. Ce n'est pas un oubli : explicitement identifié et **mis de côté volontairement** (« on reste là d'abord et on fera ça quand on va vraiment l'utiliser ») plutôt que supprimé ou intégré à la hâte. Pour l'instant, l'app découvre l'absence de réseau simplement en essayant la requête HTTP et en laissant `ApiClient` échouer proprement (voir `GUIDE_API_CONNEXION.md` §6) — ce qui fonctionne, juste sans anticipation visuelle avant d'essayer.

---

## 2. Dépendances de développement (`dev_dependencies:`)

Celles-ci **ne partent jamais dans l'app installée** — utiles seulement pendant qu'on écrit/teste/compile le projet.

### `flutter_test` (SDK)

Le framework de test fourni avec Flutter (`testWidgets`, `expect`, `WidgetTester`...). Base des 219 tests du projet (`test/`).

### `sqflite_common_ffi: ^2.4.3` — exécuter sqflite sur un ordinateur, pas un téléphone

**Rôle** : `sqflite` « normal » ne fonctionne que sur un vrai appareil Android/iOS (il s'appuie sur le moteur SQLite natif du système). Pour faire tourner les tests automatisés sur la machine de développement (Windows, pas de téléphone), il faut une implémentation alternative qui parle au SQLite natif de l'OS via FFI (*Foreign Function Interface* — appeler une bibliothèque C directement depuis Dart). C'est ce que fait `sqflite_common_ffi`.

**Où dans le code** : uniquement dans `test/` (configuration d'une base en mémoire pour chaque test, fermée après — voir `CLAUDE.md`, section sur les pièges de test).

### `flutter_lints: ^6.0.0` — règles de qualité de code

**Rôle** : un ensemble de règles d'analyse statique (« lints ») qui signalent du code suspect ou non idiomatique *avant* même de l'exécuter — fautes de style, imports inutiles, code mort évident. Activé via `analysis_options.yaml`. `flutter analyze` (commande citée dans `CLAUDE.md`) s'appuie dessus.

### `flutter_launcher_icons: ^0.14.3` — générer l'icône de l'app

**Rôle** : outil en ligne de commande (`dart run flutter_launcher_icons`) qui prend **une seule image source** et génère automatiquement toutes les tailles/formats d'icônes nécessaires pour Android (icône classique + icône adaptative, qui se découpe différemment selon le lanceur du téléphone).

**Configuration** (toujours dans `pubspec.yaml`, section `flutter_launcher_icons:`) :
```yaml
flutter_launcher_icons:
  android: true
  image_path: "assets/images/logo_safif.png"
  adaptive_icon_background: "#FFFFFF"
  adaptive_icon_foreground: "assets/images/logo_safif_adaptive.png"
```
Utilise le logo **SAFIF** (pas le logo FJKM, réservé à l'écran « Mombamomba ny Toby » dans l'app elle-même) comme icône de l'application sur le téléphone.

---

## 3. Résumé — à retenir pour une question de soutenance

| Package | Famille | Rôle en une phrase |
|---|---|---|
| `sqflite` + `path` | exécution | Base de données locale SQLite, miroir du schéma serveur |
| `mobile_scanner` | exécution | Scanner la carte QR d'un Mpiandry |
| `http` | exécution | Parler au serveur Laravel (une seule porte d'entrée : `ApiClient`) |
| `shared_preferences` | exécution | Petite config persistante (Toby choisi, curseurs de sync) |
| `cupertino_icons` | exécution | **Inutilisé** — reliquat du gabarit Flutter par défaut |
| `connectivity_plus` | exécution | **Inutilisé** — mis de côté volontairement, pas encore de détection réseau explicite |
| `flutter_test` | dev | Framework de test (219 tests) |
| `sqflite_common_ffi` | dev | Faire tourner SQLite sur l'ordinateur de dev, pas juste sur téléphone |
| `flutter_lints` | dev | Règles de qualité/analyse statique du code |
| `flutter_launcher_icons` | dev | Génère l'icône de l'app à partir d'une seule image source |

**Une chose importante à savoir dire clairement** : ce projet a délibérément **peu** de dépendances (6 d'exécution, dont 2 inutilisées) — pas de package de gestion d'état (`provider`, `bloc`...), pas de package d'injection de dépendances, pas de framework UI tiers. C'est cohérent avec l'architecture en couches simple du reste du projet (voir `GUIDE_TECHNIQUE.md` §2) : moins de dépendances, moins de surface à maintenir, plus facile à expliquer et à tester.

---

## Pour aller plus loin

- `GUIDE_TECHNIQUE.md` — vue d'ensemble de toute l'architecture.
- `GUIDE_API_CONNEXION.md` — le détail de `http`/`ApiClient` et de la communication serveur.
- `pubspec.yaml` et `pubspec.lock` — les fichiers sources de vérité (versions exactes figées dans `pubspec.lock`).
