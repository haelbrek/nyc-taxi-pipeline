# 🚕 NYC Taxi Data Pipeline - Projet Data Engineering

Pipeline de données professionnel pour l'analyse de 40+ millions de trajets NYC Taxi avec Snowflake.

---

## 📋 Vue d'ensemble

Ce projet implémente un pipeline ELT (Extract, Load, Transform) complet pour analyser les données des taxis jaunes de New York City.

### Architecture du Data Warehouse

```
Fichiers Parquet → RAW → STAGING → FINAL
                    ↓        ↓         ↓
              Données brutes → Nettoyage → Analyses
```

### Schémas Snowflake

- **RAW**: Tables sources (données brutes)
- **STAGING**: Tables nettoyées et enrichies
- **FINAL**: Tables analytiques pour reporting

---

## 🚀 Installation et Configuration

### Prérequis

- Python 3.8+
- Compte Snowflake (essai gratuit disponible)
- ~20 GB d'espace disque pour les données

### 1. Cloner le projet

```bash
git clone <votre-repo>
cd nyc-taxi-pipeline
```

### 2. Créer l'environnement virtuel

```bash
# Windows
python -m venv venv
venv\Scripts\activate

# Linux/Mac
python3 -m venv venv
source venv/bin/activate
```

### 3. Installer les dépendances

```bash
pip install -r requirements.txt
```

### 4. Configurer les credentials Snowflake

Créez un fichier `.env` à partir de `.env.example`:

```bash
cp .env.example .env
```

Éditez le fichier `.env` avec vos identifiants Snowflake:

```env
SNOWFLAKE_USER=votre_user
SNOWFLAKE_PASSWORD=votre_password
SNOWFLAKE_ACCOUNT=votre_account
```

---

## 📊 Guide d'exécution

### Étape 1: Configuration Snowflake

Exécutez les scripts SQL dans l'ordre:

```sql
-- 1. Créer l'infrastructure (warehouse, database, schemas)
-- Exécuter dans Snowflake Web UI ou SnowSQL
@sql/01_setup_snowflake.sql

-- 2. Créer la table RAW et les stages
@sql/02_create_raw_table.sql
```

### Étape 2: Chargement des données

**Option A: Automatique avec Python (Recommandé)**

```bash
python scripts/load_data.py
```

Ce script va:
- ✅ Télécharger tous les fichiers Parquet de 2024-2025
- ✅ Les uploader vers Snowflake
- ✅ Charger les données dans la table RAW
- ✅ Vérifier l'intégrité des données

**Option B: Manuel via Snowflake**

Si vous préférez charger manuellement:

1. Téléchargez les fichiers depuis: https://www.nyc.gov/site/tlc/about/tlc-trip-record-data.page
2. Uploadez-les dans Snowflake
3. Exécutez:

```sql
@sql/03_load_data_from_stage.sql
```

### Étape 3: Transformation et nettoyage

```sql
-- 3. Créer la table STAGING avec nettoyage et enrichissements
@sql/04_create_staging_tables.sql

-- 4. Créer les tables d'analyse FINAL
@sql/05_create_final_tables.sql
```

### Étape 4: Analyses et KPIs

```sql
-- 5. Exécuter les requêtes d'analyse
@sql/06_kpi_analysis.sql
```

---

## 📈 Tables créées

### RAW Schema

| Table | Description | Lignes |
|-------|-------------|--------|
| `yellow_taxi_trips` | Données brutes non modifiées | ~40M |

### STAGING Schema

| Table | Description | Lignes |
|-------|-------------|--------|
| `clean_trips` | Données nettoyées + enrichissements | ~38M |

**Enrichissements ajoutés:**
- ⏱️ Durée du trajet (minutes)
- 📅 Dimensions temporelles (heure, jour, mois)
- 🚗 Vitesse moyenne (mph)
- 💵 Pourcentage de pourboire
- 📏 Catégorie de distance
- 🕐 Période de la journée

### FINAL Schema

| Table | Description | Granularité |
|-------|-------------|-------------|
| `daily_summary` | Résumé quotidien | Par jour |
| `zone_analysis` | Analyse par zone | Par zone de pickup |
| `hourly_patterns` | Patterns horaires | Par heure x type de jour |

---

## 📊 KPIs Principaux

Le script `06_kpi_analysis.sql` calcule:

1. **Vue d'ensemble**: Nombre total de trajets, revenus, moyennes
2. **Analyse mensuelle**: Évolution dans le temps
3. **Revenus moyens**: Par catégorie de distance
4. **Distance parcourue**: Par période et type de jour
5. **Top 10 zones**: Les plus populaires
6. **Heures de pointe**: Analyse de la demande
7. **Semaine vs Weekend**: Comparaison des patterns
8. **Analyse des pourboires**: Par type de paiement
9. **Tendances temporelles**: Évolution mois par mois
10. **Zones rentables**: Top 10 par revenus

---

## 📁 Structure du projet

```
nyc-taxi-pipeline/
│
├── sql/                              # Scripts SQL
│   ├── 01_setup_snowflake.sql       # Configuration initiale
│   ├── 02_create_raw_table.sql      # Table RAW
│   ├── 03_load_data_from_stage.sql  # Chargement des données
│   ├── 04_create_staging_tables.sql # Table STAGING + nettoyage
│   ├── 05_create_final_tables.sql   # Tables FINAL (analytics)
│   └── 06_kpi_analysis.sql          # Requêtes d'analyse
│
├── scripts/                          # Scripts Python
│   └── load_data.py                 # Téléchargement et chargement
│
├── data/                             # Données téléchargées (ignoré par git)
│
├── .env.example                      # Template pour credentials
├── .gitignore                        # Fichiers à ignorer
├── requirements.txt                  # Dépendances Python
└── README.md                         # Ce fichier
```

---

## 🔍 Qualité des données

### Problèmes identifiés et résolus

| Problème | Prévalence | Solution |
|----------|-----------|----------|
| Valeurs manquantes | 15.54% | Filtrage ou valeurs par défaut |
| Montants négatifs | 4.15% | Exclusion |
| Distance zéro | 2.62% | Exclusion |
| Valeurs extrêmes | <1% | Filtrage (>100 miles) |
| Dates incohérentes | <1% | Exclusion (dropoff < pickup) |

### Règles de nettoyage appliquées

✅ `fare_amount >= 0` et `total_amount >= 0`  
✅ `tpep_dropoff_datetime > tpep_pickup_datetime`  
✅ `trip_distance BETWEEN 0.1 AND 100` miles  
✅ `pulocationid IS NOT NULL` et `dolocationid IS NOT NULL`  
✅ Durée de trajet entre 1 et 180 minutes  
✅ Vitesse moyenne <= 80 mph  

**Résultat**: ~95% des données conservées après nettoyage

---

## 🎯 KPIs attendus (résultats approximatifs)

- **Trajets totaux**: ~40 millions
- **Revenu moyen**: ~$20-25 par trajet
- **Distance moyenne**: ~3-4 miles
- **Durée moyenne**: ~15-20 minutes
- **Pourboire moyen**: ~15-20% (paiements par carte)
- **Zones les plus populaires**: Zones proches de Times Square, Penn Station, JFK

---

## 🌟 Options avancées (Extensions possibles)

### Option A: Orchestration avec Airflow

- Automatisation du pipeline
- Chargement mensuel automatique
- Monitoring et alertes

### Option B: Transformation avec DBT Core

- Modularité des transformations
- Tests de qualité automatiques
- Documentation auto-générée
- Lignage des données

### Option C: Dashboard interactif

**Outils suggérés:**
- Streamlit (Python)
- Tableau
- Power BI
- Metabase

**Visualisations suggérées:**
- Heatmap des zones populaires
- Évolution temporelle des trajets
- Distribution des revenus
- Patterns horaires

---

## 🛠️ Troubleshooting

### Erreur: "Connection refused"

✅ Vérifiez vos credentials dans `.env`  
✅ Vérifiez que votre compte Snowflake est actif  
✅ Vérifiez le format de SNOWFLAKE_ACCOUNT (ex: abc12345.us-east-1)

### Erreur: "Table or view does not exist"

✅ Assurez-vous d'avoir exécuté les scripts dans l'ordre  
✅ Vérifiez que vous êtes dans le bon schéma

### Erreur de chargement des fichiers

✅ Vérifiez votre connexion internet  
✅ Certains mois récents peuvent ne pas être disponibles  
✅ Utilisez `ON_ERROR = 'CONTINUE'` dans le COPY INTO

### Performance lente

✅ Augmentez la taille du warehouse (MEDIUM → LARGE)  
✅ Utilisez des filtres dans vos requêtes  
✅ Créez des tables matérialisées pour les requêtes fréquentes

---

## 📚 Ressources utiles

### Documentation officielle

- [Snowflake Documentation](https://docs.snowflake.com)
- [NYC TLC Data Dictionary](https://www.nyc.gov/assets/tlc/downloads/pdf/data_dictionary_trip_records_yellow.pdf)
- [NYC Taxi Data Source](https://www.nyc.gov/site/tlc/about/tlc-trip-record-data.page)

### Tutoriels recommandés

- [DBT + Snowflake Tutorial](https://www.youtube.com/watch?v=l-CpmeTFqoI)
- [Airflow + NYC Taxi](https://www.youtube.com/watch?v=OLXkGB7krGo)
- [Modern ELT Architecture](https://mayursurani.medium.com/modern-elt-with-dbt-snowflake-and-aws-building-modular-testable-and-governed-data-pipeline-cda2616ad96a)

---

## 🎓 Compétences développées

✅ Architecture de Data Warehouse (RAW/STAGING/FINAL)  
✅ Ingestion de données depuis sources externes  
✅ Nettoyage et transformation de données massives  
✅ SQL avancé (CTEs, Window Functions, Aggregations)  
✅ Python pour Data Engineering  
✅ Snowflake (Warehouses, Stages, COPY INTO)  
✅ Documentation technique  
✅ Bonnes pratiques de versioning (Git)

---

## 👥 Auteur

**Votre Nom**  
Formation Simplon - Data Engineering  
Date: Octobre 2025

---

## 📝 Licence

Ce projet est à usage éducatif dans le cadre de la formation Simplon.

---

## 🙏 Remerciements

- NYC Taxi & Limousine Commission pour les données ouvertes
- Formation Simplon pour le projet pédagogique
- Communauté Snowflake pour la documentation

---

**Bon courage avec le projet ! 🚀**

Pour toute question, n'hésitez pas à consulter la documentation ou à demander de l'aide.

