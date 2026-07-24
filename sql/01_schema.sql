-- =====================================================================
-- Pharma Prescriber Performance & Territory Analytics
-- Schema: MySQL / PostgreSQL compatible (minor syntax notes below)
-- =====================================================================

CREATE DATABASE pharma_analytics;
USE pharma_analytics;
CREATE TABLE prescribers (
    prescriber_id   VARCHAR(10) PRIMARY KEY,
    prescriber_name VARCHAR(100) NOT NULL,
    specialty       VARCHAR(50),
    region          VARCHAR(50),
    district        VARCHAR(50)
);

CREATE TABLE prescriptions (
    prescription_id   INT PRIMARY KEY,
    prescriber_id     VARCHAR(10) NOT NULL,
    drug_name         VARCHAR(50),
    drug_category     VARCHAR(50),
    month             CHAR(7),      -- format 'YYYY-MM'
    year              INT,
    units_prescribed  INT,
    total_cost        DECIMAL(10,2),
    FOREIGN KEY (prescriber_id) REFERENCES prescribers(prescriber_id)
);

-- Optional: a simple region -> national hierarchy table used for the
-- recursive CTE roll-up query (03_advanced_queries.sql, Query 9).
-- level 1 = district, level 2 = region, level 3 = national
CREATE TABLE org_hierarchy (
    node_id     VARCHAR(50) PRIMARY KEY,
    node_name   VARCHAR(50),
    parent_id   VARCHAR(50),   -- NULL for the top-level "National" node
    level_name  VARCHAR(20)    -- 'district', 'region', 'national'
);

-- Helpful indexes for the window-function and join-heavy queries
CREATE INDEX idx_prescriptions_prescriber ON prescriptions(prescriber_id);
CREATE INDEX idx_prescriptions_month      ON prescriptions(month);
CREATE INDEX idx_prescriptions_drug       ON prescriptions(drug_name);

SHOW TABLES;

SELECT DATABASE();
SHOW DATABASES;