-- Nouvelles tables pour recevoir les données envoyées par l'app mobile.
-- Aucune table existante n'est touchée. À exécuter dans phpMyAdmin,
-- une requête CREATE TABLE à la fois, sur la base fjkmsafi_database.
--
-- uuid : identifiant généré par le téléphone à la création de la ligne ;
--   renvoyer la même ligne (après une coupure réseau) écrase la même
--   ligne côté serveur au lieu d'en créer une deuxième.
-- id_toby : le Toby qui a saisi la donnée (IDS_Toby de s_toby).

CREATE TABLE mobile_malade (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  uuid CHAR(36) NOT NULL,
  id_toby BIGINT UNSIGNED NOT NULL,
  nom VARCHAR(250) NOT NULL,
  age INT NULL,
  adresse VARCHAR(250) NULL,
  sexe VARCHAR(50) NULL,
  situation_familiale VARCHAR(50) NULL,
  nombre_enfants INT NULL,
  profession VARCHAR(250) NULL,
  nom_fiangonana VARCHAR(250) NULL,
  mpandray TINYINT(1) NOT NULL DEFAULT 0,
  efa_nanaovana_asa TINYINT(1) NOT NULL DEFAULT 0,
  dinika_fandraisana TEXT NULL,
  date_entree DATE NOT NULL,
  date_sortie DATE NULL,
  created_at TIMESTAMP NULL,
  updated_at TIMESTAMP NULL,
  UNIQUE KEY uq_uuid (uuid),
  KEY idx_id_toby (id_toby)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE mobile_bien_permanent (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  uuid CHAR(36) NOT NULL,
  id_toby BIGINT UNSIGNED NOT NULL,
  nom VARCHAR(250) NOT NULL,
  description TEXT NULL,
  date_acquisition DATE NULL,
  created_at TIMESTAMP NULL,
  updated_at TIMESTAMP NULL,
  UNIQUE KEY uq_uuid (uuid),
  KEY idx_id_toby (id_toby)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE mobile_bien_non_permanent (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  uuid CHAR(36) NOT NULL,
  id_toby BIGINT UNSIGNED NOT NULL,
  nom VARCHAR(250) NOT NULL,
  description TEXT NULL,
  nom_donateur VARCHAR(250) NULL,
  date_entree DATE NOT NULL,
  date_sortie DATE NULL,
  created_at TIMESTAMP NULL,
  updated_at TIMESTAMP NULL,
  UNIQUE KEY uq_uuid (uuid),
  KEY idx_id_toby (id_toby)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE mobile_presence_mpiandry (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  uuid CHAR(36) NOT NULL,
  id_toby BIGINT UNSIGNED NOT NULL,
  id_mpiandry BIGINT UNSIGNED NOT NULL,
  date_entree DATETIME NOT NULL,
  date_sortie DATETIME NULL,
  created_at TIMESTAMP NULL,
  updated_at TIMESTAMP NULL,
  UNIQUE KEY uq_uuid (uuid),
  KEY idx_id_toby (id_toby),
  KEY idx_id_mpiandry (id_mpiandry)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE mobile_formation (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  uuid CHAR(36) NOT NULL,
  id_toby BIGINT UNSIGNED NOT NULL,
  titre VARCHAR(250) NOT NULL,
  date_debut DATE NOT NULL,
  date_fin DATE NOT NULL,
  created_at TIMESTAMP NULL,
  updated_at TIMESTAMP NULL,
  UNIQUE KEY uq_uuid (uuid),
  KEY idx_id_toby (id_toby)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- formation_uuid (et non un numéro) : au moment de l'envoi, la formation créée
-- sur le téléphone n'a pas encore d'identifiant serveur ; son uuid, lui, ne
-- change jamais.
CREATE TABLE mobile_presence_formation (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  uuid CHAR(36) NOT NULL,
  id_toby BIGINT UNSIGNED NOT NULL,
  formation_uuid CHAR(36) NOT NULL,
  id_mpiandry BIGINT UNSIGNED NOT NULL,
  date DATE NOT NULL,
  created_at TIMESTAMP NULL,
  updated_at TIMESTAMP NULL,
  UNIQUE KEY uq_uuid (uuid),
  KEY idx_id_toby (id_toby),
  KEY idx_formation_uuid (formation_uuid),
  KEY idx_id_mpiandry (id_mpiandry)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Identité du Toby : histoire (fiche unique), bureau (7 postes fixes) et
-- dirigeants successifs. `poste` identifie le poste du Birao (filoha,
-- filoha_mpanampy, sekreterin_fivoriana, sekreterin_vola, mpitahiry_vola,
-- mpanolotsaina_1, mpanolotsaina_2) ; pas de contrainte d'unicité par Toby
-- côté serveur (le téléphone ne renvoie que ses 7 lignes, jamais plus).
CREATE TABLE mobile_toby_tantara (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  uuid CHAR(36) NOT NULL,
  id_toby BIGINT UNSIGNED NOT NULL,
  niorenana DATE NULL,
  anarana VARCHAR(250) NULL,
  tenin_andriamanitra VARCHAR(500) NULL,
  isan_keritaona VARCHAR(250) NULL,
  mampiavaka TEXT NULL,
  created_at TIMESTAMP NULL,
  updated_at TIMESTAMP NULL,
  UNIQUE KEY uq_uuid (uuid),
  KEY idx_id_toby (id_toby)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE mobile_birao (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  uuid CHAR(36) NOT NULL,
  id_toby BIGINT UNSIGNED NOT NULL,
  poste VARCHAR(50) NOT NULL,
  anarana VARCHAR(250) NULL,
  fitandremana VARCHAR(250) NULL,
  contact VARCHAR(50) NULL,
  mpitandrina TINYINT(1) NOT NULL DEFAULT 0,
  mpiandry TINYINT(1) NOT NULL DEFAULT 0,
  created_at TIMESTAMP NULL,
  updated_at TIMESTAMP NULL,
  UNIQUE KEY uq_uuid (uuid),
  KEY idx_id_toby (id_toby)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Adidy : chaque Toby définit librement ses types (nom, unité, périodicité
-- purement informative, cible annuelle tapée à la main), pour les Mpiandry
-- ou pour les Fiangonana. `pour` distingue les deux. `cible_repetee` : pour
-- un type mensuel seulement, la cible se répète identique chaque mois (ex.
-- 1 akoho/mois) au lieu d'être une somme annuelle cumulée.
CREATE TABLE mobile_type_adidy (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  uuid CHAR(36) NOT NULL,
  id_toby BIGINT UNSIGNED NOT NULL,
  nom VARCHAR(250) NOT NULL,
  unite VARCHAR(50) NULL,
  periodicite VARCHAR(20) NOT NULL,
  cible DECIMAL(12,2) NOT NULL,
  cible_repetee TINYINT(1) NOT NULL DEFAULT 0,
  pour VARCHAR(20) NOT NULL,
  actif TINYINT(1) NOT NULL DEFAULT 1,
  created_at TIMESTAMP NULL,
  updated_at TIMESTAMP NULL,
  UNIQUE KEY uq_uuid (uuid),
  KEY idx_id_toby (id_toby)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Si mobile_type_adidy existe déjà sur le serveur (déployée avant le
-- 2026-10-06), ajouter la colonne à la place de la CREATE TABLE ci-dessus :
-- ALTER TABLE mobile_type_adidy ADD COLUMN cible_repetee TINYINT(1) NOT NULL DEFAULT 0 AFTER cible;

-- type_adidy_uuid (et non un numéro) : même raison que formation_uuid
-- ci-dessus, le type d'adidy créé sur le téléphone n'a pas encore
-- d'identifiant serveur au moment de l'envoi du versement.
-- mois_concerne (format "YYYY-MM", ex. "2026-01") : pour un type mensuel,
-- le mois que ce versement couvre — distinct de `date` qui reste la date
-- réelle du paiement (un versement payé en mars peut couvrir janvier).
-- NULL pour les types journaliers/annuels. Chaîne libre, jamais convertie en
-- DATE côté serveur (voir SyncController::DATE_COLUMNS, volontairement absent).
CREATE TABLE mobile_adidy_versement (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  uuid CHAR(36) NOT NULL,
  id_toby BIGINT UNSIGNED NOT NULL,
  type_adidy_uuid CHAR(36) NOT NULL,
  id_mpiandry BIGINT UNSIGNED NULL,
  id_fiangonana BIGINT UNSIGNED NULL,
  montant DECIMAL(12,2) NOT NULL,
  date DATE NOT NULL,
  mois_concerne VARCHAR(7) NULL,
  created_at TIMESTAMP NULL,
  updated_at TIMESTAMP NULL,
  UNIQUE KEY uq_uuid (uuid),
  KEY idx_id_toby (id_toby),
  KEY idx_type_adidy_uuid (type_adidy_uuid),
  KEY idx_id_mpiandry (id_mpiandry)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Si mobile_adidy_versement existe déjà sur le serveur (déployée avant le
-- 2026-10-06), ajouter la colonne à la place de la CREATE TABLE ci-dessus :
-- ALTER TABLE mobile_adidy_versement ADD COLUMN mois_concerne VARCHAR(7) NULL AFTER date;

-- Financement : dépenses du Toby, saisies librement (montant, motif, date).
CREATE TABLE mobile_depense (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  uuid CHAR(36) NOT NULL,
  id_toby BIGINT UNSIGNED NOT NULL,
  montant DECIMAL(12,2) NOT NULL,
  motif VARCHAR(250) NULL,
  date DATE NOT NULL,
  created_at TIMESTAMP NULL,
  updated_at TIMESTAMP NULL,
  UNIQUE KEY uq_uuid (uuid),
  KEY idx_id_toby (id_toby)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Financement : chaque Toby définit librement ses types de rentrée d'argent
-- (nom, montant attendu facultatif). `lien` fixe comment un versement de ce
-- type est rattaché : malade_mensuel (loyer, suivi mois par mois pendant le
-- séjour), malade_ponctuel (droits d'admission, une fois), ou libre (dons,
-- cotisations — pas liés à un malade).
CREATE TABLE mobile_type_entree (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  uuid CHAR(36) NOT NULL,
  id_toby BIGINT UNSIGNED NOT NULL,
  nom VARCHAR(250) NOT NULL,
  montant DECIMAL(12,2) NULL,
  lien VARCHAR(20) NOT NULL,
  actif TINYINT(1) NOT NULL DEFAULT 1,
  created_at TIMESTAMP NULL,
  updated_at TIMESTAMP NULL,
  UNIQUE KEY uq_uuid (uuid),
  KEY idx_id_toby (id_toby)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- type_entree_uuid / malade_uuid (et non des numéros) : même raison que
-- formation_uuid plus haut — le type de rentrée et le malade liés n'ont pas
-- forcément encore d'identifiant serveur au moment de l'envoi du versement.
-- malade_uuid est NULL pour une rentrée « libre » (pas liée à un malade).
-- mois_concerne (format "YYYY-MM") : pour malade_mensuel seulement, le mois
-- que ce versement couvre — distinct de `date`, la date réelle du paiement
-- (régler en retard, ou après la sortie du malade, reste possible).
CREATE TABLE mobile_entree_financiere (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  uuid CHAR(36) NOT NULL,
  id_toby BIGINT UNSIGNED NOT NULL,
  type_entree_uuid CHAR(36) NOT NULL,
  malade_uuid CHAR(36) NULL,
  mois_concerne VARCHAR(7) NULL,
  montant DECIMAL(12,2) NOT NULL,
  date DATE NOT NULL,
  source VARCHAR(250) NULL,
  created_at TIMESTAMP NULL,
  updated_at TIMESTAMP NULL,
  UNIQUE KEY uq_uuid (uuid),
  KEY idx_id_toby (id_toby),
  KEY idx_type_entree_uuid (type_entree_uuid),
  KEY idx_malade_uuid (malade_uuid)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 2026-10-07 (plus tard, même jour) : Financement simplifié après retour de
-- l'utilisateur sur le téléphone de test — le système de « karazany » (un
-- type à créer avant de pouvoir enregistrer le moindre don) jugé trop lourd.
-- Aucune donnée réelle dans mobile_type_entree ni mobile_entree_financiere
-- (lignes de test déjà supprimées) : la migration peut tout reprendre.
DROP TABLE mobile_type_entree;

ALTER TABLE mobile_entree_financiere
  DROP COLUMN type_entree_uuid,
  CHANGE COLUMN source nom VARCHAR(250) NULL,
  ADD COLUMN motif VARCHAR(250) NULL AFTER nom;

-- Une fiche par Toby (même principe que mobile_toby_tantara) qui fixe si ce
-- Toby fait payer un loyer et/ou un droit d'admission aux malades, et
-- combien — les deux facultatifs, pour les Toby qui ne font payer personne.
CREATE TABLE mobile_financement_config (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  uuid CHAR(36) NOT NULL,
  id_toby BIGINT UNSIGNED NOT NULL,
  montant_loyer_mensuel DECIMAL(12,2) NULL,
  montant_droit_admission DECIMAL(12,2) NULL,
  created_at TIMESTAMP NULL,
  updated_at TIMESTAMP NULL,
  UNIQUE KEY uq_uuid (uuid),
  KEY idx_id_toby (id_toby)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 2026-10-26 : les adidy en argent alimentent le Financement. est_argent
-- marque un type payé en Ariary ; chacun de ses versements crée sur le
-- téléphone une rentrée liée par versement_uuid (UNIQUE : une seule rentrée
-- par versement ; plusieurs NULL restent permis pour les autres rentrées).
-- Mêmes commandes que adidy_argent.sql.
ALTER TABLE mobile_type_adidy
  ADD COLUMN est_argent TINYINT(1) NOT NULL DEFAULT 0 AFTER cible_repetee;

ALTER TABLE mobile_entree_financiere
  ADD COLUMN versement_uuid CHAR(36) NULL AFTER malade_uuid,
  ADD UNIQUE KEY uq_versement_uuid (versement_uuid);

CREATE TABLE mobile_dirigeant_toby (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  uuid CHAR(36) NOT NULL,
  id_toby BIGINT UNSIGNED NOT NULL,
  anarana VARCHAR(250) NOT NULL,
  fitandremana VARCHAR(250) NULL,
  contact VARCHAR(50) NULL,
  mpitandrina TINYINT(1) NOT NULL DEFAULT 0,
  mpiandry TINYINT(1) NOT NULL DEFAULT 0,
  date_debut DATE NOT NULL,
  date_fin DATE NULL,
  created_at TIMESTAMP NULL,
  updated_at TIMESTAMP NULL,
  UNIQUE KEY uq_uuid (uuid),
  KEY idx_id_toby (id_toby)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
