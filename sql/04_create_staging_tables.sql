-- =====================================================
-- 04_create_staging_tables.sql
-- Création et transformation des données nettoyées
-- =====================================================

USE WAREHOUSE NYC_TAXI_WH;
USE DATABASE NYC_TAXI_DB;
USE SCHEMA STAGING;

-- =====================================================
-- TABLE STAGING : clean_trips
-- Données nettoyées avec enrichissements
-- =====================================================

CREATE OR REPLACE TABLE STAGING.clean_trips AS
SELECT
    -- ========== Identifiants et métadonnées ==========
    vendorid,
    payment_type,
    ratecodeid,
    store_and_fwd_flag,
    
    -- ========== Informations temporelles ==========
    tpep_pickup_datetime AS pickup_datetime,
    tpep_dropoff_datetime AS dropoff_datetime,
    
    -- Extraction des dimensions temporelles
    DATE(tpep_pickup_datetime) AS pickup_date,
    HOUR(tpep_pickup_datetime) AS pickup_hour,
    DAYNAME(tpep_pickup_datetime) AS pickup_day_name,
    DAYOFWEEK(tpep_pickup_datetime) AS pickup_day_of_week,  -- 0=Dimanche, 6=Samedi
    MONTH(tpep_pickup_datetime) AS pickup_month,
    YEAR(tpep_pickup_datetime) AS pickup_year,
    
    -- ========== Enrichissement : Durée du trajet ==========
    DATEDIFF('MINUTE', tpep_pickup_datetime, tpep_dropoff_datetime) AS trip_duration_minutes,
    
    -- ========== Enrichissement : Période de la journée ==========
    CASE 
        WHEN HOUR(tpep_pickup_datetime) BETWEEN 6 AND 9 THEN 'Rush Matinal'
        WHEN HOUR(tpep_pickup_datetime) BETWEEN 10 AND 15 THEN 'Journée'
        WHEN HOUR(tpep_pickup_datetime) BETWEEN 16 AND 19 THEN 'Rush Soir'
        WHEN HOUR(tpep_pickup_datetime) BETWEEN 20 AND 23 THEN 'Soirée'
        ELSE 'Nuit'
    END AS time_period,
    
    -- ========== Enrichissement : Type de jour ==========
    CASE 
        WHEN DAYOFWEEK(tpep_pickup_datetime) IN (0, 6) THEN 'Weekend'
        ELSE 'Semaine'
    END AS day_type,
    
    -- ========== Informations de distance et localisation ==========
    trip_distance,
    pulocationid AS pickup_location_id,
    dolocationid AS dropoff_location_id,
    
    -- ========== Enrichissement : Catégorie de distance ==========
    CASE 
        WHEN trip_distance <= 1 THEN 'Court (≤1 mile)'
        WHEN trip_distance <= 5 THEN 'Moyen (1-5 miles)'
        WHEN trip_distance <= 10 THEN 'Long (5-10 miles)'
        ELSE 'Très Long (>10 miles)'
    END AS distance_category,
    
    -- ========== Informations passagers ==========
    COALESCE(passenger_count, 1) AS passenger_count,  -- Remplacer NULL par 1
    
    -- ========== Montants financiers ==========
    fare_amount,
    extra,
    mta_tax,
    tip_amount,
    tolls_amount,
    improvement_surcharge,
    total_amount,
    congestion_surcharge,
    airport_fee,
    
    -- ========== Enrichissement : Vitesse moyenne ==========
    CASE 
        WHEN DATEDIFF('MINUTE', tpep_pickup_datetime, tpep_dropoff_datetime) > 0 
        THEN ROUND(trip_distance / (DATEDIFF('MINUTE', tpep_pickup_datetime, tpep_dropoff_datetime) / 60.0), 2)
        ELSE NULL
    END AS avg_speed_mph,
    
    -- ========== Enrichissement : Taux de pourboire ==========
    CASE 
        WHEN fare_amount > 0 
        THEN ROUND((tip_amount / fare_amount) * 100, 2)
        ELSE 0
    END AS tip_percentage,
    
    -- ========== Métadonnées ==========
    source_file,
    CURRENT_TIMESTAMP() AS processed_timestamp

FROM RAW.yellow_taxi_trips

-- ========== FILTRES DE NETTOYAGE ==========
WHERE 
    -- Éliminer les montants négatifs
    fare_amount >= 0 
    AND total_amount >= 0
    
    -- Garder seulement les trajets avec pickup < dropoff
    AND tpep_dropoff_datetime > tpep_pickup_datetime
    
    -- Filtrer les distances raisonnables (entre 0.1 et 100 miles)
    AND trip_distance >= 0.1 
    AND trip_distance <= 100
    
    -- Exclure les zones NULL
    AND pulocationid IS NOT NULL 
    AND dolocationid IS NOT NULL
    
    -- Éliminer les durées de trajet trop courtes ou trop longues
    AND DATEDIFF('MINUTE', tpep_pickup_datetime, tpep_dropoff_datetime) BETWEEN 1 AND 180
    
    -- Éliminer les vitesses aberrantes (plus de 80 mph en ville = suspect)
    AND CASE 
        WHEN DATEDIFF('MINUTE', tpep_pickup_datetime, tpep_dropoff_datetime) > 0 
        THEN trip_distance / (DATEDIFF('MINUTE', tpep_pickup_datetime, tpep_dropoff_datetime) / 60.0)
        ELSE 999
    END <= 80;

-- =====================================================
-- VÉRIFICATION DES DONNÉES NETTOYÉES
-- =====================================================

-- Statistiques de nettoyage
SELECT 
    '📊 Statistiques de nettoyage' AS info,
    (SELECT COUNT(*) FROM RAW.yellow_taxi_trips) AS raw_count,
    (SELECT COUNT(*) FROM STAGING.clean_trips) AS cleaned_count,
    (SELECT COUNT(*) FROM RAW.yellow_taxi_trips) - (SELECT COUNT(*) FROM STAGING.clean_trips) AS rows_removed,
    ROUND(((SELECT COUNT(*) FROM STAGING.clean_trips)::FLOAT / (SELECT COUNT(*) FROM RAW.yellow_taxi_trips)::FLOAT) * 100, 2) AS retention_percentage;

-- Aperçu des données nettoyées
SELECT * FROM STAGING.clean_trips LIMIT 10;

-- Distribution par catégorie de distance
SELECT 
    distance_category,
    COUNT(*) AS nb_trips,
    ROUND(AVG(trip_duration_minutes), 2) AS avg_duration_min,
    ROUND(AVG(total_amount), 2) AS avg_amount
FROM STAGING.clean_trips
GROUP BY distance_category
ORDER BY 
    CASE distance_category
        WHEN 'Court (≤1 mile)' THEN 1
        WHEN 'Moyen (1-5 miles)' THEN 2
        WHEN 'Long (5-10 miles)' THEN 3
        WHEN 'Très Long (>10 miles)' THEN 4
    END;

-- Distribution par période de la journée
SELECT 
    time_period,
    COUNT(*) AS nb_trips,
    ROUND(AVG(avg_speed_mph), 2) AS avg_speed,
    ROUND(AVG(total_amount), 2) AS avg_amount
FROM STAGING.clean_trips
GROUP BY time_period
ORDER BY 
    CASE time_period
        WHEN 'Nuit' THEN 1
        WHEN 'Rush Matinal' THEN 2
        WHEN 'Journée' THEN 3
        WHEN 'Rush Soir' THEN 4
        WHEN 'Soirée' THEN 5
    END;

SELECT '✅ Table STAGING.clean_trips créée avec succès!' AS STATUS;

