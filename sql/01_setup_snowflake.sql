-- =====================================================
-- 01_setup_snowflake.sql
-- Configuration initiale de l'environnement Snowflake
-- =====================================================

-- Utiliser le rôle ACCOUNTADMIN pour les opérations de setup
USE ROLE ACCOUNTADMIN;

-- =====================================================
-- CRÉATION DU WAREHOUSE (Ressource de calcul)
-- =====================================================

-- Créer le warehouse pour le projet NYC Taxi
CREATE WAREHOUSE IF NOT EXISTS NYC_TAXI_WH
WITH
    WAREHOUSE_SIZE = 'MEDIUM'           -- Taille ajustable selon vos crédits
    AUTO_SUSPEND = 60                   -- Suspend automatiquement après 60 secondes d'inactivité
    AUTO_RESUME = TRUE                  -- Reprend automatiquement quand nécessaire
    INITIALLY_SUSPENDED = FALSE         -- Démarre immédiatement
    COMMENT = 'Warehouse pour le projet NYC Taxi Data Pipeline';

-- Utiliser le warehouse créé
USE WAREHOUSE NYC_TAXI_WH;

-- =====================================================
-- CRÉATION DE LA BASE DE DONNÉES
-- =====================================================

CREATE DATABASE IF NOT EXISTS NYC_TAXI_DB
    COMMENT = 'Base de données pour le pipeline NYC Taxi';

USE DATABASE NYC_TAXI_DB;

-- =====================================================
-- CRÉATION DES SCHÉMAS (Architecture Data Warehouse)
-- =====================================================

-- Schéma RAW : Données brutes non modifiées
CREATE SCHEMA IF NOT EXISTS RAW
    COMMENT = 'Schéma pour les données brutes importées (sans transformation)';

-- Schéma STAGING : Données nettoyées et transformées
CREATE SCHEMA IF NOT EXISTS STAGING
    COMMENT = 'Schéma pour les données nettoyées et enrichies';

-- Schéma FINAL : Tables analytiques finales
CREATE SCHEMA IF NOT EXISTS FINAL
    COMMENT = 'Schéma pour les tables finales d''analyse et reporting';

-- =====================================================
-- VÉRIFICATION DE LA CONFIGURATION
-- =====================================================

-- Afficher la configuration créée
SHOW WAREHOUSES LIKE 'NYC_TAXI_WH';
SHOW DATABASES LIKE 'NYC_TAXI_DB';
SHOW SCHEMAS IN DATABASE NYC_TAXI_DB;

-- Message de confirmation
SELECT 
    '✅ Configuration Snowflake terminée avec succès!' AS STATUS,
    CURRENT_WAREHOUSE() AS WAREHOUSE_ACTIF,
    CURRENT_DATABASE() AS DATABASE_ACTIVE,
    CURRENT_SCHEMA() AS SCHEMA_ACTIF;

