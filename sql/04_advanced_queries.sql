-- =====================================================================
-- Pharma Prescriber Performance & Territory Analytics
-- Advanced Queries (this is what makes the project stand out)
-- =====================================================================

-- ---------------------------------------------------------------------
-- QUERY 5: Watchlist - prescribers who were strong early but have
-- declined recently. Uses a SELF-JOIN between "early period" and
-- "recent period" aggregates of the same table.
-- ---------------------------------------------------------------------
WITH monthly_totals AS (
    SELECT prescriber_id, month, SUM(units_prescribed) AS total_units
    FROM prescriptions
    GROUP BY prescriber_id, month
),
early_period AS (
    SELECT prescriber_id, AVG(total_units) AS avg_units
    FROM monthly_totals
    WHERE month IN ('2024-01','2024-02','2024-03')
    GROUP BY prescriber_id
),
recent_period AS (
    SELECT prescriber_id, AVG(total_units) AS avg_units
    FROM monthly_totals
    WHERE month IN ('2025-10','2025-11','2025-12')
    GROUP BY prescriber_id
)
SELECT
    e.prescriber_id,
    pr.prescriber_name,
    pr.region,
    e.avg_units  AS early_avg_units,
    r.avg_units  AS recent_avg_units,
    ROUND( (r.avg_units - e.avg_units) / NULLIF(e.avg_units,0) * 100, 1) AS pct_change,
    ROUND(e.avg_units - r.avg_units, 0) AS estimated_units_at_risk
FROM early_period e
JOIN recent_period r ON r.prescriber_id = e.prescriber_id
JOIN prescribers pr  ON pr.prescriber_id = e.prescriber_id
WHERE e.avg_units >= 80                          -- only look at previously-meaningful prescribers
  AND r.avg_units < e.avg_units * 0.7             -- dropped by more than 30%
ORDER BY estimated_units_at_risk DESC;


-- ---------------------------------------------------------------------
-- QUERY 6: Statistical outlier detection using STDDEV()
-- Flags prescribers whose monthly volume is more than 2 standard
-- deviations away from their OWN region's average that month.
-- ---------------------------------------------------------------------
WITH monthly_totals AS (
    SELECT
        px.prescriber_id,
        pr.region,
        px.month,
        SUM(px.units_prescribed) AS total_units
    FROM prescriptions px
    JOIN prescribers pr ON pr.prescriber_id = px.prescriber_id
    GROUP BY px.prescriber_id, pr.region, px.month
),
region_stats AS (
    SELECT
        region,
        month,
        AVG(total_units)    AS region_avg,
        STDDEV(total_units) AS region_stddev
    FROM monthly_totals
    GROUP BY region, month
)
SELECT
    mt.prescriber_id,
    mt.region,
    mt.month,
    mt.total_units,
    rs.region_avg,
    rs.region_stddev,
    ROUND( (mt.total_units - rs.region_avg) / NULLIF(rs.region_stddev, 0), 2) AS z_score,
    CASE
        WHEN mt.total_units > rs.region_avg + 2 * rs.region_stddev THEN 'high_outlier'
        WHEN mt.total_units < rs.region_avg - 2 * rs.region_stddev THEN 'low_outlier'
    END AS outlier_flag
FROM monthly_totals mt
JOIN region_stats rs ON rs.region = mt.region AND rs.month = mt.month
WHERE mt.total_units > rs.region_avg + 2 * rs.region_stddev
   OR mt.total_units < rs.region_avg - 2 * rs.region_stddev
ORDER BY ABS(mt.total_units - rs.region_avg) DESC;


-- ---------------------------------------------------------------------
-- QUERY 7: Market share / share-of-voice per drug per region
-- Uses SUM() OVER (PARTITION BY ...) to get a % share without a
-- second aggregation pass.
-- ---------------------------------------------------------------------
WITH region_drug_totals AS (
    SELECT
        pr.region,
        px.drug_name,
        SUM(px.units_prescribed) AS drug_units
    FROM prescriptions px
    JOIN prescribers pr ON pr.prescriber_id = px.prescriber_id
    GROUP BY pr.region, px.drug_name
)
SELECT
    region,
    drug_name,
    drug_units,
    SUM(drug_units) OVER (PARTITION BY region) AS region_total_units,
    ROUND( drug_units * 100.0 / SUM(drug_units) OVER (PARTITION BY region), 1) AS pct_share_of_region
FROM region_drug_totals
ORDER BY region, pct_share_of_region DESC;


-- ---------------------------------------------------------------------
-- QUERY 8: Cohort retention style analysis
-- Groups prescribers by the month they FIRST appear (their "cohort"),
-- then tracks how many months later they're still prescribing
-- (a classic cohort-retention pattern, applied to prescribers instead
-- of app users).
-- ---------------------------------------------------------------------
WITH first_month AS (
    SELECT prescriber_id, MIN(month) AS cohort_month
    FROM prescriptions
    GROUP BY prescriber_id
),
activity AS (
    SELECT DISTINCT prescriber_id, month
    FROM prescriptions
)
SELECT
    fm.cohort_month,
    -- month index relative to the cohort's start month (0,1,2,...)
    ( (CAST(SUBSTR(a.month,1,4) AS INT) * 12 + CAST(SUBSTR(a.month,6,2) AS INT))
    - (CAST(SUBSTR(fm.cohort_month,1,4) AS INT) * 12 + CAST(SUBSTR(fm.cohort_month,6,2) AS INT))
    ) AS months_since_start,
    COUNT(DISTINCT a.prescriber_id) AS active_prescribers
FROM first_month fm
JOIN activity a ON a.prescriber_id = fm.prescriber_id
GROUP BY fm.cohort_month, months_since_start
ORDER BY fm.cohort_month, months_since_start;
-- Note: the SUBSTR-based month-diff works in SQLite/MySQL for 'YYYY-MM' strings.
-- In PostgreSQL, prefer: (EXTRACT(YEAR FROM ...) * 12 + EXTRACT(MONTH FROM ...))
-- after casting month to a DATE, or use AGE()/date_part on a proper DATE column.


-- ---------------------------------------------------------------------
-- QUERY 9: Recursive CTE - roll up prescription totals through the
-- district -> region -> national hierarchy in a single query.
-- ---------------------------------------------------------------------
WITH RECURSIVE org_rollup AS (
    -- anchor: districts, with their own direct totals
    SELECT
        oh.node_id,
        oh.node_name,
        oh.parent_id,
        oh.level_name,
        COALESCE(dt.district_units, 0) AS direct_units
    FROM org_hierarchy oh
    LEFT JOIN (
        SELECT pr.district, SUM(px.units_prescribed) AS district_units
        FROM prescriptions px
        JOIN prescribers pr ON pr.prescriber_id = px.prescriber_id
        GROUP BY pr.district
    ) dt ON dt.district = oh.node_id
    WHERE oh.level_name = 'district'

    UNION ALL

    -- recursive step: sum children up into each parent (region, then national)
    SELECT
        parent.node_id,
        parent.node_name,
        parent.parent_id,
        parent.level_name,
        child.direct_units
    FROM org_hierarchy parent
    JOIN org_rollup child ON child.parent_id = parent.node_id
)
SELECT
    node_id,
    node_name,
    level_name,
    SUM(direct_units) AS total_units_rolled_up
FROM org_rollup
GROUP BY node_id, node_name, level_name
ORDER BY level_name, total_units_rolled_up DESC;
