# Pharma Prescriber Performance & Territory Analytics

A pure-SQL commercial analytics project analyzing prescriber (doctor) behavior
across regions, drugs, and time — built to demonstrate advanced SQL techniques
used in real pharma/life-sciences commercial analytics (prescriber segmentation,
territory performance, next-best-action targeting).

## Problem

Pharma companies track thousands of prescribers, but raw transaction data
(who prescribed what, when, how much) isn't actionable on its own. Sales and
marketing teams need to know: who are the highest-value prescribers, who's
declining and at risk of being lost, which regions/districts are performing
well, and which prescribers show unusual (potentially concerning) patterns —
all without a human manually reviewing thousands of rows.

## Approach

Solved entirely in SQL — no ML model, no BI dashboard tool — to demonstrate
that meaningful business insight (ranking, trend detection, anomaly detection,
segmentation) can be produced with advanced query design alone.

## Tech Stack
- MySQL / PostgreSQL (schema is compatible with both; see notes in `sql/`)
- Python (only used to generate the synthetic dataset — see `scripts/`)

## Dataset

Synthetic but realistically-structured: 300 prescribers across 5 regions
(each with 3 districts), 24 months of prescription history (2024-01 to
2025-12), 6 drugs across different categories. ~14,000 prescription records.
Behavioral patterns (growing/stable/declining/volatile prescribers, plus
seeded statistical outliers) are baked into the generator so the analytical
queries surface genuinely meaningful patterns.

## Key SQL Techniques Demonstrated
- Multi-step CTEs (aggregation → trend → tiering, chained)
- Window functions: `RANK()`, `LAG()`, `ROW_NUMBER()`, `SUM() OVER (PARTITION BY ...)`
- Self-joins for period-over-period (early vs. recent) comparison
- Statistical outlier detection using `STDDEV()` and z-scores
- Cohort-style retention analysis
- Recursive CTE for hierarchical (district → region → national) roll-ups
- Business-rule tiering via nested `CASE WHEN`

## Structure
```
sql/01_schema.sql            Table definitions
sql/02_load_data.sql         Data loading instructions
sql/03_core_queries.sql      Aggregation, trend, ranking, tiering
sql/04_advanced_queries.sql  Self-joins, outlier detection, cohort, recursive CTE
scripts/generate_data.py     Synthetic data generator (regenerate/customize anytime)
docs/ROADMAP.md              Full step-by-step build process
```

## Key Findings & Recommendations

## Key Findings & Recommendations

- Of 300 prescribers analyzed, 39.3% (118 prescribers) fall into the "At-Risk"
  tier — high lifetime volume but a declining recent trend. A stricter
  watchlist criterion (>30% average monthly decline from early-2024 levels)
  narrows this to 64 prescribers requiring near-term re-engagement.
- 23.0% (69 prescribers) are Platinum-tier — high volume with a stable or
  growing trend — representing the core relationship-retention priority.
- Statistical outlier detection (values beyond 2 standard deviations from
  regional peers) flagged 409 monthly prescriber-events across the dataset,
  surfacing prescribers whose volume patterns diverge sharply from regional
  norms and warrant data-quality or field investigation.
- East is the highest-volume region nationally (349,568 units), while
  NeuroCalm in the Central region shows the highest single-drug market
  concentration (26.0% share of regional volume) — a potential
  single-drug dependency risk worth monitoring.

**Recommended actions:** prioritize Platinum-tier prescribers for continued
medical engagement (education access, priority rep support — not direct
incentives, which are regulated in pharma); proactively re-engage the 64
watchlisted At-Risk prescribers before further decline; investigate flagged
outlier events for data-quality issues or genuinely unusual practice
patterns; monitor Central region's NeuroCalm concentration as a potential
portfolio risk.