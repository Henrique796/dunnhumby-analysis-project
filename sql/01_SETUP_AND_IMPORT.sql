/*
===============================================================================
 DUNNHUMBY SQL WORKBOOK 1 OF 6 — SETUP AND IMPORT
 PostgreSQL / pgAdmin Query Tool. This entire file is SQL plus explanatory comments.
===============================================================================
 PURPOSE
 Create the source tables, import the seven core CSVs, and verify counts.

 BEFORE YOU START
 In pgAdmin, right-click Databases -> Create -> Database. Name it journey_project.
 Then right-click journey_project -> Query Tool -> Open File -> this file.
 Selecting a database in the sidebar does not switch an existing Query Tool tab.

 HOW TO WORK
 Run sections A, B, C and D in order. B and C are separate complete transactions.
 Run B and C only for a fresh setup. If tables already exist, inspect A/D first.
 These statements do not change pgAdmin connections or create a database for you.
 Text inside this comment or following -- is explanation, not an instruction to
 PostgreSQL. Select the complete SQL statement or marked transaction to run it.
 Read a question, attempt it, then compare with the supplied solution.
 Record your observations in SQL comments or your own working notes.
*/


-- ============================================================================
-- A. Confirm the current database and project tables — read-only
-- ============================================================================

-- Read-only. Run in the database you intend to use.
SELECT current_database() AS database_name, current_user AS connected_user,
       version() AS server_version, to_regnamespace('journey') AS existing_project_schema;
SELECT table_schema,table_name,column_name,data_type
FROM information_schema.columns WHERE table_schema IN ('journey','journey_analysis')
ORDER BY table_schema,table_name,ordinal_position;


-- ============================================================================
-- B. Create eight source tables — run this complete BEGIN/COMMIT block once
-- ============================================================================

-- Source rows are retained, so raw tables allow anomalies for later checks.
-- causal_data is created here but imported only in optional workbook 6.
BEGIN;
CREATE SCHEMA journey;

-- transaction_data: 2595732 rows in the source file.
CREATE TABLE journey.transaction_data (
    household_key INTEGER, -- Anonymized household identifier; not a person identifier.
    basket_id BIGINT, -- Purchase-occasion identifier. Repeats across receipt lines.
    day INTEGER, -- Relative study-day index; no calendar start date supplied.
    product_id INTEGER, -- Anonymized product identifier.
    quantity INTEGER, -- Recorded product quantity; inspect zeros and unusually large values.
    sales_value NUMERIC, -- Dollar amount received by the retailer for the line, including manufacturer coupon reimbursement.
    store_id INTEGER, -- Anonymized store identifier; no location attributes supplied.
    retail_disc NUMERIC, -- Signed discount associated with the retailer loyalty-card program.
    trans_time INTEGER, -- Integer-encoded local transaction time in HHMM form; not elapsed minutes.
    week_no INTEGER, -- Relative study-week index. Use the supplied week/day mapping.
    coupon_disc NUMERIC, -- Signed manufacturer-coupon discount associated with the receipt line.
    coupon_match_disc NUMERIC -- Signed retailer match of a manufacturer coupon.
);

-- product: 92353 rows in the source file.
CREATE TABLE journey.product (
    product_id INTEGER, -- Anonymized product identifier.
    manufacturer INTEGER, -- Anonymized manufacturer identifier; not a manufacturer name.
    department TEXT, -- Broad product grouping.
    brand TEXT, -- National/private label classification; not an individual brand name.
    commodity_desc TEXT, -- Product category description.
    sub_commodity_desc TEXT, -- More detailed product category description.
    curr_size_of_product TEXT -- Mixed package-size labels and units; not one numeric measurement.
);

-- hh_demographic: 801 rows in the source file.
CREATE TABLE journey.hh_demographic (
    age_desc TEXT, -- Recorded age band; exact age is unavailable.
    marital_status_code TEXT, -- Recorded category code. Observed A, B and U; retain original codes.
    income_desc TEXT, -- Recorded household income band; not exact household income.
    homeowner_desc TEXT, -- Recorded housing/ownership category, including Unknown.
    hh_comp_desc TEXT, -- Recorded household-composition category.
    household_size_desc TEXT, -- Household-size category, including open-ended 5+.
    kid_category_desc TEXT, -- Children category; None/Unknown combines distinct possibilities.
    household_key INTEGER -- Anonymized household identifier; not a person identifier.
);

-- campaign_desc: 30 rows in the source file.
CREATE TABLE journey.campaign_desc (
    description TEXT, -- Campaign type label: TypeA, TypeB or TypeC.
    campaign INTEGER, -- Campaign identifier.
    start_day INTEGER, -- Inclusive campaign start expressed as a relative day index.
    end_day INTEGER -- Inclusive campaign end expressed as a relative day index.
);

-- campaign_table: 7208 rows in the source file.
CREATE TABLE journey.campaign_table (
    description TEXT, -- Campaign type label: TypeA, TypeB or TypeC.
    household_key INTEGER, -- Anonymized household identifier; not a person identifier.
    campaign INTEGER -- Campaign identifier.
);

-- coupon: 124548 rows in the source file.
CREATE TABLE journey.coupon (
    coupon_upc TEXT, -- Coupon identifier. Store as text; coupon definitions can map to many products.
    product_id INTEGER, -- Anonymized product identifier.
    campaign INTEGER -- Campaign identifier.
);

-- coupon_redempt: 2318 rows in the source file.
CREATE TABLE journey.coupon_redempt (
    household_key INTEGER, -- Anonymized household identifier; not a person identifier.
    day INTEGER, -- Relative study-day index; no calendar start date supplied.
    coupon_upc TEXT, -- Coupon identifier. Store as text; coupon definitions can map to many products.
    campaign INTEGER -- Campaign identifier.
);

-- causal_data: 36786524 rows in the source file.
CREATE TABLE journey.causal_data (
    product_id INTEGER, -- Anonymized product identifier.
    store_id INTEGER, -- Anonymized store identifier; no location attributes supplied.
    week_no INTEGER, -- Relative study-week index. Use the supplied week/day mapping.
    display TEXT, -- Categorical in-store display code, including 0 and A.
    mailer TEXT -- Categorical mailer-placement code, including 0 and letter codes.
);

COMMIT;

-- ============================================================================
-- C. Import the seven core CSVs — run this complete BEGIN/COMMIT block once
-- ============================================================================

-- The supplied files are in C:/Users/gotss/Desktop/Dados.
-- COPY below is PostgreSQL SQL and works in pgAdmin; no psql backslash commands.
-- COPY reads as the PostgreSQL server account. If it reports permission denied:
-- 1. Run ROLLBACK; in the Query Tool to clear the failed transaction.
-- 2. Import each CSV into its matching empty table with pgAdmin Import/Export Data.
--    CSV / UTF8 / Header Yes / comma / all columns in source order / stop on error.
--    If the dialog also reports file access errors, use copies in a folder the
--    PostgreSQL service can read and edit the COPY paths; keep originals intact.
-- 3. Continue at section D; do not rerun this COPY block after a GUI import.
-- If your files are elsewhere, edit the COPY paths before starting the block.
BEGIN;
DO $$ BEGIN
 IF EXISTS(SELECT 1 FROM journey.transaction_data) OR EXISTS(SELECT 1 FROM journey.product) OR EXISTS(SELECT 1 FROM journey.hh_demographic) OR EXISTS(SELECT 1 FROM journey.campaign_desc) OR EXISTS(SELECT 1 FROM journey.campaign_table) OR EXISTS(SELECT 1 FROM journey.coupon) OR EXISTS(SELECT 1 FROM journey.coupon_redempt) THEN RAISE EXCEPTION 'A target table already contains records. Do not repeat this import.'; END IF;
END $$;

COPY journey.transaction_data (household_key, basket_id, day, product_id, quantity, sales_value, store_id, retail_disc, trans_time, week_no, coupon_disc, coupon_match_disc)
FROM 'C:/Users/gotss/Desktop/Dados/transaction_data.csv'
WITH (FORMAT CSV, HEADER TRUE, ENCODING 'UTF8');

COPY journey.product (product_id, manufacturer, department, brand, commodity_desc, sub_commodity_desc, curr_size_of_product)
FROM 'C:/Users/gotss/Desktop/Dados/product.csv'
WITH (FORMAT CSV, HEADER TRUE, ENCODING 'UTF8');

COPY journey.hh_demographic (age_desc, marital_status_code, income_desc, homeowner_desc, hh_comp_desc, household_size_desc, kid_category_desc, household_key)
FROM 'C:/Users/gotss/Desktop/Dados/hh_demographic.csv'
WITH (FORMAT CSV, HEADER TRUE, ENCODING 'UTF8');

COPY journey.campaign_desc (description, campaign, start_day, end_day)
FROM 'C:/Users/gotss/Desktop/Dados/campaign_desc.csv'
WITH (FORMAT CSV, HEADER TRUE, ENCODING 'UTF8');

COPY journey.campaign_table (description, household_key, campaign)
FROM 'C:/Users/gotss/Desktop/Dados/campaign_table.csv'
WITH (FORMAT CSV, HEADER TRUE, ENCODING 'UTF8');

COPY journey.coupon (coupon_upc, product_id, campaign)
FROM 'C:/Users/gotss/Desktop/Dados/coupon.csv'
WITH (FORMAT CSV, HEADER TRUE, ENCODING 'UTF8');

COPY journey.coupon_redempt (household_key, day, coupon_upc, campaign)
FROM 'C:/Users/gotss/Desktop/Dados/coupon_redempt.csv'
WITH (FORMAT CSV, HEADER TRUE, ENCODING 'UTF8');

DO $$ BEGIN
 IF (SELECT COUNT(*) FROM journey.transaction_data) <> 2595732 THEN RAISE EXCEPTION 'Unexpected row count for transaction_data; review the source file.'; END IF;
 IF (SELECT COUNT(*) FROM journey.product) <> 92353 THEN RAISE EXCEPTION 'Unexpected row count for product; review the source file.'; END IF;
 IF (SELECT COUNT(*) FROM journey.hh_demographic) <> 801 THEN RAISE EXCEPTION 'Unexpected row count for hh_demographic; review the source file.'; END IF;
 IF (SELECT COUNT(*) FROM journey.campaign_desc) <> 30 THEN RAISE EXCEPTION 'Unexpected row count for campaign_desc; review the source file.'; END IF;
 IF (SELECT COUNT(*) FROM journey.campaign_table) <> 7208 THEN RAISE EXCEPTION 'Unexpected row count for campaign_table; review the source file.'; END IF;
 IF (SELECT COUNT(*) FROM journey.coupon) <> 124548 THEN RAISE EXCEPTION 'Unexpected row count for coupon; review the source file.'; END IF;
 IF (SELECT COUNT(*) FROM journey.coupon_redempt) <> 2318 THEN RAISE EXCEPTION 'Unexpected row count for coupon_redempt; review the source file.'; END IF;
END $$;
COMMIT;

-- ============================================================================
-- D. Verify imported row counts — read-only; safe after SQL or GUI import
-- ============================================================================

WITH actual AS (
 SELECT 'transaction_data' AS table_name,COUNT(*) AS actual_rows,2595732::bigint AS expected_rows FROM journey.transaction_data
UNION ALL
 SELECT 'product' AS table_name,COUNT(*) AS actual_rows,92353::bigint AS expected_rows FROM journey.product
UNION ALL
 SELECT 'hh_demographic' AS table_name,COUNT(*) AS actual_rows,801::bigint AS expected_rows FROM journey.hh_demographic
UNION ALL
 SELECT 'campaign_desc' AS table_name,COUNT(*) AS actual_rows,30::bigint AS expected_rows FROM journey.campaign_desc
UNION ALL
 SELECT 'campaign_table' AS table_name,COUNT(*) AS actual_rows,7208::bigint AS expected_rows FROM journey.campaign_table
UNION ALL
 SELECT 'coupon' AS table_name,COUNT(*) AS actual_rows,124548::bigint AS expected_rows FROM journey.coupon
UNION ALL
 SELECT 'coupon_redempt' AS table_name,COUNT(*) AS actual_rows,2318::bigint AS expected_rows FROM journey.coupon_redempt
)
SELECT *,actual_rows=expected_rows AS count_matches FROM actual ORDER BY table_name;

-- NEXT: open 02_DATA_UNDERSTANDING_AND_QUALITY.sql.
