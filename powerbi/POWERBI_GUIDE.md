# Power BI Dashboard: Build Guide

This guide builds the **Predictive Maintenance Dashboard** from the three CSV
files in this folder. Building it takes about 45-60 minutes the first time.

`reports/figures/16_dashboard_preview.png` shows the target layout. It was drawn in Python from the same data.

> **On a Mac?** Power BI Desktop runs only on Windows. Your options:
> 1. **Power BI in the browser** ([app.powerbi.com](https://app.powerbi.com)): sign in with your college email and upload the CSVs. The steps below are the same, but the menus sit in slightly different places.
> 2. **A Windows PC:** a college computer lab, or a Windows virtual machine on your Mac.
> 3. **Tableau Public:** free on Mac. Same data, same charts; the DAX measures below become Tableau calculated fields.

---

## Step 1 - Load the data

1. Open Power BI Desktop and go to **Home > Get data > Text/CSV**.
2. Load these three files one by one. Click **Load** each time, not Transform:
   - `machine_readings_scored.csv` (10,000 rows): the main table
   - `failure_mode_summary.csv` (5 rows)
   - `model_performance.csv` (8 rows)
3. In **Table view**, check that these columns have the right data type:
   - `failure_probability`: **Decimal number**
   - `machine_failure` and `predicted_failure`: **Whole number**
   - `udi`: **Whole number**

## Step 2 - Fix sort orders

Bands must sort in a logical order, not alphabetically.

| Column | Column tools > Sort by column |
|---|---|
| `risk_band` | `risk_band_order` |
| `tool_wear_band` | `tool_wear_band_order` |
| `torque_band` | `torque_band_order` |

Then hide the three `_order` columns: right-click each one and choose **Hide in report view**.

## Step 3 - Create the DAX measures

Select the `machine_readings_scored` table, then click **New measure** for each measure below.

```DAX
Total Readings = COUNTROWS ( machine_readings_scored )

Total Failures = SUM ( machine_readings_scored[machine_failure] )

Failure Rate % = DIVIDE ( [Total Failures], [Total Readings] )

High Risk Readings =
    CALCULATE ( [Total Readings], machine_readings_scored[risk_band] = "High" )

Failures Caught =
    CALCULATE ( [Total Readings], machine_readings_scored[prediction_outcome] = "Caught failure" )

Missed Failures =
    CALCULATE ( [Total Readings], machine_readings_scored[prediction_outcome] = "Missed failure" )

False Alarms =
    CALCULATE ( [Total Readings], machine_readings_scored[prediction_outcome] = "False alarm" )

Model Recall % = DIVIDE ( [Failures Caught], [Total Failures] )

Model Precision % = DIVIDE ( [Failures Caught], [Failures Caught] + [False Alarms] )

Avg Tool Wear (min) = AVERAGE ( machine_readings_scored[tool_wear_min] )

Avg Failure Probability = AVERAGE ( machine_readings_scored[failure_probability] )

Danger Zone Failure Share % =
    DIVIDE (
        CALCULATE ( [Total Failures], machine_readings_scored[danger_zone] = "Yes" ),
        [Total Failures]
    )
```

Set the format for every measure ending in `%`: **Measure tools > Format > Percentage**, with 1 decimal place.

**Expected values with no filters applied** (use these to check your measures):

| Measure | Value |
|---|---|
| Total Readings | 10,000 |
| Total Failures | 339 |
| Failure Rate % | 3.4% |
| High Risk Readings | 300 |
| Failures Caught | 284 |
| Missed Failures | 55 |
| False Alarms | 16 |
| Model Recall % | 83.8% |
| Model Precision % | 94.7% |
| Danger Zone Failure Share % | 27.7% |

> **Why are these numbers different from the 82.4% recall on the test set?**
> The dashboard scores every reading with 5-fold out-of-fold predictions, so it
> covers all 10,000 rows. The 82.4% / 96.6% figures come from the 2,000-row test
> set. Both are honest estimates of the same model; quote the test-set numbers on your resume.

## Step 4 - Page 1: Overview

Canvas: **View > Page view > Fit to page**, 16:9.

| Position | Visual | Fields |
|---|---|---|
| Top row (4 cards) | **Card** x 4 | `Total Readings`, `Failure Rate %`, `High Risk Readings`, `Model Recall %` |
| Middle left | **Clustered bar chart** | Y-axis: `failure_mode_summary[failure_mode]`; X-axis: `failure_mode_summary[failures]`; sort by failures descending |
| Middle right | **Clustered column chart** | X-axis: `tool_wear_band`; Y-axis: `Failure Rate %` |
| Bottom left | **Clustered column chart** | X-axis: `risk_band`; Y-axis: `Failure Rate %`; tooltip: `Total Readings` |
| Bottom middle | **Clustered column chart** | X-axis: `product_quality`; Y-axis: `Failure Rate %` |
| Bottom right | **Clustered column chart** | X-axis: `danger_zone`; Y-axis: `Failure Rate %` |
| Left or top | **Slicers** | `product_quality`, `risk_band` (style: Tile) |

**Formatting tips**
- Turn on **Data labels** for every bar and column chart.
- Use one colour for normal bars, and **orange** only for the bar to highlight (the 200+ wear band, the High risk band, the Danger zone). Format pane: **Columns > Colors > fx** or set each bar's colour individually.
- Title each visual with what it shows, for example "Failure rate by tool wear (min)".

## Step 5 - Page 2: Risk Monitor

The page a maintenance team would use every day.

| Visual | Fields / settings |
|---|---|
| **Table** | `udi`, `product_id`, `product_quality`, `tool_wear_min`, `torque_nm`, `temp_diff_k`, `power_w`, `failure_probability`, `risk_band`. Sort by `failure_probability`, descending |
| Conditional formatting on the table | `failure_probability` > **Background color**, gradient white to orange |
| **Scatter chart** | X: `tool_wear_min`; Y: `torque_nm`; Legend: `risk_band`; Values: `udi` (so every point shows) |
| **Slicers** | `risk_band`, `product_quality`, `danger_zone` |
| **Cards** | `High Risk Readings`, `Avg Failure Probability` |

## Step 6 - Page 3: Model Performance

| Visual | Fields |
|---|---|
| **Table** | `model_performance[metric]`, `model_performance[value]`, `model_performance[description]` |
| **Clustered column chart** | X: `prediction_outcome`; Y: `Total Readings` (shows caught, missed and false alarms) |
| **Clustered bar chart** | Y: `failure_mode_summary[failure_mode]`; X: `failure_mode_summary[model_recall_test]`. Shows that the model catches almost every heat, power and overstrain failure, but not tool wear failures |
| **Text box** | "Tool wear failures happen at a random point after ~200 min of wear, so the recommended action is to replace tools before 200 min." |

## Step 7 - Save and share

1. **File > Save as** `predictive_maintenance_dashboard.pbix` and put it in this `powerbi/` folder.
2. Export screenshots of each page (**File > Export > Export to PDF**, or take screenshots) into `reports/figures/` and add them to the README.
3. Optional: **Publish** to the Power BI service and add the link to your GitHub README.
