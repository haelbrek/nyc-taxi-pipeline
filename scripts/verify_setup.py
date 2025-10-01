"""
verify_setup.py
Script pour vérifier que tout est correctement configuré
"""

import os
import sys
from pathlib import Path

def check_python_version():
    """Vérifier la version de Python"""
    version = sys.version_info
    if version.major >= 3 and version.minor >= 8:
        print(f"✅ Python {version.major}.{version.minor}.{version.micro}")
        return True
    else:
        print(f"❌ Python {version.major}.{version.minor} (3.8+ requis)")
        return False

def check_dependencies():
    """Vérifier les dépendances installées"""
    required_packages = [
        'snowflake.connector',
        'pandas',
        'requests',
        'tqdm',
        'dotenv'
    ]
    
    missing = []
    for package in required_packages:
        try:
            __import__(package.replace('.', '_') if '.' in package else package)
            print(f"✅ {package}")
        except ImportError:
            print(f"❌ {package} (manquant)")
            missing.append(package)
    
    return len(missing) == 0

def check_env_file():
    """Vérifier le fichier .env"""
    env_path = Path('.env')
    
    if not env_path.exists():
        print("❌ Fichier .env non trouvé")
        print("💡 Copiez .env.example vers .env et configurez vos credentials")
        return False
    
    # Vérifier le contenu
    with open(env_path, 'r') as f:
        content = f.read()
    
    required_vars = ['SNOWFLAKE_USER', 'SNOWFLAKE_PASSWORD', 'SNOWFLAKE_ACCOUNT']
    missing_vars = []
    
    for var in required_vars:
        if var not in content or f'{var}=votre_' in content:
            missing_vars.append(var)
    
    if missing_vars:
        print(f"⚠️  Fichier .env trouvé mais variables non configurées: {', '.join(missing_vars)}")
        return False
    else:
        print("✅ Fichier .env configuré")
        return True

def check_directory_structure():
    """Vérifier la structure des répertoires"""
    required_dirs = ['sql', 'scripts']
    optional_dirs = ['data']
    
    all_good = True
    
    for dir_name in required_dirs:
        dir_path = Path(dir_name)
        if dir_path.exists():
            print(f"✅ Dossier {dir_name}/ existe")
        else:
            print(f"❌ Dossier {dir_name}/ manquant")
            all_good = False
    
    for dir_name in optional_dirs:
        dir_path = Path(dir_name)
        if not dir_path.exists():
            print(f"💡 Dossier {dir_name}/ sera créé automatiquement")
    
    return all_good

def check_sql_files():
    """Vérifier la présence des fichiers SQL"""
    required_files = [
        'sql/01_setup_snowflake.sql',
        'sql/02_create_raw_table.sql',
        'sql/03_load_data_from_stage.sql',
        'sql/04_create_staging_tables.sql',
        'sql/05_create_final_tables.sql',
        'sql/06_kpi_analysis.sql'
    ]
    
    all_good = True
    
    for file_path in required_files:
        path = Path(file_path)
        if path.exists():
            print(f"✅ {file_path}")
        else:
            print(f"❌ {file_path} (manquant)")
            all_good = False
    
    return all_good

def test_snowflake_connection():
    """Tester la connexion Snowflake (optionnel)"""
    try:
        from dotenv import load_dotenv
        import snowflake.connector
        
        load_dotenv()
        
        user = os.getenv('SNOWFLAKE_USER')
        password = os.getenv('SNOWFLAKE_PASSWORD')
        account = os.getenv('SNOWFLAKE_ACCOUNT')
        
        if not all([user, password, account]):
            print("⚠️  Credentials Snowflake non configurés (test de connexion ignoré)")
            return None
        
        print("🔌 Test de connexion à Snowflake...")
        
        conn = snowflake.connector.connect(
            user=user,
            password=password,
            account=account
        )
        
        cursor = conn.cursor()
        cursor.execute("SELECT CURRENT_VERSION()")
        version = cursor.fetchone()[0]
        
        print(f"✅ Connexion Snowflake réussie (version: {version})")
        
        conn.close()
        return True
        
    except Exception as e:
        print(f"❌ Erreur de connexion Snowflake: {e}")
        print("💡 Vérifiez vos credentials dans .env")
        return False

def main():
    """Fonction principale"""
    print("="*60)
    print("🔍 VÉRIFICATION DE LA CONFIGURATION")
    print("="*60 + "\n")
    
    checks = []
    
    # Vérifications
    print("📦 Version Python:")
    checks.append(("Python", check_python_version()))
    print()
    
    print("📚 Dépendances Python:")
    checks.append(("Dépendances", check_dependencies()))
    print()
    
    print("⚙️  Configuration:")
    checks.append(("Fichier .env", check_env_file()))
    print()
    
    print("📁 Structure des dossiers:")
    checks.append(("Dossiers", check_directory_structure()))
    print()
    
    print("📄 Fichiers SQL:")
    checks.append(("Fichiers SQL", check_sql_files()))
    print()
    
    print("🔌 Connexion Snowflake:")
    conn_result = test_snowflake_connection()
    if conn_result is not None:
        checks.append(("Snowflake", conn_result))
    print()
    
    # Résumé
    print("="*60)
    print("📊 RÉSUMÉ")
    print("="*60)
    
    total = len(checks)
    passed = sum(1 for _, result in checks if result)
    
    for name, result in checks:
        status = "✅" if result else "❌"
        print(f"{status} {name}")
    
    print()
    print(f"Score: {passed}/{total} vérifications réussies")
    
    if passed == total:
        print()
        print("🎉 Tout est prêt ! Vous pouvez démarrer le projet.")
        print()
        print("📝 Prochaines étapes:")
        print("   1. Exécutez les scripts SQL dans Snowflake (01 → 06)")
        print("   2. Lancez le chargement des données: python scripts/load_data.py")
        print("   3. Consultez GUIDE_DEMARRAGE.md pour plus de détails")
    else:
        print()
        print("⚠️  Certaines vérifications ont échoué.")
        print("💡 Corrigez les problèmes ci-dessus avant de continuer.")
        print("📖 Consultez GUIDE_DEMARRAGE.md pour de l'aide")
    
    print("="*60)

if __name__ == "__main__":
    main()

