-- =====================================================
-- 02_create_raw_table.sql
-- Création de la table RAW pour les données NYC Taxi
-- =====================================================

USE WAREHOUSE NYC_TAXI_WH;
USE DATABASE NYC_TAXI_DB;
USE SCHEMA RAW;

-- =====================================================
-- TABLE RAW : yellow_taxi_trips
-- =====================================================

-- Supprimer la table si elle existe (pour réinitialisation)
-- ATTENTION : Décommenter seulement si vous voulez réinitialiser
-- DROP TABLE IF EXISTS RAW.yellow_taxi_trips;

-- Créer la table pour stocker toutes les données brutes
CREATE TABLE IF NOT EXISTS RAW.yellow_taxi_trips (
    -- Identifiants
    vendorid                INT,
    
    -- Informations temporelles
    tpep_pickup_datetime    TIMESTAMP_NTZ,
    tpep_dropoff_datetime   TIMESTAMP_NTZ,
    
    -- Informations passagers
    passenger_count         FLOAT,
    
    -- Informations de distance et géographie
    trip_distance           FLOAT,
    pulocationid            INT,
    dolocationid            INT,
    
    -- Informations tarifaires
    ratecodeid              FLOAT,
    store_and_fwd_flag      VARCHAR(1),
    
    -- Montants financiers
    fare_amount             FLOAT,
    extra                   FLOAT,
    mta_tax                 FLOAT,
    tip_amount              FLOAT,
    tolls_amount            FLOAT,
    improvement_surcharge   FLOAT,
    total_amount            FLOAT,
    congestion_surcharge    FLOAT,
    airport_fee             FLOAT,
    
    -- Informations de paiement
    payment_type            FLOAT,
    
    -- Métadonnées de chargement
    load_timestamp          TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP(),
    source_file             VARCHAR(200)
)
COMMENT = 'Table RAW contenant toutes les données brutes des trajets NYC Taxi (Yellow Cab)';

-- =====================================================
-- CRÉATION D'UN STAGE EXTERNE (Pour chargement depuis URL)
-- =====================================================

-- Créer un stage externe pour charger directement depuis l'URL source
CREATE OR REPLACE STAGE RAW.nyc_taxi_stage
    URL = 's3://nyc-tlc/trip data/'
    FILE_FORMAT = (TYPE = 'PARQUET')
    COMMENT = 'Stage externe pour charger les fichiers Parquet NYC Taxi';

-- Alternative : Stage interne pour fichiers locaux
CREATE OR REPLACE STAGE RAW.nyc_taxi_local_stage
    FILE_FORMAT = (TYPE = 'PARQUET')
    COMMENT = 'Stage interne pour charger les fichiers Parquet depuis local';

-- =====================================================
-- VÉRIFICATION
-- =====================================================

-- Afficher la structure de la table
DESCRIBE TABLE RAW.yellow_taxi_trips;

-- Vérifier les stages créés
SHOW STAGES IN SCHEMA RAW;

SELECT '✅ Table RAW et stages créés avec succès!' AS STATUS;

