/*
===============================================================================
 DUNNHUMBY SQL WORKBOOK 3 OF 6 — DATA PREPARATION
 PostgreSQL / pgAdmin Query Tool. This entire file is SQL plus explanatory comments.
===============================================================================
 PURPOSE
 Create reusable preparation/reporting views and verify their populations.

 BEFORE YOU START
 Workbook 2 reviewed. Product/dimension keys and basket consistency must pass.
 Read the HTML metric definitions and preparation decisions before running DDL.

 HOW TO WORK
 Run A as one complete transaction, then B as one complete transaction.
 Run the SELECT checks in C individually. Views do not edit the source records.
 If a transaction fails, run ROLLBACK; before correcting the cause and retrying.
 Text inside this comment or following -- is explanation, not an instruction to
 PostgreSQL. Select the complete SQL statement or marked transaction to run it.
 Read a question, attempt it, then compare with the supplied solution.
 Record your observations in SQL comments or your own working notes.
*/


-- ============================================================================
-- A. Normalize labels, define grocery scope, flag lines and deduplicate coupon eligibility
-- ============================================================================

-- Prepared views retain original tables. Run after reviewing source quality checks.
BEGIN;
CREATE SCHEMA IF NOT EXISTS journey_prepared;
DO $$ BEGIN
 IF EXISTS(SELECT product_id FROM journey.product GROUP BY product_id HAVING COUNT(*)>1)
 OR EXISTS(SELECT 1 FROM journey.product WHERE product_id IS NULL)
 THEN RAISE EXCEPTION 'Product identifiers must be nonnull and unique before preparation.'; END IF;
END $$;

CREATE OR REPLACE VIEW journey_prepared.products AS
WITH cleaned AS (
 SELECT product_id, manufacturer,
 COALESCE(NULLIF(BTRIM(department),''),'Unknown') AS department,
 COALESCE(NULLIF(BTRIM(commodity_desc),''),'Unknown') AS commodity,
 COALESCE(NULLIF(BTRIM(sub_commodity_desc),''),'Unknown') AS sub_commodity,
 COALESCE(NULLIF(BTRIM(brand),''),'Unknown') AS brand,
 NULLIF(BTRIM(curr_size_of_product),'') AS package_size
 FROM journey.product
), classified AS (
 SELECT *, CASE
 WHEN commodity IN ('Unknown','NO COMMODITY DESCRIPTION') THEN 'missing_category'
 WHEN commodity IN ('COUPON', 'COUPON/MISC ITEMS', 'COUPONS/STORE & MFG', 'BOTTLE DEPOSITS', 'DELI SUPPLIES', 'MEAT SUPPLIES', 'PROD SUPPLIES', 'MISCELLANEOUS(CORP USE ONLY)') THEN 'excluded_special_category'
 WHEN department NOT IN ('GROCERY', 'PRODUCE', 'MEAT', 'MEAT-PCKGD', 'DELI', 'SEAFOOD', 'SEAFOOD-PCKGD', 'PASTRY', 'NUTRITION', 'SALAD BAR', 'GRO BAKERY', 'FROZEN GROCERY', 'DAIRY DELI') THEN 'outside_grocery_department_scope'
 ELSE 'eligible_grocery_category' END AS grocery_scope_reason
 FROM cleaned
)
SELECT *,grocery_scope_reason='eligible_grocery_category' AS is_grocery_category FROM classified;

-- Deduplicate the eligibility relation only. Original coupon rows remain unchanged.
CREATE OR REPLACE VIEW journey_prepared.coupon_eligibility AS
SELECT DISTINCT coupon_upc,product_id,campaign FROM journey.coupon;

CREATE OR REPLACE VIEW journey_prepared.lines AS
SELECT t.*,p.product_id IS NOT NULL AS product_matched,
 COALESCE(p.department,'Unknown') AS department,
 COALESCE(p.commodity,'Unknown') AS commodity,
 COALESCE(p.brand,'Unknown') AS brand,
 p.sub_commodity,p.package_size,
 COALESCE(p.grocery_scope_reason,'unmatched_product') AS grocery_scope_reason,
 COALESCE(t.quantity=0,FALSE) AS has_zero_quantity,
 COALESCE(t.sales_value=0,FALSE) AS has_zero_sales,
 COALESCE(t.retail_disc>0,FALSE) AS has_positive_retail_discount,
 COALESCE(t.trans_time BETWEEN 0 AND 2359 AND t.trans_time%100 BETWEEN 0 AND 59,FALSE) AS has_valid_time,
 COALESCE(p.is_grocery_category AND t.quantity>0 AND t.sales_value>=0,FALSE) AS is_grocery_purchase
FROM journey.transaction_data t LEFT JOIN journey_prepared.products p USING(product_id);
COMMIT;

-- ============================================================================
-- B. Guard basket aggregation and create household/time/reporting views
-- ============================================================================

-- Reporting views require 04_prepare_data.sql. Run this complete transaction.
BEGIN;
CREATE SCHEMA IF NOT EXISTS journey_analysis;
DO $$ BEGIN
 IF EXISTS(SELECT household_key FROM journey.hh_demographic GROUP BY 1 HAVING COUNT(*)>1)
 OR EXISTS(SELECT 1 FROM journey.hh_demographic WHERE household_key IS NULL)
 OR EXISTS(SELECT campaign FROM journey.campaign_desc GROUP BY 1 HAVING COUNT(*)>1)
 OR EXISTS(SELECT 1 FROM journey.campaign_desc WHERE campaign IS NULL)
 OR EXISTS(SELECT household_key,campaign FROM journey.campaign_table GROUP BY 1,2 HAVING COUNT(*)>1)
 OR EXISTS(SELECT 1 FROM journey.campaign_table WHERE household_key IS NULL OR campaign IS NULL)
 THEN RAISE EXCEPTION 'Dimension or assignment keys are missing/repeated.'; END IF;
 IF EXISTS(SELECT 1 FROM journey.transaction_data WHERE basket_id IS NULL
 OR household_key IS NULL OR day IS NULL OR store_id IS NULL OR week_no IS NULL OR trans_time IS NULL)
 OR EXISTS(SELECT basket_id FROM journey.transaction_data GROUP BY basket_id
 HAVING COUNT(DISTINCT household_key)<>1 OR COUNT(DISTINCT day)<>1
 OR COUNT(DISTINCT store_id)<>1 OR COUNT(DISTINCT week_no)<>1 OR COUNT(DISTINCT trans_time)<>1)
 THEN RAISE EXCEPTION 'Inconsistent basket attributes: inspect DQ03 before aggregation.'; END IF;
END $$;
CREATE OR REPLACE VIEW journey_analysis.lines AS SELECT * FROM journey_prepared.lines;
CREATE OR REPLACE VIEW journey_analysis.baskets AS
SELECT basket_id,MIN(household_key) AS household_key,MIN(day) AS day,
 MIN(week_no) AS week_no,MIN(store_id) AS store_id,MIN(trans_time) AS trans_time,
 COUNT(*) AS line_count,COUNT(DISTINCT product_id) AS distinct_products,
 SUM(sales_value) AS retailer_sales FROM journey.transaction_data GROUP BY basket_id;
CREATE OR REPLACE VIEW journey_analysis.households AS
SELECT household_key,MIN(day) AS first_observed_day,MAX(day) AS last_observed_day,
 COUNT(DISTINCT basket_id) AS baskets,SUM(sales_value) AS retailer_sales
FROM journey.transaction_data GROUP BY household_key;
CREATE OR REPLACE VIEW journey_analysis.daily_sales AS
SELECT household_key,day,SUM(sales_value) AS retailer_sales
FROM journey.transaction_data GROUP BY household_key,day;

CREATE OR REPLACE VIEW journey_analysis.study_weeks AS
SELECT week_no,MIN(day) AS first_day,MAX(day) AS last_day,COUNT(DISTINCT day) AS observed_days
FROM journey.transaction_data GROUP BY week_no;
-- Use recent adjacent periods to reduce the strong early observation ramp-up.
CREATE OR REPLACE VIEW journey_analysis.comparison_periods AS
WITH endpoint AS (SELECT MAX(week_no) AS final_week FROM journey_analysis.study_weeks WHERE observed_days=7)
SELECT final_week-25 AS earlier_start_week,final_week-13 AS earlier_end_week,
 final_week-12 AS later_start_week,final_week AS later_end_week FROM endpoint;
DO $$ BEGIN
 IF (SELECT COUNT(*) FROM journey_analysis.study_weeks w CROSS JOIN journey_analysis.comparison_periods p
 WHERE w.week_no BETWEEN p.earlier_start_week AND p.later_end_week AND w.observed_days=7)<>26
 THEN RAISE EXCEPTION 'The recent comparison needs 26 consecutive complete observed weeks.'; END IF;
END $$;
CREATE OR REPLACE VIEW journey_analysis.household_period_sales AS
WITH totals AS (
 SELECT household_key,
 SUM(sales_value) FILTER(WHERE week_no BETWEEN p.earlier_start_week AND p.earlier_end_week) AS earlier_sales,
 SUM(sales_value) FILTER(WHERE week_no BETWEEN p.later_start_week AND p.later_end_week) AS later_sales
 FROM journey.transaction_data CROSS JOIN journey_analysis.comparison_periods p
 WHERE week_no BETWEEN p.earlier_start_week AND p.later_end_week GROUP BY household_key
)
SELECT h.household_key,COALESCE(t.earlier_sales,0) AS earlier_sales,
 COALESCE(t.later_sales,0) AS later_sales
FROM journey_analysis.households h LEFT JOIN totals t USING(household_key);
CREATE OR REPLACE VIEW journey_analysis.rfm_scores AS
WITH metrics AS (
 SELECT h.*,(SELECT MAX(day) FROM journey.transaction_data)-last_observed_day AS recency_days
 FROM journey_analysis.households h
)
SELECT household_key,recency_days,baskets,retailer_sales,
 NTILE(5) OVER(ORDER BY recency_days DESC,household_key) AS recency_score,
 NTILE(5) OVER(ORDER BY baskets,household_key) AS frequency_score,
 NTILE(5) OVER(ORDER BY retailer_sales,household_key) AS monetary_score FROM metrics;
COMMIT;

-- ============================================================================
-- C. Verify what preparation retained, flagged and included
-- ============================================================================


-- ============================================================================
-- DQ10_join_reconciliation: Do reporting joins retain the original line count and sales?
-- ============================================================================

-- SQL concept: Quality
-- Matching row and sales totals guard against join multiplication and accidental exclusion.

SELECT (SELECT COUNT(*) FROM journey.transaction_data) AS source_lines,COUNT(*) AS report_lines,
 (SELECT SUM(sales_value) FROM journey.transaction_data) AS source_sales,SUM(sales_value) AS report_sales
FROM journey_analysis.lines;

-- My result:
-- My interpretation:
-- Limitation / next question:

-- ============================================================================
-- P01_prepared_population: What does preparation flag and retain?
-- ============================================================================

-- SQL concept: Preparation
-- All source lines remain. Only the grocery-focused analyses apply the explicit eligibility rule.

SELECT grocery_scope_reason,COUNT(*) AS retained_lines,ROUND(SUM(sales_value),2) AS retained_retailer_sales,
 COUNT(*) FILTER(WHERE has_zero_quantity) AS zero_quantity_lines,
 COUNT(*) FILTER(WHERE has_zero_sales) AS zero_sales_lines,
 COUNT(*) FILTER(WHERE has_positive_retail_discount) AS positive_discount_lines,
 COUNT(*) FILTER(WHERE is_grocery_purchase) AS eligible_grocery_lines
FROM journey_prepared.lines GROUP BY grocery_scope_reason ORDER BY grocery_scope_reason;

-- My result:
-- My interpretation:
-- Limitation / next question:

-- ============================================================================
-- P02_coupon_deduplication: How does the distinct coupon-eligibility relation differ from the source?
-- ============================================================================

-- SQL concept: Preparation
-- Only the derived eligibility relation is distinct. This is not a count of coupons issued.

SELECT (SELECT COUNT(*) FROM journey.coupon) AS source_mapping_rows,
 COUNT(*) AS prepared_eligibility_rows,(SELECT COUNT(*) FROM journey.coupon)-COUNT(*) AS repeated_rows_removed_in_view
FROM journey_prepared.coupon_eligibility;

-- My result:
-- My interpretation:
-- Limitation / next question:

-- ============================================================================
-- P03_grocery_scope: How many baskets and households enter the grocery-focused scope?
-- ============================================================================

-- SQL concept: Preparation
-- Category identity is the department/category pair. Positive quantity is required; zero-sales merchandise is retained.

SELECT COUNT(*) AS eligible_lines,COUNT(DISTINCT basket_id) AS eligible_baskets,
 COUNT(DISTINCT household_key) AS eligible_households,
 COUNT(DISTINCT (department,commodity)) AS eligible_categories,
 ROUND(SUM(sales_value),2) AS eligible_retailer_sales
FROM journey_prepared.lines WHERE is_grocery_purchase;

-- My result:
-- My interpretation:
-- Limitation / next question:

-- ============================================================================
-- P04_preparation_reconciliation: Are raw totals preserved and basket comparisons internally consistent?
-- ============================================================================

-- SQL concept: Preparation
-- Compare exact unrounded amounts here; presentation rounding is not a reconciliation rule.

SELECT (SELECT COUNT(*) FROM journey.transaction_data) AS source_lines,
 (SELECT COUNT(*) FROM journey_prepared.lines) AS prepared_lines,
 (SELECT SUM(sales_value) FROM journey.transaction_data) AS source_sales,
 (SELECT SUM(sales_value) FROM journey_prepared.lines) AS prepared_sales,
 (SELECT COUNT(*) FROM journey_analysis.households) AS source_households,
 (SELECT COUNT(*) FROM journey_analysis.household_period_sales) AS comparison_households;

-- My result:
-- My interpretation:
-- Limitation / next question:

-- NEXT: open 04_BASIC_ANALYSIS.sql.
