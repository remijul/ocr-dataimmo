-- =====================================================================
-- P5 DATAImmo — 03. Contrôles d'intégrité et de conformité
-- Corrigé formateur — chaque contrôle indique le résultat attendu
-- =====================================================================
USE CATALOG workspace;
USE SCHEMA dataimmo;

-- ---------------------------------------------------------------------
-- A. Volumétrie (à comparer aux fichiers sources)
-- Attendu : region 19 | departement 100 | commune 34 991 | bien 34 169 | vente 34 169
-- ---------------------------------------------------------------------
SELECT 'region'      AS table_cible, COUNT(*) AS nb_lignes FROM region
UNION ALL SELECT 'departement', COUNT(*) FROM departement
UNION ALL SELECT 'commune',     COUNT(*) FROM commune
UNION ALL SELECT 'bien',        COUNT(*) FROM bien
UNION ALL SELECT 'vente',       COUNT(*) FROM vente;

-- Communes ayant au moins une vente. Attendu : 3 125
SELECT COUNT(DISTINCT id_codedep_codecommune) AS nb_communes_avec_vente FROM bien;

-- ---------------------------------------------------------------------
-- B. Unicité des clés primaires (PK non appliquées par Databricks)
-- Attendu : 0 partout
-- ---------------------------------------------------------------------
SELECT 'region'      AS table_cible, COUNT(*) - COUNT(DISTINCT code_region)            AS nb_doublons FROM region
UNION ALL SELECT 'departement', COUNT(*) - COUNT(DISTINCT code_departement)       FROM departement
UNION ALL SELECT 'commune',     COUNT(*) - COUNT(DISTINCT id_codedep_codecommune) FROM commune
UNION ALL SELECT 'bien',        COUNT(*) - COUNT(DISTINCT id_bien)                FROM bien
UNION ALL SELECT 'vente',       COUNT(*) - COUNT(DISTINCT id_vente)               FROM vente;

-- ---------------------------------------------------------------------
-- C. Clés étrangères orphelines (FK non appliquées par Databricks)
-- Attendu : 0 partout
-- ---------------------------------------------------------------------
SELECT 'vente -> bien' AS relation, COUNT(*) AS nb_orphelins
FROM vente AS v LEFT JOIN bien AS b ON v.id_bien = b.id_bien
WHERE b.id_bien IS NULL
UNION ALL
SELECT 'bien -> commune', COUNT(*)
FROM bien AS b LEFT JOIN commune AS c ON b.id_codedep_codecommune = c.id_codedep_codecommune
WHERE c.id_codedep_codecommune IS NULL
UNION ALL
SELECT 'commune -> departement', COUNT(*)
FROM commune AS c LEFT JOIN departement AS d ON c.code_departement = d.code_departement
WHERE d.code_departement IS NULL
UNION ALL
SELECT 'departement -> region', COUNT(*)
FROM departement AS d LEFT JOIN region AS r ON d.code_region = r.code_region
WHERE r.code_region IS NULL;

-- Chaque bien a exactement une vente (cardinalité actuelle du POC). Attendu : 0
SELECT COUNT(*) AS nb_biens_sans_vente
FROM bien AS b LEFT JOIN vente AS v ON b.id_bien = v.id_bien
WHERE v.id_bien IS NULL;

-- ---------------------------------------------------------------------
-- D. Valeurs manquantes à connaître (et à expliquer en soutenance)
-- Attendu : valeur vide 18 | no_voie vide 133 | type_voie vide 940 | code_postal vide 1
-- ---------------------------------------------------------------------
SELECT
  (SELECT COUNT(*) - COUNT(valeur)      FROM vente) AS nb_valeur_vide,
  (SELECT COUNT(*) - COUNT(no_voie)     FROM bien)  AS nb_no_voie_vide,
  (SELECT COUNT(*) - COUNT(type_voie)   FROM bien)  AS nb_type_voie_vide,
  (SELECT COUNT(*) - COUNT(code_postal) FROM bien)  AS nb_code_postal_vide;

-- ---------------------------------------------------------------------
-- E. Typage : les codes doivent être des chaînes (zéros initiaux conservés)
-- Attendu : les communes de l'Ain commencent par « 01 », la Corse par « 2A » / « 2B »
-- ---------------------------------------------------------------------
DESCRIBE TABLE commune;
SELECT id_codedep_codecommune, nom_commune
FROM commune
WHERE code_departement IN ('01', '2A', '971')
ORDER BY id_codedep_codecommune
LIMIT 5;

-- Périmètre temporel. Attendu : 2020-01-02 -> 2020-06-30
SELECT MIN(date_mutation) AS premiere_vente, MAX(date_mutation) AS derniere_vente FROM vente;

-- ---------------------------------------------------------------------
-- F. Conformité RGPD : aucune colonne liée à l'acquéreur
-- Attendu : aucune ligne
-- ---------------------------------------------------------------------
SELECT table_name, column_name
FROM workspace.information_schema.columns
WHERE table_schema = 'dataimmo'
  AND (lower(column_name) LIKE '%acqu%' OR lower(column_name) LIKE '%nom_ach%');

-- ---------------------------------------------------------------------
-- G. Contraintes déclarées et historique (stratégie de sauvegarde)
-- ---------------------------------------------------------------------
SELECT table_name, constraint_name, constraint_type
FROM workspace.information_schema.table_constraints
WHERE table_schema = 'dataimmo'
ORDER BY table_name, constraint_type;

DESCRIBE HISTORY vente;   -- chaque écriture crée une version (time travel Delta)
-- En cas d'erreur de chargement :
-- RESTORE TABLE vente TO VERSION AS OF <numéro_de_version>;
