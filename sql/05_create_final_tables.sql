-- =====================================================
-- 05_create_final_tables.sql
-- Création des tables analytiques finales
-- =====================================================

USE WAREHOUSE NYC_TAXI_WH;
USE DATABASE NYC_TAXI_DB;
USE SCHEMA FINAL;

-- =====================================================
-- TABLE 1 : daily_summary
-- Résumé quotidien des activités
-- =====================================================

CREATE OR REPLACE TABLE FINAL.daily_summary AS
SELECT
    pickup_date,
    day_type,
    pickup_day_name,
    
    -- Métriques de volume
    COUNT(*) AS total_trips,
    SUM(passenger_count) AS total_passengers,
    
    -- Métriques de distance
    ROUND(AVG(trip_distance), 2) AS avg_distance_miles,
    ROUND(SUM(trip_distance), 2) AS total_distance_miles,
    ROUND(MIN(trip_distance), 2) AS min_distance,
    ROUND(MAX(trip_distance), 2) AS max_distance,
    
    -- Métriques de durée
    ROUND(AVG(trip_duration_minutes), 2) AS avg_duration_minutes,
    ROUND(SUM(trip_duration_minutes), 2) AS total_duration_minutes,
    
    -- Métriques de vitesse
    ROUND(AVG(avg_speed_mph), 2) AS avg_speed_mph,
    
    -- Métriques financières
    ROUND(SUM(total_amount), 2) AS total_revenue,
    ROUND(AVG(total_amount), 2) AS avg_revenue_per_trip,
    ROUND(SUM(tip_amount), 2) AS total_tips,
    ROUND(AVG(tip_amount), 2) AS avg_tip,
    ROUND(AVG(tip_percentage), 2) AS avg_tip_percentage,
    
    -- Distribution par catégorie de distance
    SUM(CASE WHEN distance_category = 'Court (≤1 mile)' THEN 1 ELSE 0 END) AS trips_short,
    SUM(CASE WHEN distance_category = 'Moyen (1-5 miles)' THEN 1 ELSE 0 END) AS trips_medium,
    SUM(CASE WHEN distance_category = 'Long (5-10 miles)' THEN 1 ELSE 0 END) AS trips_long,
    SUM(CASE WHEN distance_category = 'Très Long (>10 miles)' THEN 1 ELSE 0 END) AS trips_very_long,
    
    -- Timestamp de création
    CURRENT_TIMESTAMP() AS created_at

FROM STAGING.clean_trips
GROUP BY pickup_date, day_type, pickup_day_name
ORDER BY pickup_date DESC;

-- =====================================================
-- TABLE 2 : zone_analysis
-- Analyse par zone géographique
-- =====================================================

CREATE OR REPLACE TABLE FINAL.zone_analysis AS
SELECT
    pickup_location_id,
    
    -- Métriques de volume
    COUNT(*) AS total_pickups,
    COUNT(DISTINCT pickup_date) AS active_days,
    ROUND(COUNT(*)::FLOAT / COUNT(DISTINCT pickup_date), 2) AS avg_pickups_per_day,
    
    -- Métriques de distance
    ROUND(AVG(trip_distance), 2) AS avg_distance,
    ROUND(PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY trip_distance), 2) AS median_distance,
    
    -- Métriques de durée
    ROUND(AVG(trip_duration_minutes), 2) AS avg_duration_minutes,
    
    -- Métriques financières
    ROUND(SUM(total_amount), 2) AS total_revenue,
    ROUND(AVG(total_amount), 2) AS avg_fare,
    ROUND(AVG(tip_percentage), 2) AS avg_tip_percentage,
    
    -- Top destinations depuis cette zone
    MODE(dropoff_location_id) AS most_common_destination,
    
    -- Distribution temporelle
    SUM(CASE WHEN day_type = 'Semaine' THEN 1 ELSE 0 END) AS weekday_trips,
    SUM(CASE WHEN day_type = 'Weekend' THEN 1 ELSE 0 END) AS weekend_trips,
    
    -- Période la plus active
    MODE(time_period) AS busiest_period,
    
    -- Timestamp de création
    CURRENT_TIMESTAMP() AS created_at

FROM STAGING.clean_trips
GROUP BY pickup_location_id
HAVING COUNT(*) >= 100  -- Filtrer les zones avec au moins 100 trajets
ORDER BY total_pickups DESC;

-- =====================================================
-- TABLE 3 : hourly_patterns
-- Patterns horaires de demande
-- =====================================================

CREATE OR REPLACE TABLE FINAL.hourly_patterns AS
SELECT
    pickup_hour,
    time_period,
    day_type,
    
    -- Métriques de volume
    COUNT(*) AS total_trips,
    ROUND(AVG(passenger_count), 2) AS avg_passengers,
    
    -- Métriques de distance
    ROUND(AVG(trip_distance), 2) AS avg_distance,
    
    -- Métriques de durée et vitesse
    ROUND(AVG(trip_duration_minutes), 2) AS avg_duration,
    ROUND(AVG(avg_speed_mph), 2) AS avg_speed,
    
    -- Métriques financières
    ROUND(AVG(total_amount), 2) AS avg_fare,
    ROUND(AVG(tip_percentage), 2) AS avg_tip_percentage,
    
    -- Distribution par catégorie de distance
    ROUND(AVG(CASE WHEN distance_category = 'Court (≤1 mile)' THEN 1 ELSE 0 END) * 100, 2) AS pct_short_trips,
    ROUND(AVG(CASE WHEN distance_category = 'Moyen (1-5 miles)' THEN 1 ELSE 0 END) * 100, 2) AS pct_medium_trips,
    ROUND(AVG(CASE WHEN distance_category = 'Long (5-10 miles)' THEN 1 ELSE 0 END) * 100, 2) AS pct_long_trips,
    
    -- Timestamp de création
    CURRENT_TIMESTAMP() AS created_at

FROM STAGING.clean_trips
GROUP BY pickup_hour, time_period, day_type
ORDER BY day_type, pickup_hour;

-- =====================================================
-- VÉRIFICATION DES TABLES FINALES
-- =====================================================

-- Compter les enregistrements dans chaque table
SELECT 
    'daily_summary' AS table_name,
    COUNT(*) AS row_count,
    MIN(pickup_date) AS date_debut,
    MAX(pickup_date) AS date_fin
FROM FINAL.daily_summary
UNION ALL
SELECT 
    'zone_analysis',
    COUNT(*),
    NULL,
    NULL
FROM FINAL.zone_analysis
UNION ALL
SELECT 
    'hourly_patterns',
    COUNT(*),
    NULL,
    NULL
FROM FINAL.hourly_patterns;

-- Aperçu des données daily_summary
SELECT '📊 Top 10 jours par nombre de trajets' AS info;
SELECT 
    pickup_date,
    pickup_day_name,
    day_type,
    total_trips,
    avg_distance_miles,
    total_revenue,
    avg_tip_percentage
FROM FINAL.daily_summary
ORDER BY total_trips DESC
LIMIT 10;

-- Aperçu des zones les plus populaires
SELECT '📍 Top 10 zones les plus populaires' AS info;
SELECT 
    pickup_location_id,
    total_pickups,
    avg_pickups_per_day,
    avg_fare,
    avg_tip_percentage,
    busiest_period
FROM FINAL.zone_analysis
ORDER BY total_pickups DESC
LIMIT 10;

-- Aperçu des patterns horaires (semaine vs weekend)
SELECT '⏰ Comparaison des patterns horaires' AS info;
SELECT 
    pickup_hour,
    time_period,
    SUM(CASE WHEN day_type = 'Semaine' THEN total_trips ELSE 0 END) AS trips_weekday,
    SUM(CASE WHEN day_type = 'Weekend' THEN total_trips ELSE 0 END) AS trips_weekend,
    ROUND(AVG(avg_speed), 2) AS avg_speed_mph
FROM FINAL.hourly_patterns
GROUP BY pickup_hour, time_period
ORDER BY pickup_hour;

SELECT '✅ Toutes les tables FINAL créées avec succès!' AS STATUS;

