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
