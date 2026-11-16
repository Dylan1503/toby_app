-- Nouvelle table pour les photos d'un Toby. Aucune table existante n'est
-- touchée. À exécuter dans phpMyAdmin, sur la base fjkmsafi_database.
--
-- uuid : identifiant généré par le téléphone pour une photo envoyée depuis
--   l'app (NULL pour une photo ajoutée directement depuis le site) ; permet
--   un renvoi idempotent après une coupure réseau (voir
--   SyncController::uploadPhoto). NULL multiples autorisés par la contrainte
--   UNIQUE (comportement standard MySQL : NULL != NULL).
-- id_toby : le Toby concerné (IDS_Toby de s_toby).
-- chemin : chemin relatif sur le disque `public` (storage/app/public/...),
--   servi via le lien symbolique `public/storage` (voir README.md).

CREATE TABLE mobile_toby_photo (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  uuid CHAR(36) NULL,
  id_toby BIGINT UNSIGNED NOT NULL,
  chemin VARCHAR(250) NOT NULL,
  created_at TIMESTAMP NULL,
  updated_at TIMESTAMP NULL,
  UNIQUE KEY uq_uuid (uuid),
  KEY idx_id_toby (id_toby)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
