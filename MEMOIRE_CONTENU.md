# Contenu du mémoire — Toby App

> Document de travail : tout le texte rédigeable a été préparé ci-dessous, dans l'ordre du plan (Partie I → III). N'y figurent ni sommaire, ni table des matières, ni captures d'écran/photos — à vous de les ajouter dans Word une fois la mise en forme faite.
>
> Chaque endroit où il me manque une information personnelle ou institutionnelle (nom de l'école, ville, encadreurs, dates exactes, jury...) est marqué **[À compléter : ...]**. Je n'ai pas inventé ces détails.

---

## NOMENCLATURE

- **API** : Application Programming Interface (Interface de Programmation d'Application)
- **BDD** : Base de Données
- **CRUD** : Create, Read, Update, Delete
- **FJKM** : Fiangonan'i Jesoa Kristy eto Madagasikara (Église de Jésus-Christ à Madagascar)
- **HTTP** : HyperText Transfer Protocol
- **IDE** : Integrated Development Environment (Environnement de Développement Intégré)
- **JSON** : JavaScript Object Notation
- **QR code** : Quick Response code
- **SGBD** : Système de Gestion de Base de Données
- **SGBDR** : Système de Gestion de Base de Données Relationnelle
- **SQL** : Structured Query Language
- **UI** : User Interface (Interface Utilisateur)
- **UML** : Unified Modeling Language
- **UUID** : Universally Unique Identifier
- **UX** : User Experience (Expérience Utilisateur)

---

## INTRODUCTION

Les organisations religieuses et sociales, à l'instar des administrations publiques, gèrent quotidiennement un volume important d'informations : identités, présences, biens, contributions financières. Lorsque cette gestion repose uniquement sur des registres papier, elle devient lente, sujette aux erreurs et difficile à centraliser, en particulier dans les zones rurales où l'accès à Internet reste instable ou absent.

Au sein de la FJKM (Fiangonan'i Jesoa Kristy eto Madagasikara), les **Toby** — centres de retraite et d'accompagnement spirituel — accueillent au quotidien des **Mpiandry** (bergers) qui veillent sur des **malades** venus y séjourner. Chaque Toby doit également suivre ses **biens**, ses **formations**, ses **contributions (Adidy)** versées par les Mpiandry et les Fiangonana, et le **suivi financier** (loyers, droits d'admission, dons, dépenses) qui en découle. Un système web existant, **SaFiF**, centralise déjà au niveau du Sinoda les données de référence des Mpiandry et des Fiangonana, mais aucun outil ne permettait, jusqu'ici, un suivi numérique de l'activité quotidienne à l'intérieur même d'un Toby — notamment en l'absence de connexion Internet.

C'est dans ce contexte qu'est né le projet **Toby App** : une application mobile Flutter fonctionnant **entièrement hors ligne**, destinée aux gérants de Toby, permettant d'enregistrer localement les présences, les formations, les malades, les biens, les Adidy et le financement, puis de synchroniser manuellement ces données vers le système SaFiF existant dès qu'une connexion est disponible — avec, en complément, une restauration manuelle qui permet de retrouver ces mêmes données en cas de perte ou de réinitialisation du téléphone.

Ce mémoire est structuré en trois parties. La première présente les généralités : l'établissement de formation, l'organisme d'accueil (FJKM / Toby) et la description du projet. La deuxième est consacrée à l'analyse et à la conception du système. La troisième traite de la réalisation et de la mise en œuvre de l'application.

---

# PARTIE I. PRESENTATIONS

## Chapitre 1. Présentation de l'établissement

**[À compléter : nom de votre école/université, adresse, mentions/parcours, historique — je n'ai pas cette information dans notre échange, je ne peux donc pas la rédiger à votre place sans risquer d'inventer des faits inexacts.]**

## Chapitre 2. Présentation de l'organisme d'accueil

### 2.1. Le FJKM

La FJKM (Fiangonan'i Jesoa Kristy eto Madagasikara — Église de Jésus-Christ à Madagascar) est l'une des principales églises protestantes malgaches. Son organisation est hiérarchique :

- **Foibe** : l'instance nationale ;
- **Sinoda** : le synode régional, qui regroupe plusieurs Fiangonana et Toby d'une même zone géographique ;
- **Fiangonana** : l'église locale ;
- **Toby** : centre de retraite et d'accompagnement spirituel, rattaché à un Sinoda.

### 2.2. La Sampana Fifohazana (SAFIF)

C'est au sein de la **Sampana Fifohazana (SAFIF)** — la branche « Réveil » de la FJKM — que ce stage a été réalisé, et non au sein d'un Toby en particulier : l'application développée est destinée à l'ensemble des Toby de Madagascar, pas seulement à celui ayant servi aux tests réels (voir §2.4 et chapitre 7).

Le **Fifohazana** (« Réveil ») est un mouvement de renouveau spirituel propre au protestantisme malgache, né en 1894-1895 dans le village de **Soatanana**, en pays Betsileo, à l'initiative de **Rainisoalambo** (1830-1904). Guérisseur traditionnel converti au christianisme après une grave maladie vécue comme un appel divin, il rejette les croyances ancestrales et commence à prêcher autour de lui ; le mouvement, d'abord réuni à Ambatoreny, s'installe à Soatanana en 1902 et se répand largement à partir de 1899. C'est de ce mouvement que viennent directement les termes centraux du Toby : les **Mpiandry** (bergers), évangélistes laïcs qui en assurent l'accompagnement, et le **Toby** lui-même, lieu de rassemblement et de retraite.

Intégrée à la FJKM comme Sampana (branche) à part entière, SAFIF forme et consacre les Mpiandry (plusieurs mois de formation, prière et jeûne) et organise les rassemblements (Toby) à travers les différents Sinodamparitany du pays. Comme toute Sampana de la FJKM, SAFIF reprend l'organisation géographique de l'église (Foibe, Sinodamparitany) mais y ajoute ses propres échelons et organes de gouvernance, propres au Fifohazana :

```mermaid
flowchart TD
    subgraph FOIBE["Foibe SAFIF (instance nationale)"]
        direction LR
        F1["Birao"]
        F2["Komity Foibe"]
        F3["Zaikabe"]
    end

    subgraph SP["Sinodamparitany (échelon régional de SAFIF)"]
        direction LR
        S1["Birao"]
        S2["Mpihevi-draharaha"]
        S3["Komity lehibe"]
    end

    subgraph TOBY["Toby"]
        direction LR
        T1["Birao"]
        T2["Komity"]
    end

    subgraph FITAND["Fitandremana"]
        direction LR
        FI1["Birao"]
        FI2["Komity"]
        FI3["Fivoriam-be"]
    end

    FOIBE --> SP
    SP --> TOBY
    SP --> FITAND
```

`Toby` et `Fitandremana` sont tous deux directement rattachés au `Sinodamparitany` de SAFIF, chacun avec son propre bureau (Birao) et comité (Komity) — c'est au niveau du `Toby` que se situe le Birao modélisé dans l'application (sept postes fixes, voir §5.2).

**Siège** : Antananarivo, Analakely, Lot II B 18 – Totohabato Ranavalona I<sup>re</sup>, Analakely, B.P. 623, Tana 101.

**[À compléter : date de création de SAFIF en tant que Sampana au sein de la FJKM (distincte de la date du mouvement Fifohazana lui-même, 1894-1895), nom des responsables actuels.]**

*À ne pas confondre* : SAF/FJKM (Sampan'Asa Fampandrosoana), une organisation de développement humanitaire de la FJKM sans rapport avec la Sampana Fifohazana, malgré la proximité des sigles.

### 2.3. Le Toby et le rôle du Mpiandry

Un Toby accueille des personnes en difficulté spirituelle ou physique (les **malades**) accompagnées par des **Mpiandry** — des bergers, laïcs formés et reconnus par l'église pour assurer un accompagnement fondé sur la prière et le soutien communautaire. Chaque Mpiandry est identifié par un **numéro de carte** (NumCarte), au format `<Num_Sinoda>/<NN>`, matérialisé sur une carte imprimée avec un QR code.

Un Toby gère également :
- des **formations** destinées aux Mpiandry ;
- des **biens** (matériel permanent, dons ponctuels) ;
- les **Adidy** (contributions périodiques en nature ou en argent versées par les Mpiandry et les Fiangonana) et le **suivi financier** (loyers, droits d'admission, dons, dépenses) qui en découle ;
- sa propre **identité** (histoire, bureau, dirigeants successifs).

### 2.4. Le système existant : la plateforme SaFiF

**SaFiF** est la plateforme web existante (Laravel / MySQL), développée et exploitée par la Sampana Fifohazana, hébergée sur `web.fjkm-safif.mg`, qui centralise au niveau du Sinoda les données de référence des Mpiandry et des Fiangonana (base `fjkmsafi_database`). Elle gère notamment les cartes de Mpiandry (génération du QR code, marquage `verrouiller` qui atteste qu'un numéro de carte est stable), mais ne proposait, avant ce projet, aucun outil de gestion quotidienne hors ligne au niveau de chaque Toby.

**[À compléter : nom du Sinoda et/ou du Toby ayant servi aux tests réels de l'application (données réelles déjà citées : 34 083 Mpiandry, 5 233 Fiangonana), adresse, effectifs, historique propre à ce terrain de test.]**

## Chapitre 3. Description du projet

### 3.1. Formulation

Les Toby ne disposent d'aucun outil numérique adapté à leur fonctionnement : la présence des Mpiandry, le suivi des malades, des formations et des biens sont enregistrés manuellement sur papier. Cette situation entraîne une perte de temps, des risques d'erreur, une absence totale d'historique consultable, et rend impossible toute remontée d'information vers le Sinoda sans ressaisie manuelle. Or, la majorité des Toby se trouvent dans des zones où la connexion Internet est instable, absente, ou coûteuse — ce qui exclut d'emblée une application purement en ligne.

La conception et la mise en place d'une application mobile fonctionnant hors ligne, avec synchronisation manuelle ponctuelle vers SaFiF, apparaît comme la réponse adaptée à ce contexte.

### 3.2. Objectif et besoins de l'utilisateur

#### 3.2.1. Objectif

L'objectif du projet est de concevoir et développer une application mobile Flutter, utilisable sans connexion Internet, permettant à un gérant de Toby d'enregistrer et de consulter localement les données de son Toby (présences, formations, malades, biens), puis de les transmettre au système SaFiF par une synchronisation manuelle dès qu'une connexion est disponible.

#### 3.2.2. Besoins

**Acteur unique : le Gérant du Toby.** Contrairement à un système d'entreprise classique, l'application ne définit ni rôles ni comptes utilisateurs : chaque téléphone est rattaché une fois pour toutes à un seul Toby lors du premier lancement. La sécurité d'accès repose sur la possession physique de l'appareil, et non sur une authentification — un choix délibéré, justifié au chapitre 4.

**Besoins fonctionnels :**
- Choisir son Toby lors du premier lancement (configuration unique) ;
- Télécharger les données de référence (liste des Mpiandry et Fiangonana du Sinoda), de façon paginée et reprenable en cas d'interruption, puis la rafraîchir ultérieurement (nouveautés et modifications seulement, sans tout retélécharger) ;
- Scanner le QR code d'une carte de Mpiandry pour enregistrer une entrée ou une sortie de présence, avec saisie manuelle de secours si la caméra ou le QR sont inutilisables ;
- Consulter la liste des Mpiandry actuellement présents, et l'historique des séjours groupés par période d'arrivée/départ commune ;
- Créer une formation (titre, dates de début et de fin), la modifier tant qu'elle n'a pas commencé, et y enregistrer une présence par scan, une seule fois par jour et par Mpiandry, avec possibilité d'annuler un scan erroné dans les secondes qui suivent ;
- Enregistrer l'arrivée d'un malade (informations personnelles et administratives), le modifier tant qu'il est présent, rechercher un malade par nom, puis enregistrer sa sortie de façon séparée, avec filtres présents / sortis / tous ;
- Enregistrer les biens du Toby, permanents ou non permanents (dons, donateur en texte libre), les modifier (un bien non permanent, tant qu'il n'a pas été repris), et enregistrer la reprise d'un don par son donateur ;
- Définir les types de contributions (Adidy) propres au Toby, pour les Mpiandry et pour les Fiangonana (nom, unité, périodicité, cible annuelle ou mensuelle), les modifier tant qu'aucun versement n'a été enregistré, et les désactiver sans jamais perdre l'historique ; enregistrer un versement par scan (Mpiandry) ou par recherche du nom (Fiangonana), avec suivi de la progression par rapport à la cible ;
- Configurer, pour le Toby, un loyer mensuel et/ou un droit d'admission facultatifs appliqués aux malades ; suivre, pour chaque malade, le loyer dû mois par mois pendant son séjour et le droit d'admission ; enregistrer des rentrées libres (dons, cotisations) et des dépenses ; consulter un solde global (toute la période, l'année en cours ou le mois en cours) ;
- Tenir à jour l'identité du Toby : une fiche d'histoire, les sept postes fixes du Bureau (Birao), et la liste historisée des dirigeants (Ray aman-dreny) ;
- Synchroniser manuellement les données saisies hors ligne vers le serveur SaFiF via un bouton dédié (« Alefa »), avec historique des tentatives et reprise après échec sans perte ni doublon ;
- Restaurer manuellement, depuis le serveur, les données déjà synchronisées par ce Toby (via un bouton « Restaurer »), en cas de perte ou de réinitialisation du téléphone, sans jamais créer de doublon.

**Besoins non fonctionnels :**
- Fonctionnement garanti sans connexion Internet (l'application doit rester pleinement utilisable hors ligne, la synchronisation étant le seul moment où une connexion est requise) ;
- Interface entièrement en malgache, pensée pour des gérants de Toby souvent âgés : gros boutons, fort contraste, calendrier simplifié ;
- Robustesse face aux coupures réseau lors de la synchronisation (nouvelles tentatives à délai croissant, reprise sans doublon grâce à un identifiant `uuid` par enregistrement) ;
- Aucune donnée personnelle du gérant n'est stockée, aucun mot de passe n'est demandé.

### 3.3. Moyens nécessaires à la réalisation du projet

**Moyens humains**

| Humains | Description |
|---|---|
| Stagiaire | RATOVOMANANA Dylan Nomentsoa Fiderana — étudiant en L3 Ingénierie logicielle et systèmes d'information (ILSI), conception et développement |
| Encadreur professionnel (SAFIF) | RANOMENJANAHARY Soloforado Martial |
| Encadreur pédagogique | Dr Zilga |

**Moyens matériels**

**[À compléter : caractéristiques de votre ordinateur de développement, et le modèle de téléphone Android utilisé pour les tests réels (Infinix X6817).]**

**Moyens logiciels**

| Logiciel | Utilisation |
|---|---|
| Flutter SDK / Dart | Développement de l'application mobile multiplateforme |
| sqflite | Base de données locale SQLite embarquée dans l'application |
| Laravel (existant) | Framework PHP du serveur SaFiF, étendu par de nouveaux points d'entrée API |
| MySQL (existant) | Base de données du serveur SaFiF |
| phpMyAdmin | Administration de la base MySQL distante (accès sans SSH) |
| Visual Studio Code | Environnement de développement intégré |
| Visual Paradigm (Community Edition) | Conception des diagrammes UML |
| Git / GitHub | Gestion de version et suivi du code source |
| Postman | Test des points d'entrée API |

### 3.4. Résultats attendus

- Une application mobile fonctionnelle, utilisable intégralement hors ligne ;
- Une synchronisation manuelle fiable, sans perte ni duplication de données, vers le serveur SaFiF existant ;
- Un téléchargement des données de référence robuste, testé sur les données réelles du Sinoda (34 083 Mpiandry, 5 233 Fiangonana) ;
- Une interface en malgache, accessible à des utilisateurs âgés ;
- Une couverture de tests automatisés garantissant la non-régression des fonctionnalités livrées (219 tests, tous modules confondus).

### 3.5. Chronogramme de travail

**[À compléter : dates exactes de début et de fin de stage, et diagramme de Gantt correspondant. Repère connu : un planning hebdomadaire de référence courait du 21 au 25 septembre, sur lequel le travail réellement effectué a largement débordé — voir `RAPPORT_AVANCEMENT.md` dans le projet pour le détail jour par jour déjà rédigé, réutilisable comme matière pour cette section et pour le futur « journal de développement ».]**

---

# PARTIE II. ANALYSE ET CONCEPTION

## Chapitre 4. Analyse préalable

### 4.1. Analyse de l'existant

#### 4.1.1. Organisation actuelle

Au niveau de chaque Toby, la présence des Mpiandry, l'arrivée et la sortie des malades, le suivi des biens et des formations sont aujourd'hui consignés sur des registres papier tenus par le gérant. Ces registres ne sont ni centralisés ni consultables à distance. Au niveau du Sinoda, la plateforme SaFiF centralise déjà les données de référence (identité des Mpiandry, des Fiangonana), mais uniquement en ligne, et sans lien avec l'activité quotidienne des Toby.

#### 4.1.2. Inventaire des moyens matériels et logiciels

| Nom | Caractéristique |
|---|---|
| Registres papier | Support unique de suivi des présences, malades, biens |
| Téléphone du gérant | Souvent un smartphone Android d'entrée de gamme, connexion Internet intermittente |
| Plateforme SaFiF | Accessible uniquement en ligne, gère les données de référence du Sinoda |

### 4.2. Critiques de l'existant

#### 4.2.1. Points forts du système actuel

La plateforme SaFiF constitue une base de données de référence fiable et déjà en place pour les Mpiandry et les Fiangonana d'un Sinoda, incluant un mécanisme de fiabilisation du numéro de carte (`verrouiller`). C'est une fondation solide sur laquelle s'appuyer plutôt qu'un système à reconstruire entièrement.

#### 4.2.2. Points faibles du système actuel

- Aucun outil numérique de suivi au niveau du Toby lui-même ;
- Dépendance totale au papier pour les présences, les malades et les biens ;
- Impossibilité de fonctionner sans connexion, alors que la majorité des Toby sont en zone rurale peu ou pas connectée ;
- Aucune traçabilité ni historique consultable facilement ;
- Risque d'erreurs et de pertes de registres papier.

### 4.3. Conception avant-projet

#### 4.3.1. Proposition des solutions

- **Solution 1** : utiliser une application de gestion générique existante (ERP léger ou tableur partagé en ligne) — inadaptée car elle suppose une connexion permanente et ne correspond pas au fonctionnement spécifique d'un Toby (Mpiandry, malades, Adidy).
- **Solution 2** : concevoir une application mobile sur mesure, fonctionnant hors ligne, avec synchronisation manuelle vers SaFiF — solution retenue.

| | Avantages | Inconvénients |
|---|---|---|
| **Solution 1** | Rapide à mettre en place, aucun développement | Nécessite une connexion permanente, ne correspond pas au fonctionnement du Toby, coût d'abonnement récurrent |
| **Solution 2** | Fonctionne hors ligne, adaptée exactement aux besoins du Toby, s'appuie sur l'existant (SaFiF) sans le remplacer | Développement plus long, nécessite une synchronisation fiable |

**Solution retenue :** la Solution 2, pour sa capacité à fonctionner sans connexion — contrainte incontournable sur ce terrain — et son intégration avec le système SaFiF déjà en place plutôt qu'un remplacement complet.

#### 4.3.2. Méthodes de conception et outils utilisés

**a. Méthode de conception**

Comme pour toute conception orientée objet moderne, la méthode **2TUP (2 Tracks Unified Process)**, pilotée par UML, a été retenue : elle sépare la capture des besoins fonctionnels (le métier du Toby) de la capture des besoins techniques (contrainte hors ligne, synchronisation), avant de les fusionner en conception puis en réalisation. Cette approche itérative et orientée objet convient particulièrement à un projet où les règles métier (verrouillage des cartes, anti-doublon des présences) ont dû être découvertes progressivement en explorant la base de données existante.

**b. Outils**

*Outil de modélisation* : Visual Paradigm (Community Edition), pour sa gratuité, son accessibilité et la qualité de ses diagrammes UML.

*Langage et framework mobile — comparatif :*

| | Flutter / Dart | React Native | Natif (Kotlin/Swift) |
|---|---|---|---|
| **Avantages** | Un seul code pour Android/iOS, excellent support SQLite embarqué (sqflite), rendu graphique identique sur tous les appareils, hot-reload rapide | Un seul code également, large communauté JavaScript | Performances maximales, accès complet aux API systèmes |
| **Inconvénients** | Écosystème plus jeune que React Native | Pont JavaScript-natif parfois source de lenteurs, moins mature pour le offline-first | Deux bases de code séparées à maintenir (Android + iOS), coût de développement doublé |

Flutter a été retenu pour son support natif du stockage local SQLite, essentiel dans une application devant fonctionner intégralement hors ligne, et pour la possibilité de cibler Android (prioritaire sur ce terrain) avec un seul code source.

*Base de données locale — comparatif :*

| | SQLite (sqflite) | Hive | ObjectBox |
|---|---|---|---|
| **Avantages** | Base relationnelle classique, requêtes SQL directement transposables du schéma MySQL existant, très mature | Très rapide, simple pour des objets Dart | Performances élevées |
| **Inconvénients** | Un peu plus verbeux que les solutions NoSQL embarquées | Pas de relations ni de requêtes SQL, moins adapté à un schéma calqué sur une base relationnelle existante | Moins répandu, migration de schéma plus contraignante |

SQLite a été choisi car le schéma local devait rester le miroir fidèle des tables du serveur SaFiF (mêmes colonnes, mêmes types), pour simplifier la synchronisation bidirectionnelle.

*Serveur* : Laravel (PHP), déjà en place pour SaFiF — le projet n'a pas eu à choisir ce framework, mais à l'étendre par de nouveaux points d'entrée API dédiés au mobile, sans toucher aux fonctionnalités existantes du site (connexion, événements).

*IDE* : Visual Studio Code, pour son extension Flutter/Dart officielle et sa légèreté.

*Gestion de version* : Git, avec un dépôt hébergé sur GitHub, travaillé directement sur la branche `main`.

---

## Chapitre 5. Analyse conceptuelle

### 5.1. Présentation de la méthode utilisée

La méthode 2TUP et la notation UML utilisées ici suivent les principes généraux du génie logiciel orienté objet : cycle de développement en « Y » séparant branche fonctionnelle et branche technique, notation graphique standardisée par l'OMG pour représenter les besoins, la conception, puis la réalisation.

### 5.2. Dictionnaire des données

| Rubrique | Description | Type | Remarque |
|---|---|---|---|
| mpiandry_num_carte | Numéro de carte du Mpiandry | AN | Format `<Num_Sinoda>/<NN>` ; scannable quel que soit l'état de verrouillage côté SaFiF |
| mpiandry_nom / mpiandry_prenom | Identité du Mpiandry | A | Données de référence, téléchargées, lecture seule |
| mpiandry_verrouiller | Indique si le numéro de carte est stabilisé côté SaFiF | N (0/1) | Information de provenance ; n'empêche plus le scan côté Toby App |
| fiangonana_nom | Nom de la Fiangonana | A | |
| num_sinoda | Numéro du Sinoda de rattachement | N | Clé de portée pour Mpiandry, Fiangonana et les Adidy de Fiangonana |
| toby_nom | Nom du Toby | A | |
| presence_date_entree | Date/heure d'entrée en présence (Mpiandry) | DT | |
| presence_date_sortie | Date/heure de sortie de présence (Mpiandry) | DT | Null tant que le Mpiandry est présent |
| presence_formation_date | Date du scan de présence à une formation | D | Une ligne par Mpiandry, par formation et par jour (anti-doublon) |
| formation_titre | Intitulé de la formation | A | |
| formation_date_debut / formation_date_fin | Période de validité de la formation | D | Modifiable tant que `date_debut` n'est pas dépassée |
| malade_nom | Nom du malade | A | |
| malade_age | Âge du malade | N | |
| malade_adresse | Adresse du malade | AN | |
| malade_sexe | Sexe du malade | A | Valeur stockée en français (`Homme`/`Femme`), affichée en malgache |
| malade_situation_familiale | Situation familiale | A | `Célibataire` / `Marié(e)` / `Divorcé(e)` / `Veuf(ve)` |
| malade_nombre_enfants | Nombre d'enfants | N | |
| malade_profession | Profession | A | |
| malade_nom_fiangonana | Fiangonana d'origine du malade | A | Texte libre, non lié à la table `fiangonana` |
| malade_mpandray | Indique si le malade est communiant | N (0/1) | |
| malade_efa_nanaovana_asa | Indique si un accompagnement a déjà été fait | N (0/1) | |
| malade_dinika_fandraisana | Compte-rendu d'entretien d'accueil | AN | |
| malade_date_entree | Date d'arrivée du malade | D | |
| malade_date_sortie | Date de sortie du malade | D | Null tant que présent ; au-delà, la fiche du malade est verrouillée |
| bien_nom | Nom du bien | A | |
| bien_description | Description du bien | AN | |
| bien_permanent | Indique si le bien est permanent ou un don | N (0/1) | Détermine la table (`bien_permanent` / `bien_non_permanent`) |
| bien_nom_donateur | Nom du donateur (texte libre) | A | Uniquement pour les biens non permanents |
| bien_date_entree / bien_date_sortie | Date d'acquisition (ou d'entrée du don) / date de reprise | D | `date_sortie` null = don non repris ; une fois repris, figé |
| adidy_nom | Nom du type de contribution (riz, argent...) | A | Liste libre par Toby, distincte pour Mpiandry et pour Fiangonana |
| adidy_unite | Unité de la contribution | A | Facultative (ex. « kg », « Ar ») |
| adidy_periodicite | Rythme de la contribution | A | `journalier` / `mensuel` / `annuel` — informatif, ne déclenche aucune alerte |
| adidy_cible | Cible visée | N | Cumulée sur l'année, sauf cas suivant |
| adidy_cible_repetee | Indique si la cible mensuelle se répète chaque mois | N (0/1) | Mensuel uniquement ; chaque mois jugé seul plutôt que sommé |
| adidy_actif | Indique si le type est toujours proposé | N (0/1) | Passe à 0 à la « suppression » (désactivation), jamais supprimé |
| adidy_est_argent | Indique si le type est payé en argent (Ariary) | N (0/1) | Unité alors fixée à « Ar » ; chaque versement crée une rentrée financière (RG25) |
| adidy_versement_montant | Montant ou quantité versée | N | |
| adidy_versement_date | Date réelle du paiement | D | |
| adidy_versement_mois_concerne | Mois couvert par le versement | AN (`AAAA-MM`) | Types mensuels uniquement ; distinct de la date réelle de paiement |
| financement_montant_loyer_mensuel | Loyer mensuel facultatif fixé par le Toby | N | Null = ce Toby ne facture pas de loyer |
| financement_montant_droit_admission | Droit d'admission facultatif fixé par le Toby | N | Null = ce Toby ne facture pas de droit d'admission |
| entree_financiere_mois_concerne | Mois de séjour couvert (loyer) | AN (`AAAA-MM`) | Présent seulement pour une rentrée de type loyer |
| entree_financiere_nom | Qui a versé (rentrée libre) | A | Facultatif, rentrées libres uniquement |
| entree_financiere_motif | Pourquoi (rentrée libre) | AN | Facultatif, rentrées libres uniquement |
| entree_financiere_montant | Montant de l'entrée | N | |
| entree_financiere_versement | Versement d'Adidy à l'origine de l'entrée | N | Renseigné seulement pour un Adidy en argent ; unique (une entrée par versement) |
| depense_motif | Motif de la dépense | AN | |
| depense_montant | Montant de la dépense | N | |
| tantara_anarana / tantara_niorenana / ... | Fiche d'histoire du Toby | AN | Une seule fiche par Toby (créée puis toujours mise à jour) |
| birao_poste | Poste fixe du Bureau | A | 7 postes prédéfinis, jamais créés ni supprimés |
| birao_anarana / birao_contact | Titulaire actuel d'un poste du Bureau | AN | |
| dirigeant_anarana | Nom d'un dirigeant historique (Ray aman-dreny) | A | |
| dirigeant_date_debut / dirigeant_date_fin | Période en fonction | D | `date_fin` null = toujours en fonction |
| sync_uuid | Identifiant unique d'un enregistrement, généré sur le téléphone | AN | Garantit l'absence de doublon à l'envoi comme à la restauration |
| sync_is_synced | Indique si l'enregistrement a été transmis au serveur | N (0/1) | Repasse à 0 dès qu'un enregistrement déjà envoyé est modifié |
| sync_statut | Statut de la dernière tentative de synchronisation | A | `EnAttente` / `Envoye` / `Echec` |
| sync_nombre_tentatives | Nombre de tentatives pour le lot en cours | N | Réinitialisé dès qu'un nouveau lot de données apparaît |

*Types : AN = alphanumérique, A = alphabétique, N = numérique, D = date, DT = date+heure.*

### 5.3. Règles de gestion

- **RG01** : Tout Mpiandry téléchargé est scannable pour une présence ou un Adidy, que son numéro de carte soit stabilisé (`verrouiller = 1`) ou non côté SaFiF ; la fiabilité du numéro reste de la responsabilité de SaFiF, pas de Toby App (choix confirmé par l'encadreur).
- **RG02** : Un Mpiandry ne peut avoir qu'une seule présence ouverte à la fois (pas d'entrée en double sans sortie préalable).
- **RG03** : Le scan d'un même Mpiandry alterne automatiquement entre enregistrement d'entrée et enregistrement de sortie, selon son état courant.
- **RG04** : Une présence de formation ne peut être enregistrée qu'un seul jour et une seule fois par Mpiandry et par formation (anti-doublon).
- **RG05** : Une présence de formation ne peut être enregistrée que si la date du jour est comprise entre la date de début et la date de fin de la formation.
- **RG06** : Un scan de présence de formation peut être annulé par le gérant dans les quelques secondes suivant son enregistrement.
- **RG07** : Un malade est considéré présent tant que sa date de sortie n'est pas renseignée.
- **RG08** : Un bien non permanent ne peut faire l'objet d'une reprise que s'il n'a pas déjà été repris.
- **RG09** : Chaque enregistrement créé hors ligne reçoit un identifiant `uuid` unique, garantissant qu'un renvoi ultérieur au serveur — ou une restauration ultérieure vers le téléphone — ne crée jamais de doublon (upsert par `uuid`).
- **RG10** : La synchronisation d'un lot de données est tout-ou-rien : en cas d'échec, aucune donnée du lot n'est marquée comme synchronisée côté local.
- **RG11** : En cas d'échec réseau lors de la synchronisation, l'application retente automatiquement l'envoi à délai croissant, jusqu'à un nombre limité de tentatives.
- **RG12** : Un Mpiandry et une Fiangonana ne sont pas la propriété d'un Toby en particulier : ce sont des données de référence rattachées au Sinoda, consultées par tous les Toby de ce Sinoda.
- **RG13** : Chaque Mpiandry ou Fiangonana verse son Adidy dans un seul Toby, par convention sociale propre à la FJKM ; aucune détection technique de doublon inter-Toby n'est nécessaire, un téléphone ne voyant jamais les données d'un autre Toby.
- **RG14** : Un type d'Adidy peut être modifié librement tant qu'aucun versement n'a été enregistré dessus ; dès le premier versement, il devient verrouillé (nom, unité, périodicité et cible figés), car les versements déjà faits sont jugés par rapport à la cible au moment de leur saisie, sans historique de cible. Seule exception : un type verrouillé peut encore être déclaré « payé en argent » (RG25), ce qui ne change pas sa cible.
- **RG15** : Aucune donnée personnelle du gérant du Toby n'est stockée par l'application ; l'accès repose sur la possession physique du téléphone, rattaché une fois pour toutes à un seul Toby.
- **RG16** : La suppression d'un type d'Adidy est toujours une désactivation (`actif = 0`), jamais une suppression physique : l'historique de ses versements reste intact, seul le type cesse d'apparaître dans les listes et d'être proposé au scan.
- **RG17** : Pour un type d'Adidy mensuel, chaque versement précise le mois qu'il couvre (`mois_concerne`), indépendamment de sa date réelle de paiement — un versement effectué en mars peut régulariser le mois de janvier.
- **RG18** : Un type d'Adidy mensuel vise soit une cible cumulée sur l'année (ex. 24 kg de riz, payés en plusieurs fois), soit une cible qui se répète identique chaque mois (ex. 1 poulet par mois) ; dans ce second cas, chaque mois est jugé indépendamment des autres, la somme des mois ne se substituant jamais à la cible mensuelle.
- **RG19** : Le Toby fixe librement, et de façon facultative, un loyer mensuel et/ou un droit d'admission appliqués aux malades ; un Toby qui ne configure ni l'un ni l'autre ne fait payer personne, sans qu'aucune donnée ne soit à créer pour l'exprimer.
- **RG20** : Le suivi du loyer d'un malade est borné par la durée réelle de son séjour (date d'arrivée → date de sortie, ou aujourd'hui s'il est encore présent), jamais par l'année civile ; un mois dû peut encore être réglé après la sortie du malade.
- **RG21** : Une rentrée financière libre (don, cotisation) s'enregistre directement avec un nom et un motif facultatifs, sans création préalable d'une catégorie — à l'identique d'une dépense.
- **RG22** : Un malade reste modifiable tant qu'il est présent (date de sortie non renseignée) ; un bien permanent reste toujours modifiable ; un bien non permanent reste modifiable tant qu'il n'a pas été repris ; une formation reste modifiable tant qu'elle n'a pas commencé — passé ce point, chacun est verrouillé en modification (mais jamais supprimable).
- **RG23** : La restauration des données déjà synchronisées par ce Toby est un geste manuel et répétable sans risque de doublon : chaque table est réconciliée par son `uuid`, à l'exception du Birao (7 postes fixes, réconciliés par poste) et des tables dont la clé étrangère pointe vers un enregistrement lui-même recréé localement lors de la restauration (jointure par `uuid`, résolue en nouvel identifiant local).
- **RG24** : Un versement de loyer peut être inférieur au montant mensuel configuré (paiement en plusieurs fois, un mois n'est considéré réglé qu'une fois la somme de ses versements atteignant ce montant), mais pas supérieur au double de ce montant — une limite haute, et non une égalité stricte, pour permettre une avance ou un dépassement raisonnable tout en détectant une erreur de saisie manifeste (ex. un zéro de trop).
- **RG25** : Un type d'Adidy peut être déclaré payé en argent (Ariary). Chaque versement d'un tel type est alors aussi une rentrée du Financement du Toby, à la date réelle du paiement (et non au mois couvert), enregistrée en même temps que le versement et une seule fois par versement. Un type déjà utilisé peut être déclaré « argent » après coup, mais sans retour possible, et seuls ses versements suivants entrent dans le Financement : les anciens ne sont pas repris, pour ne pas compter deux fois un Adidy déjà saisi à la main en rentrée libre.

### 5.4. Représentation et spécialisation des besoins

#### 5.4.1. Diagramme des cas d'utilisation

Le système connaît un **acteur principal**, le **Gérant** du Toby (pas de rôles multiples, conformément à l'absence volontaire d'authentification), et un **acteur secondaire**, le **Serveur SaFiF** : le système externe déjà en place (Laravel/MySQL, §2.4), qui ne déclenche jamais rien lui-même mais participe à deux cas d'utilisation partagés — **Envoyer des données au serveur** et **Recevoir des données du serveur** — eux-mêmes inclus par les cas d'utilisation du Gérant qui en ont besoin, exactement comme « Identifier le Mpiandry (scan) » est un sous-cas partagé par plusieurs cas d'utilisation du Gérant.

```mermaid
flowchart LR
    G((Gérant))
    SRV[["Serveur SaFiF\n(acteur secondaire)"]]
    subgraph Système Toby App
        UC1(("Configurer le Toby"))
        UC2(("Télécharger les données de référence"))
        UC2b(("Rafraîchir les données de référence"))
        UC3(("Scanner une présence Mpiandry"))
        UC4(("Consulter les présents / historique"))
        UC5(("Gérer les formations"))
        UC6(("Gérer les malades"))
        UC7(("Gérer les biens"))
        UC9(("Gérer les Adidy"))
        UC10(("Gérer le Financement"))
        UC11(("Gérer l'identité du Toby"))
        UC8(("Synchroniser (Alefa)"))
        UC12(("Restaurer les données"))
        UCrecv(("Recevoir des données du serveur"))
        UCsend(("Envoyer des données au serveur"))
    end
    G --> UC1
    G --> UC2
    G --> UC2b
    G --> UC3
    G --> UC4
    G --> UC5
    G --> UC6
    G --> UC7
    G --> UC9
    G --> UC10
    G --> UC11
    G --> UC8
    G --> UC12

    SRV --> UCrecv
    SRV --> UCsend

    UC1 -.include.-> UCrecv
    UC2 -.include.-> UCrecv
    UC2b -.include.-> UCrecv
    UC12 -.include.-> UCrecv
    UC8 -.include.-> UCsend

    UC2 -.include.-> UC1
    UC3 -.include.-> UCcheck(("Identifier le Mpiandry (scan)"))
    UC5 -.include.-> UCcheck
    UC9 -.include.-> UCcheck
    UC10 -.include.-> UC6
```

`UCrecv` (« Recevoir des données du serveur ») est le sous-cas commun à Configurer, Télécharger, Rafraîchir et Restaurer : le Serveur SaFiF y *envoie* des données (liste des Toby, pages de Mpiandry/Fiangonana, nouveautés, ou sauvegarde déjà synchronisée) que le système reçoit. `UCsend` (« Envoyer des données au serveur ») est à l'inverse inclus par Synchroniser (Alefa) : c'est le système qui y envoie les données en attente, et le serveur qui les *reçoit*.

#### 5.4.2. Description textuelle des cas d'utilisation

**CU « Configurer le Toby »**
- *Acteur secondaire* : Serveur SaFiF (fournit la liste des Toby).
- *Préconditions* : premier lancement de l'application.
- *Scénario nominal* : le gérant sélectionne son Toby dans la liste proposée (téléchargée depuis le serveur) ; le choix est enregistré localement de façon définitive.
- *Post-conditions* : le téléphone est rattaché à un Toby unique.

**CU « Télécharger les données de référence »**
- *Acteur secondaire* : Serveur SaFiF (fournit les pages de Mpiandry et de Fiangonana).
- *Préconditions* : le Toby est configuré, une connexion Internet est disponible.
- *Scénario nominal* : l'application télécharge, page par page, la liste des Mpiandry puis des Fiangonana du Sinoda, et les insère dans la base locale.
- *Scénario alternatif* : en cas d'erreur réseau, le curseur de pagination déjà atteint est conservé ; le téléchargement peut reprendre sans tout recommencer.
- *Post-conditions* : les données de référence sont disponibles hors ligne.

**CU « Rafraîchir les données de référence »**
- *Acteur secondaire* : Serveur SaFiF (fournit les lignes nouvelles ou modifiées depuis le dernier point connu).
- *Préconditions* : les données de référence ont déjà été téléchargées une première fois, une connexion Internet est disponible.
- *Scénario nominal* : le gérant déclenche un rafraîchissement ; seuls les Mpiandry et Fiangonana nouveaux ou modifiés depuis le dernier téléchargement (complet ou rafraîchissement) sont retéléchargés et mis à jour localement.
- *Scénario alternatif* : en cas d'échec ou de liste vide, la date du dernier rafraîchissement n'est pas avancée, pour ne jamais perdre le point de départ.

**CU « Scanner une présence Mpiandry »**
- *Préconditions* : les données de référence sont téléchargées.
- *Scénario nominal* : le gérant scanne le QR code de la carte, ou saisit manuellement le numéro de carte ; le système identifie le Mpiandry, puis enregistre une entrée ou une sortie selon son état courant.
- *Scénarios alternatifs* : carte inconnue (numéro absent des données téléchargées), QR illisible.

**CU « Consulter les présents / historique »**
- *Scénario nominal* : le gérant consulte la liste des Mpiandry actuellement présents, ou l'historique des séjours passés, groupés par période commune d'arrivée/départ.

**CU « Gérer les formations »**
- *Scénario nominal* : le gérant crée une formation (titre, dates), la modifie tant qu'elle n'a pas commencé, puis enregistre les présences par scan pendant sa période de validité ; une présence déjà enregistrée le même jour est signalée sans être dupliquée ; un scan erroné peut être annulé quelques secondes après sa saisie.

**CU « Gérer les malades »**
- *Scénario nominal* : le gérant enregistre l'arrivée d'un malade avec ses informations, peut le modifier tant qu'il est présent, le rechercher par nom dans la liste, puis enregistrer sa sortie de façon séparée ; il peut filtrer la liste par présents, sortis, ou tous.

**CU « Gérer les biens »**
- *Scénario nominal* : le gérant enregistre un bien permanent ou un don (bien non permanent, avec le nom du donateur), le modifie (un don, tant qu'il n'a pas été repris) ; il peut enregistrer la reprise d'un don par son donateur.

**CU « Gérer les Adidy »**
- *Scénario nominal* : le gérant crée un type de contribution propre au Toby (nom, unité, périodicité, cible), pour les Mpiandry ou pour les Fiangonana ; il le modifie librement tant qu'aucun versement n'existe dessus, et peut le désactiver à tout moment (l'historique reste intact) ; pour enregistrer un versement, il identifie un Mpiandry par scan ou une Fiangonana par recherche de son nom, choisit le type concerné et, pour un type mensuel, le mois couvert ; la progression par rapport à la cible s'affiche aussitôt.
- *Scénarios alternatifs* : type verrouillé (un versement existe déjà) → modification refusée ; Mpiandry ou Fiangonana introuvable.

**CU « Gérer le Financement »**
- *Scénario nominal* : le gérant configure, pour le Toby, un loyer mensuel et/ou un droit d'admission facultatifs ; depuis la fiche d'un malade, il enregistre les mois de loyer réglés (bornés à la durée du séjour) et le droit d'admission ; indépendamment, il enregistre des rentrées libres (dons, cotisations avec nom/motif facultatifs) et des dépenses ; il consulte un solde global filtrable (tout, année en cours, mois en cours).
- *Scénario alternatif* : si le Toby n'a configuré ni loyer ni droit d'admission, aucun suivi financier n'est proposé sur la fiche d'un malade.

**CU « Gérer l'identité du Toby »**
- *Scénario nominal* : le gérant tient à jour une fiche d'histoire (Tantara) du Toby, renseigne les sept postes fixes de son Bureau (Birao), et gère la liste historisée de ses dirigeants (Ray aman-dreny), en clôturant un mandat par sa date de fin.

**CU « Synchroniser (Alefa) »**
- *Acteur secondaire* : Serveur SaFiF (reçoit les données et confirme leur enregistrement).
- *Préconditions* : une connexion Internet est disponible.
- *Scénario nominal* : le gérant appuie sur le bouton « Alefa » ; les données en attente, tous modules confondus, sont envoyées au serveur SaFiF ; le statut de chaque tentative est historisé.
- *Scénario alternatif* : en cas d'échec, le système retente automatiquement à délai croissant, puis affiche un message d'erreur permettant une nouvelle tentative manuelle.

**CU « Restaurer les données »**
- *Acteur secondaire* : Serveur SaFiF (fournit les données déjà synchronisées par ce Toby).
- *Préconditions* : une connexion Internet est disponible.
- *Scénario nominal* : le gérant appuie sur le bouton « Restaurer » ; l'application télécharge, pour ce Toby, l'ensemble des données déjà synchronisées par le passé, et les réconcilie dans la base locale sans créer de doublon (même si le geste est répété).
- *Scénario alternatif* : en cas d'échec, rien n'est modifié localement (tout ou rien) ; une nouvelle tentative est possible.

#### 5.4.3. Priorisation des cas d'utilisation

| Cas d'utilisation | Priorité |
|---|---|
| Configurer le Toby | Haute |
| Télécharger les données de référence | Haute |
| Scanner une présence Mpiandry | Haute |
| Synchroniser (Alefa) | Haute |
| Gérer les malades | Moyenne |
| Gérer les formations | Moyenne |
| Gérer les biens | Moyenne |
| Gérer les Adidy | Moyenne |
| Gérer le Financement | Moyenne |
| Restaurer les données | Moyenne |
| Consulter les présents / historique | Basse |
| Gérer l'identité du Toby | Basse |
| Rafraîchir les données de référence | Basse |

#### 5.4.4. Diagramme de séquence système pour chaque cas d'utilisation

Version « boîte noire » (Gérant ↔ Système), avant le détail de conception du chapitre 6 — un diagramme par cas d'utilisation du 5.4.1.

**CU « Configurer le Toby »**

```mermaid
sequenceDiagram
    actor G as Gérant
    participant S as Système

    G->>S: demande la liste des Toby
    S-->>G: liste des Toby (depuis le serveur)
    G->>S: sélectionne son Toby
    S-->>G: Toby enregistré localement, de façon définitive
```

**CU « Télécharger les données de référence »**

```mermaid
sequenceDiagram
    actor G as Gérant
    participant S as Système

    G->>S: lance le téléchargement
    loop pages de mpiandry puis de fiangonana
        S->>S: récupère une page depuis le serveur
        S-->>G: progression (nombre de lignes reçues)
    end
    alt interruption réseau en cours de route
        S-->>G: curseur conservé, reprise possible sans tout recommencer
    else terminé
        S-->>G: données de référence prêtes hors ligne
    end
```

**CU « Rafraîchir les données de référence »**

```mermaid
sequenceDiagram
    actor G as Gérant
    participant S as Système

    G->>S: déclenche un rafraîchissement
    S->>S: récupère, depuis le dernier point connu, les nouveautés et modifications
    alt rien de nouveau ou échec
        S-->>G: "rien de nouveau" — le point de départ n'est pas avancé
    else nouveautés reçues
        S-->>G: nombre de mpiandry / fiangonana mis à jour
    end
```

**CU « Scanner une présence Mpiandry »**

```mermaid
sequenceDiagram
    actor G as Gérant
    participant S as Système

    G->>S: scanne une carte (ou saisit le numéro)
    alt carte invalide ou inconnue
        S-->>G: message d'erreur
    else carte valide
        S-->>G: fiche du Mpiandry (présent / absent)
        G->>S: confirme
        alt Mpiandry absent
            S-->>G: entrée enregistrée
        else Mpiandry présent
            S-->>G: sortie enregistrée
        end
    end
```

**CU « Consulter les présents / historique »**

```mermaid
sequenceDiagram
    actor G as Gérant
    participant S as Système

    G->>S: consulte les présents
    S-->>G: liste des Mpiandry actuellement présents
    G->>S: consulte l'historique
    S-->>G: séjours passés, groupés par période commune d'arrivée/départ
```

**CU « Gérer les formations »**

```mermaid
sequenceDiagram
    actor G as Gérant
    participant S as Système

    G->>S: crée une formation (titre, dates)
    S-->>G: formation enregistrée
    G->>S: scanne un Mpiandry pendant la formation
    alt hors période de validité ou déjà enregistré aujourd'hui
        S-->>G: signalé, rien n'est dupliqué
    else nouvelle présence
        S-->>G: présence enregistrée
    end
    G->>S: annule un scan erroné (quelques secondes après)
    S-->>G: présence retirée
```

**CU « Gérer les malades »**

```mermaid
sequenceDiagram
    actor G as Gérant
    participant S as Système

    G->>S: enregistre l'arrivée d'un malade
    S-->>G: fiche créée
    G->>S: modifie la fiche (malade toujours présent)
    S-->>G: fiche mise à jour
    G->>S: enregistre la sortie
    S-->>G: fiche verrouillée en modification
```

**CU « Gérer les biens »**

```mermaid
sequenceDiagram
    actor G as Gérant
    participant S as Système

    G->>S: enregistre un bien permanent ou un don (bien non permanent)
    S-->>G: bien enregistré
    G->>S: modifie le bien (un don, tant qu'il n'a pas été repris)
    S-->>G: bien mis à jour
    G->>S: enregistre la reprise d'un don par son donateur
    S-->>G: reprise enregistrée, bien verrouillé en modification
```

**CU « Gérer les Adidy »**

```mermaid
sequenceDiagram
    actor G as Gérant
    participant S as Système

    G->>S: crée un type d'Adidy (nom, périodicité, cible)
    S-->>G: type enregistré
    G->>S: identifie un Mpiandry (scan) ou une Fiangonana (recherche)
    S-->>G: progression actuelle par type actif
    G->>S: choisit un type, un montant (et un mois, si type mensuel)
    alt type verrouillé ou montant invalide
        S-->>G: message d'erreur
    else versement valide
        S-->>G: progression mise à jour
    end
    G->>S: désactive un type devenu inutile
    S-->>G: type retiré des listes, historique conservé intact
```

**CU « Gérer le Financement »**

```mermaid
sequenceDiagram
    actor G as Gérant
    participant S as Système

    G->>S: configure un loyer mensuel et/ou un droit d'admission
    S-->>G: configuration enregistrée
    G->>S: règle un mois de loyer / le droit d'admission d'un malade
    S-->>G: progression mise à jour
    G->>S: enregistre une rentrée libre ou une dépense
    S-->>G: solde mis à jour
    G->>S: consulte le solde (tout / année en cours / mois en cours)
    S-->>G: solde affiché
```

**CU « Gérer l'identité du Toby »**

```mermaid
sequenceDiagram
    actor G as Gérant
    participant S as Système

    G->>S: renseigne ou modifie la fiche Tantara
    S-->>G: fiche mise à jour
    G->>S: modifie un poste du Birao
    S-->>G: poste mis à jour
    G->>S: ajoute un dirigeant, ou clôture un mandat
    S-->>G: liste des dirigeants mise à jour
```

**CU « Synchroniser (Alefa) »**

```mermaid
sequenceDiagram
    actor G as Gérant
    participant S as Système

    G->>S: appuie sur Alefa
    alt rien à envoyer
        S-->>G: "déjà à jour"
    else données en attente
        S->>S: envoi au serveur
        alt succès
            S-->>G: nombre d'éléments envoyés
        else échec réseau
            S-->>G: message d'erreur, nouvel essai possible
        end
    end
```

**CU « Restaurer les données »**

```mermaid
sequenceDiagram
    actor G as Gérant
    participant S as Système

    G->>S: appuie sur Restaurer (confirmation)
    S->>S: télécharge et réconcilie chaque table par uuid
    alt succès
        S-->>G: nombre d'enregistrements restaurés
    else échec (ex. réseau coupé en cours)
        S-->>G: message d'erreur, rien n'est modifié localement, nouvel essai possible
    end
```

### 5.5. Spécification des besoins techniques

- **Fonctionnement hors ligne** : toutes les fonctionnalités, hormis le téléchargement initial et la synchronisation, doivent être pleinement opérables sans connexion réseau.
- **Robustesse réseau** : la synchronisation doit résister aux coupures, avec reprise automatique et absence de perte ou de doublon.
- **Performance** : le scan d'une carte et l'enregistrement d'une présence doivent s'effectuer en un temps perçu comme instantané, y compris sur des téléphones d'entrée de gamme.
- **Accessibilité** : interface en malgache, gros boutons, fort contraste, adaptée à des utilisateurs âgés peu familiers du numérique.
- **Confidentialité** : aucune donnée personnelle du gérant n'est collectée ; l'accès à l'application repose sur la possession physique du téléphone.
- **Compatibilité** : l'application cible en priorité Android, plateforme la plus répandue sur ce terrain.

### 5.6. Modélisation du domaine

Diagramme de classes conceptuel (attributs et associations uniquement, sans méthode) :

```mermaid
classDiagram
    class Sinoda {
        numeroSinoda
        nomSinoda
    }
    class Toby {
        idToby
        nomToby
        numSinoda
    }
    class Mpiandry {
        idMpiandry
        numCarte
        nom
        prenom
        verrouiller
    }
    class Fiangonana {
        idFiangonana
        numSinoda
        nom
    }
    class Malade {
        idMalade
        uuid
        nom
        age
        sexe
        dateEntree
        dateSortie
    }
    class Formation {
        idFormation
        uuid
        titre
        dateDebut
        dateFin
    }
    class PresenceMpiandry {
        idPresence
        uuid
        dateEntree
        dateSortie
    }
    class PresenceFormation {
        idPresence
        uuid
        date
    }
    class BienPermanent {
        idBien
        uuid
        nom
        dateAcquisition
    }
    class BienNonPermanent {
        idBien
        uuid
        nom
        nomDonateur
        dateEntree
        dateSortie
    }
    class TypeAdidy {
        idTypeAdidy
        uuid
        nom
        unite
        periodicite
        cible
        cibleRepetee
        pour
        actif
        estArgent
    }
    class AdidyVersement {
        idVersement
        uuid
        montant
        date
        moisConcerne
    }
    class FinancementConfig {
        idConfig
        uuid
        montantLoyerMensuel
        montantDroitAdmission
    }
    class EntreeFinanciere {
        idEntree
        uuid
        moisConcerne
        nom
        motif
        montant
        date
    }
    class Depense {
        idDepense
        uuid
        motif
        montant
        date
    }
    class TobyTantara {
        idTantara
        uuid
        anarana
        niorenana
        mampiavaka
    }
    class Birao {
        idBirao
        uuid
        poste
        anarana
        contact
    }
    class DirigeantToby {
        idDirigeant
        uuid
        anarana
        dateDebut
        dateFin
    }
    class Synchronisation {
        idSync
        dateCreationLocale
        dateEnvoiServeur
        statut
        nombreTentatives
    }

    Sinoda "1" -- "*" Toby : regroupe
    Sinoda "1" -- "*" Mpiandry : rattache
    Sinoda "1" -- "*" Fiangonana : rattache
    Toby "1" *-- "*" Malade : accueille
    Toby "1" *-- "*" Formation : organise
    Toby "1" *-- "*" BienPermanent : possède
    Toby "1" *-- "*" BienNonPermanent : reçoit
    Toby "1" *-- "*" TypeAdidy : définit
    Toby "1" *-- "*" Depense : engage
    Toby "1" *-- "*" DirigeantToby : a pour dirigeants
    Toby "1" *-- "1" FinancementConfig : configure
    Toby "1" *-- "1" TobyTantara : a pour histoire
    Toby "1" *-- "7" Birao : a pour bureau
    Mpiandry "1" -- "*" PresenceMpiandry : effectue
    Mpiandry "1" -- "*" PresenceFormation : participe à
    Formation "1" *-- "*" PresenceFormation : enregistre
    TypeAdidy "1" *-- "*" AdidyVersement : reçoit
    Mpiandry "0..1" -- "*" AdidyVersement : verse
    Fiangonana "0..1" -- "*" AdidyVersement : verse
    Malade "0..1" -- "*" EntreeFinanciere : couvre
    AdidyVersement "0..1" -- "0..1" EntreeFinanciere : génère
```

Notation : le losange plein (`*--`) marque une **composition** — la partie n'existe pas indépendamment de son tout (ex. un `Birao` ou une `Formation` n'ont aucun sens hors de leur Toby) ; le trait simple (`--`) marque une **association** ordinaire, sans possession exclusive (ex. un `Mpiandry` est une donnée de référence du `Sinoda`, pas créée ni détruite par le domaine du Toby).

Remarques : un `AdidyVersement` est lié à exactement un `Mpiandry` **ou** une `Fiangonana`, jamais les deux (contrainte représentée par les deux associations `0..1`, volontairement laissées en association simple : le versement n'est pas « possédé » par son payeur) ; une `EntreeFinanciere` sans `Malade` est une rentrée libre (don, cotisation), ce qui exclut la composition sur ce lien (la partie peut exister sans ce tout précis) ; `FinancementConfig`, `TobyTantara` et les 7 `Birao` sont chacun une fiche unique par Toby, jamais créée ni supprimée après l'installation — d'où la composition sur ces trois liens. Le lien `AdidyVersement`–`EntreeFinanciere` est `0..1` des deux côtés : un versement d'un type « en argent » (`TypeAdidy.estArgent`) génère exactement une rentrée, un versement d'un type ordinaire n'en génère aucune, et une rentrée peut tout aussi bien n'avoir aucun versement à son origine (loyer, droit d'admission, don libre) — association simple, et non composition, car une `EntreeFinanciere` déjà créée doit survivre même si son `AdidyVersement` d'origine ne peut plus être modifié (RG25 : un type peut devenir « argent » après coup, sans effet rétroactif sur les versements déjà saisis).

---

## Chapitre 6. Conception détaillée

### 6.1. Architecture système

Contrairement à une architecture MVC classique (Modèle-Vue-Contrôleur), Toby App adopte une **architecture orientée services**, plus adaptée à Flutter et à la testabilité recherchée :

- **Écrans (Vue)** : widgets Flutter (`lib/screens`), responsables uniquement de l'affichage et de la saisie ;
- **Services (logique métier)** : 16 classes dédiées chacune à un domaine fonctionnel (`PresenceService`, `FormationService`, `MaladeService`, `BienService`, `TypeAdidyService`, `AdidyService`, `FinancementConfigService`, `EntreeFinanciereService`, `DepenseService`, `FinancementSummaryService`, `TantaraService`, `BiraoService`, `DirigeantService`, `SyncService`, `RestoreService`, `ReferenceSyncService` — détail au 6.4), qui exposent des méthodes métier et retournent des objets de données simples ;
- **Persistance** : `DatabaseHelper` (accès SQLite local) et `ApiClient` (appels HTTP vers le serveur SaFiF).

Ce choix a été fait pour permettre de substituer, lors des tests automatisés, un service factice (`Fake*Service`) à un écran sans jamais ouvrir de base de données réelle — un modèle « riche » où la logique aurait été portée directement par les objets du domaine aurait rendu ce mécanisme de test beaucoup plus complexe à mettre en œuvre en Dart/Flutter.

Il n'y a ni ViewModel ni gestionnaire d'état réactif externe (pas de `provider`, `bloc` ni `riverpod` dans `pubspec.yaml`) : chaque écran est un `StatefulWidget` qui appelle directement les méthodes d'un service et gère lui-même son état (`setState`, `FutureBuilder`). L'injection de dépendances est manuelle : `AppServices.create()` (`lib/app_services.dart`) construit une seule fois les 16 services et les transmet aux écrans par leur constructeur, sans conteneur ni annotation.

```mermaid
flowchart TB
    subgraph Pres["Présentation (lib/screens, lib/widgets)"]
        SC["Écrans — StatefulWidget/StatelessWidget\n(gèrent leur propre état : setState, FutureBuilder)"]
    end

    subgraph Metier["Services (lib/services — 16 classes)"]
        SV["PresenceService, FormationService, MaladeService,\nBienService, TypeAdidyService, AdidyService,\nFinancementConfigService, EntreeFinanciereService, DepenseService,\nFinancementSummaryService, TantaraService, BiraoService,\nDirigeantService, SyncService, RestoreService, ReferenceSyncService"]
    end

    subgraph Donnees["Accès aux données"]
        DB[("DatabaseHelper\nSQLite locale — source de vérité hors ligne")]
        API["ApiClient\nHTTP — serveur SaFiF, synchronisation à la demande"]
    end

    AS["AppServices.create()\nracine de composition : instancie les 16 services\nune seule fois, les transmet par constructeur"]

    AS -.construit.-> SV
    AS -.injecté dans.-> SC
    SC -->|appelle| SV
    SV -->|lecture/écriture courante| DB
    SV -.->|uniquement Alefa / Restaurer / Rafraîchir| API
```

Trois couches, donc, plutôt qu'un MVVM classique : les écrans ne dépendent jamais directement de `DatabaseHelper` (cohérent avec le diagramme de paquetage du 6.5) ; parmi les services, seuls `SyncService`, `RestoreService` et `ReferenceSyncService` parlent à `ApiClient` — tous les autres n'accèdent qu'à `DatabaseHelper`, ce qui matérialise le principe hors-ligne-d'abord : le réseau n'intervient que sur un geste explicite du gérant (Alefa, Restaurer, Rafraîchir), jamais pour l'usage courant.

### 6.2. Diagramme de séquence de conception pour chaque cas d'utilisation

Les diagrammes ci-dessous utilisent les noms réels des classes et méthodes du code — un diagramme par cas d'utilisation du 5.4.1.

**Configurer le Toby**

```mermaid
sequenceDiagram
    actor G as Gérant
    participant CS as ConfigScreen
    participant RS as ReferenceSyncService
    participant API as ApiClient
    participant SS as SettingsStore

    CS->>RS: fetchTobyList()
    RS->>API: getJson("/toby")
    API-->>RS: liste des Toby
    RS-->>CS: List~TobyInfo~
    G->>CS: sélectionne son Toby
    CS->>RS: selectToby(toby)
    RS->>SS: saveToby(id, numSinoda, nom)
    CS->>CS: navigue vers DownloadScreen
```

**Télécharger les données de référence**

```mermaid
sequenceDiagram
    actor G as Gérant
    participant DS as DownloadScreen
    participant RS as ReferenceSyncService
    participant API as ApiClient
    participant DB as DatabaseHelper
    participant SS as SettingsStore

    DS->>RS: downloadReference(onProgress)
    loop pour "mpiandry" puis "fiangonana"
        alt table déjà marquée terminée
            RS->>SS: isTableDone(table)
        else table restant à télécharger
            loop pages (after_id croissant)
                RS->>SS: cursor(table)
                RS->>API: getJson("/{table}", after_id, limit)
                API-->>RS: page de résultats + next_after_id
                RS->>DB: upsertMpiandry(rows) / upsertFiangonana(rows)
                RS->>SS: setCursor(table, next_after_id)
                RS-->>DS: onProgress(table, count)
            end
            RS->>SS: setTableDone(table)
            RS->>SS: setLastRefreshAt(table, maxUpdatedAt)
        end
    end
    RS->>SS: setReferenceReady()
    RS-->>DS: téléchargement terminé
```

**Rafraîchir les données de référence**

```mermaid
sequenceDiagram
    actor G as Gérant
    participant RR as RefreshReferenceScreen
    participant RS as ReferenceSyncService
    participant API as ApiClient
    participant DB as DatabaseHelper
    participant SS as SettingsStore

    G->>RR: déclenche le rafraîchissement
    RR->>RS: refreshReference(onProgress)
    loop pour "mpiandry" puis "fiangonana"
        RS->>SS: lastRefreshAt(table)
        loop pages depuis "since"
            RS->>API: getJson("/{table}", after_id=0, since)
            API-->>RS: page de résultats (nouveaux/modifiés)
            RS->>DB: upsertMpiandry(rows) / upsertFiangonana(rows)
            RS-->>RR: onProgress(table, count)
        end
        alt au moins une ligne reçue
            RS->>SS: setLastRefreshAt(table, maxUpdatedAt)
        else aucune ligne reçue ou échec
            RS->>RS: repère non avancé
        end
    end
    RS-->>RR: RefreshResult(counts)
```

**Scanner une présence Mpiandry**

```mermaid
sequenceDiagram
    actor G as Gérant
    participant SC as ScanScreen
    participant PS as PresenceService
    participant DB as DatabaseHelper

    G->>SC: scanne le QR code / saisit le numéro
    SC->>PS: lookup(numCarte)
    PS->>DB: findMpiandryByNumCarte(numCarte)
    DB-->>PS: ligne mpiandry ou null
    alt numéro inconnu
        PS-->>SC: ScanException(mpiandryUnknown)
    else mpiandry trouvé
        PS-->>SC: MpiandryScan
        SC-->>G: fiche + état courant (présent/absent)
        G->>SC: confirme
        alt actuellement absent
            SC->>PS: checkIn(scan)
        else actuellement présent
            SC->>PS: checkOut(scan)
        end
        PS->>DB: insertLocal/update "presence_mpiandry"
    end
```

**Consulter les présents / historique**

```mermaid
sequenceDiagram
    actor G as Gérant
    participant PrS as PresentsScreen
    participant PS as PresenceService
    participant DB as DatabaseHelper

    G->>PrS: onglet "Présents"
    PrS->>PS: currentlyPresent()
    PS->>DB: SELECT ... WHERE date_sortie IS NULL
    DB-->>PS: lignes jointes à mpiandry
    PS-->>PrS: List~Map~ (plus récents d'abord)

    G->>PrS: onglet "Historique"
    PrS->>PS: historyGroups()
    PS->>PS: history() puis groupStays(stays)
    PS->>DB: SELECT tous les séjours (entrée + sortie)
    PS-->>PrS: List~PresenceGroup~
```

**Gérer les formations (création, scan, annulation)**

```mermaid
sequenceDiagram
    actor G as Gérant
    participant FFS as FormationFormScreen
    participant FSc as FormationScan
    participant FS as FormationService
    participant DB as DatabaseHelper

    G->>FFS: saisit titre + dates
    FFS->>FS: create(titre, dateDebut, dateFin)
    FS->>DB: insertLocal("formation", ...)

    G->>FSc: scanne un Mpiandry pendant la formation
    FSc->>FS: registerPresence(formation, numCarte)
    alt hors période ou déjà enregistré aujourd'hui
        FS-->>FSc: signalé, rien dupliqué
    else nouvelle présence
        FS->>DB: insertLocal("presence_formation", ...)
    end
    G->>FSc: annule (quelques secondes après)
    FSc->>FS: undo(presenceId)
    FS->>DB: delete la ligne (si non déjà synchronisée)
```

**Gérer un malade (création, modification, sortie)**

```mermaid
sequenceDiagram
    actor G as Gérant
    participant MFS as MaladeFormScreen
    participant MDS as MaladeDetailScreen
    participant MS as MaladeService
    participant DB as DatabaseHelper

    G->>MFS: saisit les informations du malade
    MFS->>MS: create(nom, dateEntree, ...)
    MS->>DB: insertLocal("malade", ...)

    G->>MFS: corrige une information (malade toujours présent)
    MFS->>MS: update(id, ...)
    MS->>DB: update où date_sortie IS NULL

    G->>MDS: renseigne la date de sortie
    MDS->>MS: recordSortie(malade, date)
    MS->>DB: update + remet is_synced à 0 si déjà envoyé
```

**Gérer les biens (création, modification, reprise)**

```mermaid
sequenceDiagram
    actor G as Gérant
    participant BFS as BienFormScreen
    participant BDS as BienDetailScreen
    participant BS as BienService
    participant DB as DatabaseHelper

    G->>BFS: saisit un bien permanent ou un don
    BFS->>BS: createPermanent(...) / createNonPermanent(...)
    BS->>DB: insertLocal(...)

    G->>BDS: enregistre la reprise d'un don
    BDS->>BS: recordReprise(bien, date)
    BS->>DB: update où date_sortie IS NULL
```

**Gérer les Adidy (type et versement)**

```mermaid
sequenceDiagram
    actor G as Gérant
    participant TFS as AdidyTypeFormScreen
    participant Scr as AdidyProgressBody
    participant TAS as TypeAdidyService
    participant AS as AdidyService
    participant DB as DatabaseHelper

    G->>TFS: crée un type (nom, périodicité, cible)
    TFS->>TAS: create(...)
    TAS->>DB: insertLocal("type_adidy", ...)

    G->>Scr: identifie un Mpiandry (scan) ou une Fiangonana (recherche)
    Scr->>AS: progressForMpiandry(id) / progressForFiangonana(id)
    AS->>DB: SOMME des versements par type actif
    AS-->>Scr: liste de AdidyProgress

    G->>Scr: choisit un type, saisit un montant (et un mois si mensuel)
    Scr->>AS: recordVersementMpiandry(...) / recordVersementFiangonana(...)
    AS->>TAS: find(idTypeAdidy)
    AS->>DB: transaction()
    AS->>DB: insertLocal("adidy_versement", ...)
    alt type.estArgent
        AS->>DB: insertLocal("entree_financiere", id_versement, ...)
    end

    G->>TFS: modifie ou désactive un type
    TFS->>TAS: update(...) / deactivate(id)
    TAS->>DB: UPDATE ... WHERE NOT EXISTS (versement existant)

    G->>TFS: déclare un type déjà utilisé comme « payé en argent »
    TFS->>TAS: markArgent(id)
    TAS->>DB: UPDATE type_adidy SET est_argent = 1, unite = 'Ar' (sans la condition NOT EXISTS ci-dessus : seule exception à RG14)
```

**Gérer le Financement (configuration et suivi d'un malade)**

```mermaid
sequenceDiagram
    actor G as Gérant
    participant FCS as FinancementConfigScreen
    participant MFS as MaladeFinancementScreen
    participant FCfg as FinancementConfigService
    participant EFS as EntreeFinanciereService
    participant DB as DatabaseHelper

    G->>FCS: fixe le loyer mensuel et/ou le droit d'admission
    FCS->>FCfg: save(montantLoyer, montantDroit)
    FCfg->>DB: upsert "financement_config"

    G->>MFS: ouvre la fiche financière d'un malade
    MFS->>EFS: progressForMalade(malade)
    EFS->>FCfg: get()
    EFS->>DB: lit les versements déjà faits (loyer / droit)
    EFS-->>MFS: MaladeFinancementInfo (loyer, droit)

    G->>MFS: règle un mois de loyer / le droit d'admission
    MFS->>EFS: recordLoyer(...) / recordDroitAdmission(...)
    EFS->>DB: insertLocal("entree_financiere", ...)
```

**Gérer l'identité du Toby**

```mermaid
sequenceDiagram
    actor G as Gérant
    participant TS as TantaraScreen
    participant BS as BiraoScreen
    participant DiS as DirigeantsScreen
    participant TSv as TantaraService
    participant BSv as BiraoService
    participant DSv as DirigeantService
    participant DB as DatabaseHelper

    G->>TS: renseigne / modifie la fiche Tantara
    TS->>TSv: save(niorenana, anarana, teninAndriamanitra, ...)
    TSv->>DB: insertLocal("toby_tantara", ...) / update si fiche déjà créée

    G->>BS: modifie le titulaire d'un poste du Birao
    BS->>BSv: update(poste, anarana, contact, ...)
    BSv->>DB: UPDATE "birao" WHERE poste = ?

    G->>DiS: ajoute un dirigeant
    DiS->>DSv: create(anarana, dateDebut, ...)
    DSv->>DB: insertLocal("dirigeant_toby", ...)
    G->>DiS: clôture un mandat
    DiS->>DSv: cloturer(dirigeant, dateFin)
    DSv->>DB: UPDATE ... WHERE id_dirigeant = ? AND date_fin IS NULL
```

**Synchroniser (Alefa)**

```mermaid
sequenceDiagram
    actor G as Gérant
    participant SS as SyncScreen
    participant Sv as SyncService
    participant API as ApiClient
    participant DB as DatabaseHelper

    G->>SS: appuie sur "Alefa"
    SS->>Sv: push()
    loop chaque table synchronisable
        Sv->>DB: unsynced(table)
        alt lignes en attente
            Sv->>API: postJson("/mobile/sync", lot)
            alt succès (200)
                Sv->>DB: markSynced(table, uuids)
            else échec
                Sv-->>SS: rien marqué, erreur renvoyée
            end
        end
    end
    Sv-->>SS: nombre total d'éléments envoyés
```

**Restaurer les données**

```mermaid
sequenceDiagram
    actor G as Gérant
    participant SS as SyncScreen
    participant RS as RestoreService
    participant API as ApiClient
    participant DB as DatabaseHelper

    G->>SS: appuie sur "Restaurer" (confirmation)
    SS->>RS: restore()
    RS->>API: getJson("/mobile/restore?id_toby=...")
    API-->>RS: une liste de lignes par table
    RS->>DB: transaction()
    Note over RS,DB: upsert par uuid (10 tables), Birao réconcilié par poste,<br/>presence_formation/adidy_versement/entree_financiere résolues via *_uuid → id local
    alt échec (ex. contrainte de clé étrangère)
        DB-->>RS: rollback complet
        RS-->>SS: erreur, rien de modifié localement
    else succès
        DB-->>RS: transaction validée
        RS-->>SS: nombre d'enregistrements restaurés
    end
```

### 6.3. Diagramme de classe de conception pour chaque cas d'utilisation

Extraits du diagramme de classe global (6.4), isolant pour chaque cas d'utilisation le ou les services concernés et les classes de données qu'ils manipulent — un diagramme par cas d'utilisation du 5.4.1.

Notation, comme au 5.6 : losange creux (`o--`, **agrégation**) pour un champ réellement détenu par le service (`final ApiClient api`, `final DatabaseHelper db`, un autre service injecté) — la dépendance est partagée, son cycle de vie n'est pas lié à celui du service qui la détient ; flèche pointillée (`..>`, **dépendance**) pour une classe de données simplement créée et retournée par une méthode, sans être conservée dans un champ.

**Configurer le Toby**

```mermaid
classDiagram
    class ReferenceSyncService {
        +fetchTobyList() List~TobyInfo~
        +selectToby(toby)
    }
    class TobyInfo {
        id
        nom
        numSinoda
        nomSinoda
    }
    class SettingsStore {
        +saveToby(id, numSinoda, nom)
    }
    class ApiClient {
        +getJson(path)
    }
    ReferenceSyncService ..> TobyInfo : retourne
    ReferenceSyncService o-- SettingsStore : enregistre via
    ReferenceSyncService o-- ApiClient : interroge
```

**Télécharger les données de référence**

```mermaid
classDiagram
    class ReferenceSyncService {
        +downloadReference(onProgress)
    }
    class SettingsStore {
        +cursor(table) int
        +setCursor(table, value)
        +isTableDone(table) bool
        +setTableDone(table)
        +setLastRefreshAt(table, value)
        +setReferenceReady()
    }
    class ApiClient {
        +getJson(path, params)
    }
    class DatabaseHelper {
        +upsertMpiandry(rows)
        +upsertFiangonana(rows)
        +count(table) int
    }
    ReferenceSyncService o-- SettingsStore : suit la progression via
    ReferenceSyncService o-- ApiClient : télécharge via
    ReferenceSyncService o-- DatabaseHelper : enregistre via
```

**Rafraîchir les données de référence**

```mermaid
classDiagram
    class ReferenceSyncService {
        +refreshReference(onProgress) RefreshResult
    }
    class RefreshResult {
        counts
        +total int
    }
    class SettingsStore {
        +lastRefreshAt(table) String
        +setLastRefreshAt(table, value)
    }
    class ApiClient {
        +getJson(path, params)
    }
    class DatabaseHelper {
        +upsertMpiandry(rows)
        +upsertFiangonana(rows)
    }
    ReferenceSyncService ..> RefreshResult : retourne
    ReferenceSyncService o-- SettingsStore : lit/avance le repère via
    ReferenceSyncService o-- ApiClient : télécharge via
    ReferenceSyncService o-- DatabaseHelper : met à jour via
```

**Scanner une présence Mpiandry**

```mermaid
classDiagram
    class PresenceService {
        +lookup(numCarte) MpiandryScan
        +checkIn(scan)
        +checkOut(scan)
    }
    class MpiandryScan {
        mpiandry
        openPresence
        +id int
        +numCarte String
        +isPresent bool
        +fullName String
    }
    class DatabaseHelper {
        +findMpiandryByNumCarte(numCarte)
        +database
    }
    PresenceService ..> MpiandryScan : retourne
    PresenceService o-- DatabaseHelper : persiste via
```

**Consulter les présents / historique**

```mermaid
classDiagram
    class PresenceService {
        +currentlyPresent() List~Map~
        +history() List~PresenceStay~
        +historyGroups() List~PresenceGroup~
    }
    class PresenceStay {
        fullName
        numCarte
        nomFiangonana
        entree
        sortie
        +isPresent bool
    }
    class PresenceGroup {
        entryDay
        exitDay
        members
        +isOngoing bool
    }
    class DatabaseHelper {
        +database
    }
    PresenceService ..> PresenceStay : retourne
    PresenceService ..> PresenceGroup : retourne
    PresenceGroup o-- PresenceStay : regroupe
    PresenceService o-- DatabaseHelper : lit via
```

**Gérer les formations**

```mermaid
classDiagram
    class FormationService {
        +create(titre, debut, fin) Formation
        +find(id) Formation
        +canEdit(f) bool
        +update(...) Formation
        +list() List~Formation~
        +registerPresence(formation, numCarte) FormationPresence
        +undo(presenceId)
        +attendance(formation) List~Map~
    }
    class Formation {
        id
        titre
        dateDebut
        dateFin
        presenceCount
        +isOngoingOn(day) bool
    }
    class FormationPresence {
        id
        fullName
        nomFiangonana
        alreadyRecorded
    }
    class DatabaseHelper {
        +insertLocal(table, values)
        +findMpiandryByNumCarte(numCarte)
    }
    FormationService ..> Formation : crée / retourne
    FormationService ..> FormationPresence : retourne
    FormationService o-- DatabaseHelper : persiste via
```

**Gérer les malades**

```mermaid
classDiagram
    class MaladeService {
        +create(...) Malade
        +update(...) Malade
        +find(id) Malade
        +list(present) List~Malade~
        +countPresent() int
        +recordSortie(malade, date)
    }
    class Malade {
        id
        nom
        age
        sexe
        dateEntree
        dateSortie
        +isPresent bool
    }
    class DatabaseHelper {
        +insertLocal(table, values)
    }
    MaladeService ..> Malade : crée / retourne
    MaladeService o-- DatabaseHelper : persiste via
```

**Gérer les biens**

```mermaid
classDiagram
    class BienService {
        +createPermanent(...) Bien
        +createNonPermanent(...) Bien
        +updatePermanent(...) Bien
        +updateNonPermanent(...) Bien
        +find(permanent, id) Bien
        +list(permanent) List~Bien~
        +recordReprise(bien, date)
    }
    class Bien {
        id
        permanent
        nom
        nomDonateur
        date
        dateSortie
        +isRepris bool
    }
    class DatabaseHelper {
        +insertLocal(table, values)
    }
    BienService ..> Bien : crée / retourne
    BienService o-- DatabaseHelper : persiste via
```

**Gérer les Adidy**

```mermaid
classDiagram
    class TypeAdidyService {
        +create(...) TypeAdidy
        +find(id) TypeAdidy
        +canEdit(id) bool
        +update(...) TypeAdidy
        +deactivate(id)
        +markArgent(id) TypeAdidy
        +list(pourMpiandry, activeOnly) List~TypeAdidy~
    }
    class AdidyService {
        +progressForMpiandry(id, annee) List~AdidyProgress~
        +progressForFiangonana(id, annee) List~AdidyProgress~
        +recordVersementMpiandry(...)
        +recordVersementFiangonana(...)
    }
    class TypeAdidy {
        id
        nom
        unite
        periodicite
        cible
        cibleRepetee
        pour
        actif
        estArgent
    }
    class AdidyProgress {
        type
        total
        parMois
        atteint
    }
    class DatabaseHelper {
        +insertLocal(table, values)
        +searchFiangonana(query, numSinoda)
    }
    AdidyService o-- TypeAdidyService : s'appuie sur
    AdidyService ..> AdidyProgress : retourne
    AdidyProgress o-- TypeAdidy : concerne
    TypeAdidyService ..> TypeAdidy : crée / retourne
    AdidyService o-- DatabaseHelper : persiste via
    TypeAdidyService o-- DatabaseHelper : persiste via
```

*Un versement d'un `TypeAdidy.estArgent` écrit aussi dans `entree_financiere` (voir 6.2) — directement par `AdidyService` via `DatabaseHelper`, sans passer par `EntreeFinanciereService` (6.4) : les deux services persistent dans la même table sans dépendre l'un de l'autre.*

**Gérer le Financement**

```mermaid
classDiagram
    class FinancementConfigService {
        +get() FinancementConfig
        +save(...) FinancementConfig
    }
    class EntreeFinanciereService {
        +progressForMalade(malade) MaladeFinancementInfo
        +recordLoyer(...)
        +recordDroitAdmission(...)
        +recordFidirana(...)
    }
    class FinancementSummaryService {
        +summary(period) FinancementSummary
    }
    class FinancementConfig {
        montantLoyerMensuel
        montantDroitAdmission
    }
    class MaladeFinancementInfo {
        loyer
        droit
    }
    class FinancementSummary {
        totalRentrees
        totalDepenses
        solde
    }
    class DatabaseHelper
    EntreeFinanciereService o-- FinancementConfigService : consulte
    EntreeFinanciereService ..> MaladeFinancementInfo : retourne
    FinancementConfigService ..> FinancementConfig : retourne
    FinancementSummaryService ..> FinancementSummary : retourne
    EntreeFinanciereService o-- DatabaseHelper : persiste via
    FinancementSummaryService o-- DatabaseHelper : lit via
```

**Gérer l'identité du Toby**

```mermaid
classDiagram
    class TantaraService {
        +get() Tantara
        +save(...) Tantara
    }
    class Tantara {
        niorenana
        anarana
        teninAndriamanitra
        isanKeritaona
        mampiavaka
    }
    class BiraoService {
        +list() List~MembreBirao~
        +update(poste, ...)
    }
    class MembreBirao {
        id
        poste
        anarana
        contact
        +estVide bool
    }
    class DirigeantService {
        +list() List~DirigeantToby~
        +find(id) DirigeantToby
        +create(...) DirigeantToby
        +cloturer(dirigeant, dateFin)
    }
    class DirigeantToby {
        id
        anarana
        dateDebut
        dateFin
        +enCours bool
    }
    class DatabaseHelper
    TantaraService ..> Tantara : retourne
    TantaraService o-- DatabaseHelper : persiste via
    BiraoService ..> MembreBirao : retourne
    BiraoService o-- DatabaseHelper : persiste via
    DirigeantService ..> DirigeantToby : crée / retourne
    DirigeantService o-- DatabaseHelper : persiste via
```

**Synchroniser (Alefa)**

```mermaid
classDiagram
    class SyncService {
        +countPending() int
        +push() int
        +history() List~Map~
    }
    class ApiClient {
        +postJson(path, body)
    }
    class DatabaseHelper {
        +unsynced(table)
        +markSynced(table, uuids)
    }
    class SettingsStore {
        +idToby int
    }
    SyncService o-- ApiClient : envoie via
    SyncService o-- DatabaseHelper : lit/marque via
    SyncService o-- SettingsStore : identifie le Toby via
```

**Restaurer les données**

```mermaid
classDiagram
    class RestoreService {
        +restore() int
    }
    class ApiClient {
        +getJson(path)
    }
    class DatabaseHelper {
        +database
    }
    class SettingsStore {
        +idToby int
    }
    RestoreService o-- ApiClient : télécharge via
    RestoreService o-- DatabaseHelper : réconcilie via
    RestoreService o-- SettingsStore : identifie le Toby via
```

*`transaction()` est appelée sur le `Database` sqflite renvoyé par `db.database`, non sur `DatabaseHelper` lui-même — comme pour toutes les requêtes SQL directes des services (cohérent avec le reste de ce diagramme, qui ne détaille pas l'API sqflite sous-jacente).*

### 6.4. Diagramme de classe de conception globale

Architecture orientée services (voir 6.1) : chaque service expose la logique métier d'un domaine, s'appuie sur `DatabaseHelper` (persistance locale) et/ou `ApiClient` (réseau), et retourne des objets de données simples consommés par les écrans.

```mermaid
classDiagram
    class SettingsStore {
        +saveToby(idToby, numSinoda)
        +setReferenceReady()
        +setCursor(table, value)
        +setLastRefreshAt(table, value)
    }
    class ApiClient {
        +getJson(path)
        +postJson(path, body)
    }
    class DatabaseHelper {
        +database
        +upsertMpiandry(rows)
        +upsertFiangonana(rows)
        +findMpiandryByNumCarte(numCarte)
        +searchFiangonana(query, numSinoda)
        +insertLocal(table, values)
        +unsynced(table)
        +markSynced(table, uuids)
        +markDirty(table, uuid)
    }

    class ReferenceSyncService {
        +selectToby(toby)
        +downloadReference(onProgress)
        +refreshReference()
    }
    class PresenceService {
        +lookup(numCarte) MpiandryScan
        +checkIn(scan)
        +checkOut(scan)
        +currentlyPresent()
        +historyGroups()
    }
    class FormationService {
        +create(...) Formation
        +find(id) Formation
        +update(...) Formation
        +canEdit(formation) bool
        +registerPresence(formation, numCarte)
        +undo(presenceId)
    }
    class MaladeService {
        +create(...) Malade
        +update(...) Malade
        +find(id) Malade
        +countPresent() int
        +recordSortie(malade, date)
    }
    class BienService {
        +createPermanent(...) Bien
        +createNonPermanent(...) Bien
        +updatePermanent(...) Bien
        +updateNonPermanent(...) Bien
        +find(permanent, id) Bien
        +recordReprise(bien, date)
    }
    class TypeAdidyService {
        +create(...) TypeAdidy
        +find(id) TypeAdidy
        +canEdit(id) bool
        +update(...) TypeAdidy
        +deactivate(id)
        +markArgent(id)
        +list(pourMpiandry, activeOnly)
    }
    class AdidyService {
        +progressForMpiandry(id, annee)
        +progressForFiangonana(id, annee)
        +recordVersementMpiandry(...)
        +recordVersementFiangonana(...)
    }
    class FinancementConfigService {
        +get() FinancementConfig
        +save(...) FinancementConfig
    }
    class EntreeFinanciereService {
        +progressForMalade(malade)
        +recordLoyer(...)
        +recordDroitAdmission(...)
        +recordFidirana(...)
    }
    class DepenseService {
        +create(...) Depense
        +list() List~Depense~
    }
    class FinancementSummaryService {
        +summary(period) FinancementSummary
    }
    class TantaraService {
        +get() Tantara
        +save(...) Tantara
    }
    class BiraoService {
        +list() List~MembreBirao~
        +update(poste, ...)
    }
    class DirigeantService {
        +list() List~DirigeantToby~
        +create(...) DirigeantToby
        +cloturer(dirigeant, dateFin)
    }
    class SyncService {
        +countPending() int
        +push() int
        +history()
    }
    class RestoreService {
        +restore() int
    }

    ReferenceSyncService o-- ApiClient : télécharge via
    ReferenceSyncService o-- DatabaseHelper : enregistre via
    ReferenceSyncService o-- SettingsStore : suit l'état via
    PresenceService o-- DatabaseHelper : persiste via
    FormationService o-- DatabaseHelper : persiste via
    MaladeService o-- DatabaseHelper : persiste via
    BienService o-- DatabaseHelper : persiste via
    TypeAdidyService o-- DatabaseHelper : persiste via
    AdidyService o-- TypeAdidyService : s'appuie sur
    AdidyService o-- DatabaseHelper : persiste via
    FinancementConfigService o-- DatabaseHelper : persiste via
    EntreeFinanciereService o-- FinancementConfigService : consulte
    EntreeFinanciereService o-- DatabaseHelper : persiste via
    DepenseService o-- DatabaseHelper : persiste via
    FinancementSummaryService o-- DatabaseHelper : lit via
    TantaraService o-- DatabaseHelper : persiste via
    BiraoService o-- DatabaseHelper : persiste via
    DirigeantService o-- DatabaseHelper : persiste via
    SyncService o-- ApiClient : envoie via
    SyncService o-- DatabaseHelper : lit/marque via
    SyncService o-- SettingsStore : identifie le Toby via
    RestoreService o-- ApiClient : télécharge via
    RestoreService o-- DatabaseHelper : réconcilie via
    RestoreService o-- SettingsStore : identifie le Toby via
```

Notation identique au 5.6 et au 6.3 : losange creux (`o--`, agrégation) car chaque service détient sa dépendance comme un champ final injecté au constructeur (`AppServices.create()`), mais sans en être propriétaire exclusif — `DatabaseHelper` et `ApiClient` sont partagés par plusieurs services à la fois.

*Les 16 services ci-dessus sont assemblés dans `AppServices` (`lib/app_services.dart`), construit une seule fois au démarrage et transmis aux écrans — il n'y a pas d'injection de dépendances externe (pas de `provider`/`riverpod`), le câblage est explicite et visible en un seul endroit.*

### 6.5. Diagramme de paquetage

Basé sur l'arborescence effective du projet (`lib/`, détaillée au 7.2) :

```mermaid
flowchart TB
    screens["screens\n(écrans Flutter — VUE)"]
    widgets["widgets\n(composants réutilisables)"]
    services["services\n(logique métier + classes de données)"]
    database["database\n(DatabaseHelper — SQLite)"]
    config["config\n(constantes, environnement)"]
    l10n["l10n\n(traduction malgache)"]
    utils["utils\n(dates, lecture QR)"]

    screens --> services
    screens --> widgets
    screens --> l10n
    widgets --> l10n
    services --> database
    services --> config
    services --> l10n
    services --> utils
```

`screens` ne dépend jamais directement de `database` : chaque écran passe par un service, conformément à l'architecture orientée services du 6.1 — c'est ce découplage qui permet de substituer un `Fake*Service` à l'écran lors des tests, sans jamais ouvrir de base réelle.

### 6.6. Diagramme de déploiement

```mermaid
flowchart LR
    subgraph Téléphone Android
        A["Application Toby App\n(Flutter)"]
        DB[("SQLite locale")]
        A --- DB
    end

    subgraph Serveur mutualisé
        L["Serveur Laravel\n(API mobile + site SaFiF)"]
        M[("MySQL\nfjkmsafi_database")]
        L --- M
    end

    A -->|"HTTPS — manuel : téléchargement/rafraîchissement, envoi, restauration\nGET /api/mobile/{toby,mpiandry,fiangonana,restore}, POST /api/mobile/sync"| L

    subgraph Poste de consultation
        NAV["Navigateur web"]
    end
    NAV -->|"HTTPS"| L
```

---

# PARTIE III. REALISATION

## Chapitre 7. Mise en place de l'environnement de développement

### 7.1. Installation et configuration des outils

- **Flutter SDK** : installé et ajouté au PATH système ; `flutter doctor` utilisé pour valider la configuration (Android SDK, licences).
- **Visual Studio Code** : installé avec les extensions officielles Flutter et Dart, offrant l'auto-complétion, le hot-reload et le débogueur intégré.
- **Android Studio** : installé pour disposer du SDK Android et de l'émulateur, utilisés en complément du téléphone réel (Infinix X6817) pour les tests.
- **Git** : dépôt initialisé, `.gitignore` adapté à Flutter, hébergé sur GitHub, travail effectué directement sur la branche `main`.
- **sqflite / shared_preferences** : dépendances ajoutées via `pubspec.yaml` pour la persistance locale (base SQLite et préférences de configuration).
- **Serveur (existant)** : aucune nouvelle installation ; extension du code Laravel existant par de nouveaux contrôleurs (`MobileController`, `SyncController`) déposés manuellement via le gestionnaire de fichiers cPanel, faute d'accès SSH.

### 7.2. Architecture de l'application

```
lib/
├── config/         # Constantes, configuration de l'environnement
├── database/       # DatabaseHelper — schéma SQLite local et accès bas niveau
├── services/       # Logique métier (16 services) : PresenceService, FormationService,
│                   #   MaladeService, BienService, TypeAdidyService, AdidyService,
│                   #   FinancementConfigService, EntreeFinanciereService, DepenseService,
│                   #   FinancementSummaryService, TantaraService, BiraoService,
│                   #   DirigeantService, SyncService, RestoreService, ReferenceSyncService,
│                   #   ApiClient, SettingsStore — et les classes de données associées
├── screens/        # Écrans Flutter (une quarantaine)
├── widgets/        # Composants d'interface réutilisables
├── l10n/           # Traduction malgache (fichier unique mg.dart)
└── utils/          # Fonctions utilitaires (dates, lecture du QR code)
```

## Chapitre 8. Développement de l'application

### 8.1. Création de la base de données

La base de données locale est créée par `DatabaseHelper` à l'aide de l'API `sqflite`. Deux tables sont téléchargées en lecture seule depuis le serveur (`mpiandry`, `fiangonana`) ; les autres sont locales : `malade`, `formation`, `presence_mpiandry`, `presence_formation`, `bien_permanent`, `bien_non_permanent`, `type_adidy`, `adidy_versement`, `depense`, `entree_financiere`, `financement_config`, `toby_tantara`, `birao`, `dirigeant_toby`, `synchronisation`. Chaque table destinée à être synchronisée porte une colonne `uuid` (identifiant unique généré localement) et une colonne `is_synced`, permettant un envoi — comme une restauration — ultérieurs et idempotents.

Le schéma n'a pas été figé dès le départ : il a évolué par versions successives (`_dbVersion`, actuellement 7) au fil de la découverte des règles métier réelles du Toby, chaque montée de version étant gérée par une fonction `_onUpgrade` qui modifie la base d'un téléphone déjà utilisé sans perte de données, en plus de `_onCreate` pour une nouvelle installation. L'exemple le plus marquant est l'Adidy : une première modélisation (deux tables `adidy_mpiandry`/`adidy_fiangonana` à cocher fait/pas fait) n'a jamais été reliée à un écran et a été abandonnée au profit du modèle actuel (`type_adidy` + `adidy_versement`), une fois les règles réelles — cibles annuelles ou mensuelles, versements libres, mois couvert distinct de la date de paiement — mieux comprises.

### 8.2. Codage de l'application

Extrait représentatif de la logique de présence (`PresenceService`), illustrant le principe du scan. `findCardHolder` est la fonction partagée par les trois points d'entrée qui identifient un Mpiandry par carte (présence, formation, Adidy) — un seul endroit à corriger si la règle d'identification change, comme ce fut le cas lorsque la restriction sur les cartes non verrouillées a été levée :

```dart
Future<Map<String, Object?>> findCardHolder(
  DatabaseHelper db,
  String numCarte,
) async {
  final m = await db.findMpiandryByNumCarte(numCarte);
  if (m == null) throw const ScanException(Mg.mpiandryUnknown);
  return m;
}

class PresenceService {
  PresenceService(this.db);
  final DatabaseHelper db;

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
}
```

Extrait représentatif de la synchronisation (`SyncService`), illustrant l'envoi tout-ou-rien : toutes les tables en attente sont regroupées dans **une seule requête**, afin que la réussite ou l'échec touche le lot entier plutôt que de laisser certaines tables synchronisées et d'autres non :

```dart
Future<int> push() async {
  final rowsByTable = <String, List<Map<String, Object?>>>{};
  for (final table in _syncedTables) {
    final rows = await _pendingRows(table);
    if (rows.isNotEmpty) rowsByTable[table] = rows;
  }
  if (rowsByTable.isEmpty) return 0;

  final syncId = await _openAttempt();
  try {
    final body = <String, Object?>{'id_toby': idToby};
    for (final entry in rowsByTable.entries) {
      body[entry.key] = entry.value.map(_toPayload).toList();
    }
    await api.postJson('/sync', body);   // un seul POST, tout ou rien

    var sent = 0;
    for (final entry in rowsByTable.entries) {
      final uuids = [for (final r in entry.value) r['uuid'] as String];
      await db.markSynced(entry.key, uuids);
      sent += uuids.length;
    }
    await _closeAttempt(syncId, success: true);
    return sent;
  } catch (_) {
    await _closeAttempt(syncId, success: false);   // rien de marqué, rien perdu
    rethrow;
  }
}
```

**[À compléter : vos propres captures d'écran de VS Code pour ces extraits, si vous souhaitez garder le même format visuel que le modèle de mémoire consulté.]**

### 8.3. Présentation de l'application

*(à illustrer avec vos propres captures d'écran — description fonctionnelle de chaque écran pour vous guider dans la légende) :*

- **Écran de configuration** : choix unique du Toby au premier lancement.
- **Écran de téléchargement** : barre de progression du téléchargement des données de référence, avec reprise en cas d'échec ; un écran séparé permet ensuite un rafraîchissement incrémental.
- **Écran d'accueil** : grille de tuiles donnant accès aux dix modules (scan, présents, formations, malades, biens, Adidy, Financement, identité du Toby, synchronisation, rafraîchissement).
- **Écran de scan** : appareil photo pour lire le QR code, avec saisie manuelle de secours.
- **Écran des présents** : deux onglets, Mpiandry actuellement présents et historique groupé par période de séjour.
- **Écrans formations** : liste, création, détail (avec édition tant que non commencée) et scan de présence, annulable quelques secondes après.
- **Écrans malades** : liste filtrable et consultable par recherche de nom, création, détail avec édition (tant que présent) et enregistrement de sortie.
- **Écrans biens** : deux onglets (permanents / non permanents), création, détail avec édition et enregistrement de reprise.
- **Écrans Adidy** : types par destinataire (Mpiandry / Fiangonana) avec création, édition, désactivation ; fiche de progression par scan (Mpiandry) ou recherche (Fiangonana), avec enregistrement d'un versement.
- **Écrans Financement** : configuration du loyer/droit d'admission, fiche financière d'un malade (accessible depuis sa fiche), rentrées libres, dépenses, et un tableau de solde filtrable par période.
- **Écrans identité du Toby** : fiche d'histoire (Tantara), Bureau (Birao, 7 postes fixes), liste des dirigeants (Ray aman-dreny).
- **Écran de synchronisation** : bouton « Alefa », historique des tentatives, statut de la dernière synchronisation, et bouton « Restaurer » (avec confirmation) pour récupérer les données déjà envoyées par ce Toby.

---

## CONCLUSION

Ce projet a permis de concevoir et de développer une application mobile hors ligne répondant à un besoin réel et concret : permettre aux gérants de Toby de la FJKM de suivre numériquement leur activité quotidienne — présence des Mpiandry, formations, malades, biens, Adidy, Financement, identité du Toby — sans dépendre d'une connexion Internet, tout en s'intégrant proprement au système SaFiF déjà en place au niveau du Sinoda.

L'application développée est fonctionnelle de bout en bout sur l'ensemble de ces modules, validée par une suite de 219 tests automatisés et par des déploiements réels successifs sur un téléphone Android, avec des données réelles du Sinoda (plus de 34 000 Mpiandry et plus de 5 000 Fiangonana téléchargés et vérifiés) et des envois réels vers le serveur SaFiF. Une fonctionnalité de restauration manuelle, ajoutée après réflexion sur l'usage du système dans la durée (perte ou réinitialisation d'un téléphone après plusieurs années d'utilisation), permet à un Toby de retrouver l'intégralité de ses données déjà synchronisées. Le rafraîchissement incrémental des données de référence (ne retélécharger que les Mpiandry et Fiangonana modifiés depuis le dernier point, plutôt que les dizaines de milliers de lignes à chaque fois) a lui aussi été vérifié en conditions réelles : un premier essai a révélé un défaut côté serveur (une ligne déjà reçue redescendait indéfiniment au lieu de s'arrêter), corrigé puis reconfirmé par un second test réel avant mise en service.

Le choix architectural d'une conception orientée services plutôt qu'un modèle de domaine riche, bien qu'il s'écarte du modèle conceptuel idéal présenté au chapitre 5, a été un choix assumé, guidé par les contraintes propres à l'écosystème Flutter et par le besoin de testabilité — un écart documenté plutôt que dissimulé. De même, le modèle des Adidy et du Financement n'a pas été figé dès la conception : il a été redessiné plusieurs fois au fil d'échanges avec l'encadreur, jusqu'à une version jugée à la fois fidèle aux règles réelles d'un Toby et suffisamment simple pour un gérant âgé peu familier du numérique — un processus itératif assumé plutôt qu'un plan unique exécuté sans retour.

Un complément côté serveur a par ailleurs été réalisé pendant le stage : une page de consultation web, en lecture seule, des données déjà envoyées par un Toby (identité, présences, malades, biens, Adidy, Financement), accessible depuis la fiche de ce Toby sur le site SaFiF existant et protégée par le même mécanisme de connexion que le reste du site. Vérifiée en conditions réelles (saisie sur le téléphone, envoi via Alefa, affichage contrôlé sur la page). N'étant pas une fonctionnalité de Toby App elle-même — elle vit entièrement côté serveur SaFiF, hors du système modélisé aux chapitres 4 à 6 — elle n'apparaît pas dans les diagrammes UML de ce mémoire, mais complète utilement le dispositif global en donnant au Sinoda un accès de consultation sans attendre une restauration sur un téléphone.

**Perspectives** : un test en conditions réelles prolongé avec un gérant sur le terrain reste à mener. Une demande formulée en fin de stage par l'organisme d'accueil — pouvoir illustrer l'identité d'un Toby par quelques photos (le lieu, le bâtiment) — reste elle aussi à réaliser : contrairement au reste de l'application, elle demanderait un nouveau mécanisme d'envoi de fichiers binaires (l'actuel ne transporte que des données texte structurées), un espace de stockage dédié côté serveur, et un choix à trancher sur leur éventuelle prise en charge par la restauration — un chantier distinct, non traité faute de temps disponible en fin de stage. Le choix délibéré de ne pas intégrer d'authentification, adapté au contexte (gérants âgés, zones rurales, simplicité d'usage), constitue une adaptation assumée du cadre méthodologique générique à un usage réel plutôt qu'un manque.

---

## BIBLIOGRAPHIE

- Bruegge B., Dutoit A., *Ingénierie logicielle orientée objet avec UML*, Éditions Pearson.
- Jacobson I., Rumbaugh J., Booch G., *The Unified Software Development Process*, Addison-Wesley.
- Pressman R. S., *Ingénierie du logiciel – Une approche pratique*, McGraw-Hill.
- Sommerville I., *Software Engineering*, Pearson.
- Fowler M., *Patterns of Enterprise Application Architecture*, Addison-Wesley.

## WEBOGRAPHIE

- Documentation officielle Flutter — https://flutter.dev/docs
- Documentation officielle Dart — https://dart.dev/guides
- Package sqflite — https://pub.dev/packages/sqflite
- Documentation officielle Laravel — https://laravel.com/docs
- Référence UML (diagrammes de classes, cas d'utilisation, séquences) — https://www.uml-diagrams.org

## GLOSSAIRE

- **FJKM** : Fiangonan'i Jesoa Kristy eto Madagasikara — l'Église de Jésus-Christ à Madagascar, à laquelle appartient le Toby concerné.
- **Foibe** : instance nationale de la FJKM.
- **Sinoda** : synode régional de la FJKM, regroupant plusieurs Fiangonana et Toby.
- **Fiangonana** : église locale de la FJKM.
- **Toby** : centre de retraite et d'accompagnement spirituel rattaché à un Sinoda.
- **Mpiandry** : berger — laïc formé et reconnu par la FJKM, identifié par un numéro de carte, qui veille sur les malades au sein d'un Toby.
- **Malade** : personne accueillie et accompagnée au sein d'un Toby.
- **Adidy** : contribution périodique (en nature ou en argent) versée par les Mpiandry ou les Fiangonana.
- **NumCarte** : numéro d'identification d'un Mpiandry, au format `<Num_Sinoda>/<NN>`.
- **Verrouiller** : indicateur signalant qu'un numéro de carte de Mpiandry est stable et fiable pour le scan.
- **SaFiF** : plateforme web existante centralisant les données de référence des Mpiandry et Fiangonana d'un Sinoda.
- **UUID** : identifiant unique généré localement pour chaque enregistrement, garantissant une synchronisation sans doublon.
- **Alefa** : bouton de déclenchement de la synchronisation manuelle (« envoyer » en malgache).
- **Hors ligne (offline-first)** : principe de conception selon lequel l'application doit rester pleinement utilisable sans connexion réseau.
- **Fidirana** : rentrée financière libre (don, cotisation) non liée à un malade, enregistrée avec un nom et un motif facultatifs.
- **Birao** : Bureau du Toby, sept postes fixes (filoha, filoha mpanampy, sekretera...) toujours présents, jamais créés ni supprimés.
- **Ray aman-dreny** (dirigeant) : responsable historique du Toby ; la liste conserve tous les mandats passés et actuel, sans lien technique avec le Birao courant.
- **Restauration** : téléchargement, depuis le serveur, des données déjà synchronisées par un Toby, pour les reconstituer sur un téléphone perdu ou réinitialisé, sans jamais créer de doublon.

---

## RESUME

Ce projet consiste en la conception et le développement d'une application mobile Flutter destinée à la gestion hors ligne des Toby de la FJKM : présence des Mpiandry, formations, malades, biens, contributions (Adidy) et suivi financier, ainsi que l'identité propre de chaque Toby. L'application fonctionne intégralement sans connexion Internet, synchronise manuellement les données saisies vers le système web SaFiF existant via une API dédiée développée en Laravel, et peut à l'inverse restaurer sur un téléphone les données déjà synchronisées par le passé. L'analyse et la conception s'appuient sur la méthode 2TUP et la notation UML ; la réalisation utilise Flutter/Dart, une base de données locale SQLite, et s'intègre au serveur Laravel/MySQL déjà en place. L'application a été validée par une suite de 219 tests automatisés et par des déploiements réels successifs avec les données du Sinoda.

**Mots-clés** : application mobile, hors ligne, FJKM, synchronisation, UML, Flutter.

## ABSTRACT

This project involves the design and development of an offline-first Flutter mobile application for managing FJKM Toby centers: shepherd (Mpiandry) presence, training sessions, patients, assets, periodic contributions (Adidy), financial tracking, and each Toby's own identity record. The application works entirely without an Internet connection, manually synchronizes locally captured data with the existing SaFiF web system through a dedicated Laravel API, and can conversely restore previously synchronized data onto a phone. Analysis and design follow the 2TUP method and UML notation; the implementation uses Flutter/Dart with a local SQLite database, integrated with the existing Laravel/MySQL server. The application was validated through 219 automated tests and successive real deployments using actual Sinoda data.

**Keywords**: mobile application, offline-first, FJKM, synchronization, UML, Flutter.
