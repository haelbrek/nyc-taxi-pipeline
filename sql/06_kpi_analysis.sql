-- =====================================================
-- 06_kpi_analysis.sql
-- Requêtes d'analyse et KPIs principaux
-- =====================================================

USE WAREHOUSE NYC_TAXI_WH;
USE DATABASE NYC_TAXI_DB;

-- =====================================================
-- KPI 1 : Vue d'ensemble générale
-- =====================================================

SELECT '📊 KPI 1 : Vue d''ensemble générale' AS kpi;

SELECT
    COUNT(*) AS total_trips,
    ROUND(COUNT(*) / 1000000.0, 2) AS trips_millions,
    COUNT(DISTINCT pickup_date) AS nb_jours_actifs,
    ROUND(COUNT(*)::FLOAT / COUNT(DISTINCT pickup_date), 0) AS avg_trips_per_day,
    
    ROUND(SUM(total_amount), 2) AS total_revenue,
    ROUND(SUM(total_amount) / 1000000.0, 2) AS revenue_millions,
    ROUND(AVG(total_amount), 2) AS avg_fare,
    
    ROUND(AVG(trip_distance), 2) AS avg_distance_miles,
    ROUND(AVG(trip_duration_minutes), 2) AS avg_duration_minutes,
    ROUND(AVG(avg_speed_mph), 2) AS avg_speed_mph,
    
    ROUND(AVG(tip_percentage), 2) AS avg_tip_percentage,
    
    MIN(pickup_date) AS premiere_date,
    MAX(pickup_date) AS derniere_date
    
FROM STAGING.clean_trips;

-- =====================================================
-- KPI 2 : Nombre total de trajets par mois
-- =====================================================

SELECT '📅 KPI 2 : Nombre total de trajets par mois' AS kpi;

SELECT
    pickup_year,
    pickup_month,
    TO_CHAR(DATE_FROM_PARTS(pickup_year, pickup_month, 1), 'YYYY-MM') AS year_month,
    TO_CHAR(DATE_FROM_PARTS(pickup_year, pickup_month, 1), 'Mon YYYY') AS month_name,
    
    COUNT(*) AS total_trips,
    ROUND(COUNT(*) / 1000000.0, 2) AS trips_millions,
    
    ROUND(SUM(total_amount), 2) AS total_revenue,
    ROUND(AVG(total_amount), 2) AS avg_fare,
    
    ROUND(AVG(trip_distance), 2) AS avg_distance,
    ROUND(AVG(trip_duration_minutes), 2) AS avg_duration
    
FROM STAGING.clean_trips
GROUP BY pickup_year, pickup_month
ORDER BY pickup_year DESC, pickup_month DESC;

-- =====================================================
-- KPI 3 : Revenu moyen par trajet
-- =====================================================

SELECT '💰 KPI 3 : Revenu moyen par trajet (par catégorie)' AS kpi;

SELECT
    distance_category,
    COUNT(*) AS nb_trips,
    ROUND(AVG(total_amount), 2) AS avg_revenue,
    ROUND(MIN(total_amount), 2) AS min_revenue,
    ROUND(MAX(total_amount), 2) AS max_revenue,
    ROUND(PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY total_amount), 2) AS median_revenue,
    ROUND(AVG(tip_percentage), 2) AS avg_tip_pct
    
FROM STAGING.clean_trips
GROUP BY distance_category
ORDER BY 
    CASE distance_category
        WHEN 'Court (≤1 mile)' THEN 1
        WHEN 'Moyen (1-5 miles)' THEN 2
        WHEN 'Long (5-10 miles)' THEN 3
        WHEN 'Très Long (>10 miles)' THEN 4
    END;

-- =====================================================
-- KPI 4 : Distance moyenne parcourue
-- =====================================================

SELECT '📏 KPI 4 : Distance moyenne parcourue' AS kpi;

SELECT
    day_type,
    time_period,
    COUNT(*) AS nb_trips,
    ROUND(AVG(trip_distance), 2) AS avg_distance_miles,
    ROUND(AVG(trip_duration_minutes), 2) AS avg_duration_min,
    ROUND(AVG(avg_speed_mph), 2) AS avg_speed_mph
    
FROM STAGING.clean_trips
GROUP BY day_type, time_period
ORDER BY day_type, 
    CASE time_period
        WHEN 'Nuit' THEN 1
        WHEN 'Rush Matinal' THEN 2
        WHEN 'Journée' THEN 3
        WHEN 'Rush Soir' THEN 4
        WHEN 'Soirée' THEN 5
    END;

-- =====================================================
-- KPI 5 : Top 10 des zones les plus populaires
-- =====================================================

SELECT '📍 KPI 5 : Top 10 des zones les plus populaires (pickup)' AS kpi;

SELECT
    pickup_location_id,
    total_pickups,
    ROUND(total_pickups::FLOAT / SUM(total_pickups) OVER () * 100, 2) AS pct_of_total,
    avg_pickups_per_day,
    avg_fare,
    avg_tip_percentage,
    busiest_period,
    most_common_destination
    
FROM FINAL.zone_analysis
ORDER BY total_pickups DESC
LIMIT 10;

-- =====================================================
-- KPI 6 : Analyse des heures de pointe
-- =====================================================

SELECT '⏰ KPI 6 : Analyse des heures de pointe' AS kpi;

-- Pattern horaire pour les jours de semaine
SELECT
    pickup_hour,
    time_period,
    total_trips,
    avg_fare,
    avg_speed,
    avg_tip_percentage
    
FROM FINAL.hourly_patterns
WHERE day_type = 'Semaine'
ORDER BY total_trips DESC
LIMIT 10;

-- =====================================================
-- KPI 7 : Comparaison Semaine vs Weekend
-- =====================================================

SELECT '📊 KPI 7 : Comparaison Semaine vs Weekend' AS kpi;

SELECT
    day_type,
    COUNT(*) AS total_trips,
    ROUND(AVG(trip_distance), 2) AS avg_distance,
    ROUND(AVG(trip_duration_minutes), 2) AS avg_duration,
    ROUND(AVG(total_amount), 2) AS avg_fare,
    ROUND(AVG(tip_percentage), 2) AS avg_tip_pct,
    ROUND(AVG(avg_speed_mph), 2) AS avg_speed,
    ROUND(SUM(total_amount), 2) AS total_revenue
    
FROM STAGING.clean_trips
GROUP BY day_type
ORDER BY day_type;

-- =====================================================
-- KPI 8 : Analyse des pourboires
-- =====================================================

SELECT '💵 KPI 8 : Analyse des pourboires par type de paiement' AS kpi;

SELECT
    payment_type,
    CASE payment_type
        WHEN 1 THEN 'Carte de crédit'
        WHEN 2 THEN 'Cash'
        WHEN 3 THEN 'No charge'
        WHEN 4 THEN 'Dispute'
        WHEN 5 THEN 'Inconnu'
        ELSE 'Autre'
    END AS payment_method,
    
    COUNT(*) AS nb_trips,
    ROUND(AVG(tip_amount), 2) AS avg_tip_amount,
    ROUND(AVG(tip_percentage), 2) AS avg_tip_percentage,
    ROUND(SUM(tip_amount), 2) AS total_tips,
    
    -- Pourcentage de trajets avec pourboire
    ROUND(SUM(CASE WHEN tip_amount > 0 THEN 1 ELSE 0 END)::FLOAT / COUNT(*) * 100, 2) AS pct_with_tip
    
FROM STAGING.clean_trips
GROUP BY payment_type
ORDER BY nb_trips DESC;

-- =====================================================
-- KPI 9 : Évolution temporelle (tendances)
-- =====================================================

SELECT '📈 KPI 9 : Évolution mensuelle des tendances' AS kpi;

WITH monthly_stats AS (
    SELECT
        pickup_year,
        pickup_month,
        COUNT(*) AS trips,
        ROUND(AVG(total_amount), 2) AS avg_fare,
        ROUND(AVG(trip_distance), 2) AS avg_distance
    FROM STAGING.clean_trips
    GROUP BY pickup_year, pickup_month
)
SELECT
    pickup_year,
    pickup_month,
    TO_CHAR(DATE_FROM_PARTS(pickup_year, pickup_month, 1), 'YYYY-MM') AS year_month,
    trips,
    avg_fare,
    avg_distance,
    
    -- Calcul de la variation par rapport au mois précédent
    LAG(trips) OVER (ORDER BY pickup_year, pickup_month) AS prev_month_trips,
    ROUND((trips - LAG(trips) OVER (ORDER BY pickup_year, pickup_month))::FLOAT / 
          LAG(trips) OVER (ORDER BY pickup_year, pickup_month) * 100, 2) AS pct_change_trips
    
FROM monthly_stats
ORDER BY pickup_year DESC, pickup_month DESC;

-- =====================================================
-- KPI 10 : Performance des zones (rentabilité)
-- =====================================================

SELECT '💼 KPI 10 : Top 10 zones les plus rentables' AS kpi;

SELECT
    pickup_location_id,
    total_pickups,
    total_revenue,
    avg_fare,
    ROUND(total_revenue / total_pickups, 2) AS revenue_per_trip,
    avg_tip_percentage,
    busiest_period,
    ROUND(total_pickups::FLOAT / active_days, 2) AS trips_per_active_day
    
FROM FINAL.zone_analysis
ORDER BY total_revenue DESC
LIMIT 10;

-- =====================================================
-- RÉSUMÉ FINAL
-- =====================================================

SELECT '✅ Analyse KPIs terminée!' AS STATUS;

