-- =============================================================================
-- 01_create_table.sql
-- Creates the machine_readings table for the AI4I 2020 predictive maintenance
-- dataset. Written in standard SQL; runs on SQLite, PostgreSQL and MySQL
-- with no changes.
-- =============================================================================

DROP TABLE IF EXISTS machine_readings;

CREATE TABLE machine_readings (
    udi                 INTEGER PRIMARY KEY,   -- unique row id (1 to 10,000)
    product_id          VARCHAR(10) NOT NULL,  -- e.g. L47181 (letter = quality type + serial)
    product_type        CHAR(1)     NOT NULL,  -- L = low, M = medium, H = high quality
    air_temp_k          REAL        NOT NULL,  -- air temperature [K]
    process_temp_k      REAL        NOT NULL,  -- process temperature [K]
    rotational_speed_rpm INTEGER    NOT NULL,  -- rotational speed [rpm]
    torque_nm           REAL        NOT NULL,  -- torque [Nm]
    tool_wear_min       INTEGER     NOT NULL,  -- tool wear [min]
    machine_failure     INTEGER     NOT NULL,  -- target: 1 = machine failed
    twf                 INTEGER     NOT NULL,  -- tool wear failure
    hdf                 INTEGER     NOT NULL,  -- heat dissipation failure
    pwf                 INTEGER     NOT NULL,  -- power failure
    osf                 INTEGER     NOT NULL,  -- overstrain failure
    rnf                 INTEGER     NOT NULL   -- random failure
);

CREATE INDEX idx_readings_type    ON machine_readings (product_type);
CREATE INDEX idx_readings_failure ON machine_readings (machine_failure);
