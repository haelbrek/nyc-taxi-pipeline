# 🚀 Guide de Démarrage Rapide

Ce guide vous permet de démarrer le projet en 30 minutes.

---

## ⏱️ Checklist de Démarrage

### ✅ Phase 1: Préparation (5 min)

**1. Créer un compte Snowflake**
- Visitez: https://signup.snowflake.com
- Sélectionnez: **Trial Account** (30 jours gratuits, 400$ de crédits)
- Choisissez: **Standard Edition** (suffisant pour le projet)
- Région: Choisissez la plus proche (ex: AWS Europe West Paris)

**2. Installer Python**
```bash
# Vérifier la version (3.8+ requis)
python --version

# Si nécessaire, télécharger depuis python.org
```

**3. Cloner/télécharger le projet**
```bash
# Via Git
git clone <votre-repo>
cd nyc-taxi-pipeline

# Ou télécharger et extraire le ZIP
```

---

### ✅ Phase 2: Configuration (10 min)

**1. Créer l'environnement virtuel**
```bash
# Windows
python -m venv venv
venv\Scripts\activate

# Linux/Mac
python3 -m venv venv
source venv/bin/activate
```

**2. Installer les dépendances**
```bash
pip install -r requirements.txt
```

**3. Configurer les credentials Snowflake**

Créez un fichier `.env` (copiez `.env.example`):
```env
SNOWFLAKE_USER=votre_user
SNOWFLAKE_PASSWORD=votre_password
SNOWFLAKE_ACCOUNT=abc12345.us-east-1
```

> 💡 **Trouver votre SNOWFLAKE_ACCOUNT:**
> - Connectez-vous à Snowflake Web UI
> - L'URL ressemble à: `https://abc12345.us-east-1.snowflakecomputing.com`
> - Votre account = `abc12345.us-east-1`

---

### ✅ Phase 3: Snowflake Setup (5 min)

**1. Se connecter à Snowflake Web UI**
- Ouvrez: https://app.snowflake.com
- Connectez-vous avec vos identifiants

**2. Exécuter le setup initial**

Dans l'éditeur SQL de Snowflake:

```sql
-- Copier/coller TOUT le contenu de sql/01_setup_snowflake.sql
-- Cliquer sur "Run All"
```

✅ Vérification: Vous devriez voir:
- Warehouse: `NYC_TAXI_WH`
- Database: `NYC_TAXI_DB`
- Schemas: `RAW`, `STAGING`, `FINAL`

**3. Créer la table RAW**

```sql
-- Copier/coller TOUT le contenu de sql/02_create_raw_table.sql
-- Cliquer sur "Run All"
```

---

### ✅ Phase 4: Chargement des Données (60-90 min)

**Option A: Automatique (Recommandé)**

```bash
python scripts/load_data.py
```

Ce script va:
- 📥 Télécharger les fichiers Parquet (~8 GB)
- 📤 Les uploader vers Snowflake
- 📊 Charger dans la table RAW
- ✅ Vérifier l'intégrité

> ⏱️ **Temps estimé:** 60-90 minutes (selon votre connexion)

**Option B: Manuel (Si Python ne fonctionne pas)**

1. Téléchargez manuellement les fichiers depuis:
   https://www.nyc.gov/site/tlc/about/tlc-trip-record-data.page

2. Dans Snowflake Web UI:
   - Allez dans `Databases > NYC_TAXI_DB > RAW`
   - Cliquez sur `nyc_taxi_local_stage`
   - Uploadez les fichiers .parquet

3. Exécutez dans Snowflake:
```sql
-- Copier/coller sql/03_load_data_from_stage.sql
```

---

### ✅ Phase 5: Transformations (5 min)

**1. Créer les tables STAGING**

Dans Snowflake Web UI:
```sql
-- Copier/coller TOUT le contenu de sql/04_create_staging_tables.sql
-- Cliquer sur "Run All"
```

⏱️ **Temps d'exécution:** 3-5 minutes

**2. Créer les tables FINAL**

```sql
-- Copier/coller TOUT le contenu de sql/05_create_final_tables.sql
-- Cliquer sur "Run All"
```

⏱️ **Temps d'exécution:** 2-3 minutes

---

### ✅ Phase 6: Analyses (5 min)

**Exécuter les requêtes d'analyse**

```sql
-- Copier/coller TOUT le contenu de sql/06_kpi_analysis.sql
-- Cliquer sur "Run All"
```

📊 Vous obtiendrez les KPIs suivants:
- Vue d'ensemble (trajets, revenus, moyennes)
- Analyse mensuelle
- Top 10 zones
- Heures de pointe
- Comparaison semaine/weekend
- Analyse des pourboires
- Et plus encore...

---

## 🎯 Vérification Finale

### ✅ Checklist de Succès

Vérifiez que vous avez:

**Infrastructure Snowflake**
- [ ] Warehouse `NYC_TAXI_WH` créé
- [ ] Database `NYC_TAXI_DB` créée
- [ ] 3 schémas: RAW, STAGING, FINAL

**Données chargées**
- [ ] Table `RAW.yellow_taxi_trips` avec ~40M lignes
- [ ] Au minimum 12 mois de données (2024)
- [ ] Table `STAGING.clean_trips` avec ~38M lignes

**Tables analytiques**
- [ ] `FINAL.daily_summary` créée
- [ ] `FINAL.zone_analysis` créée
- [ ] `FINAL.hourly_patterns` créée

**Analyses fonctionnelles**
- [ ] Vous pouvez exécuter les KPIs
- [ ] Les résultats sont cohérents

---

## 📊 Requêtes Rapides pour Tester

### Compter les trajets par mois
```sql
SELECT 
    TO_CHAR(pickup_date, 'YYYY-MM') AS month,
    total_trips,
    total_revenue
FROM FINAL.daily_summary
GROUP BY month, total_trips, total_revenue
ORDER BY month DESC;
```

### Top 5 zones les plus populaires
```sql
SELECT 
    pickup_location_id,
    total_pickups,
    avg_fare
FROM FINAL.zone_analysis
ORDER BY total_pickups DESC
LIMIT 5;
```

### Heures de pointe en semaine
```sql
SELECT 
    pickup_hour,
    time_period,
    total_trips
FROM FINAL.hourly_patterns
WHERE day_type = 'Semaine'
ORDER BY total_trips DESC
LIMIT 10;
```

---

## 🆘 Problèmes Courants

### ❌ Erreur: "Cannot connect to Snowflake"

**Solutions:**
1. Vérifiez vos credentials dans `.env`
2. Vérifiez le format de SNOWFLAKE_ACCOUNT
3. Testez la connexion dans Snowflake Web UI

### ❌ Erreur: "Table does not exist"

**Solution:**
- Exécutez les scripts dans l'ordre (01 → 02 → 03 → 04 → 05)

### ❌ Le téléchargement Python échoue

**Solution:**
- Utilisez l'Option B (chargement manuel)
- Ou téléchargez seulement quelques mois pour tester

### ❌ Snowflake est lent

**Solutions:**
1. Vérifiez que le warehouse est actif
2. Augmentez la taille: `ALTER WAREHOUSE NYC_TAXI_WH SET WAREHOUSE_SIZE = 'LARGE';`
3. Attendez que le warehouse démarre (première requête)

### ❌ Crédits Snowflake épuisés

**Solutions:**
1. Utilisez un warehouse plus petit (XSMALL ou SMALL)
2. Suspendez le warehouse après utilisation
3. Traitez seulement quelques mois de données

---

## 📈 Prochaines Étapes

Une fois le tronc commun terminé, vous pouvez:

### 🌟 Option 1: Créer un Dashboard
- Utiliser Streamlit pour créer une interface interactive
- Connecter Tableau/Power BI à Snowflake
- Visualiser les KPIs en temps réel

### 🌟 Option 2: Implémenter DBT
- Modulariser les transformations
- Ajouter des tests de qualité
- Générer la documentation automatiquement

### 🌟 Option 3: Orchestration
- Automatiser le pipeline avec Airflow
- Ou utiliser GitHub Actions (gratuit)
- Programmer les chargements mensuels

### 🌟 Option 4: Analyses Avancées
- Machine Learning (prédiction de la demande)
- Clustering des zones
- Détection d'anomalies

---

## 📝 Documentation à Préparer

Pour la remise du projet, préparez:

1. **README.md** ✅ (déjà créé)
2. **Captures d'écran** des résultats Snowflake
3. **Rapport d'analyse** avec les KPIs principaux
4. **Diagramme d'architecture** (RAW → STAGING → FINAL)
5. **Code commenté** (SQL + Python)

---

## 🎓 Critères d'Évaluation

### Tronc Commun (70%)
- ✅ Chargement complet des données 2024-2025
- ✅ Architecture RAW/STAGING/FINAL
- ✅ Nettoyage efficace des données
- ✅ Documentation claire
- ✅ Code fonctionnel

### Options Avancées (30%)
- 🌟 Orchestration automatisée
- 🌟 Transformations DBT
- 🌟 Dashboard de visualisation
- 🌟 Tests de qualité
- 🌟 Optimisation des performances

---

## 💡 Conseils pour la Présentation

1. **Montrez l'architecture** (schéma RAW → STAGING → FINAL)
2. **Démontrez les KPIs** (requêtes en direct ou screenshots)
3. **Expliquez le nettoyage** (problèmes identifiés et résolus)
4. **Parlez des défis** (volumes, performance, qualité)
5. **Présentez les insights** (Top zones, heures de pointe, etc.)

---

## 🎉 Félicitations !

Si vous êtes arrivé jusqu'ici, vous avez:
- ✅ Construit un data warehouse professionnel
- ✅ Traité 40+ millions de lignes de données
- ✅ Implémenté un pipeline ELT complet
- ✅ Créé des analyses business pertinentes

**Vous êtes maintenant un Data Engineer ! 🚀**

---

Bon courage pour votre projet ! 💪

