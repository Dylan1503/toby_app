# Toby App

Application mobile destinée à la gestion des **Toby** et des **Mpiandry**.

## 📱 Présentation

**Toby App** est une application mobile développée avec **Flutter** et **Dart** dans le cadre du projet de stage.

L'application a pour objectif de faciliter la gestion des Mpiandry affectés dans les différents Toby, notamment pour enregistrer leur **entrée** et leur **sortie** grâce au scan du QR code présent sur leur carte.

L'application sera utilisée par les responsables des Toby et devra pouvoir fonctionner même lorsque la connexion Internet n'est pas disponible.

## 🎯 Objectifs

* Identifier un Mpiandry grâce à son QR code.
* Enregistrer son arrivée dans un Toby.
* Enregistrer son départ.
* Consulter les informations nécessaires à la gestion des présences.
* Fonctionner hors ligne lorsque la connexion Internet est indisponible.
* Synchroniser les données avec le serveur lorsque la connexion est disponible.
* Éviter les doublons lors de la synchronisation.
* Permettre la gestion de plusieurs Toby avec une même application.

## 🛠️ Technologies utilisées

### Application mobile

* **Flutter**
* **Dart**
* **SQLite** pour le stockage local
* Scanner **QR Code**

### Backend existant

Le projet s'intègre avec une plateforme existante développée avec :

* **PHP**
* **Laravel**
* **MySQL**
* **API REST**

L'application mobile ne se connectera pas directement à la base de données. Les échanges de données passeront par l'API du serveur.

## 🏗️ Architecture générale

```text
┌─────────────────────────┐
│      Toby App           │
│       Flutter           │
│                         │
│  - Connexion            │
│  - Scan QR Code         │
│  - Entrée / Sortie      │
│  - Stockage local       │
└────────────┬────────────┘
             │
             │ HTTPS / API REST
             ▼
┌─────────────────────────┐
│   Serveur Laravel       │
│                         │
│  - Authentification     │
│  - API                  │
│  - Gestion des données  │
└────────────┬────────────┘
             │
             ▼
┌─────────────────────────┐
│     Base MySQL          │
│                         │
│  - Mpiandry             │
│  - Toby                 │
│  - Présences            │
└─────────────────────────┘
```

## 👤 Identification des Mpiandry

Les cartes des Mpiandry existantes contiennent déjà un **QR code**.

Le QR code contient notamment :

```json
{
  "base_code": "SaFiF",
  "agent_code": "<NumCarte>",
  "agent_name": "<Nom Prénom>"
}
```

Le champ `agent_code` correspond au numéro de carte du Mpiandry enregistré dans le système existant.

L'application utilisera ce QR code pour identifier le Mpiandry.

## 🗄️ Données existantes

Le système existant contient notamment les tables :

* `s_mpiandry` : informations des Mpiandry ;
* `s_toby` : informations des Toby ;
* `s_presence` : système de présence existant, principalement orienté vers les événements.

L'application Toby réutilisera les données existantes plutôt que de recréer les informations des Mpiandry et des Toby.

## 📴 Fonctionnement hors ligne

L'application devra fonctionner même sans connexion Internet.

Les opérations réalisées hors ligne seront enregistrées localement sur le téléphone.

Lorsque la connexion Internet sera disponible :

```text
Action sur le téléphone
        ↓
Stockage local
        ↓
Données en attente
        ↓
Connexion Internet disponible
        ↓
Synchronisation avec l'API
        ↓
Serveur Laravel
        ↓
Base MySQL
```

Un mécanisme d'identification unique sera utilisé afin d'éviter l'enregistrement d'une même opération plusieurs fois.

## 📂 Structure du projet

La structure évoluera au fur et à mesure du développement.

Structure Flutter initiale :

```text
toby_app/
│
├── android/
├── ios/
├── lib/
├── test/
├── web/
├── windows/
├── linux/
├── macos/
│
├── pubspec.yaml
├── pubspec.lock
├── analysis_options.yaml
├── .gitignore
└── README.md
```

Le dossier `lib/` contiendra progressivement le code principal de l'application.

Une organisation pourra ensuite être mise en place, par exemple :

```text
lib/
├── models/
├── services/
├── screens/
├── widgets/
├── database/
└── utils/
```

## 🔐 Sécurité

Quelques règles sont appliquées au projet :

* Ne pas stocker de mots de passe ou de clés secrètes dans Git.
* Ne pas connecter directement l'application mobile à MySQL.
* Utiliser l'API pour communiquer avec le serveur.
* Vérifier les droits du responsable côté serveur.
* Associer les opérations au Toby autorisé pour l'utilisateur connecté.

## 🚀 Installation et lancement

### Prérequis

* Flutter
* Dart
* Android SDK ou un appareil Android physique
* Git

### Vérifier Flutter

```bash
flutter --version
```

### Installer les dépendances

```bash
flutter pub get
```

### Lancer l'application

Avec un téléphone connecté :

```bash
flutter run
```

## 📌 État du projet

### Déjà réalisé

* [x] Création du projet Flutter
* [x] Vérification du fonctionnement de Flutter
* [x] Test de l'application sur téléphone
* [x] Analyse du système existant
* [x] Identification des tables `s_mpiandry` et `s_toby`
* [x] Analyse du fonctionnement des QR codes existants
* [x] Initialisation du dépôt Git

### À développer

* [ ] Configuration complète du repository Git
* [ ] Authentification
* [ ] Interface principale
* [ ] Scan du QR code
* [ ] Enregistrement de l'entrée
* [ ] Enregistrement de la sortie
* [ ] Stockage local SQLite
* [ ] Synchronisation avec le serveur
* [ ] Gestion des erreurs de synchronisation
* [ ] Tests
* [ ] Intégration avec l'API Laravel existante

## 👨‍💻 Projet

Projet réalisé dans le cadre d'un stage en développement informatique.

**Nom du projet :** Toby App
**Technologie mobile :** Flutter / Dart
**Backend existant :** Laravel / PHP
**Base de données :** MySQL
