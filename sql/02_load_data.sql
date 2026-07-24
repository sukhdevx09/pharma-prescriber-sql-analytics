-- =====================================================================
-- Loading the CSVs into MySQL (adjust path to wherever you put the CSVs)
-- Run 01_schema.sql first.
-- =====================================================================

-- If using MySQL Workbench / CLI with local_infile enabled:
LOAD DATA LOCAL INFILE 'data/prescribers.csv'
INTO TABLE prescribers
FIELDS TERMINATED BY ',' ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 ROWS;

LOAD DATA LOCAL INFILE 'data/prescriptions.csv'
INTO TABLE prescriptions
FIELDS TERMINATED BY ',' ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 ROWS
(prescription_id, prescriber_id, @prescriber_name, @specialty, @region, @district,
 drug_name, drug_category, month, year, units_prescribed, total_cost);
-- (prescriber_name/specialty/region/district come from prescriptions.csv too but
--  we already have them in `prescribers` - the @vars above just discard the
--  duplicate columns during load since prescriptions.csv includes them for convenience)

-- If LOAD DATA LOCAL INFILE is disabled on your server, easiest alternative:
-- use MySQL Workbench's "Table Data Import Wizard" (right-click table -> Import),
-- or in Python:
--   import pandas as pd, sqlalchemy
--   engine = sqlalchemy.create_engine("mysql+pymysql://user:pass@localhost/db")
--   pd.read_csv("data/prescribers.csv").to_sql("prescribers", engine, if_exists="append", index=False)
--   pd.read_csv("data/prescriptions.csv")[["prescription_id","prescriber_id","drug_name",
--       "drug_category","month","year","units_prescribed","total_cost"]]\
--       .to_sql("prescriptions", engine, if_exists="append", index=False)

-- Populate org_hierarchy (district -> region -> national) manually,
-- since this is small reference data:
INSERT INTO org_hierarchy (node_id, node_name, parent_id, level_name) VALUES
('NATIONAL',    'National', NULL,        'national'),
('North',       'North',    'NATIONAL',  'region'),
('South',       'South',    'NATIONAL',  'region'),
('East',        'East',     'NATIONAL',  'region'),
('West',        'West',     'NATIONAL',  'region'),
('Central',     'Central',  'NATIONAL',  'region'),
('North-D1',    'North-D1', 'North',     'district'),
('North-D2',    'North-D2', 'North',     'district'),
('North-D3',    'North-D3', 'North',     'district'),
('South-D1',    'South-D1', 'South',     'district'),
('South-D2',    'South-D2', 'South',     'district'),
('South-D3',    'South-D3', 'South',     'district'),
('East-D1',     'East-D1',  'East',      'district'),
('East-D2',     'East-D2',  'East',      'district'),
('East-D3',     'East-D3',  'East',      'district'),
('West-D1',     'West-D1',  'West',      'district'),
('West-D2',     'West-D2',  'West',      'district'),
('West-D3',     'West-D3',  'West',      'district'),
('Central-D1',  'Central-D1','Central',  'district'),
('Central-D2',  'Central-D2','Central',  'district'),
('Central-D3',  'Central-D3','Central',  'district');
