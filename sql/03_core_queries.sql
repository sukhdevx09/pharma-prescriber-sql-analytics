-- =====================================================================
-- Pharma Prescriber Performance & Territory Analytics
-- Core Queries
-- =====================================================================

-- ---------------------------------------------------------------------
-- QUERY 1: Monthly aggregation (Step 2 in the roadmap)
-- Roll raw prescription-level rows up to prescriber x month totals.
-- This becomes the base CTE for almost every query below.
-- ---------------------------------------------------------------------
WITH monthly_totals AS (
    SELECT
        prescriber_id,
        month,
        SUM(units_prescribed) AS total_units,
        SUM(total_cost)       AS total_cost
    FROM prescriptions
    GROUP BY prescriber_id, month
)
SELECT * FROM monthly_totals
ORDER BY prescriber_id, month
LIMIT 20;


-- ---------------------------------------------------------------------
-- QUERY 2: Month-over-month trend per prescriber using LAG()
-- Finds whether each prescriber went up or down vs. the previous month.
-- ---------------------------------------------------------------------
WITH monthly_totals AS (
    SELECT prescriber_id, month, SUM(units_prescribed) AS total_units
    FROM prescriptions
    GROUP BY prescriber_id, month
),
with_trend AS (
    SELECT
        prescriber_id,
        month,
        total_units,
        LAG(total_units) OVER (PARTITION BY prescriber_id ORDER BY month) AS prev_month_units,
        total_units - LAG(total_units) OVER (PARTITION BY prescriber_id ORDER BY month) AS unit_change
    FROM monthly_totals
)
SELECT
    prescriber_id,
    month,
    total_units,
    prev_month_units,
    unit_change,
    CASE
        WHEN prev_month_units IS NULL THEN 'first_month'
        WHEN unit_change > 0 THEN 'up'
        WHEN unit_change < 0 THEN 'down'
        ELSE 'flat'
    END AS trend_direction
FROM with_trend
ORDER BY prescriber_id, month;


-- ---------------------------------------------------------------------
-- QUERY 3: Top 10 prescribers PER REGION by total volume (RANK)
-- Ranking within a partition (region), not a flat global top 10 -
-- this is the key skill: fair comparison within peer groups.
-- ---------------------------------------------------------------------
WITH prescriber_totals AS (
    SELECT
        pr.prescriber_id,
        pr.prescriber_name,
        pr.region,
        SUM(px.units_prescribed) AS total_units
    FROM prescriptions px
    JOIN prescribers pr ON pr.prescriber_id = px.prescriber_id
    GROUP BY pr.prescriber_id, pr.prescriber_name, pr.region
),
ranked AS (
    SELECT
        *,
        RANK() OVER (PARTITION BY region ORDER BY total_units DESC) AS region_rank
    FROM prescriber_totals
)
SELECT *
FROM ranked
WHERE region_rank <= 10
ORDER BY region, region_rank;


-- ---------------------------------------------------------------------
-- QUERY 4: Prescriber tiering (business-rule CASE logic)
-- Combines total volume + recent trend into one actionable label.
-- This is the "so what" column a sales manager actually reads.
-- ---------------------------------------------------------------------
WITH monthly_totals AS (
    SELECT prescriber_id, month, SUM(units_prescribed) AS total_units
    FROM prescriptions
    GROUP BY prescriber_id, month
),
first_last AS (
    -- first 3 months average vs last 3 months average, per prescriber
    SELECT
        prescriber_id,
        AVG(CASE WHEN month_rank <= 3 THEN total_units END)               AS avg_first_3m,
        AVG(CASE WHEN month_rank > (total_months - 3) THEN total_units END) AS avg_last_3m
    FROM (
        SELECT
            prescriber_id,
            month,
            total_units,
            ROW_NUMBER() OVER (PARTITION BY prescriber_id ORDER BY month) AS month_rank,
            COUNT(*)     OVER (PARTITION BY prescriber_id)                AS total_months
        FROM monthly_totals
    ) x
    GROUP BY prescriber_id
),
overall AS (
    SELECT prescriber_id, SUM(total_units) AS lifetime_units
    FROM monthly_totals
    GROUP BY prescriber_id
)
SELECT
    o.prescriber_id,
    o.lifetime_units,
    fl.avg_first_3m,
    fl.avg_last_3m,
    ROUND( (fl.avg_last_3m - fl.avg_first_3m) / NULLIF(fl.avg_first_3m, 0) * 100, 1) AS pct_change,
    CASE
        WHEN o.lifetime_units >= 3000 AND fl.avg_last_3m >= fl.avg_first_3m THEN 'Platinum'
        WHEN o.lifetime_units >= 3000 AND fl.avg_last_3m <  fl.avg_first_3m THEN 'At-Risk (high value, declining)'
        WHEN o.lifetime_units >= 1200                                    THEN 'Gold'
        WHEN fl.avg_last_3m <  fl.avg_first_3m * 0.7                     THEN 'Declining (low value)'
        ELSE 'Silver'
    END AS prescriber_tier
FROM overall o
JOIN first_last fl ON fl.prescriber_id = o.prescriber_id
ORDER BY o.lifetime_units DESC;
