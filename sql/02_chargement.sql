-- =====================================================================
-- P5 DATAImmo — 02. Chargement des données
-- Corrigé formateur
-- =====================================================================
-- PRÉALABLE (dans l'interface Databricks) :
--   Catalog > workspace > dataimmo > Volumes > sources
--   > « Upload to this volume » : déposer les 5 fichiers produits par
--   prep/preparation_csv.ipynb (region, departement, commune, bien, vente).
--
-- Principe : read_files() lit chaque CSV avec un SCHÉMA EXPLICITE.
-- On impose les types (codes en STRING) au lieu de laisser Databricks les deviner :
-- sinon « 01 » deviendrait 1 et « 2A » ferait échouer la lecture.
--
-- À lancer UNE SEULE FOIS après 01_creation_tables.sql
-- (relancer 02 seul ajouterait des doublons : relancer 01 puis 02).
--
-- VARIANTE « Add data » (méthode présentée par OpenClassrooms) :
--   importer chaque CSV par « Add data » dans une table de travail (ex. stg_bien),
--   en forçant les colonnes de codes en STRING dans l'aperçu d'import,
--   puis remplacer read_files(...) ci-dessous par le nom de la table de travail.
-- =====================================================================

USE CATALOG workspace;
USE SCHEMA dataimmo;

-- 1. REGION (19 lignes attendues)
INSERT INTO region (code_region, nom_region)
SELECT code_region, nom_region
FROM read_files(
  '/Volumes/workspace/dataimmo/sources/region.csv',
  format => 'csv', header => true,
  schema => 'code_region STRING, nom_region STRING'
);

-- 2. DEPARTEMENT (100 lignes attendues)
INSERT INTO departement (code_departement, nom_departement, code_region)
SELECT code_departement, nom_departement, code_region
FROM read_files(
  '/Volumes/workspace/dataimmo/sources/departement.csv',
  format => 'csv', header => true,
  schema => 'code_departement STRING, nom_departement STRING, code_region STRING'
);

-- 3. COMMUNE (34 991 lignes attendues)
INSERT INTO commune (id_codedep_codecommune, code_departement, code_commune, nom_commune, population)
SELECT id_codedep_codecommune, code_departement, code_commune, nom_commune, population
FROM read_files(
  '/Volumes/workspace/dataimmo/sources/commune.csv',
  format => 'csv', header => true,
  schema => 'id_codedep_codecommune STRING, code_departement STRING, code_commune STRING, nom_commune STRING, population INT'
);

-- 4. BIEN (34 169 lignes attendues)
INSERT INTO bien (id_bien, id_codedep_codecommune, no_voie, btq, type_voie, voie,
                  code_postal, total_piece, surface_carrez, surface_local, type_local)
SELECT id_bien, id_codedep_codecommune, no_voie, btq, type_voie, voie,
       code_postal, total_piece, surface_carrez, surface_local, type_local
FROM read_files(
  '/Volumes/workspace/dataimmo/sources/bien.csv',
  format => 'csv', header => true,
  schema => 'id_bien BIGINT, id_codedep_codecommune STRING, no_voie INT, btq STRING, type_voie STRING, voie STRING, code_postal STRING, total_piece INT, surface_carrez DECIMAL(8,2), surface_local INT, type_local STRING'
);

-- 5. VENTE (34 169 lignes attendues)
-- id_vente n'est pas fourni : GENERATED ALWAYS AS IDENTITY le calcule.
INSERT INTO vente (id_bien, date_mutation, valeur)
SELECT id_bien, date_mutation, valeur
FROM read_files(
  '/Volumes/workspace/dataimmo/sources/vente.csv',
  format => 'csv', header => true,
  schema => 'id_bien BIGINT, date_mutation DATE, valeur DECIMAL(12,2)'
);

-- 6. Contraintes CHECK (appliquées : Databricks vérifie les lignes existantes
--    puis refusera toute future ligne invalide).
--    « IS NULL OR » : une contrainte CHECK doit s'évaluer à vrai ;
--    on autorise explicitement les valeurs vides là où elles existent.
ALTER TABLE vente ADD CONSTRAINT chk_vente_valeur      CHECK (valeur IS NULL OR valeur >= 0);
ALTER TABLE vente ADD CONSTRAINT chk_vente_date        CHECK (date_mutation >= DATE '2020-01-01');
ALTER TABLE bien  ADD CONSTRAINT chk_bien_type_local   CHECK (type_local IN ('Appartement', 'Maison'));
ALTER TABLE bien  ADD CONSTRAINT chk_bien_surface      CHECK (surface_carrez > 0);
ALTER TABLE bien  ADD CONSTRAINT chk_bien_pieces       CHECK (total_piece >= 0);
ALTER TABLE bien  ADD CONSTRAINT chk_bien_code_postal  CHECK (code_postal IS NULL OR length(code_postal) = 5);
ALTER TABLE commune ADD CONSTRAINT chk_commune_cle     CHECK (id_codedep_codecommune = concat(code_departement, code_commune));

-- 7. Volumétrie immédiate
SELECT 'region'      AS table_cible, COUNT(*) AS nb_lignes FROM region
UNION ALL SELECT 'departement', COUNT(*) FROM departement
UNION ALL SELECT 'commune',     COUNT(*) FROM commune
UNION ALL SELECT 'bien',        COUNT(*) FROM bien
UNION ALL SELECT 'vente',       COUNT(*) FROM vente;
