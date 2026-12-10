"""
Shared data loading and feature engineering, used by the notebooks.
"""
from pathlib import Path
import math
import sqlite3

import pandas as pd

ROOT = Path(__file__).resolve().parents[1]
DB_PATH = ROOT / "data" / "processed" / "maintenance.db"

FAILURE_MODES = ["twf", "hdf", "pwf", "osf", "rnf"]

# Columns that would leak the answer into the model: the failure-mode flags
# are only known AFTER a failure, so they must never be model inputs.
LEAKAGE_COLS = FAILURE_MODES
ID_COLS = ["udi", "product_id"]
TARGET = "machine_failure"

MODEL_FEATURES = [
    "air_temp_k",
    "process_temp_k",
    "rotational_speed_rpm",
    "torque_nm",
    "tool_wear_min",
    "temp_diff_k",
    "power_w",
    "strain_nm_min",
    "type_L",
    "type_M",
    "type_H",
]


def load_from_db() -> pd.DataFrame:
    """Read the machine_readings table created by src/load_to_sqlite.py."""
    with sqlite3.connect(DB_PATH) as conn:
        return pd.read_sql_query("SELECT * FROM machine_readings ORDER BY udi", conn)


def failure_mode_label(row: pd.Series) -> str:
    """One readable label per row, for charts and the dashboard."""
    if row[TARGET] == 0:
        return "No Failure"
    modes = [m.upper() for m in FAILURE_MODES if row[m] == 1]
    if not modes:
        return "Unlabelled"
    return modes[0] if len(modes) == 1 else "Multiple"


def add_features(df: pd.DataFrame) -> pd.DataFrame:
    """Add physics-based features. Returns a new DataFrame."""
    out = df.copy()

    # 1. Temperature difference between process and air. Heat dissipation
    #    failures happen when this gap is small (heat cannot escape).
    out["temp_diff_k"] = out["process_temp_k"] - out["air_temp_k"]

    # 2. Mechanical power [W] = torque [Nm] x angular speed [rad/s].
    #    Power failures happen when power is too low or too high.
    out["power_w"] = out["torque_nm"] * out["rotational_speed_rpm"] * 2 * math.pi / 60

    # 3. Strain = torque x tool wear [Nm*min]. Overstrain failures happen
    #    when a worn tool is pushed with high torque.
    out["strain_nm_min"] = out["torque_nm"] * out["tool_wear_min"]

    # 4. One-hot encode product quality type (L / M / H).
    for t in ["L", "M", "H"]:
        out[f"type_{t}"] = (out["product_type"] == t).astype(int)

    # 5. Readable failure label (not a model input).
    out["failure_mode"] = out.apply(failure_mode_label, axis=1)
    return out
