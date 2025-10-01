"""
load_data.py
Script pour télécharger et charger les données NYC Taxi dans Snowflake
"""

import os
import sys
from datetime import datetime, timedelta
from pathlib import Path
import requests
from tqdm import tqdm
import snowflake.connector
from dotenv import load_dotenv

# Charger les variables d'environnement
load_dotenv()

# Configuration
BASE_URL = "https://d37ci6vzurychx.cloudfront.net/trip-data/"
DATA_DIR = Path("data")
START_YEAR = 2024
START_MONTH = 1
END_DATE = datetime.now()

# Configuration Snowflake
SNOWFLAKE_CONFIG = {
    'user': os.getenv('SNOWFLAKE_USER'),
    'password': os.getenv('SNOWFLAKE_PASSWORD'),
    'account': os.getenv('SNOWFLAKE_ACCOUNT'),
    'warehouse': 'NYC_TAXI_WH',
    'database': 'NYC_TAXI_DB',
    'schema': 'RAW'
}


def create_data_directory():
    """Créer le répertoire de données s'il n'existe pas"""
    DATA_DIR.mkdir(exist_ok=True)
    print(f"✅ Répertoire de données créé: {DATA_DIR}")


def generate_month_list(start_year, start_month, end_date):
    """Générer la liste des mois à télécharger"""
    months = []
    current = datetime(start_year, start_month, 1)
    
    while current <= end_date:
        months.append((current.year, current.month))
        # Passer au mois suivant
        if current.month == 12:
            current = datetime(current.year + 1, 1, 1)
        else:
            current = datetime(current.year, current.month + 1, 1)
    
    return months


def download_file(year, month):
    """Télécharger un fichier Parquet pour un mois donné"""
    filename = f"yellow_tripdata_{year}-{month:02d}.parquet"
    url = f"{BASE_URL}{filename}"
    local_path = DATA_DIR / filename
    
    # Vérifier si le fichier existe déjà
    if local_path.exists():
        print(f"⏭️  Fichier déjà existant: {filename}")
        return local_path, True
    
    try:
        print(f"📥 Téléchargement: {filename}")
        response = requests.get(url, stream=True)
        response.raise_for_status()
        
        # Obtenir la taille du fichier
        total_size = int(response.headers.get('content-length', 0))
        
        # Télécharger avec barre de progression
        with open(local_path, 'wb') as file, tqdm(
            desc=filename,
            total=total_size,
            unit='B',
            unit_scale=True,
            unit_divisor=1024,
        ) as progress_bar:
            for chunk in response.iter_content(chunk_size=8192):
                size = file.write(chunk)
                progress_bar.update(size)
        
        print(f"✅ Téléchargé: {filename} ({total_size / (1024*1024):.2f} MB)")
        return local_path, True
        
    except requests.exceptions.HTTPError as e:
        if e.response.status_code == 404:
            print(f"⚠️  Fichier non disponible: {filename}")
        else:
            print(f"❌ Erreur HTTP: {e}")
        return None, False
    except Exception as e:
        print(f"❌ Erreur lors du téléchargement de {filename}: {e}")
        return None, False


def upload_to_snowflake_stage(conn, local_path):
    """Uploader un fichier vers le stage Snowflake"""
    try:
        cursor = conn.cursor()
        
        # Uploader le fichier vers le stage
        put_command = f"PUT file://{local_path.absolute()} @RAW.nyc_taxi_local_stage AUTO_COMPRESS=FALSE"
        print(f"📤 Upload vers Snowflake: {local_path.name}")
        cursor.execute(put_command)
        
        print(f"✅ Uploadé vers stage: {local_path.name}")
        cursor.close()
        return True
        
    except Exception as e:
        print(f"❌ Erreur lors de l'upload de {local_path.name}: {e}")
        return False


def load_from_stage_to_table(conn):
    """Charger les données depuis le stage vers la table RAW"""
    try:
        cursor = conn.cursor()
        
        print("📊 Chargement des données depuis le stage vers RAW.yellow_taxi_trips...")
        
        copy_command = """
        COPY INTO RAW.yellow_taxi_trips
        FROM @RAW.nyc_taxi_local_stage
        FILE_FORMAT = (TYPE = 'PARQUET')
        PATTERN = '.*yellow_tripdata_.*\.parquet'
        ON_ERROR = 'CONTINUE'
        FORCE = FALSE
        """
        
        cursor.execute(copy_command)
        
        # Obtenir les résultats du chargement
        results = cursor.fetchall()
        
        # Compter les succès
        successful_loads = sum(1 for row in results if row[1] == 'LOADED')
        
        print(f"✅ Chargement terminé: {successful_loads} fichiers chargés")
        
        cursor.close()
        return True
        
    except Exception as e:
        print(f"❌ Erreur lors du chargement: {e}")
        return False


def verify_data_load(conn):
    """Vérifier les données chargées"""
    try:
        cursor = conn.cursor()
        
        # Compter les enregistrements
        cursor.execute("SELECT COUNT(*) FROM RAW.yellow_taxi_trips")
        count = cursor.fetchone()[0]
        
        # Obtenir les dates min/max
        cursor.execute("""
            SELECT 
                MIN(tpep_pickup_datetime) AS min_date,
                MAX(tpep_pickup_datetime) AS max_date
            FROM RAW.yellow_taxi_trips
        """)
        min_date, max_date = cursor.fetchone()
        
        print("\n" + "="*60)
        print("📊 VÉRIFICATION DES DONNÉES CHARGÉES")
        print("="*60)
        print(f"Nombre total d'enregistrements: {count:,}")
        print(f"Millions de trajets: {count / 1_000_000:.2f}M")
        print(f"Date la plus ancienne: {min_date}")
        print(f"Date la plus récente: {max_date}")
        print("="*60 + "\n")
        
        cursor.close()
        return True
        
    except Exception as e:
        print(f"❌ Erreur lors de la vérification: {e}")
        return False


def main():
    """Fonction principale"""
    print("="*60)
    print("🚕 CHARGEMENT DES DONNÉES NYC TAXI")
    print("="*60 + "\n")
    
    # Créer le répertoire de données
    create_data_directory()
    
    # Générer la liste des mois
    months_to_download = generate_month_list(START_YEAR, START_MONTH, END_DATE)
    print(f"📅 Nombre de mois à traiter: {len(months_to_download)}\n")
    
    # Télécharger tous les fichiers
    downloaded_files = []
    for year, month in months_to_download:
        local_path, success = download_file(year, month)
        if success and local_path:
            downloaded_files.append(local_path)
    
    print(f"\n✅ Total de fichiers téléchargés: {len(downloaded_files)}/{len(months_to_download)}\n")
    
    if not downloaded_files:
        print("❌ Aucun fichier à uploader")
        return
    
    # Se connecter à Snowflake
    print("🔌 Connexion à Snowflake...")
    
    # Vérifier que les credentials sont configurés
    if not all([SNOWFLAKE_CONFIG['user'], SNOWFLAKE_CONFIG['password'], SNOWFLAKE_CONFIG['account']]):
        print("⚠️  Les credentials Snowflake ne sont pas configurés dans le fichier .env")
        print("📝 Créez un fichier .env avec:")
        print("   SNOWFLAKE_USER=votre_user")
        print("   SNOWFLAKE_PASSWORD=votre_password")
        print("   SNOWFLAKE_ACCOUNT=votre_account")
        
        # Proposer une utilisation manuelle
        print("\n💡 Vous pouvez aussi charger manuellement:")
        print(f"   1. Uploadez les fichiers du dossier '{DATA_DIR}' vers Snowflake")
        print("   2. Utilisez le script SQL: 03_load_data_from_stage.sql")
        return
    
    try:
        conn = snowflake.connector.connect(**SNOWFLAKE_CONFIG)
        print("✅ Connecté à Snowflake\n")
        
        # Uploader chaque fichier vers le stage
        for local_path in downloaded_files:
            upload_to_snowflake_stage(conn, local_path)
        
        print()
        
        # Charger les données depuis le stage vers la table
        load_from_stage_to_table(conn)
        
        # Vérifier les données chargées
        verify_data_load(conn)
        
        conn.close()
        print("✅ Processus terminé avec succès!")
        
    except snowflake.connector.errors.DatabaseError as e:
        print(f"❌ Erreur de connexion Snowflake: {e}")
        print("\n💡 Assurez-vous que:")
        print("   - Les credentials dans .env sont corrects")
        print("   - Le warehouse NYC_TAXI_WH existe")
        print("   - La base de données NYC_TAXI_DB existe")
        print("   - Le schéma RAW et la table yellow_taxi_trips existent")
    except Exception as e:
        print(f"❌ Erreur: {e}")


if __name__ == "__main__":
    main()

