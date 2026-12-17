-- =====================================================================
-- P5 DATAImmo — 01. Création du schéma, du volume et des tables
-- Cible : Databricks (Unity Catalog, catalogue « workspace » de la Free Edition)
-- Corrigé formateur
-- =====================================================================
-- Ordre de création : tables parentes d’abord (REGION -> DEPARTEMENT -> COMMUNE
-- -> BIEN -> VENTE), car une clé étrangère doit référencer une clé primaire existante.
--
-- Rappel : dans Databricks, PRIMARY KEY et FOREIGN KEY sont INFORMATIVES
-- (documentées, utilisées par l’optimiseur, mais non vérifiées à l’insertion).
-- NOT NULL et CHECK sont réellement appliquées.
-- L’intégrité référentielle est prouvée par les requêtes de 03_controles.sql.
-- =====================================================================

-- 0. Contexte de travail
CREATE SCHEMA IF NOT EXISTS workspace.dataimmo
  COMMENT 'Projet DATAImmo - transactions immobilières S1 2020 (POC)';

USE CATALOG workspace;
USE SCHEMA dataimmo;

-- Volume : espace de stockage des fichiers CSV préparés (déjà conformes RGPD)
CREATE VOLUME IF NOT EXISTS sources
  COMMENT 'CSV préparés : region, departement, commune, bien, vente';

-- Script relançable : suppression dans l’ordre inverse des dépendances
DROP TABLE IF EXISTS vente;
DROP TABLE IF EXISTS bien;
DROP TABLE IF EXISTS commune;
DROP TABLE IF EXISTS departement;
DROP TABLE IF EXISTS region;

-- ---------------------------------------------------------------------
-- 1. REGION
-- ---------------------------------------------------------------------
CREATE TABLE region (
  code_region  STRING NOT NULL COMMENT 'Code INSEE de la région sur 2 caractères (ex. 11, 84)',
  nom_region   STRING NOT NULL COMMENT 'Libellé de la région',
  CONSTRAINT pk_region PRIMARY KEY (code_region)
) COMMENT 'Régions françaises (référentiel géographique data.gouv)';

-- ---------------------------------------------------------------------
-- 2. DEPARTEMENT
-- ---------------------------------------------------------------------
CREATE TABLE departement (
  code_departement STRING NOT NULL COMMENT 'Code département (01, 2A, 971...)',
  nom_departement  STRING NOT NULL COMMENT 'Libellé du département',
  code_region      STRING NOT NULL COMMENT 'Région de rattachement',
  CONSTRAINT pk_departement PRIMARY KEY (code_departement),
  CONSTRAINT fk_departement_region FOREIGN KEY (code_region) REFERENCES region (code_region)
) COMMENT 'Départements (codes INSEE, noms du référentiel géographique)';

-- ---------------------------------------------------------------------
-- 3. COMMUNE
-- ---------------------------------------------------------------------
CREATE TABLE commune (
  id_codedep_codecommune STRING NOT NULL COMMENT 'Clé concaténée : code département + code commune sur 3 caractères (34 + 172 = 34172)',
  code_departement       STRING NOT NULL COMMENT 'Département de la commune',
  code_commune           STRING NOT NULL COMMENT 'Code INSEE de la commune sur 3 caractères',
  nom_commune            STRING NOT NULL COMMENT 'Libellé de la commune (INSEE)',
  population             INT    NOT NULL COMMENT 'Population totale (PTOT, INSEE)',
  CONSTRAINT pk_commune PRIMARY KEY (id_codedep_codecommune),
  CONSTRAINT fk_commune_departement FOREIGN KEY (code_departement) REFERENCES departement (code_departement)
) COMMENT 'Communes et population (recensement INSEE)';

-- ---------------------------------------------------------------------
-- 4. BIEN
-- ---------------------------------------------------------------------
-- id_bien est généré pendant la préparation des CSV (1, 2, 3...) :
-- cela garantit le lien exact entre un bien et sa vente.
CREATE TABLE bien (
  id_bien                BIGINT       NOT NULL COMMENT 'Identifiant technique du bien',
  id_codedep_codecommune STRING       NOT NULL COMMENT 'Commune où se situe le bien',
  no_voie                INT                   COMMENT 'Numéro dans la voie',
  btq                    STRING                COMMENT 'Indice de répétition (B, T, Q...)',
  type_voie              STRING                COMMENT 'Type de voie abrégé (RUE, AV, BD...)',
  voie                   STRING                COMMENT 'Libellé de la voie',
  code_postal            STRING                COMMENT 'Code postal sur 5 caractères',
  total_piece            INT          NOT NULL COMMENT 'Nombre de pièces principales',
  surface_carrez         DECIMAL(8,2) NOT NULL COMMENT 'Surface Carrez du 1er lot (m²)',
  surface_local          INT          NOT NULL COMMENT 'Surface réelle bâtie (m²)',
  type_local             STRING       NOT NULL COMMENT 'Appartement ou Maison',
  CONSTRAINT pk_bien PRIMARY KEY (id_bien),
  CONSTRAINT fk_bien_commune FOREIGN KEY (id_codedep_codecommune) REFERENCES commune (id_codedep_codecommune)
) COMMENT 'Biens immobiliers vendus (DVF)';

-- ---------------------------------------------------------------------
-- 5. VENTE
-- ---------------------------------------------------------------------
-- id_vente est généré par Databricks (auto-incrément).
-- Rappels : type BIGINT obligatoire , défini uniquement à la création de la table ,
-- valeurs uniques mais pas forcément consécutives.
CREATE TABLE vente (
  id_vente      BIGINT GENERATED ALWAYS AS IDENTITY COMMENT 'Identifiant technique de la vente',
  id_bien       BIGINT        NOT NULL COMMENT 'Bien vendu',
  date_mutation DATE          NOT NULL COMMENT 'Date de signature de l’acte',
  valeur        DECIMAL(12,2)          COMMENT 'Valeur foncière : prix net vendeur, TVA incluse, hors frais de notaire',
  CONSTRAINT pk_vente PRIMARY KEY (id_vente),
  CONSTRAINT fk_vente_bien FOREIGN KEY (id_bien) REFERENCES bien (id_bien)
) COMMENT 'Ventes (mutations à titre onéreux) du 1er semestre 2020';

-- Vérification
SHOW TABLES IN workspace.dataimmo;