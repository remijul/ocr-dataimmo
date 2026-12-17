-- =====================================================================
-- P5 DATAImmo — 04. Les 12 requêtes du compte-rendu de réunion
-- Corrigé formateur
-- =====================================================================
-- Conventions
--  * Prix au m² = valeur foncière / surface Carrez du 1er lot, calculé par vente,
--    puis moyenné (AVG). Les 18 ventes sans valeur sont ignorées par AVG.
--  * « Ventes » = lignes de la table vente (toutes de nature « Vente »).
--  * Les filtres de date reprennent le périmètre du POC (S1 2020) pour rester
--    justes si la base est un jour étendue à d'autres années.
-- =====================================================================
USE CATALOG workspace;
USE SCHEMA dataimmo;

-- @Q1 -----------------------------------------------------------------
-- 1. Nombre total d'appartements vendus au 1er semestre 2020
SELECT COUNT(*) AS nb_appartements_vendus
FROM vente AS v
JOIN bien  AS b ON v.id_bien = b.id_bien
WHERE b.type_local = 'Appartement'
  AND v.date_mutation BETWEEN DATE '2020-01-01' AND DATE '2020-06-30';

-- @Q2 -----------------------------------------------------------------
-- 2. Nombre de ventes d'appartements par région (S1 2020)
SELECT r.nom_region,
       COUNT(*) AS nb_ventes_appartements
FROM vente       AS v
JOIN bien        AS b ON v.id_bien = b.id_bien
JOIN commune     AS c ON b.id_codedep_codecommune = c.id_codedep_codecommune
JOIN departement AS d ON c.code_departement = d.code_departement
JOIN region      AS r ON d.code_region = r.code_region
WHERE b.type_local = 'Appartement'
  AND v.date_mutation BETWEEN DATE '2020-01-01' AND DATE '2020-06-30'
GROUP BY r.nom_region
ORDER BY nb_ventes_appartements DESC;

-- @Q3 -----------------------------------------------------------------
-- 3. Proportion des ventes d'appartements par nombre de pièces
WITH ventes_par_pieces AS (
  SELECT b.total_piece AS nb_pieces,
         COUNT(*)      AS nb_ventes
  FROM vente AS v
  JOIN bien  AS b ON v.id_bien = b.id_bien
  WHERE b.type_local = 'Appartement'
  GROUP BY b.total_piece
),
total AS (
  SELECT SUM(nb_ventes) AS nb_total FROM ventes_par_pieces
)
SELECT p.nb_pieces,
       p.nb_ventes,
       ROUND(100.0 * p.nb_ventes / t.nb_total, 2) AS proportion_pct
FROM ventes_par_pieces AS p
CROSS JOIN total AS t
ORDER BY p.nb_pieces;

-- @Q4 -----------------------------------------------------------------
-- 4. Les 10 départements où le prix du m² est le plus élevé (tous biens)
SELECT d.code_departement,
       d.nom_departement,
       ROUND(AVG(v.valeur / b.surface_carrez), 0) AS prix_m2_moyen
FROM vente       AS v
JOIN bien        AS b ON v.id_bien = b.id_bien
JOIN commune     AS c ON b.id_codedep_codecommune = c.id_codedep_codecommune
JOIN departement AS d ON c.code_departement = d.code_departement
GROUP BY d.code_departement, d.nom_departement
ORDER BY prix_m2_moyen DESC
LIMIT 10;

-- @Q5 -----------------------------------------------------------------
-- 5. Prix moyen du m² d'une maison en Île-de-France
SELECT ROUND(AVG(v.valeur / b.surface_carrez), 0) AS prix_m2_moyen_maison_idf,
       COUNT(*)                                  AS nb_ventes_maisons
FROM vente       AS v
JOIN bien        AS b ON v.id_bien = b.id_bien
JOIN commune     AS c ON b.id_codedep_codecommune = c.id_codedep_codecommune
JOIN departement AS d ON c.code_departement = d.code_departement
WHERE b.type_local = 'Maison'
  AND d.code_region = '11';   -- 11 = Île-de-France

-- @Q6 -----------------------------------------------------------------
-- 6. Les 10 appartements les plus chers, avec la région et la surface
SELECT v.id_vente,
       r.nom_region,
       c.nom_commune,
       b.surface_carrez        AS surface_m2,
       b.total_piece           AS nb_pieces,
       v.valeur                AS prix_vente
FROM vente       AS v
JOIN bien        AS b ON v.id_bien = b.id_bien
JOIN commune     AS c ON b.id_codedep_codecommune = c.id_codedep_codecommune
JOIN departement AS d ON c.code_departement = d.code_departement
JOIN region      AS r ON d.code_region = r.code_region
WHERE b.type_local = 'Appartement'
  AND v.valeur IS NOT NULL
ORDER BY v.valeur DESC
LIMIT 10;

-- @Q7 -----------------------------------------------------------------
-- 7. Taux d'évolution du nombre de ventes entre le T1 et le T2 2020
WITH ventes_trimestre AS (
  SELECT quarter(date_mutation) AS trimestre,
         COUNT(*)               AS nb_ventes
  FROM vente
  WHERE year(date_mutation) = 2020
  GROUP BY quarter(date_mutation)
),
t1_t2 AS (
  SELECT MAX(CASE WHEN trimestre = 1 THEN nb_ventes END) AS ventes_t1,
         MAX(CASE WHEN trimestre = 2 THEN nb_ventes END) AS ventes_t2
  FROM ventes_trimestre
)
SELECT ventes_t1,
       ventes_t2,
       ROUND(100.0 * (ventes_t2 - ventes_t1) / ventes_t1, 2) AS taux_evolution_pct
FROM t1_t2;

-- @Q8 -----------------------------------------------------------------
-- 8. Classement des régions selon le prix au m² des appartements de plus de 4 pièces
WITH prix_region AS (
  SELECT r.nom_region,
         COUNT(*)                         AS nb_ventes,
         AVG(v.valeur / b.surface_carrez) AS prix_m2
  FROM vente       AS v
  JOIN bien        AS b ON v.id_bien = b.id_bien
  JOIN commune     AS c ON b.id_codedep_codecommune = c.id_codedep_codecommune
  JOIN departement AS d ON c.code_departement = d.code_departement
  JOIN region      AS r ON d.code_region = r.code_region
  WHERE b.type_local = 'Appartement'
    AND b.total_piece > 4          -- « plus de 4 » : 5 pièces et plus
  GROUP BY r.nom_region
)
SELECT RANK() OVER (ORDER BY prix_m2 DESC) AS rang,
       nom_region,
       nb_ventes,
       ROUND(prix_m2, 0) AS prix_m2_moyen
FROM prix_region
ORDER BY rang;

-- @Q9 -----------------------------------------------------------------
-- 9. Communes ayant eu au moins 50 ventes au 1er trimestre
SELECT c.nom_commune,
       c.code_departement,
       COUNT(*) AS nb_ventes_t1
FROM vente   AS v
JOIN bien    AS b ON v.id_bien = b.id_bien
JOIN commune AS c ON b.id_codedep_codecommune = c.id_codedep_codecommune
WHERE v.date_mutation BETWEEN DATE '2020-01-01' AND DATE '2020-03-31'
GROUP BY c.id_codedep_codecommune, c.nom_commune, c.code_departement
HAVING COUNT(*) >= 50
ORDER BY nb_ventes_t1 DESC;

-- @Q10 ----------------------------------------------------------------
-- 10. Différence en % du prix au m² entre un appartement de 2 pièces et de 3 pièces
--     (référence : l'appartement de 2 pièces)
WITH prix_par_pieces AS (
  SELECT b.total_piece                     AS nb_pieces,
         AVG(v.valeur / b.surface_carrez)  AS prix_m2
  FROM vente AS v
  JOIN bien  AS b ON v.id_bien = b.id_bien
  WHERE b.type_local = 'Appartement'
    AND b.total_piece IN (2, 3)
  GROUP BY b.total_piece
),
deux_trois AS (
  SELECT MAX(CASE WHEN nb_pieces = 2 THEN prix_m2 END) AS prix_m2_2p,
         MAX(CASE WHEN nb_pieces = 3 THEN prix_m2 END) AS prix_m2_3p
  FROM prix_par_pieces
)
SELECT ROUND(prix_m2_2p, 0)                                    AS prix_m2_2_pieces,
       ROUND(prix_m2_3p, 0)                                    AS prix_m2_3_pieces,
       ROUND(100.0 * (prix_m2_3p - prix_m2_2p) / prix_m2_2p, 2) AS ecart_3p_vs_2p_pct
FROM deux_trois;

-- @Q11 ----------------------------------------------------------------
-- 11. Moyenne des valeurs foncières pour le top 3 des communes
--     des départements 06, 13, 33, 59 et 69
--     (codes en texte : '06' et non 6)
WITH moyenne_commune AS (
  SELECT c.code_departement,
         c.nom_commune,
         COUNT(*)      AS nb_ventes,
         AVG(v.valeur) AS valeur_moyenne
  FROM vente   AS v
  JOIN bien    AS b ON v.id_bien = b.id_bien
  JOIN commune AS c ON b.id_codedep_codecommune = c.id_codedep_codecommune
  WHERE c.code_departement IN ('06', '13', '33', '59', '69')
  GROUP BY c.code_departement, c.id_codedep_codecommune, c.nom_commune
),
classement AS (
  SELECT code_departement,
         nom_commune,
         nb_ventes,
         valeur_moyenne,
         RANK() OVER (PARTITION BY code_departement ORDER BY valeur_moyenne DESC) AS rang
  FROM moyenne_commune
)
SELECT code_departement,
       rang,
       nom_commune,
       nb_ventes,
       ROUND(valeur_moyenne, 0) AS valeur_fonciere_moyenne
FROM classement
WHERE rang <= 3
ORDER BY code_departement, rang;

-- @Q12 ----------------------------------------------------------------
-- 12. Les 20 communes avec le plus de transactions pour 1 000 habitants
--     (communes de plus de 10 000 habitants)
SELECT c.nom_commune,
       c.code_departement,
       c.population,
       COUNT(*)                                 AS nb_ventes,
       ROUND(1000.0 * COUNT(*) / c.population, 2) AS ventes_pour_1000_hab
FROM vente   AS v
JOIN bien    AS b ON v.id_bien = b.id_bien
JOIN commune AS c ON b.id_codedep_codecommune = c.id_codedep_codecommune
WHERE c.population > 10000
GROUP BY c.id_codedep_codecommune, c.nom_commune, c.code_departement, c.population
ORDER BY ventes_pour_1000_hab DESC
LIMIT 20;
