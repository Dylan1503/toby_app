ALTER TABLE mobile_type_adidy
  ADD COLUMN est_argent TINYINT(1) NOT NULL DEFAULT 0 AFTER cible_repetee;

ALTER TABLE mobile_entree_financiere
  ADD COLUMN versement_uuid CHAR(36) NULL AFTER malade_uuid,
  ADD UNIQUE KEY uq_versement_uuid (versement_uuid);
