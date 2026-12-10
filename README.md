# Predictive Maintenance & Failure Analytics

**Predicting machine failures from sensor data, before they happen.**

`Python` `Pandas` `Scikit-learn` `imbalanced-learn` `SQL (SQLite)` `Matplotlib` `Power BI`

![Dashboard preview](reports/figures/16_dashboard_preview.png)

---

## Business problem

Unplanned machine breakdowns stop production lines and cost far more to fix than
planned maintenance. Using **10,000 sensor readings** from a milling machine, this project answers three questions:

1. **Which operating conditions lead to failure?** (SQL + EDA)
2. **Can we predict a failure early enough to act?** (machine learning)
3. **How should a maintenance team monitor risk day to day?** (Power BI dashboard)

## Key results

| Result | Value |
|---|---|
| Failures caught on the held-out test set (recall) | **82.4%** (56 of 68) |
| Alarms that were real failures (precision) | **96.6%** (2 false alarms in 2,000 readings) |
| ROC-AUC / PR-AUC | **0.98 / 0.89** |
| Recall gain from feature engineering (same model, 5-fold CV) | **50% → 82%** |
| Heat, power and overstrain failures caught (test set) | **54 of 55 (98%)** |

## Key findings

1. **The high-torque, high-wear "danger zone".** Readings with torque > 50 Nm and tool wear > 180 min are only **2.5% of readings** but **27.7% of all failures**. Their failure rate is **37.8%**, about **15x** the rate everywhere else.
2. **Tool wear above 200 minutes multiplies risk 7x.** The failure rate is 2-3% up to 199 min and **15.4%** after 200 min.
3. **Low-quality (L) products fail almost 2x as often** as high-quality (H) ones: 3.92% vs 2.09%.
4. **Each failure mode has a physical signature** that an engineered feature captures:
   - Every heat dissipation failure has a small temperature difference (< 8.6 K) *and* low speed (< 1,380 rpm).
   - Every power failure happens at extreme power (< 3,500 W or > 9,000 W).
   - Every overstrain failure happens above a strain (torque x wear) limit, and low-quality products hit that limit first.
5. **Tool wear failures cannot be predicted from sensors.** They happen at a random point after ~200 min of wear. **Recommendation:** replace tools on a schedule before 200 min instead of relying on the model.

## Approach

```
Raw CSV ──► SQLite ──► SQL analysis ──► EDA ──► Feature engineering ──► Model ──► Risk scores ──► Power BI
```

| Step | What was done | Where |
|---|---|---|
| 1. Data loading | Loaded the CSV into a SQLite table with a typed schema | `src/load_to_sqlite.py`, `sql/01_create_table.sql` |
| 2. SQL analysis | 9 business queries: KPIs, data quality checks, failure rate by mode, type, wear and torque band | `sql/02_analysis_queries.sql`, `notebooks/01_...` |
| 3. Data cleaning | Checked missing values and duplicates. Handled 27 rows where the failure flag and failure-mode flags disagree. Dropped failure-mode columns from model inputs to prevent target leakage | `notebooks/01_...` |
| 4. EDA | Failure rates by band, the danger-zone scatter, sensor distributions, correlations | `notebooks/02_...` |
| 5. Feature engineering | Temperature difference, mechanical power (W), strain (Nm·min), one-hot product type | `src/features.py`, `notebooks/03_...` |
| 6. Modelling | Compared Logistic Regression, Random Forest (raw vs engineered features) and Random Forest + SMOTE with stratified 5-fold CV. Tuned the alarm threshold on out-of-fold predictions using F2 (recall weighted 2x) | `notebooks/04_...` |
| 7. Evaluation | One final test on a held-out 20% set. Confusion matrix, PR curves, permutation importance, error analysis by failure mode | `notebooks/04_...` |
| 8. Dashboard | Exported scored data with risk bands (High / Medium / Low), DAX measures and a 3-page Power BI layout | `notebooks/05_...`, `powerbi/` |

### Model comparison (5-fold CV on the training set, threshold 0.5)

| Model | Recall | Precision | PR-AUC |
|---|---|---|---|
| Logistic Regression (balanced) | 0.84 | 0.16 | 0.46 |
| Random Forest (raw sensors) | 0.50 | 0.89 | 0.78 |
| **Random Forest (engineered features)** | **0.82** | **0.98** | **0.90** |
| Random Forest + SMOTE | 0.84 | 0.71 | 0.86 |

**Why not SMOTE?** On out-of-fold predictions for the 271 training failures, each
model at its best threshold gave:

| Model (threshold) | Failures caught | False alarms |
|---|---|---|
| Random Forest + SMOTE (0.5) | 228 | 95 |
| Threshold-tuned Random Forest (0.4) | 226 | 10 |

SMOTE caught just 2 more failures but raised about 9x more false alarms (F2 0.81
vs 0.86). The final model is the threshold-tuned Random Forest, without oversampling.

![Model comparison](reports/figures/11_model_comparison_cv.png)
![Danger zone](reports/figures/05_danger_zone_torque_vs_wear.png)
![Feature importance](reports/figures/15_feature_importance.png)

## Project structure

```
predictive-maintenance/
├── data/
│   ├── raw/ai4i2020.csv              # original dataset (UCI, CC BY 4.0)
│   └── processed/                    # features, risk scores, SQL results (generated)
├── sql/
│   ├── 01_create_table.sql           # table schema
│   └── 02_analysis_queries.sql       # 9 business queries
├── src/
│   ├── load_to_sqlite.py             # step 1: CSV -> SQLite
│   ├── run_sql_analysis.py           # step 2: run all queries
│   ├── features.py                   # shared feature engineering
│   └── plot_style.py                 # shared chart style
├── notebooks/
│   ├── 01_data_loading_and_sql.ipynb
│   ├── 02_exploratory_data_analysis.ipynb
│   ├── 03_feature_engineering.ipynb
│   ├── 04_modeling.ipynb
│   └── 05_dashboard_export.ipynb
├── models/failure_model.joblib       # trained Random Forest pipeline
├── powerbi/                          # dashboard data + POWERBI_GUIDE.md
├── reports/
│   ├── figures/                      # 16 charts
│   └── model_metrics.json            # all model results
├── requirements.txt
└── run_all.sh                        # rebuilds everything in order
```

## How to run

```bash
git clone https://github.com/akhileshwarchandravanshi063-source/predictive-maintenance.git
cd predictive-maintenance
python3 -m venv .venv && source .venv/bin/activate
pip install -r requirements.txt
bash run_all.sh            # or open the notebooks in order with: jupyter lab
```

## Dataset

**AI4I 2020 Predictive Maintenance Dataset**: S. Matzka, "Explainable Artificial Intelligence for Predictive Maintenance Applications," *AI4I 2020*.
[UCI Machine Learning Repository](https://archive.ics.uci.edu/dataset/601/ai4i+2020+predictive+maintenance+dataset), licensed CC BY 4.0.
The dataset is synthetic but modelled on real industrial predictive-maintenance data.

## Limitations and next steps

- **Synthetic data.** Real sensor data is noisier, so expect lower scores on real machines.
- **Single snapshots.** Each row is one reading with no time history. With real time-series data, trends (for example, rising temperature over the last hour) would give earlier warnings.
- **Next steps:**
  - Predict the failure *mode*, not just failure, so the alert tells technicians what to fix.
  - Add a cost model (cost of a missed failure vs a false alarm) to set the threshold in rupees.
