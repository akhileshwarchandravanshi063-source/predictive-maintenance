# Build Guide: Every Step, from Scratch

This guide covers how to run the project on your Mac, what each step does and
why, how to put it on GitHub, and how to explain it in an interview.

---

## Part A - Set up your Mac (one time, ~10 min)

**A1. Check Python.** Open Terminal and run:
```bash
python3 --version        # needs 3.10 or newer
```
If it is missing or older, install it from [python.org](https://www.python.org/downloads/), or with `brew install python`.

**A2. Unzip the project and open it in Terminal.**
```bash
cd ~/Downloads/predictive-maintenance     # wherever you unzipped it
```

**A3. Create a virtual environment.** This is a private Python just for this project.
```bash
python3 -m venv .venv
source .venv/bin/activate                 # your prompt now starts with (.venv)
pip install -r requirements.txt
```
Run `source .venv/bin/activate` again each time you open a new Terminal window.

---

## Part B - Run the project, step by step (~5 min)

You can run everything with one command (`bash run_all.sh`), but to learn it,
run each step yourself.

### Step 1 - Load the data into SQL
```bash
python src/load_to_sqlite.py
```
- **What it does:** reads `data/raw/ai4i2020.csv`, renames the columns to clean snake_case names, and loads them into a SQLite database (`data/processed/maintenance.db`). The table structure comes from `sql/01_create_table.sql`.
- **Why:** in a company, sensor data lives in a database, not a CSV. Analysts query it with SQL.

### Step 2 - Answer business questions with SQL
```bash
python src/run_sql_analysis.py
```
- **What it does:** runs the 9 queries in `sql/02_analysis_queries.sql` and saves each result to `data/processed/sql_results/`.
- **Read the queries.** They use `CASE WHEN` for banding, `GROUP BY` with rates, a CTE (`WITH`), `UNION ALL` and subqueries, all common in SQL interview rounds.
- **Optional:** open `maintenance.db` in [DB Browser for SQLite](https://sqlitebrowser.org/) (free, Mac) and run the queries yourself.

### Step 3 - Open the notebooks
```bash
jupyter lab
```
Run each notebook top to bottom (**Run > Run All Cells**), in this order:

| Notebook | What you will learn |
|---|---|
| `01_data_loading_and_sql` | Data checks: missing values, duplicates, and 27 rows where the labels disagree. How the cleaning decisions were made, and why failure-mode columns would leak the answer |
| `02_exploratory_data_analysis` | Failure rate by band, the danger-zone scatter, boxplots, correlations |
| `03_feature_engineering` | Why temperature difference, power and strain each expose one failure mode |
| `04_modeling` | Train/test split, CV comparison of 4 models, threshold tuning, test evaluation, feature importance, missed-failure analysis |
| `05_dashboard_export` | Risk bands, CSVs for Power BI, the dashboard preview |

### Step 4 - Build the Power BI dashboard
Follow `powerbi/POWERBI_GUIDE.md`. Power BI Desktop is Windows-only, so the guide lists Mac options.

---

## Part C - Put it on GitHub (~10 min)

Your resume links to `github.com/akhileshwarchandravanshi063-source/predictive-maintenance`,
so use that exact repository name.

1. On github.com, click **New repository**. Name it `predictive-maintenance`, make it **Public**, and do **not** add a README (one is already included).
2. In Terminal, inside the project folder:
```bash
git init
git add .
git commit -m "Predictive maintenance: SQL analysis, EDA, feature engineering, Random Forest model, Power BI data"
git branch -M main
git remote add origin https://github.com/akhileshwarchandravanshi063-source/predictive-maintenance.git
git push -u origin main
```
3. Open the repository page and check that the README shows the dashboard preview image and the notebooks display with their charts.
4. Once you have built the Power BI dashboard, add the `.pbix` file and page screenshots, then:
```bash
git add powerbi/ reports/figures/
git commit -m "Add Power BI dashboard"
git push
```

---

## Part D - Resume bullets (real numbers from this project)

```latex
\resumeItem{Analyzed \textbf{10,000+ machine sensor records} with \textbf{SQL} and \textbf{Python}; found high torque with heavy tool wear was \textbf{2.5\% of readings} but caused \textbf{28\% of failures}.}
\resumeItem{Engineered power, temperature-difference and strain features, raising Random Forest recall from \textbf{50\% to 82\%}.}
\resumeItem{Tuned a \textbf{Random Forest} for class imbalance, catching \textbf{82\% of failures} at \textbf{97\% precision} (ROC-AUC \textbf{0.98}).}
\resumeItem{Built a \textbf{Power BI} dashboard with machine risk bands, failure-mode and model KPIs for proactive maintenance.}
```

---

## Part E - Interview questions you should be ready for

**Q: Why not use accuracy?**
Only 3.4% of readings are failures. A model that always says "no failure" scores 96.6% accuracy and catches nothing. Recall (failures caught) and precision (alarms that are real) are what matter.

**Q: What is target leakage, and where could it happen here?**
Leakage means a model input that is only known after the outcome. The TWF/HDF/PWF/OSF/RNF columns say which failure happened, so they are only known after the failure. They were removed from the model inputs.

**Q: Why did you try SMOTE, and why not use it?**
SMOTE creates synthetic failure rows to balance the classes. It raised recall slightly but produced about 9x more false alarms. Tuning the decision threshold of the plain Random Forest gave nearly the same recall with far fewer false alarms.

**Q: How did you choose the threshold without cheating?**
Thresholds were scored on out-of-fold cross-validation predictions from the training set only, picking the one with the best F2 score (recall weighted 2x). The test set was used once, at the end.

**Q: Why is SMOTE inside the pipeline?**
So synthetic rows are created only from each training fold. Oversampling before splitting would leak information about the validation rows into training.

**Q: Which failures does the model miss, and what would you do about it?**
Mostly tool wear failures. In this data they happen at a random point after ~200 minutes of wear, so sensor values cannot predict exactly when. The business fix is a rule: replace tools before 200 minutes.

**Q: Why did feature engineering help so much?**
Failures depend on combinations of sensors. For example, power = torque x speed, and a power failure happens when power is too low or too high. A tree model struggles to learn a product of two variables from raw values, so giving it the product directly made the pattern easy to find.

**Q: Why Random Forest over Logistic Regression?**
The failure regions are non-linear: corners and bands, not a straight line. Logistic Regression caught failures but 84% of its alarms were false.

**Q: What are the limitations?**
- The data is synthetic.
- Each row is a single reading with no time history.
- There is no cost data, so the threshold is set by F2 rather than by money.
