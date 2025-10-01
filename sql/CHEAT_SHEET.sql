-- =====================================================
-- CHEAT SHEET SQL - Commandes Utiles
-- Référence rapide pour Snowflake
-- =====================================================

-- =====================================================
-- GESTION DU WAREHOUSE
-- =====================================================

-- Démarrer le warehouse
ALTER WAREHOUSE NYC_TAXI_WH RESUME;

-- Suspendre le warehouse (économiser les crédits)
ALTER WAREHOUSE NYC_TAXI_WH SUSPEND;

-- Changer la taille du warehouse
ALTER WAREHOUSE NYC_TAXI_WH SET WAREHOUSE_SIZE = 'SMALL';   -- Plus petit, moins cher
ALTER WAREHOUSE NYC_TAXI_WH SET WAREHOUSE_SIZE = 'MEDIUM';  -- Taille par défaut
ALTER WAREHOUSE NYC_TAXI_WH SET WAREHOUSE_SIZE = 'LARGE';   -- Plus rapide, plus cher

-- Vérifier l'état du warehouse
SHOW WAREHOUSES LIKE 'NYC_TAXI_WH';

-- =====================================================
-- NAVIGATION
-- =====================================================

-- Utiliser le warehouse
USE WAREHOUSE NYC_TAXI_WH;

-- Utiliser la base de données
USE DATABASE NYC_TAXI_DB;

-- Utiliser un schéma
USE SCHEMA RAW;
USE SCHEMA STAGING;
USE SCHEMA FINAL;

-- Voir le contexte actuel
SELECT 
    CURRENT_WAREHOUSE() AS warehouse,
    CURRENT_DATABASE() AS database,
    CURRENT_SCHEMA() AS schema;

-- =====================================================
-- EXPLORATION DES DONNÉES
-- =====================================================

-- Lister les bases de données
SHOW DATABASES;

-- Lister les schémas
SHOW SCHEMAS IN DATABASE NYC_TAXI_DB;

-- Lister les tables d'un schéma
SHOW TABLES IN SCHEMA RAW;
SHOW TABLES IN SCHEMA STAGING;
SHOW TABLES IN SCHEMA FINAL;

-- Voir la structure d'une table
DESCRIBE TABLE RAW.yellow_taxi_trips;
DESCRIBE TABLE STAGING.clean_trips;

-- Voir les premières lignes
SELECT * FROM RAW.yellow_taxi_trips LIMIT 10;
SELECT * FROM STAGING.clean_trips LIMIT 10;

-- Compter les enregistrements
SELECT COUNT(*) FROM RAW.yellow_taxi_trips;
SELECT COUNT(*) FROM STAGING.clean_trips;

-- =====================================================
-- VÉRIFICATIONS RAPIDES
-- =====================================================

-- Statistiques globales
SELECT 
    COUNT(*) AS total_rows,
    COUNT(DISTINCT tpep_pickup_datetime::DATE) AS nb_days,
    MIN(tpep_pickup_datetime) AS first_trip,
    MAX(tpep_pickup_datetime) AS last_trip,
    ROUND(SUM(total_amount), 2) AS total_revenue
FROM RAW.yellow_taxi_trips;

-- Distribution par mois
SELECT 
    DATE_TRUNC('MONTH', tpep_pickup_datetime) AS month,
    COUNT(*) AS nb_trips,
    ROUND(AVG(total_amount), 2) AS avg_fare
FROM RAW.yellow_taxi_trips
GROUP BY month
ORDER BY month DESC;

-- Top 10 zones
SELECT 
    pickup_location_id,
    COUNT(*) AS nb_pickups,
    ROUND(AVG(total_amount), 2) AS avg_fare
FROM STAGING.clean_trips
GROUP BY pickup_location_id
ORDER BY nb_pickups DESC
LIMIT 10;

-- =====================================================
-- GESTION DES TABLES
-- =====================================================

-- Supprimer une table (ATTENTION!)
-- DROP TABLE IF EXISTS STAGING.clean_trips;

-- Vider une table sans la supprimer
-- TRUNCATE TABLE RAW.yellow_taxi_trips;

-- Renommer une table
-- ALTER TABLE STAGING.clean_trips RENAME TO STAGING.clean_trips_backup;

-- Copier une table
-- CREATE TABLE STAGING.clean_trips_backup AS 
-- SELECT * FROM STAGING.clean_trips;

-- =====================================================
-- GESTION DU STAGE
-- =====================================================

-- Lister les fichiers dans le stage
LIST @RAW.nyc_taxi_local_stage;

-- Supprimer un fichier du stage
-- REMOVE @RAW.nyc_taxi_local_stage PATTERN='.*yellow_tripdata_2024-01.*';

-- Vider le stage
-- REMOVE @RAW.nyc_taxi_local_stage;

-- =====================================================
-- REQUÊTES D'ANALYSE RAPIDES
-- =====================================================

-- Revenu par jour de la semaine
SELECT 
    pickup_day_name,
    COUNT(*) AS trips,
    ROUND(SUM(total_amount), 2) AS revenue,
    ROUND(AVG(total_amount), 2) AS avg_fare
FROM STAGING.clean_trips
GROUP BY pickup_day_name
ORDER BY 
    CASE pickup_day_name
        WHEN 'Mon' THEN 1
        WHEN 'Tue' THEN 2
        WHEN 'Wed' THEN 3
        WHEN 'Thu' THEN 4
        WHEN 'Fri' THEN 5
        WHEN 'Sat' THEN 6
        WHEN 'Sun' THEN 7
    END;

-- Trajets par période de la journée
SELECT 
    time_period,
    COUNT(*) AS trips,
    ROUND(AVG(avg_speed_mph), 2) AS avg_speed,
    ROUND(AVG(total_amount), 2) AS avg_fare
FROM STAGING.clean_trips
GROUP BY time_period
ORDER BY trips DESC;

-- Distribution des distances
SELECT 
    distance_category,
    COUNT(*) AS trips,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 2) AS percentage
FROM STAGING.clean_trips
GROUP BY distance_category;

-- Top 5 jours les plus chargés
SELECT 
    pickup_date,
    pickup_day_name,
    total_trips,
    total_revenue
FROM FINAL.daily_summary
ORDER BY total_trips DESC
LIMIT 5;

-- =====================================================
-- OPTIMISATION ET PERFORMANCE
-- =====================================================

-- Voir l'historique des requêtes
SELECT 
    query_text,
    execution_status,
    total_elapsed_time / 1000 AS seconds,
    bytes_scanned,
    rows_produced
FROM TABLE(INFORMATION_SCHEMA.QUERY_HISTORY())
WHERE execution_status = 'SUCCESS'
ORDER BY start_time DESC
LIMIT 10;

-- Voir l'utilisation du warehouse (crédits)
SELECT 
    start_time,
    end_time,
    warehouse_name,
    credits_used
FROM TABLE(INFORMATION_SCHEMA.WAREHOUSE_METERING_HISTORY(
    DATE_RANGE_START => DATEADD('days', -7, CURRENT_DATE())
))
ORDER BY start_time DESC;

-- Statistiques sur une table
SELECT 
    TABLE_CATALOG,
    TABLE_SCHEMA,
    TABLE_NAME,
    ROW_COUNT,
    BYTES,
    ROUND(BYTES / (1024*1024*1024), 2) AS SIZE_GB
FROM INFORMATION_SCHEMA.TABLES
WHERE TABLE_SCHEMA IN ('RAW', 'STAGING', 'FINAL')
ORDER BY BYTES DESC;

-- =====================================================
-- RECHARGER LES DONNÉES
-- =====================================================

-- Si vous devez recharger complètement (ATTENTION: PERTE DE DONNÉES)
/*

-- 1. Vider les tables
TRUNCATE TABLE FINAL.hourly_patterns;
TRUNCATE TABLE FINAL.zone_analysis;
TRUNCATE TABLE FINAL.daily_summary;
TRUNCATE TABLE STAGING.clean_trips;
TRUNCATE TABLE RAW.yellow_taxi_trips;

-- 2. Vider le stage
REMOVE @RAW.nyc_taxi_local_stage;

-- 3. Relancer le script Python
-- python scripts/load_data.py

-- 4. Réexécuter les transformations
-- @sql/04_create_staging_tables.sql
-- @sql/05_create_final_tables.sql

*/

-- =====================================================
-- EXPORTS DE DONNÉES
-- =====================================================

-- Exporter vers un fichier CSV local
/*
COPY INTO 'file:///tmp/daily_summary.csv'
FROM FINAL.daily_summary
FILE_FORMAT = (TYPE = CSV, COMPRESSION = NONE, HEADER = TRUE);
*/

-- Créer une vue pour partager facilement
CREATE OR REPLACE VIEW FINAL.monthly_kpis AS
SELECT 
    TO_CHAR(pickup_date, 'YYYY-MM') AS month,
    SUM(total_trips) AS trips,
    SUM(total_revenue) AS revenue,
    ROUND(AVG(avg_distance_miles), 2) AS avg_distance
FROM FINAL.daily_summary
GROUP BY month
ORDER BY month DESC;

-- =====================================================
-- SÉCURITÉ ET PARTAGE (Avancé)
-- =====================================================

-- Créer un rôle en lecture seule
-- CREATE ROLE nyc_taxi_reader;
-- GRANT USAGE ON WAREHOUSE NYC_TAXI_WH TO ROLE nyc_taxi_reader;
-- GRANT USAGE ON DATABASE NYC_TAXI_DB TO ROLE nyc_taxi_reader;
-- GRANT USAGE ON SCHEMA FINAL TO ROLE nyc_taxi_reader;
-- GRANT SELECT ON ALL TABLES IN SCHEMA FINAL TO ROLE nyc_taxi_reader;

-- =====================================================
-- MAINTENANCE
-- =====================================================

-- Analyser les statistiques d'une table (pour optimiser)
-- ALTER TABLE STAGING.clean_trips CLUSTER BY (pickup_date);

-- Voir les informations de clustering
-- SELECT SYSTEM$CLUSTERING_INFORMATION('STAGING.clean_trips', '(pickup_date)');

-- =====================================================
-- DEBUGGING
-- =====================================================

-- Voir les erreurs récentes
SELECT 
    query_text,
    error_message,
    start_time
FROM TABLE(INFORMATION_SCHEMA.QUERY_HISTORY())
WHERE execution_status = 'FAILED'
ORDER BY start_time DESC
LIMIT 10;

-- Tester une requête sans l'exécuter (dry run)
-- EXPLAIN SELECT * FROM STAGING.clean_trips WHERE pickup_date = '2024-01-01';

-- =====================================================
-- COMMANDES UTILES EN CAS DE PROBLÈME
-- =====================================================

-- Si le warehouse est bloqué, le forcer à redémarrer
-- ALTER WAREHOUSE NYC_TAXI_WH SUSPEND;
-- ALTER WAREHOUSE NYC_TAXI_WH RESUME;

-- Si vous manquez de crédits, réduire la taille
-- ALTER WAREHOUSE NYC_TAXI_WH SET WAREHOUSE_SIZE = 'XSMALL';

-- Voir combien de crédits il vous reste (approximatif)
-- SELECT * FROM TABLE(INFORMATION_SCHEMA.WAREHOUSE_METERING_HISTORY(
--     DATE_RANGE_START => DATEADD('days', -30, CURRENT_DATE())
-- ))
-- ORDER BY start_time DESC;

-- =====================================================
-- FIN DU CHEAT SHEET
-- =====================================================

-- 💡 Conseils généraux:
-- - Toujours suspendre le warehouse après utilisation
-- - Utiliser LIMIT dans vos requêtes de test
-- - Vérifier les coûts régulièrement
-- - Sauvegarder vos requêtes importantes

