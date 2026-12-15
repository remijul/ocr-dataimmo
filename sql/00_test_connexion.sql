-- Test de connexion VS Code -> Databricks
SELECT current_catalog()  AS catalogue,
       current_schema()   AS schema,
       current_user()     AS utilisateur,
       current_timestamp() AS horodatage;