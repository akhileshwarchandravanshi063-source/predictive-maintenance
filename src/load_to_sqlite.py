"""
Step 1 - Load the raw AI4I 2020 CSV into a SQLite database.

Run from the project root:
    python src/load_to_sqlite.py

Creates data/processed/maintenance.db with one table: machine_readings.
"""
from pathlib import Path
import sqlite3

import pandas as pd

ROOT = Path(__file__).resolve().parents[1]
RAW_CSV = ROOT / "data" / "raw" / "ai4i2020.csv"
DB_PATH = ROOT / "data" / "processed" / "maintenance.db"
SCHEMA_SQL = ROOT / "sql" / "01_create_table.sql"

# Raw column name -> clean snake_case name used in SQL
COLUMN_MAP = {
    "UDI": "udi",
    "Product ID": "product_id",
    "Type": "product_type",
    "Air temperature [K]": "air_temp_k",
    "Process temperature [K]": "process_temp_k",
    "Rotational speed [rpm]": "rotational_speed_rpm",
    "Torque [Nm]": "torque_nm",
    "Tool wear [min]": "tool_wear_min",
    "Machine failure": "machine_failure",
    "TWF": "twf",
    "HDF": "hdf",
    "PWF": "pwf",
    "OSF": "osf",
    "RNF": "rnf",
}


def load_raw() -> pd.DataFrame:
    """Read the raw CSV (it starts with a UTF-8 BOM) and rename columns."""
    df = pd.read_csv(RAW_CSV, encoding="utf-8-sig")
    missing = set(COLUMN_MAP) - set(df.columns)
    if missing:
        raise ValueError(f"Raw CSV is missing columns: {missing}")
    return df.rename(columns=COLUMN_MAP)[list(COLUMN_MAP.values())]


def main() -> None:
    df = load_raw()
    DB_PATH.parent.mkdir(parents=True, exist_ok=True)

    with sqlite3.connect(DB_PATH) as conn:
        conn.executescript(SCHEMA_SQL.read_text())
        df.to_sql("machine_readings", conn, if_exists="append", index=False)
        n = conn.execute("SELECT COUNT(*) FROM machine_readings").fetchone()[0]

    print(f"Loaded {n:,} rows into {DB_PATH.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
