#!/usr/bin/env bash
# Rebuilds the whole project from the raw CSV, in order.
# Usage (from the project root):  bash run_all.sh
set -euo pipefail
cd "$(dirname "$0")"

echo "Step 1/7  Load raw CSV into SQLite"
python src/load_to_sqlite.py

echo "Step 2/7  Run SQL analysis queries"
python src/run_sql_analysis.py > /dev/null

step=3
for nb in 01_data_loading_and_sql 02_exploratory_data_analysis 03_feature_engineering 04_modeling 05_dashboard_export; do
  echo "Step ${step}/7  Run notebook ${nb}"
  step=$((step + 1))
  jupyter nbconvert --to notebook --execute --inplace "notebooks/${nb}.ipynb" --ExecutePreprocessor.timeout=1200
done

echo "Done. Figures: reports/figures/   Dashboard data: powerbi/   Metrics: reports/model_metrics.json"
