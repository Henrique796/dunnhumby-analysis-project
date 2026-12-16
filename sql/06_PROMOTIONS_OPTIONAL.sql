/*
===============================================================================
 DUNNHUMBY SQL WORKBOOK 6 OF 6 — PROMOTIONS — OPTIONAL
 PostgreSQL / pgAdmin Query Tool. This entire file is SQL plus explanatory comments.
===============================================================================
 PURPOSE
 Import promotion states, validate their keys and explore recorded promotion context.

 BEFORE YOU START
 Workbooks 1-5 completed. causal_data exists but has not yet been imported.
 The file contains 36,786,524 records and this step may take longer.

 HOW TO WORK
 Run the import transaction only once, then the SELECT statements individually.
 If causal_data is already imported, skip A after verifying its count.
 Never treat a missing promotion match as proof that no promotion occurred.
 Text inside this comment or following -- is explanation, not an instruction to
 PostgreSQL. Select the complete SQL statement or marked transaction to run it.
 Read a question, attempt it, then compare with the supplied solution.
 Record your observations in SQL comments or your own working notes.
*/


-- ============================================================================
-- A. Import causal_data — optional; run complete transaction once
-- ============================================================================

-- If COPY cannot read the path, run ROLLBACK; and use pgAdmin Import/Export Data.
BEGIN;
DO $$ BEGIN
 IF EXISTS(SELECT 1 FROM journey.causal_data) THEN RAISE EXCEPTION 'A target table already contains records. Do not repeat this import.'; END IF;
END $$;

COPY journey.causal_data (product_id, store_id, week_no, display, mailer)
FROM 'C:/Users/gotss/Desktop/Dados/causal_data.csv'
WITH (FORMAT CSV, HEADER TRUE, ENCODING 'UTF8');

DO $$ BEGIN
 IF (SELECT COUNT(*) FROM journey.causal_data) <> 36786524 THEN RAISE EXCEPTION 'Unexpected row count for causal_data; review the source file.'; END IF;
END $$;
COMMIT;

-- ============================================================================
-- B. Verify source count and observed promotion codes
-- ============================================================================

SELECT COUNT(*) AS records,MIN(week_no) AS first_week,MAX(week_no) AS last_week,COUNT(DISTINCT store_id) AS stores FROM journey.causal_data;
SELECT 'display' AS field,display AS value,COUNT(*) AS rows FROM journey.causal_data GROUP BY 2
UNION ALL SELECT 'mailer',mailer,COUNT(*) FROM journey.causal_data GROUP BY 2 ORDER BY field,value;

-- ============================================================================
-- DQ09_promotion_grain: Is product/store/week unique in the promotion file?
-- ============================================================================

-- SQL concept: Quality
-- Full-file check; may be slower. The promotion example aggregates to one cell before joining.

WITH cells AS (
 SELECT product_id,store_id,week_no,COUNT(*) AS n,
 COUNT(DISTINCT (display,mailer)) AS promotion_variants
 FROM journey.causal_data GROUP BY product_id,store_id,week_no
)
SELECT COUNT(*) AS product_store_week_cells,SUM(n) AS source_rows,
 COUNT(*) FILTER (WHERE n>1) AS repeated_keys,
 COALESCE(SUM(n-1),0) AS rows_above_key_grain,
 COALESCE(SUM(n-promotion_variants),0) AS additional_identical_rows,
 COUNT(*) FILTER (WHERE promotion_variants>1) AS keys_with_multiple_promotion_states
FROM cells;

-- My result:
-- My interpretation:
-- Limitation / next question:

-- ============================================================================
-- Q15_promotion_extension: How do sales-positive product/store/week cells differ by recorded promotion status?
-- ============================================================================

-- SQL concept: Optional advanced extension
-- Limited to weeks 9-21. Missing promo matches stay unknown. Means exclude zero-sales cells and reflect different products/stores, so they do not measure promotional lift or effectiveness.

WITH sales_cells AS (
 SELECT product_id,store_id,week_no,SUM(sales_value) AS retailer_sales
 FROM journey.transaction_data WHERE week_no BETWEEN 9 AND 21 GROUP BY 1,2,3 HAVING SUM(sales_value)>0
), promotion_cells AS (
 SELECT product_id,store_id,week_no,BOOL_OR(display<>'0') AS displayed,BOOL_OR(mailer<>'0') AS mailed
 FROM journey.causal_data WHERE week_no BETWEEN 9 AND 21 GROUP BY 1,2,3
), labelled AS (
 SELECT s.*,CASE WHEN p.product_id IS NULL THEN 'No matching promotion record'
 WHEN displayed AND mailed THEN 'Display and mailer'
 WHEN displayed THEN 'Display only' WHEN mailed THEN 'Mailer only' ELSE 'Neither recorded' END AS status
 FROM sales_cells s LEFT JOIN promotion_cells p USING(product_id,store_id,week_no)
)
SELECT status,COUNT(*) AS sales_positive_cells,ROUND(SUM(retailer_sales),2) AS retailer_sales,
 ROUND(AVG(retailer_sales),2) AS mean_sales_per_sales_positive_cell
FROM labelled GROUP BY status ORDER BY status;

-- My result:
-- My interpretation:
-- Limitation / next question:

-- END: document the limited store/week coverage and the conditional sales-positive population.
