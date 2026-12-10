"""
Step 2 - Run every business query in sql/02_analysis_queries.sql.

Run from the project root (after load_to_sqlite.py):
    python src/run_sql_analysis.py

Each result is printed and saved to data/processed/sql_results/<query_name>.csv
"""
from pathlib import Path
import re
import sqlite3

import pandas as pd

ROOT = Path(__file__).resolve().parents[1]
DB_PATH = ROOT / "data" / "processed" / "maintenance.db"
QUERIES_SQL = ROOT / "sql" / "02_analysis_queries.sql"
OUT_DIR = ROOT / "data" / "processed" / "sql_results"


def parse_queries(sql_text: str) -> dict[str, str]:
    """Split the file on '-- name: <query_name>' markers."""
    parts = re.split(r"^-- name:\s*(\w+)\s*$", sql_text, flags=re.MULTILINE)
    # parts = [header, name1, body1, name2, body2, ...]
    return {parts[i]: parts[i + 1].strip() for i in range(1, len(parts), 2)}


def run_all() -> dict[str, pd.DataFrame]:
    queries = parse_queries(QUERIES_SQL.read_text())
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    results = {}
    with sqlite3.connect(DB_PATH) as conn:
        for name, sql in queries.items():
            df = pd.read_sql_query(sql, conn)
            df.to_csv(OUT_DIR / f"{name}.csv", index=False)
            results[name] = df
    return results


def main() -> None:
    for name, df in run_all().items():
        print(f"\n=== {name} ===")
        print(df.to_string(index=False))


if __name__ == "__main__":
    main()
