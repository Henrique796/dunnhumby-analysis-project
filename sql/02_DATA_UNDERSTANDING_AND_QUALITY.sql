/*
===============================================================================
 DUNNHUMBY SQL WORKBOOK 2 OF 6 — DATA UNDERSTANDING AND QUALITY
 PostgreSQL / pgAdmin Query Tool. This entire file is SQL plus explanatory comments.
===============================================================================
 PURPOSE
 Understand what each table represents and investigate issues before preparation.

 BEFORE YOU START
 Workbook 1 completed: seven core tables imported into the same database.
 Promotion records are optional and are checked in workbook 6.

 HOW TO WORK
 This workbook is read-only. Run one SELECT/WITH statement at a time.
 Record the evidence and a decision; a flag is not an automatic deletion rule.
 Text inside this comment or following -- is explanation, not an instruction to
 PostgreSQL. Select the complete SQL statement or marked transaction to run it.
 Read a question, attempt it, then compare with the supplied solution.
 Record your observations in SQL comments or your own working notes.
*/


-- ============================================================================
-- A. Inspect column names, order and PostgreSQL types
-- ============================================================================

SELECT table_name,ordinal_position,column_name,data_type,is_nullable
FROM information_schema.columns WHERE table_schema='journey'
ORDER BY table_name,ordinal_position;

-- ============================================================================
-- B. Inspect a few real rows from each core table
-- ============================================================================

-- transaction_data: read the column definitions in the HTML data dictionary.
SELECT * FROM journey.transaction_data LIMIT 5;

-- product: read the column definitions in the HTML data dictionary.
SELECT * FROM journey.product LIMIT 5;

-- hh_demographic: read the column definitions in the HTML data dictionary.
SELECT * FROM journey.hh_demographic LIMIT 5;

-- campaign_desc: read the column definitions in the HTML data dictionary.
SELECT * FROM journey.campaign_desc LIMIT 5;

-- campaign_table: read the column definitions in the HTML data dictionary.
SELECT * FROM journey.campaign_table LIMIT 5;

-- coupon: read the column definitions in the HTML data dictionary.
SELECT * FROM journey.coupon LIMIT 5;

-- coupon_redempt: read the column definitions in the HTML data dictionary.
SELECT * FROM journey.coupon_redempt LIMIT 5;

-- One transaction row is a product line, not a whole basket.
-- The household universe comes from purchases, not the partial demographic table.
-- Category identity uses department + commodity; category names can repeat.
-- DAYS/WEEKS are relative study indexes, not verified calendar dates.
-- SALES_VALUE is retailer receipts, not profit or necessarily customer cash paid.

-- ============================================================================
-- DQ01_keys: Are the proposed table keys unique?
-- ============================================================================

-- SQL concept: Quality
-- Composite keys describe combinations, not uniqueness of every individual column. Null key coverage is in results/column_profiles.md.

SELECT 'product' AS table_name, COUNT(*) AS rows,
       COUNT(DISTINCT product_id) AS distinct_keys FROM journey.product
UNION ALL SELECT 'hh_demographic',COUNT(*),COUNT(DISTINCT household_key) FROM journey.hh_demographic
UNION ALL SELECT 'campaign_desc',COUNT(*),COUNT(DISTINCT campaign) FROM journey.campaign_desc
UNION ALL SELECT 'campaign_table',COUNT(*),COUNT(DISTINCT (household_key,campaign)) FROM journey.campaign_table
UNION ALL SELECT 'coupon',COUNT(*),COUNT(DISTINCT (coupon_upc,product_id,campaign)) FROM journey.coupon
UNION ALL SELECT 'coupon_redempt',COUNT(*),COUNT(DISTINCT (household_key,day,coupon_upc,campaign)) FROM journey.coupon_redempt;

-- My result:
-- My interpretation:
-- Limitation / next question:

-- ============================================================================
-- DQ02_transaction_quality: Which transaction values need investigation?
-- ============================================================================

-- SQL concept: Quality
-- The quantity>100 flag is an inspection threshold, not a deletion rule. NUMERIC without a fixed scale preserves the source decimal precision.

SELECT COUNT(*) AS lines,
 COUNT(*) FILTER (WHERE quantity=0) AS zero_quantity,
 COUNT(*) FILTER (WHERE quantity<0) AS negative_quantity,
 COUNT(*) FILTER (WHERE quantity>100) AS quantity_above_100,
 COUNT(*) FILTER (WHERE sales_value=0) AS zero_sales,
 COUNT(*) FILTER (WHERE sales_value<0) AS negative_sales,
 COUNT(*) FILTER (WHERE retail_disc>0) AS positive_retail_discount,
 COUNT(*) FILTER (WHERE coupon_disc>0) AS positive_coupon_discount,
 COUNT(*) FILTER (WHERE coupon_match_disc>0) AS positive_match_discount,
 COUNT(*) FILTER (WHERE trans_time<0 OR trans_time>2359 OR trans_time%100>59) AS invalid_hhmm,
 COUNT(*) FILTER (WHERE scale(sales_value)>2) AS sales_scale_above_2,
 COUNT(*) FILTER (WHERE scale(retail_disc)>2) AS retail_discount_scale_above_2
FROM journey.transaction_data;

-- My result:
-- My interpretation:
-- Limitation / next question:

-- ============================================================================
-- DQ03_basket_grain: Does a basket belong to one household, day, store, week and time?
-- ============================================================================

-- SQL concept: Quality
-- Resolve inconsistent baskets before using MIN to carry basket attributes into the basket view.

WITH b AS (
 SELECT basket_id, COUNT(DISTINCT household_key) AS households,
 COUNT(DISTINCT day) AS days,COUNT(DISTINCT store_id) AS stores,
 COUNT(DISTINCT week_no) AS weeks,COUNT(DISTINCT trans_time) AS times
 FROM journey.transaction_data GROUP BY basket_id
)
SELECT COUNT(*) AS baskets,
 COUNT(*) FILTER (WHERE households<>1 OR days<>1 OR stores<>1 OR weeks<>1 OR times<>1) AS inconsistent_baskets
FROM b;

-- My result:
-- My interpretation:
-- Limitation / next question:

-- ============================================================================
-- DQ04_repeated_lines: Are repeated receipt lines present?
-- ============================================================================

-- SQL concept: Quality
-- A repeated basket/product pair can represent separate receipt lines. Preserve rows unless evidence supports a different rule.

WITH full_rows AS (
 SELECT COUNT(*) AS n FROM journey.transaction_data t GROUP BY t HAVING COUNT(*)>1
), pairs AS (
 SELECT COUNT(*) AS n FROM journey.transaction_data GROUP BY basket_id,product_id HAVING COUNT(*)>1
)
SELECT 'exact_full_row' AS repetition,COUNT(*) AS groups,COALESCE(SUM(n-1),0) AS additional_rows FROM full_rows
UNION ALL SELECT 'basket_product',COUNT(*),COALESCE(SUM(n-1),0) FROM pairs;

-- My result:
-- My interpretation:
-- Limitation / next question:

-- ============================================================================
-- DQ05_relationships: Which rows lack their expected related records?
-- ============================================================================

-- SQL concept: Quality
-- Demographic absence is expected partial coverage. Counts here are source rows, not distinct households.

SELECT 'transaction_without_product' AS issue, COUNT(*) AS rows
FROM journey.transaction_data t WHERE NOT EXISTS (SELECT 1 FROM journey.product p WHERE p.product_id=t.product_id)
UNION ALL
SELECT 'transaction_without_demographics', COUNT(*) FROM journey.transaction_data t
WHERE NOT EXISTS (SELECT 1 FROM journey.hh_demographic h WHERE h.household_key=t.household_key)
UNION ALL
SELECT 'assignment_without_campaign',COUNT(*) FROM journey.campaign_table a
WHERE NOT EXISTS (SELECT 1 FROM journey.campaign_desc c WHERE c.campaign=a.campaign)
UNION ALL
SELECT 'redemption_without_assignment',COUNT(*) FROM journey.coupon_redempt r
WHERE NOT EXISTS (SELECT 1 FROM journey.campaign_table a WHERE a.household_key=r.household_key AND a.campaign=r.campaign)
UNION ALL
SELECT 'redemption_without_coupon_campaign',COUNT(*) FROM journey.coupon_redempt r
WHERE NOT EXISTS (SELECT 1 FROM journey.coupon c WHERE c.coupon_upc=r.coupon_upc AND c.campaign=r.campaign)
UNION ALL
SELECT 'coupon_without_product',COUNT(*) FROM journey.coupon c
WHERE NOT EXISTS (SELECT 1 FROM journey.product p WHERE p.product_id=c.product_id)
UNION ALL
SELECT 'coupon_without_campaign',COUNT(*) FROM journey.coupon c
WHERE NOT EXISTS (SELECT 1 FROM journey.campaign_desc d WHERE d.campaign=c.campaign)
UNION ALL
SELECT 'assignment_without_observed_household',COUNT(*) FROM journey.campaign_table a
WHERE NOT EXISTS (SELECT 1 FROM journey.transaction_data t WHERE t.household_key=a.household_key);

-- My result:
-- My interpretation:
-- Limitation / next question:

-- ============================================================================
-- DQ06_campaign_windows: Are campaign and redemption windows internally consistent?
-- ============================================================================

-- SQL concept: Quality
-- All windows use inclusive day indexes. Records outside a window remain in the source tables.

SELECT 'campaign_end_before_start' AS issue,COUNT(*) AS rows FROM journey.campaign_desc WHERE end_day<start_day
UNION ALL
SELECT 'redemption_outside_campaign_window',COUNT(*) FROM journey.coupon_redempt r
JOIN journey.campaign_desc c USING(campaign) WHERE r.day NOT BETWEEN c.start_day AND c.end_day
UNION ALL
SELECT 'assignment_type_disagrees',COUNT(*) FROM journey.campaign_table a JOIN journey.campaign_desc c USING(campaign)
WHERE a.description IS DISTINCT FROM c.description;

-- My result:
-- My interpretation:
-- Limitation / next question:

-- ============================================================================
-- DQ07_week_coverage: Which observed weeks are complete seven-day periods?
-- ============================================================================

-- SQL concept: Quality
-- Do not invent a calendar start date or label weeks as real months.

SELECT week_no,MIN(day) AS first_day,MAX(day) AS last_day,COUNT(DISTINCT day) AS observed_days,
 COUNT(*) AS lines,COUNT(DISTINCT basket_id) AS baskets FROM journey.transaction_data
GROUP BY week_no ORDER BY week_no;

-- My result:
-- My interpretation:
-- Limitation / next question:

-- ============================================================================
-- DQ11_category_hierarchy: Which category labels occur in multiple departments?
-- ============================================================================

-- SQL concept: Quality
-- Shared labels are not automatically errors. Category identity in this project uses the department/category pair.

SELECT BTRIM(commodity_desc) AS commodity,COUNT(DISTINCT BTRIM(department)) AS department_count,
 STRING_AGG(DISTINCT BTRIM(department),'; ' ORDER BY BTRIM(department)) AS departments,
 COUNT(*) AS products FROM journey.product
WHERE BTRIM(commodity_desc) NOT IN ('','NO COMMODITY DESCRIPTION')
GROUP BY 1 HAVING COUNT(DISTINCT BTRIM(department))>1 ORDER BY commodity;

-- My result:
-- My interpretation:
-- Limitation / next question:

-- ============================================================================
-- DQ12_anomaly_context: Which categories contain the flagged transaction values?
-- ============================================================================

-- SQL concept: Quality
-- Flags overlap. Category context guides interpretation; it does not by itself establish quantity measurement units.

SELECT COALESCE(NULLIF(BTRIM(p.department),''),'Unknown') AS department,
 COALESCE(NULLIF(BTRIM(p.commodity_desc),''),'Unknown') AS commodity,
 COUNT(*) AS flagged_lines,COUNT(*) FILTER(WHERE quantity=0) AS zero_quantity,
 COUNT(*) FILTER(WHERE quantity>100) AS quantity_above_100,
 COUNT(*) FILTER(WHERE sales_value=0) AS zero_sales,
 COUNT(*) FILTER(WHERE retail_disc>0) AS positive_retail_discount,
 MAX(quantity) AS maximum_quantity,ROUND(SUM(sales_value),2) AS flagged_line_sales
FROM journey.transaction_data t LEFT JOIN journey.product p USING(product_id)
WHERE quantity=0 OR quantity>100 OR sales_value=0 OR retail_disc>0
GROUP BY 1,2 ORDER BY flagged_lines DESC,department,commodity;

-- My result:
-- My interpretation:
-- Limitation / next question:

-- ============================================================================
-- DQ13_observation_boundaries: When are households first and last observed purchasing?
-- ============================================================================

-- SQL concept: Quality
-- These are observed purchase boundaries, not verified panel entry/exit, acquisition dates or churn.

WITH h AS (
 SELECT household_key,MIN(week_no) AS first_observed_week,MAX(week_no) AS last_observed_week
 FROM journey.transaction_data GROUP BY household_key
)
SELECT 'first_observed_purchase' AS boundary,first_observed_week AS week_no,COUNT(*) AS households
FROM h GROUP BY first_observed_week
UNION ALL SELECT 'last_observed_purchase',last_observed_week,COUNT(*) FROM h GROUP BY last_observed_week
ORDER BY boundary,week_no;

-- My result:
-- My interpretation:
-- Limitation / next question:

-- ============================================================================
-- DQ08_categories — core categories only; promotion codes are in workbook 6
-- ============================================================================

SELECT 'marital_status_code' AS field,marital_status_code AS value,COUNT(*) AS rows FROM journey.hh_demographic GROUP BY 2
UNION ALL SELECT 'brand',brand,COUNT(*) FROM journey.product GROUP BY 2
ORDER BY field,value;

-- NEXT: read the preparation rules, then open 03_DATA_PREPARATION.sql.
