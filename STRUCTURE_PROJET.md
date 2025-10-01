# 📁 Structure du Projet NYC Taxi Pipeline

---

## 📂 Arborescence Complète

```
nyc-taxi-pipeline/
│
├── 📄 README.md                          # Documentation principale complète
├── 📄 GUIDE_DEMARRAGE.md                 # Guide de démarrage rapide (30 min)
├── 📄 STRUCTURE_PROJET.md                # Ce fichier (vue d'ensemble)
├── 📄 requirements.txt                    # Dépendances Python
├── 📄 .gitignore                          # Fichiers à ignorer par Git
├── 📄 .env.example                        # Template pour credentials Snowflake
├── 📄 .env                                # Vos credentials (à créer, ne pas commit!)
│
├── 📁 sql/                                # Scripts SQL Snowflake
│   ├── 01_setup_snowflake.sql            # Configuration initiale (warehouse, DB, schemas)
│   ├── 02_create_raw_table.sql           # Table RAW et stages
│   ├── 03_load_data_from_stage.sql       # Chargement des données
│   ├── 04_create_staging_tables.sql      # Table STAGING + nettoyage + enrichissements
│   ├── 05_create_final_tables.sql        # Tables FINAL (analytics)
│   ├── 06_kpi_analysis.sql               # Requêtes d'analyse et KPIs
│   └── CHEAT_SHEET.sql                   # Aide-mémoire SQL Snowflake
│
├── 📁 scripts/                            # Scripts Python
│   ├── load_data.py                      # Téléchargement et upload des données
│   └── verify_setup.py                   # Vérification de la configuration
│
├── 📁 data/                               # Données téléchargées (créé automatiquement)
│   └── *.parquet                         # Fichiers Parquet NYC Taxi (ignorés par git)
│
└── 📁 venv/                               # Environnement virtuel Python (ignoré par git)
```

---

## 🗂️ Description des Fichiers

### 📚 Documentation

| Fichier | Description | Utilisation |
|---------|-------------|-------------|
| `README.md` | Documentation complète du projet | Référence principale |
| `GUIDE_DEMARRAGE.md` | Guide pas à pas pour démarrer | Pour commencer rapidement |
| `STRUCTURE_PROJET.md` | Vue d'ensemble de la structure | Comprendre l'organisation |

### ⚙️ Configuration

| Fichier | Description | Action requise |
|---------|-------------|----------------|
| `requirements.txt` | Dépendances Python | `pip install -r requirements.txt` |
| `.env.example` | Template de configuration | Copier vers `.env` et remplir |
| `.env` | Credentials Snowflake | À créer (ne pas commit!) |
| `.gitignore` | Fichiers ignorés par Git | Aucune (automatique) |

### 🗄️ Scripts SQL (À exécuter dans l'ordre)

| # | Fichier | Objectif | Temps estimé |
|---|---------|----------|--------------|
| 1 | `01_setup_snowflake.sql` | Créer warehouse, database, schemas | 1 min |
| 2 | `02_create_raw_table.sql` | Créer table RAW et stages | 1 min |
| 3 | `03_load_data_from_stage.sql` | Charger les données dans RAW | Variable |
| 4 | `04_create_staging_tables.sql` | Nettoyer et enrichir (STAGING) | 3-5 min |
| 5 | `05_create_final_tables.sql` | Créer tables analytiques (FINAL) | 2-3 min |
| 6 | `06_kpi_analysis.sql` | Analyser les données et KPIs | 2 min |
| * | `CHEAT_SHEET.sql` | Commandes utiles (référence) | N/A |

### 🐍 Scripts Python

| Fichier | Description | Commande | Optionnel? |
|---------|-------------|----------|------------|
| `load_data.py` | Télécharge et charge les données | `python scripts/load_data.py` | Non |
| `verify_setup.py` | Vérifie la configuration | `python scripts/verify_setup.py` | Oui |

---

## 🏗️ Architecture des Données

### Schéma RAW (Données brutes)

```
RAW.yellow_taxi_trips
├── Colonnes : 20+ (toutes les données originales)
├── Lignes : ~40 millions
└── Transformations : Aucune (données brutes)
```

**Objectif**: Stocker les données telles quelles, sans modification.

### Schéma STAGING (Nettoyage)

```
STAGING.clean_trips
├── Colonnes : 30+ (originales + enrichissements)
├── Lignes : ~38 millions (après nettoyage)
└── Transformations :
    ├── Filtrage des données invalides
    ├── Calcul de la durée du trajet
    ├── Extraction des dimensions temporelles
    ├── Calcul de la vitesse moyenne
    ├── Calcul du pourcentage de pourboire
    ├── Catégorisation des distances
    └── Identification des périodes de la journée
```

**Objectif**: Nettoyer, valider et enrichir les données.

### Schéma FINAL (Analyses)

```
FINAL/
├── daily_summary          # Résumé quotidien
│   ├── Granularité : Par jour
│   ├── Métriques : Volume, distance, revenus, vitesse
│   └── Lignes : ~450+ (un par jour)
│
├── zone_analysis          # Analyse par zone
│   ├── Granularité : Par zone de pickup
│   ├── Métriques : Volume, revenus, popularité
│   └── Lignes : ~200-300 (zones actives)
│
└── hourly_patterns        # Patterns horaires
    ├── Granularité : Par heure × type de jour
    ├── Métriques : Demande, revenus, vitesse
    └── Lignes : ~48 (24h × 2 types de jours)
```

**Objectif**: Tables optimisées pour l'analyse et le reporting.

---

## 🔄 Workflow Complet

### Phase 1: Setup (Une seule fois)

```
1. Installer Python et dépendances
2. Configurer .env avec credentials Snowflake
3. Exécuter 01_setup_snowflake.sql
4. Exécuter 02_create_raw_table.sql
```

### Phase 2: Chargement des Données (Une seule fois)

```
Option A (Recommandé):
└── python scripts/load_data.py

Option B (Manuel):
├── Télécharger les fichiers .parquet
├── Les uploader dans Snowflake
└── Exécuter 03_load_data_from_stage.sql
```

### Phase 3: Transformations (Une seule fois)

```
1. Exécuter 04_create_staging_tables.sql
2. Exécuter 05_create_final_tables.sql
```

### Phase 4: Analyses (Répétable)

```
└── Exécuter 06_kpi_analysis.sql
    OU
└── Créer vos propres requêtes d'analyse
```

---

## 📊 Tables Créées et leurs Relations

```
┌─────────────────────────┐
│  Fichiers Parquet       │
│  (NYC Open Data)        │
└───────────┬─────────────┘
            │
            │ load_data.py
            ▼
┌─────────────────────────┐
│  RAW.yellow_taxi_trips  │ ← Données brutes (40M lignes)
└───────────┬─────────────┘
            │
            │ 04_create_staging_tables.sql
            ▼
┌─────────────────────────┐
│  STAGING.clean_trips    │ ← Nettoyage + enrichissements (38M lignes)
└───────────┬─────────────┘
            │
            │ 05_create_final_tables.sql
            ├──────────┬──────────┐
            ▼          ▼          ▼
    ┌──────────┐ ┌─────────┐ ┌────────────┐
    │  daily_  │ │  zone_  │ │  hourly_   │
    │ summary  │ │analysis │ │ patterns   │
    └──────────┘ └─────────┘ └────────────┘
         │            │             │
         └────────────┴─────────────┘
                      │
                      ▼
            ┌──────────────────┐
            │   Dashboards     │
            │   Analyses       │
            │   Visualisations │
            └──────────────────┘
```

---

## 🎯 Livrables du Projet

### ✅ Obligatoires (Tronc Commun)

- [x] **Infrastructure Snowflake** : Warehouse, Database, 3 schemas
- [x] **Table RAW** : Données brutes (40M+ lignes, 12+ mois)
- [x] **Table STAGING** : Données nettoyées et enrichies
- [x] **3 Tables FINAL** : daily_summary, zone_analysis, hourly_patterns
- [x] **Scripts SQL** : 6 scripts documentés et fonctionnels
- [x] **Script Python** : Chargement automatisé des données
- [x] **Documentation** : README complet avec instructions
- [x] **Analyse de qualité** : Identification et résolution des problèmes

### 🌟 Optionnels (Bonus)

- [ ] **DBT Core** : Transformation modulaire avec tests
- [ ] **Orchestration** : Airflow ou GitHub Actions
- [ ] **Dashboard** : Streamlit, Tableau ou Power BI
- [ ] **Tests de qualité** : Validation automatique
- [ ] **Optimisation** : Clustering, matérialisation

---

## 📈 Métriques du Projet

### Volume de Données

| Métrique | Valeur |
|----------|--------|
| Fichiers source | 12-15 fichiers Parquet |
| Taille totale | ~8 GB compressés |
| Lignes RAW | ~40 millions |
| Lignes STAGING | ~38 millions (après nettoyage) |
| Tables FINAL | 3 tables analytiques |

### Temps d'Exécution (estimés)

| Étape | Temps |
|-------|-------|
| Setup Snowflake | 5 min |
| Téléchargement données | 60-90 min |
| Upload vers Snowflake | 30-45 min |
| Transformations STAGING | 3-5 min |
| Création tables FINAL | 2-3 min |
| **TOTAL** | **~2-3 heures** |

### Coûts Snowflake (estimés)

| Opération | Crédits | Coût ($) |
|-----------|---------|----------|
| Chargement initial | ~5-10 | $20-40 |
| Transformations | ~2-3 | $8-12 |
| Analyses | ~0.5-1 | $2-4 |
| **TOTAL** | **~8-15** | **$30-60** |

*Note: Les 400$ de crédits gratuits sont largement suffisants*

---

## 🔍 Checklist de Vérification

### Avant de Commencer

- [ ] Python 3.8+ installé
- [ ] Compte Snowflake créé (essai gratuit)
- [ ] Git installé (pour versionner)
- [ ] ~20 GB d'espace disque disponible
- [ ] Connexion internet stable

### Après Setup

- [ ] Fichier `.env` créé et configuré
- [ ] Dépendances Python installées (`requirements.txt`)
- [ ] Script `verify_setup.py` exécuté avec succès
- [ ] Warehouse `NYC_TAXI_WH` créé dans Snowflake
- [ ] Database `NYC_TAXI_DB` créée
- [ ] 3 schemas créés (RAW, STAGING, FINAL)

### Après Chargement

- [ ] Table `RAW.yellow_taxi_trips` contient 40M+ lignes
- [ ] Au moins 12 mois de données (2024)
- [ ] Pas d'erreurs dans le chargement

### Après Transformations

- [ ] Table `STAGING.clean_trips` créée (~38M lignes)
- [ ] 3 tables FINAL créées et peuplées
- [ ] KPIs calculés avec succès
- [ ] Résultats cohérents et exploitables

---

## 💡 Conseils d'Organisation

### Gestion du Temps

| Jour | Tâches | Durée |
|------|--------|-------|
| **J1** | Setup + Chargement données | 3-4h |
| **J2** | Transformations + Analyses | 2-3h |
| **J3** | Documentation + Options avancées | 2-3h |

### Bonnes Pratiques

✅ **À FAIRE:**
- Commiter régulièrement sur Git
- Tester les requêtes avec LIMIT d'abord
- Documenter les problèmes rencontrés
- Suspendre le warehouse après utilisation
- Sauvegarder les requêtes importantes

❌ **À ÉVITER:**
- Commiter le fichier `.env` (credentials)
- Laisser le warehouse actif inutilement
- Exécuter des requêtes sur 40M lignes sans filtres
- Supprimer les données sans backup
- Ignorer les erreurs de qualité

---

## 🆘 En Cas de Problème

### Ressources d'Aide

1. **Documentation du projet**
   - README.md (complet)
   - GUIDE_DEMARRAGE.md (pas à pas)
   - CHEAT_SHEET.sql (commandes utiles)

2. **Vérification automatique**
   ```bash
   python scripts/verify_setup.py
   ```

3. **Documentation officielle**
   - [Snowflake Docs](https://docs.snowflake.com)
   - [NYC Data Dictionary](https://www.nyc.gov/assets/tlc/downloads/pdf/data_dictionary_trip_records_yellow.pdf)

4. **Support**
   - Forum Snowflake Community
   - Stack Overflow (tag: snowflake)
   - Formateur Simplon

---

## 🎓 Objectifs Pédagogiques Atteints

En terminant ce projet, vous aurez:

✅ Construit un **Data Warehouse professionnel** (architecture 3 tiers)  
✅ Géré des **données massives** (40M+ lignes, 8GB)  
✅ Implémenté un **pipeline ELT complet**  
✅ Appliqué les **bonnes pratiques** de Data Engineering  
✅ Maîtrisé **Snowflake** (warehouses, stages, transformations)  
✅ Développé en **SQL avancé** (CTEs, Window Functions, Aggregations)  
✅ Codé en **Python** pour le Data Engineering  
✅ Créé une **documentation professionnelle**  
✅ Résolu des **problèmes de qualité de données**  
✅ Calculé des **KPIs business pertinents**  

---

## 🚀 Et Après ?

Une fois le projet terminé, vous pouvez:

1. **Ajouter à votre portfolio**
   - GitHub public
   - LinkedIn
   - CV

2. **Présenter le projet**
   - Démo live
   - Slides avec résultats
   - Documentation

3. **Aller plus loin**
   - Implémenter DBT
   - Créer un dashboard
   - Orchestrer avec Airflow
   - Machine Learning (prédiction)

---

**Bonne chance avec votre projet ! 🎉**

