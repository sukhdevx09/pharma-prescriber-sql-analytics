"""
Generates a synthetic pharma prescriber dataset for SQL analytics practice.

Produces one CSV: data/prescriptions.csv
Columns: prescription_id, prescriber_id, prescriber_name, specialty,
         region, district, drug_name, drug_category, month, year,
         units_prescribed, total_cost

Design choices (so the SQL queries below actually find something real):
- 300 prescribers across 5 regions, each region has 3 districts (hierarchy for recursive CTE)
- 24 months of history (2024-01 to 2025-12)
- Each prescriber has a hidden "behavior pattern": growing, stable, declining, or volatile
- A handful of prescribers are seeded as statistical outliers on purpose
- Drug volume follows a base level + trend + seasonality + noise
"""

import numpy as np
import pandas as pd
from datetime import date

rng = np.random.default_rng(42)

# ---------- Reference data ----------
REGIONS = ["North", "South", "East", "West", "Central"]
DISTRICTS_PER_REGION = 3
SPECIALTIES = ["Cardiology", "Endocrinology", "General Medicine", "Oncology", "Neurology"]
DRUGS = [
    ("CardioStat", "Cardiovascular"),
    ("GlucoBal",   "Diabetes"),
    ("NeuroCalm",  "Neurology"),
    ("OncoPrime",  "Oncology"),
    ("PulmoEase",  "Respiratory"),
    ("RenoGuard",  "Nephrology"),
]

N_PRESCRIBERS = 300
MONTHS = pd.date_range("2024-01-01", "2025-12-01", freq="MS")  # 24 months

# ---------- Build prescriber master list ----------
prescriber_rows = []
region_district_map = {}
for r in REGIONS:
    region_district_map[r] = [f"{r}-D{i+1}" for i in range(DISTRICTS_PER_REGION)]

# Behavior pattern distribution (this is what makes trend/cohort queries meaningful)
patterns = rng.choice(
    ["growing", "stable", "declining", "volatile"],
    size=N_PRESCRIBERS,
    p=[0.20, 0.45, 0.20, 0.15]
)

# Seed ~3% of prescribers as deliberate outliers (for STDDEV-based anomaly query)
outlier_flags = rng.random(N_PRESCRIBERS) < 0.03

for i in range(N_PRESCRIBERS):
    region = rng.choice(REGIONS)
    district = rng.choice(region_district_map[region])
    prescriber_rows.append({
        "prescriber_id": f"DOC{i+1:04d}",
        "prescriber_name": f"Dr. Prescriber_{i+1:04d}",   # synthetic, non-identifying
        "specialty": rng.choice(SPECIALTIES),
        "region": region,
        "district": district,
        "pattern": patterns[i],
        "is_outlier": outlier_flags[i],
        "base_volume": rng.integers(20, 200),  # starting monthly units
    })

prescribers = pd.DataFrame(prescriber_rows)

# ---------- Generate monthly prescription volume per prescriber per drug ----------
records = []
rx_id = 1

for _, doc in prescribers.iterrows():
    # each prescriber regularly prescribes 1-3 drugs (not all 6)
    n_drugs = rng.integers(1, 4)
    doc_drugs = rng.choice(len(DRUGS), size=n_drugs, replace=False)

    for month_idx, month in enumerate(MONTHS):
        for d_idx in doc_drugs:
            drug_name, drug_category = DRUGS[d_idx]

            base = doc["base_volume"]
            t = month_idx  # 0..23

            # trend component based on hidden behavior pattern
            if doc["pattern"] == "growing":
                trend = 1 + 0.03 * t          # ~3%/month growth
            elif doc["pattern"] == "declining":
                trend = max(0.15, 1 - 0.045 * t)   # steady drop, floors out
            elif doc["pattern"] == "volatile":
                trend = 1 + rng.normal(0, 0.35)
            else:  # stable
                trend = 1 + rng.normal(0, 0.05)

            # mild seasonality (winter bump for respiratory/cardio, etc.)
            seasonality = 1 + 0.10 * np.sin(2 * np.pi * (month.month / 12))

            noise = rng.normal(1, 0.08)

            volume = base * trend * seasonality * noise

            # deliberate outlier spike/drop for the flagged prescribers
            if doc["is_outlier"] and rng.random() < 0.25:
                volume *= rng.choice([4.5, 0.1])  # huge spike or near-zero

            units = max(0, int(round(volume)))
            if units == 0:
                continue  # no prescription event that month for this drug

            cost_per_unit = rng.uniform(8, 45)
            total_cost = round(units * cost_per_unit, 2)

            records.append({
                "prescription_id": rx_id,
                "prescriber_id": doc["prescriber_id"],
                "prescriber_name": doc["prescriber_name"],
                "specialty": doc["specialty"],
                "region": doc["region"],
                "district": doc["district"],
                "drug_name": drug_name,
                "drug_category": drug_category,
                "month": month.strftime("%Y-%m"),
                "year": month.year,
                "units_prescribed": units,
                "total_cost": total_cost,
            })
            rx_id += 1

df = pd.DataFrame(records)

# ---------- Save outputs ----------
df.to_csv("/home/claude/pharma-prescriber-analytics/data/prescriptions.csv", index=False)

# also save the prescriber master (with hidden pattern REMOVED - that's our "answer key",
# not something that should exist in the real dataset; keep it separate for your own validation)
prescribers_public = prescribers[["prescriber_id", "prescriber_name", "specialty", "region", "district"]]
prescribers_public.to_csv("/home/claude/pharma-prescriber-analytics/data/prescribers.csv", index=False)

prescribers[["prescriber_id", "pattern", "is_outlier"]].to_csv(
    "/home/claude/pharma-prescriber-analytics/data/_answer_key_patterns.csv", index=False
)

print(f"Generated {len(df):,} prescription records across {N_PRESCRIBERS} prescribers.")
print(f"Date range: {MONTHS.min().date()} to {MONTHS.max().date()}")
print(f"Files written to data/: prescriptions.csv, prescribers.csv, _answer_key_patterns.csv")
