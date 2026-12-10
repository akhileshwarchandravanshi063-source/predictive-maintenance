-- =============================================================================
-- 02_analysis_queries.sql
-- Business questions answered in SQL. Each query is separated by a
-- "-- name: <query_name>" line so src/run_sql_analysis.py can run them one by
-- one and save each result to data/processed/sql_results/<query_name>.csv
-- =============================================================================

-- name: q01_overall_kpis
-- How many readings, how many failures, and what is the overall failure rate?
SELECT
    COUNT(*)                                        AS total_readings,
    SUM(machine_failure)                            AS total_failures,
    ROUND(100.0 * SUM(machine_failure) / COUNT(*), 2) AS failure_rate_pct,
    ROUND(AVG(tool_wear_min), 1)                    AS avg_tool_wear_min,
    ROUND(AVG(torque_nm), 1)                        AS avg_torque_nm
FROM machine_readings;

-- name: q02_data_quality_checks
-- Rows where the failure flag and the failure-mode flags disagree.
SELECT 'failure flagged, no mode recorded' AS issue,
       COUNT(*) AS row_count
FROM machine_readings
WHERE machine_failure = 1 AND (twf + hdf + pwf + osf + rnf) = 0
UNION ALL
SELECT 'mode recorded, no failure flagged',
       COUNT(*)
FROM machine_readings
WHERE machine_failure = 0 AND (twf + hdf + pwf + osf + rnf) > 0
UNION ALL
SELECT 'more than one failure mode',
       COUNT(*)
FROM machine_readings
WHERE (twf + hdf + pwf + osf + rnf) > 1
UNION ALL
SELECT 'duplicate udi',
       COUNT(*) - COUNT(DISTINCT udi)
FROM machine_readings;

-- name: q03_failures_by_mode
-- How many failures of each type, and what share of all failures is each?
WITH modes AS (
    SELECT 'Tool Wear Failure (TWF)'        AS failure_mode, SUM(twf) AS failures FROM machine_readings WHERE machine_failure = 1
    UNION ALL
    SELECT 'Heat Dissipation Failure (HDF)', SUM(hdf) FROM machine_readings WHERE machine_failure = 1
    UNION ALL
    SELECT 'Power Failure (PWF)',            SUM(pwf) FROM machine_readings WHERE machine_failure = 1
    UNION ALL
    SELECT 'Overstrain Failure (OSF)',       SUM(osf) FROM machine_readings WHERE machine_failure = 1
    UNION ALL
    SELECT 'Random Failure (RNF)',           SUM(rnf) FROM machine_readings WHERE machine_failure = 1
)
SELECT
    failure_mode,
    failures,
    ROUND(100.0 * failures / (SELECT SUM(machine_failure) FROM machine_readings), 1) AS pct_of_failed_machines
FROM modes
ORDER BY failures DESC;

-- name: q04_failure_rate_by_product_type
-- Do low-quality (L) products fail more often than M and H?
SELECT
    product_type,
    COUNT(*)                                          AS readings,
    SUM(machine_failure)                              AS failures,
    ROUND(100.0 * SUM(machine_failure) / COUNT(*), 2) AS failure_rate_pct
FROM machine_readings
GROUP BY product_type
ORDER BY failure_rate_pct DESC;

-- name: q05_failure_rate_by_tool_wear_band
-- How does failure rate change as the tool wears out?
SELECT
    CASE
        WHEN tool_wear_min < 50  THEN '1) 0-49 min'
        WHEN tool_wear_min < 100 THEN '2) 50-99 min'
        WHEN tool_wear_min < 150 THEN '3) 100-149 min'
        WHEN tool_wear_min < 200 THEN '4) 150-199 min'
        ELSE                          '5) 200+ min'
    END                                               AS tool_wear_band,
    COUNT(*)                                          AS readings,
    SUM(machine_failure)                              AS failures,
    ROUND(100.0 * SUM(machine_failure) / COUNT(*), 2) AS failure_rate_pct
FROM machine_readings
GROUP BY tool_wear_band
ORDER BY tool_wear_band;

-- name: q06_failure_rate_by_torque_band
-- How does failure rate change with torque (load on the machine)?
SELECT
    CASE
        WHEN torque_nm < 20 THEN '1) < 20 Nm'
        WHEN torque_nm < 30 THEN '2) 20-29 Nm'
        WHEN torque_nm < 40 THEN '3) 30-39 Nm'
        WHEN torque_nm < 50 THEN '4) 40-49 Nm'
        WHEN torque_nm < 60 THEN '5) 50-59 Nm'
        ELSE                     '6) 60+ Nm'
    END                                               AS torque_band,
    COUNT(*)                                          AS readings,
    SUM(machine_failure)                              AS failures,
    ROUND(100.0 * SUM(machine_failure) / COUNT(*), 2) AS failure_rate_pct
FROM machine_readings
GROUP BY torque_band
ORDER BY torque_band;

-- name: q07_high_torque_high_wear_zone
-- Key finding: the "danger zone" of high torque (> 50 Nm) combined with
-- heavy tool wear (> 180 min). What share of readings and of failures?
SELECT
    CASE WHEN torque_nm > 50 AND tool_wear_min > 180
         THEN 'High torque + heavy wear' ELSE 'All other conditions' END AS operating_zone,
    COUNT(*)                                                     AS readings,
    ROUND(100.0 * COUNT(*) / (SELECT COUNT(*) FROM machine_readings), 2) AS pct_of_readings,
    SUM(machine_failure)                                         AS failures,
    ROUND(100.0 * SUM(machine_failure)
          / (SELECT SUM(machine_failure) FROM machine_readings), 1) AS pct_of_failures,
    ROUND(100.0 * SUM(machine_failure) / COUNT(*), 2)            AS failure_rate_pct
FROM machine_readings
GROUP BY operating_zone
ORDER BY failure_rate_pct DESC;

-- name: q08_mode_profile
-- Average operating conditions for each failure mode vs healthy machines.
SELECT
    CASE
        WHEN machine_failure = 0 THEN 'No failure'
        WHEN twf = 1 THEN 'TWF'
        WHEN hdf = 1 THEN 'HDF'
        WHEN pwf = 1 THEN 'PWF'
        WHEN osf = 1 THEN 'OSF'
        WHEN rnf = 1 THEN 'RNF'
        ELSE 'Unlabelled failure'
    END                                         AS condition_group,
    COUNT(*)                                    AS readings,
    ROUND(AVG(air_temp_k), 1)                   AS avg_air_temp_k,
    ROUND(AVG(process_temp_k - air_temp_k), 2)  AS avg_temp_diff_k,
    ROUND(AVG(rotational_speed_rpm), 0)         AS avg_speed_rpm,
    ROUND(AVG(torque_nm), 1)                    AS avg_torque_nm,
    ROUND(AVG(tool_wear_min), 0)                AS avg_tool_wear_min
FROM machine_readings
GROUP BY condition_group
ORDER BY readings DESC;

-- name: q09_top_risk_products
-- Top 10 readings by strain (torque x tool wear), the main overstrain driver.
SELECT
    udi,
    product_id,
    product_type,
    torque_nm,
    tool_wear_min,
    ROUND(torque_nm * tool_wear_min, 0) AS strain_nm_min,
    machine_failure
FROM machine_readings
ORDER BY strain_nm_min DESC
LIMIT 10;
