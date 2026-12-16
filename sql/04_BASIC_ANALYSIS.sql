/*
===============================================================================
 DUNNHUMBY SQL WORKBOOK 4 OF 6 — BASIC ANALYSIS
 PostgreSQL / pgAdmin Query Tool. This entire file is SQL plus explanatory comments.
===============================================================================
 PURPOSE
 Establish the purchasing baseline and answer the first five business questions.

 BEFORE YOU START
 Workbooks 1-3 completed in the same PostgreSQL database.

 HOW TO WORK
 This workbook is read-only. Select one complete question query at a time.
 Compare results with results/Q01_...csv etc. Write your own interpretation.
 Do not select only the final SELECT when a query starts with WITH.
 Text inside this comment or following -- is explanation, not an instruction to
 PostgreSQL. Select the complete SQL statement or marked transaction to run it.
 Read a question, attempt it, then compare with the supplied solution.
 Record your observations in SQL comments or your own working notes.
*/


-- ============================================================================
-- Q01_headline: What is the size and purchasing activity of this sample?
-- ============================================================================

-- SQL concept: Basic
-- Sales measure retailer receipts, not profit. The households are the observed sample, not the retailer's entire customer base.

SELECT COUNT(*) AS receipt_lines,COUNT(DISTINCT household_key) AS households,
 COUNT(DISTINCT basket_id) AS baskets,COUNT(DISTINCT product_id) AS purchased_products,
 COUNT(DISTINCT store_id) AS stores,MIN(day) AS first_day,MAX(day) AS last_day,
 ROUND(SUM(sales_value),2) AS retailer_sales,
 ROUND(SUM(sales_value)/NULLIF(COUNT(DISTINCT basket_id),0),2) AS average_basket_sales
FROM journey.transaction_data;

-- My result:
-- My interpretation:
-- Limitation / next question:

-- ============================================================================
-- Q02_weekly_activity: How do purchasing activity and sales vary by week?
-- ============================================================================

-- SQL concept: Basic
-- Inspect endpoint weeks before comparing their totals with full weeks.

SELECT week_no,COUNT(DISTINCT day) AS observed_days,COUNT(DISTINCT household_key) AS active_households,
 COUNT(DISTINCT basket_id) AS baskets,ROUND(SUM(sales_value),2) AS retailer_sales
FROM journey.transaction_data GROUP BY week_no ORDER BY week_no;

-- My result:
-- My interpretation:
-- Limitation / next question:

-- ============================================================================
-- Q03_departments: Which departments contribute the most retailer sales?
-- ============================================================================

-- SQL concept: Basic joins
-- Unknown descriptions remain visible. A basket can contain several departments, so department basket counts are not additive.

SELECT department,COUNT(*) AS lines,COUNT(DISTINCT basket_id) AS baskets,
 ROUND(SUM(sales_value),2) AS retailer_sales,
 ROUND(100.0*SUM(sales_value)/NULLIF(SUM(SUM(sales_value)) OVER (),0),2) AS sales_share_pct
FROM journey_analysis.lines GROUP BY department ORDER BY SUM(sales_value) DESC,department;

-- My result:
-- My interpretation:
-- Limitation / next question:

-- ============================================================================
-- Q04_basket_distribution: What does a typical basket look like?
-- ============================================================================

-- SQL concept: Intermediate aggregation
-- Line count and distinct products avoid treating all quantity values as comparable physical units.

SELECT COUNT(*) AS baskets,ROUND(AVG(retailer_sales),2) AS mean_basket_sales,
 ROUND((PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY retailer_sales))::numeric,2) AS median_basket_sales,
 ROUND((PERCENTILE_CONT(0.9) WITHIN GROUP (ORDER BY retailer_sales))::numeric,2) AS p90_basket_sales,
 ROUND(AVG(line_count),2) AS mean_lines,ROUND(AVG(distinct_products),2) AS mean_distinct_products
FROM journey_analysis.baskets;

-- My result:
-- My interpretation:
-- Limitation / next question:

-- ============================================================================
-- Q05_hourly_activity: At which hours do baskets occur?
-- ============================================================================

-- SQL concept: Basic expressions
-- Integer division extracts the hour only after validating the HHMM encoding. This dataset does not identify a timezone.

SELECT trans_time/100 AS hour,COUNT(*) AS baskets,ROUND(SUM(retailer_sales),2) AS retailer_sales,
 ROUND(AVG(retailer_sales),2) AS mean_basket_sales
FROM journey_analysis.baskets
WHERE trans_time BETWEEN 0 AND 2359 AND trans_time%100 BETWEEN 0 AND 59
GROUP BY 1 ORDER BY 1;

-- My result:
-- My interpretation:
-- Limitation / next question:

-- NEXT: open 05_ADVANCED_ANALYSIS.sql.
