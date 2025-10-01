-- =====================================================
-- 03_load_data_from_stage.sql
-- Chargement des données depuis le stage vers RAW
-- =====================================================

-- PRÉREQUIS : Les fichiers Parquet doivent être uploadés dans le stage
-- Utiliser le script Python load_data.py pour télécharger et uploader les fichiers

USE WAREHOUSE NYC_TAXI_WH;
USE DATABASE NYC_TAXI_DB;
USE SCHEMA RAW;

-- =====================================================
-- OPTION 1 : Chargement depuis stage INTERNE (Recommandé)
-- =====================================================

-- Étape 1 : Vérifier les fichiers disponibles dans le stage
LIST @RAW.nyc_taxi_local_stage;

-- Étape 2 : Charger les données depuis le stage
COPY INTO RAW.yellow_taxi_trips
FROM @RAW.nyc_taxi_local_stage
FILE_FORMAT = (TYPE = 'PARQUET')
PATTERN = '.*yellow_tripdata_.*\.parquet'
ON_ERROR = 'CONTINUE'  -- Continue même si certains fichiers ont des erreurs
FORCE = FALSE;         -- Ne pas recharger les fichiers déjà chargés

-- =====================================================
-- OPTION 2 : Chargement depuis URL DIRECTE (Alternative)
-- =====================================================

-- Exemple pour charger un mois spécifique directement depuis l'URL
/*
COPY INTO RAW.yellow_taxi_trips
FROM 'https://d37ci6vzurychx.cloudfront.net/trip-data/yellow_tripdata_2024-01.parquet'
FILE_FORMAT = (TYPE = 'PARQUET')
ON_ERROR = 'CONTINUE';
*/

-- =====================================================
-- VÉRIFICATION DU CHARGEMENT
-- =====================================================

-- Compter le nombre total de trajets chargés
SELECT 
    COUNT(*) AS total_trips,
    COUNT(DISTINCT source_file) AS nb_files_loaded,
    MIN(tpep_pickup_datetime) AS earliest_trip,
    MAX(tpep_pickup_datetime) AS latest_trip,
    ROUND(COUNT(*) / 1000000.0, 2) AS millions_of_trips
FROM RAW.yellow_taxi_trips;

-- Vérifier la distribution par mois
SELECT 
    DATE_TRUNC('MONTH', tpep_pickup_datetime) AS month,
    COUNT(*) AS nb_trips,
    ROUND(COUNT(*) / 1000000.0, 2) AS millions
FROM RAW.yellow_taxi_trips
GROUP BY month
ORDER BY month DESC;

-- Vérifier les statistiques de base
SELECT
    '✅ Données chargées avec succès!' AS STATUS,
    COUNT(*) AS total_records,
    MIN(tpep_pickup_datetime) AS date_debut,
    MAX(tpep_pickup_datetime) AS date_fin
FROM RAW.yellow_taxi_trips;

-- =====================================================
-- ANALYSE DES PROBLÈMES DE QUALITÉ (Avant nettoyage)
-- =====================================================

SELECT 
    '📊 Analyse de qualité des données RAW' AS analyse,
    COUNT(*) AS total_rows,
    
    -- Valeurs manquantes
    SUM(CASE WHEN fare_amount IS NULL THEN 1 ELSE 0 END) AS null_fare_amount,
    SUM(CASE WHEN trip_distance IS NULL THEN 1 ELSE 0 END) AS null_trip_distance,
    SUM(CASE WHEN pulocationid IS NULL THEN 1 ELSE 0 END) AS null_pickup_location,
    SUM(CASE WHEN dolocationid IS NULL THEN 1 ELSE 0 END) AS null_dropoff_location,
    
    -- Montants négatifs
    SUM(CASE WHEN fare_amount < 0 THEN 1 ELSE 0 END) AS negative_fare,
    SUM(CASE WHEN total_amount < 0 THEN 1 ELSE 0 END) AS negative_total,
    
    -- Distances problématiques
    SUM(CASE WHEN trip_distance = 0 THEN 1 ELSE 0 END) AS zero_distance,
    SUM(CASE WHEN trip_distance > 100 THEN 1 ELSE 0 END) AS extreme_distance,
    
    -- Dates incohérentes
    SUM(CASE WHEN tpep_dropoff_datetime <= tpep_pickup_datetime THEN 1 ELSE 0 END) AS invalid_dates
    
FROM RAW.yellow_taxi_trips;

