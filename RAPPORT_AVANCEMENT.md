# Avancement du projet Toby

Comparaison entre le planning « Phase 2 » remis pour la semaine du 21 au 25 septembre et le travail réellement effectué sur l'application mobile Toby (gestion des Toby et Mpiandry, FJKM).

- **Projet :** Toby App — Flutter, hors ligne, en malgache
- **Document de référence :** Planning Semaine 21–25/09
- **Période couverte :** 24–28 septembre (dates approximatives, à recouper avec votre propre calendrier)

## Sommaire

- [Comparaison jour par jour](#comparaison-jour-par-jour)
- [Ce qui dépasse largement le planning](#ce-qui-dépasse-largement-le-planning-de-la-semaine)
- [L'écart le plus visible : l'authentification](#lécart-le-plus-visible--lauthentification)
- [Ce qu'il reste à faire](#ce-quil-reste-à-faire)
- [Pour la rédaction du mémoire](#pour-la-rédaction-du-mémoire)

## Comparaison jour par jour

### 01 · Lundi 21/09 — Validation des besoins et fonctionnalités mobiles — **Dépassé**

Attendu : cahier des besoins + backlog.

Réalisé :
- Cahier des charges complet rédigé en amont (deux versions : condensée et détaillée), couvrant 10 modules fonctionnels — configuration, téléchargement de référence, présence des mpiandry, formations, malades, biens, adidy, financement, synchronisation, consultation web.
- Chaque règle métier est précisée avec ses cas limites (ex. anti-doublon des présences, contrainte « un seul scan par mpiandry et par jour de formation »).
- Points ouverts identifiés explicitement dès cette étape plutôt que découverts plus tard (sécurisation de l'API, format du QR, doublons d'adidy entre Toby d'un même Sinoda).

> **Surplus :** le document ne s'arrête pas au niveau « backlog » — il fixe déjà les règles métier fines normalement écrites après validation technique.

### 02 · Mardi 22/09 — Analyse de la base de données existante — **Dépassé**

Attendu : schéma + mapping des données.

Réalisé :
- Structure réelle du serveur récupérée par `SHOW COLUMNS` dans phpMyAdmin sur `s_mpiandry`, `s_fiangonana`, `s_toby` et `s_sinoda` — colonnes, types, clés, contraintes exactes, pas un schéma supposé.
- Découverte que la colonne `verrouiller` conditionne la fiabilité du numéro de carte : un mpiandry non verrouillé peut encore voir son numéro changer, donc son QR n'est pas scannable en confiance.
- Mapping Mobile ↔ serveur documenté *et* implémenté via des alias SQL dans le contrôleur Laravel (ex. `NumCarte as num_carte`).

> **Surplus :** le mapping a été vérifié sur les vraies données de production — 34 083 mpiandry et 5 233 Fiangonana téléchargés et contrôlés (aucun doublon de numéro de carte, 5 mpiandry sans Sinoda identifiés).

### 03 · Mercredi 23/09 — Conception des échanges Mobile ↔ API ↔ Web — **Dépassé**

Attendu : spécification API + flux.

Réalisé :
- Au-delà de la spécification : les endpoints sont développés, installés et testés en conditions réelles sur le serveur de production.
- `GET /api/mobile/{toby,mpiandry,fiangonana}` — téléchargement paginé et reprenable des données de référence.
- `POST /api/mobile/sync` — réception des données saisies hors ligne, avec upsert par `uuid` et transaction tout-ou-rien.
- Sécurisation par clé fixe (`X-API-Key`), sans toucher aux routes existantes du site (login, ping, événements).

> **Surplus :** le flux complet a tourné réellement — téléchargement puis renvoi de données depuis un téléphone Android jusqu'au serveur — alors que le planning ne demandait qu'un document de spécification à ce stade.

### 04 · Jeudi 24/09 — Architecture Flutter/Dart et initialisation — **Dépassé**

Attendu : projet Flutter initialisé (structure indicative `core/models/services/repositories/screens/widgets`), dépôt Git avec README, .gitignore, branches, commits.

Réalisé :
- Structure adaptée au projet plutôt que suivie à la lettre : `lib/config`, `lib/database` (schéma SQLite complet), `lib/services` (10 services métier), `lib/screens` (une vingtaine d'écrans), `lib/widgets`, `lib/l10n` (traduction malgache), `lib/utils`.
- Dépôt Git initialisé, `.gitignore`, commits explicites décrivant chaque fonctionnalité livrée, dépôt à jour sur GitHub.

> **Écart assumé :** pas de couche `repositories` séparée — les services accèdent directement à `DatabaseHelper`, jugé suffisant à cette taille de projet. Une branche de fonctionnalité a été utilisée une fois puis fusionnée dans `main` ; le choix a ensuite été fait de continuer à travailler directement sur `main` plutôt que de multiplier les branches.

### 05 · Vendredi 25/09 — Authentification, rôles et premier appel API — **Hors périmètre (choix produit)**

Attendu : écran de connexion, gestion identifiant/mot de passe, session/token, rôles Administrateur / Responsable / Utilisateur, permissions, tests d'erreurs de connexion.

**Réalisé différemment, par décision documentée :** le cahier des charges de Toby exclut explicitement tout système de connexion (aucun identifiant, aucun mot de passe, aucune donnée personnelle du gérant stockée). Le contrôle d'accès repose sur la possession physique du téléphone, rattaché une fois pour toutes à un seul Toby au premier lancement. Il n'y a donc pas de rôles Administrateur / Responsable / Utilisateur côté mobile — un choix motivé par le terrain (gérants âgés, zones rurales, simplicité d'usage prioritaire).

Ce qui correspond quand même au critère « premier appel API » :
- Plusieurs appels réels et fonctionnels : téléchargement de la liste des Toby, des mpiandry, des Fiangonana, envoi des données saisies.
- Gestion des erreurs réseau : nouvelles tentatives à délai croissant, temporisation, messages d'erreur traduits en malgache — couvre en pratique le test « erreur réseau » demandé pour l'authentification.

## Ce qui dépasse largement le planning de la semaine

Au-delà des cinq missions journalières, l'application est aujourd'hui fonctionnelle de bout en bout sur les modules suivants — testée à la fois par une suite automatisée et sur un téléphone Android réel.

**Présence des mpiandry**
- Scan du QR des cartes existantes (format confirmé depuis le code source du site : JSON encodé en base64)
- Saisie manuelle de secours si la caméra échoue
- Historique des séjours groupé par période d'arrivée/départ commune

**Formations**
- Création, dates de début/fin
- Présence par scan, une fois par jour et par mpiandry, sans doublon
- Annulation d'un scan pendant quelques secondes

**Malades**
- Enregistrement à l'arrivée, séjours de plusieurs jours
- Sortie enregistrée séparément, filtres présents / sortis / tous

**Biens**
- Biens permanents et non permanents (dons), donateur en texte libre
- Reprise d'un don enregistrée séparément

**Interface en malgache**
- Tous les textes affichés traduits (fichier unique, relu et corrigé)
- Conçue pour des gérants âgés : gros boutons, fort contraste, calendrier simplifié

**Synchronisation manuelle**
- Bouton « Alefa », historique des tentatives, reprise après échec sans perte ni doublon
- Testée jusqu'au serveur réel, données de test vérifiées puis nettoyées

### En chiffres

| Élément | Valeur |
|---|---|
| Tests automatisés | 84 |
| Mpiandry téléchargés et vérifiés | 34 083 |
| Fiangonana téléchargées | 5 233 |
| Endpoints serveur développés et testés | 4 |
| Modules métier fonctionnels | 5 |

## L'écart le plus visible : l'authentification

Le planning générique attend un écran de connexion avec rôles. Le projet Toby en fait volontairement l'économie — un point à expliquer clairement plutôt qu'à présenter comme un retard.

- **Ce que dit le cahier des charges de Toby** (rédigé avant cette semaine de planning) : aucune information personnelle du gérant n'est stockée, et aucun identifiant ni mot de passe n'est demandé.
- **Comment l'accès est contrôlé à la place :** chaque téléphone est associé à un seul Toby, une fois, au premier lancement. La sécurité repose sur la possession physique de l'appareil plutôt que sur un compte.
- **Pourquoi le signaler dans le mémoire :** c'est une adaptation assumée du cadre méthodologique générique à un contexte réel — gérants âgés, zones rurales, connexion instable — où un système de comptes aurait ajouté de la friction sans bénéfice pour l'utilisateur final.

## Ce qu'il reste à faire

Le reste du cahier des charges initial de Toby, non couvert par le planning de cette semaine.

- **[Bloqué] Adidy** (contributions riz/argent des mpiandry et des Fiangonana) — en attente d'une décision : que faire si deux Toby du même Sinoda enregistrent le même adidy le même mois ?
- **[À faire] Financement** (dépenses et entrées financières) — dépend des adidy : un adidy « argent » marqué fait doit générer une entrée financière automatique.
- **[À faire] Page de consultation web** — afficher, sur la fiche de chaque Toby, les données synchronisées (présences, formations, malades, biens), filtrées par Toby.
- **[À faire] Test terrain** — essai avec un vrai gérant, sur le terrain, sans connexion.
- **[Hors périmètre] Authentification et rôles** — exclus par décision produit, voir la section précédente.

## Pour la rédaction du mémoire

**Matière déjà disponible :** la documentation technique tenue au fil de l'eau (dates, difficultés rencontrées et solutions apportées — par exemple le format de date ISO 8601 du téléphone incompatible avec MySQL, ou le blocage d'un test d'interface causé par l'accès réel à la base SQLite) couvre déjà la matière attendue pour le journal de développement. Elle reste à mettre en forme dans le document de suivi du mémoire, avec les dates exactes de chaque étape.

---

*Document préparé à partir du suivi de développement de l'application Toby et du planning « Phase 2 » remis pour la semaine du 21 au 25 septembre.*
