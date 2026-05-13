import pandas as pd
from sqlalchemy import create_engine
from dotenv import load_dotenv
import os

# Carga las variables definidas en el archivo .env
load_dotenv()

# Credenciales desde variables de entorno
DB_HOST     = os.getenv('DBT_HOST')
DB_PORT     = os.getenv('DBT_PORT')
DB_USER     = os.getenv('DBT_USER')
DB_PASSWORD = os.getenv('DBT_PASSWORD')
DB_NAME     = os.getenv('DBT_DBNAME')

# Conexión usando las variables de entorno
engine = create_engine(f'postgresql://{DB_USER}:{DB_PASSWORD}@{DB_HOST}:{DB_PORT}/{DB_NAME}')

# Carpeta donde están los CSV
folder_path = r'C:\Users\UsuariO\Desktop\Analitica de Datos\Modulo 6\Ejercicio ELT SQL\data'

# Archivos CSV y sus tablas destino en el schema RAW
files_to_load = {
    'olist_orders_dataset.csv': 'orders',
    'olist_order_items_dataset.csv': 'order_items',
    'olist_customers_dataset.csv': 'customers',
    'olist_products_dataset.csv': 'products'
}

def load_raw_data(folder_path):
    for file, table in files_to_load.items():
        file_path = os.path.join(folder_path, file)

        if not os.path.exists(file_path):
            print(f"⚠️  Archivo no encontrado: {file_path}")
            continue

        print(f"Cargando {file} en raw.{table}...")

        # Se lee todo como texto para respetar la regla de capa RAW
        df = pd.read_csv(file_path, dtype=str)

        # Columna de auditoría
        df['cargado_en'] = pd.Timestamp.now()

        df.to_sql(table, engine, schema='raw', if_exists='replace', index=False)
        print(f"✅ {table} cargada exitosamente ({len(df)} registros).")

if __name__ == "__main__":
    load_raw_data(folder_path)