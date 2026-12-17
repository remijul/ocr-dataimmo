# p5-dataimmo — corrigé formateur

Base de données des transactions immobilières du 1er semestre 2020 (POC Laplace Immo), hébergée dans Databricks.

## Contenu

| Dossier / fichier | Rôle |
|---|---|
| `prep/preparation_csv.ipynb` | Préparation des 5 CSV : RGPD, clés, typage, qualité des noms de communes |
| `sql/01_creation_tables.sql` | Schéma `workspace.dataimmo`, volume `sources`, 5 tables avec PK/FK |
| `sql/02_chargement.sql` | Chargement des CSV depuis le volume (`read_files`), contraintes CHECK |
| `sql/03_controles.sql` | Volumétrie, doublons, FK orphelines, valeurs vides, RGPD, historique |
| `sql/04_requetes.sql` | Les 12 requêtes du compte-rendu de réunion |
| `docs/` | Dictionnaire de données et schéma relationnel |
| `data/` | Fichiers sources et CSV produits — **ignorés par Git (RGPD)** |

## Ordre d'exécution

1. Déposer les fichiers sources dans `data/` et exécuter `prep/preparation_csv.ipynb` (dépendances : `pandas`, `openpyxl`).
2. Exécuter `sql/01_creation_tables.sql` dans Databricks.
3. Téléverser `data/csv/*.csv` dans le volume `workspace.dataimmo.sources`.
4. Exécuter `sql/02_chargement.sql`, puis `sql/03_controles.sql`.
5. Exécuter les requêtes de `sql/04_requetes.sql`.
