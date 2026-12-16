/*
===============================================================================
 DUNNHUMBY SQL WORKBOOK 5 OF 6 — ADVANCED ANALYSIS
 PostgreSQL / pgAdmin Query Tool. This entire file is SQL plus explanatory comments.
===============================================================================
 PURPOSE
 Develop trends, household comparisons, campaign participation and basket affinity.

 BEFORE YOU START
 Workbooks 1-4 completed. The prepared/reporting views must exist.
 This workbook does not require the large causal_data import.

 HOW TO WORK
 This workbook is read-only. Work through one business question at a time.
 State the output unit and denominator, then explain the result and limitation.
 Questions are grouped by topic; their Q IDs match the saved reference CSVs.
 Text inside this comment or following -- is explanation, not an instruction to
 PostgreSQL. Select the complete SQL statement or marked transaction to run it.
 Read a question, attempt it, then compare with the supplied solution.
 Record your observations in SQL comments or your own working notes.
*/


-- ============================================================================
-- A. Weekly trends and sales decomposition
-- ============================================================================


-- ============================================================================
-- Q07_weekly_change: How much do sales change between adjacent observed weeks?
-- ============================================================================

-- SQL concept: Window functions
-- Growth is suppressed for incomplete or nonadjacent weeks rather than treating missing coverage as zero demand.

WITH weekly AS (
 SELECT week_no,COUNT(DISTINCT day) AS observed_days,SUM(sales_value) AS sales
 FROM journey.transaction_data GROUP BY week_no
), compared AS (
 SELECT *,LAG(week_no) OVER (ORDER BY week_no) AS previous_week,
 LAG(observed_days) OVER (ORDER BY week_no) AS previous_days,
 LAG(sales) OVER (ORDER BY week_no) AS previous_sales FROM weekly
)
SELECT week_no,observed_days,ROUND(sales,2) AS retailer_sales,
 CASE WHEN week_no=previous_week+1 AND observed_days=7 AND previous_days=7
 THEN ROUND(100.0*(sales-previous_sales)/NULLIF(previous_sales,0),2) END AS full_week_growth_pct
FROM compared ORDER BY week_no;

-- My result:
-- My interpretation:
-- Limitation / next question:

-- ============================================================================
-- Q08_rolling_sales: What is the four-week sales trend across complete weeks?
-- ============================================================================

-- SQL concept: Window frames
-- A window frame counts rows. Explicit checks ensure these four rows represent four consecutive complete weeks.

WITH weekly AS (
 SELECT week_no,COUNT(DISTINCT day) AS observed_days,SUM(sales_value) AS sales
 FROM journey.transaction_data GROUP BY week_no
), rolling AS (
 SELECT *,COUNT(*) OVER w AS frame_weeks,MIN(week_no) OVER w AS frame_start,
 MIN(observed_days) OVER w AS minimum_days,AVG(sales) OVER w AS average_sales
 FROM weekly WINDOW w AS (ORDER BY week_no ROWS BETWEEN 3 PRECEDING AND CURRENT ROW)
)
SELECT week_no,ROUND(sales,2) AS retailer_sales,
 CASE WHEN frame_weeks=4 AND week_no-frame_start=3 AND minimum_days=7
 THEN ROUND(average_sales,2) END AS four_full_week_average
FROM rolling ORDER BY week_no;

-- My result:
-- My interpretation:
-- Limitation / next question:

-- ============================================================================
-- Q09_category_ranking: What are the three highest-selling categories within each department?
-- ============================================================================

-- SQL concept: CTEs and ranking
-- ROW_NUMBER returns at most three categories per department. Category name breaks sales ties deterministically.

WITH totals AS (
 SELECT department,commodity,SUM(sales_value) AS sales FROM journey_analysis.lines GROUP BY 1,2
), ranked AS (
 SELECT *,ROW_NUMBER() OVER (PARTITION BY department ORDER BY sales DESC,commodity) AS category_rank
 FROM totals
)
SELECT department,category_rank,commodity,ROUND(sales,2) AS retailer_sales
FROM ranked WHERE category_rank<=3 ORDER BY department,category_rank;

-- My result:
-- My interpretation:
-- Limitation / next question:

-- ============================================================================
-- Q16_sales_decomposition: Does weekly sales variation accompany household activity, visit frequency or basket value?
-- ============================================================================

-- SQL concept: Metric decomposition
-- Sales = active households × baskets per active household × sales per basket, before display rounding. This is an accounting identity, not proof of causal drivers. Partial weeks stay labelled.

WITH weekly AS (
 SELECT week_no,COUNT(DISTINCT household_key) AS active_households,COUNT(*) AS baskets,SUM(retailer_sales) AS sales
 FROM journey_analysis.baskets GROUP BY week_no
)
SELECT w.week_no,d.observed_days,w.active_households,w.baskets,
 ROUND(w.baskets::numeric/NULLIF(w.active_households,0),3) AS baskets_per_active_household,
 ROUND(w.sales/NULLIF(w.baskets,0),2) AS sales_per_basket,ROUND(w.sales,2) AS retailer_sales,
 ROUND(w.active_households*(w.baskets::numeric/NULLIF(w.active_households,0))*(w.sales/NULLIF(w.baskets,0)),2) AS reconstructed_sales
FROM weekly w JOIN journey_analysis.study_weeks d USING(week_no) ORDER BY week_no;

-- My result:
-- My interpretation:
-- Limitation / next question:

-- ============================================================================
-- B. Household activity, category change and sensitivity
-- ============================================================================


-- ============================================================================
-- Q06_demographics: How does household purchasing differ across recorded income bands?
-- ============================================================================

-- SQL concept: Intermediate joins
-- Households are aggregated before the join, so frequent shoppers do not receive extra weight in the household mean. Associations are descriptive.

SELECT CASE WHEN d.household_key IS NULL THEN 'Demographics unavailable' ELSE d.income_desc END AS income_band,
 COUNT(*) AS households,ROUND(AVG(h.retailer_sales),2) AS mean_sales_per_household,
 ROUND(AVG(h.baskets),2) AS mean_baskets_per_household,
 ROUND(SUM(h.retailer_sales),2) AS retailer_sales
FROM journey_analysis.households h LEFT JOIN journey.hh_demographic d USING(household_key)
GROUP BY 1 ORDER BY income_band;

-- My result:
-- My interpretation:
-- Limitation / next question:

-- ============================================================================
-- Q21_demographic_selection: How does recorded purchasing differ between households with and without demographics?
-- ============================================================================

-- SQL concept: Coverage diagnostics
-- Differences show why observed demographic groups should not automatically represent all households. Purchasing differences do not establish why demographic data is missing.

SELECT d.household_key IS NOT NULL AS demographics_available,COUNT(*) AS households,
 ROUND(AVG(h.retailer_sales),2) AS mean_sales,ROUND((PERCENTILE_CONT(0.5) WITHIN GROUP(ORDER BY h.retailer_sales))::numeric,2) AS median_sales,
 ROUND(AVG(h.baskets),2) AS mean_baskets,ROUND(AVG(h.first_observed_day),2) AS mean_first_observed_day,
 ROUND(AVG(h.last_observed_day),2) AS mean_last_observed_day
FROM journey_analysis.households h LEFT JOIN journey.hh_demographic d USING(household_key)
GROUP BY 1 ORDER BY 1;

-- My result:
-- My interpretation:
-- Limitation / next question:

-- ============================================================================
-- Q10_household_change: Which households increase or reduce purchases across recent adjacent full periods?
-- ============================================================================

-- SQL concept: Multiple CTEs
-- Uses weeks 76-88 versus 89-101 for these files. All observed households remain, including zero purchases. Recent windows reduce early ramp-up but do not establish equal observation or explain changes causally.

SELECT h.household_key,p.earlier_start_week,p.earlier_end_week,p.later_start_week,p.later_end_week,
 ROUND(earlier_sales,2) AS earlier_13_week_sales,ROUND(later_sales,2) AS later_13_week_sales,
 ROUND(later_sales-earlier_sales,2) AS sales_change,
 ROUND(100.0*(later_sales-earlier_sales)/NULLIF(earlier_sales,0),2) AS change_pct
FROM journey_analysis.household_period_sales h CROSS JOIN journey_analysis.comparison_periods p
ORDER BY later_sales-earlier_sales DESC,household_key;

-- My result:
-- My interpretation:
-- Limitation / next question:

-- ============================================================================
-- Q17_repeat_intervals: How often do observed households return, and how long are the recorded gaps?
-- ============================================================================

-- SQL concept: LAG and household aggregation
-- The first basket has no preceding interval. Same-day returns count as zero-day gaps. These are observed in-retailer purchases; censored endpoints and shopping elsewhere limit interpretation.

WITH sequenced AS (
 SELECT *,day-LAG(day) OVER(PARTITION BY household_key ORDER BY day,trans_time,basket_id) AS gap_days
 FROM journey_analysis.baskets
)
SELECT household_key,COUNT(*) AS baskets,COUNT(gap_days) AS observed_intervals,
 MIN(day) AS first_observed_day,MAX(day) AS last_observed_day,MAX(day)-MIN(day) AS observed_purchase_span_days,
 COUNT(*) FILTER(WHERE gap_days=0) AS same_day_intervals,
 ROUND(AVG(gap_days),2) AS mean_gap_days,
 PERCENTILE_CONT(0.5) WITHIN GROUP(ORDER BY gap_days) AS median_gap_days,MAX(gap_days) AS maximum_gap_days
FROM sequenced GROUP BY household_key ORDER BY household_key;

-- My result:
-- My interpretation:
-- Limitation / next question:

-- ============================================================================
-- Q18_category_contribution: Which categories accompany increasing or decreasing household sales?
-- ============================================================================

-- SQL concept: Cohorts and additive contributions
-- Uses the same recent periods and household direction as Q10. All receipt categories remain, so category changes reconcile to household changes. Grouping by the observed outcome is descriptive, not a causal explanation.

WITH directions AS (
 SELECT household_key,CASE WHEN later_sales>earlier_sales THEN 'increasing'
 WHEN later_sales<earlier_sales THEN 'decreasing' ELSE 'unchanged' END AS direction
 FROM journey_analysis.household_period_sales
), category_totals AS (
 SELECT l.household_key,l.department,l.commodity,
 COALESCE(SUM(l.sales_value) FILTER(WHERE l.week_no BETWEEN p.earlier_start_week AND p.earlier_end_week),0) AS earlier_sales,
 COALESCE(SUM(l.sales_value) FILTER(WHERE l.week_no BETWEEN p.later_start_week AND p.later_end_week),0) AS later_sales
 FROM journey_analysis.lines l CROSS JOIN journey_analysis.comparison_periods p
 WHERE l.week_no BETWEEN p.earlier_start_week AND p.later_end_week GROUP BY 1,2,3
), grouped AS (
 SELECT d.direction,c.department,c.commodity,COUNT(*) AS households_with_category_purchases,
 SUM(c.earlier_sales) AS earlier_sales,SUM(c.later_sales) AS later_sales,
 SUM(c.later_sales-c.earlier_sales) AS sales_change
 FROM category_totals c JOIN directions d USING(household_key) GROUP BY 1,2,3
)
SELECT direction,department,commodity,households_with_category_purchases,
 ROUND(earlier_sales,2) AS earlier_sales,ROUND(later_sales,2) AS later_sales,ROUND(sales_change,2) AS sales_change,
 ROW_NUMBER() OVER(PARTITION BY direction ORDER BY ABS(sales_change) DESC,department,commodity) AS absolute_change_rank
FROM grouped ORDER BY direction,absolute_change_rank;

-- My result:
-- My interpretation:
-- Limitation / next question:

-- ============================================================================
-- Q20_sensitivity: How do comparison length and zero-quantity treatment affect the recorded sales comparison?
-- ============================================================================

-- SQL concept: Scenario analysis
-- All observed households enter each scenario, including zero purchases. Positive-quantity treatment is a sensitivity scenario, not the default cleaning rule. Require complete seven-day weeks throughout both windows.

WITH endpoint AS (SELECT MAX(week_no) AS end_week FROM journey_analysis.study_weeks WHERE observed_days=7),
scenarios AS (
 SELECT e.end_week,w.window_weeks,p.policy FROM endpoint e CROSS JOIN(VALUES(13),(26)) w(window_weeks)
 CROSS JOIN(VALUES('all_source_lines'),('positive_quantity_only')) p(policy)
), totals AS (
 SELECT s.window_weeks,s.policy,s.end_week,t.household_key,
 COALESCE(SUM(t.sales_value) FILTER(WHERE t.week_no BETWEEN s.end_week-2*s.window_weeks+1 AND s.end_week-s.window_weeks),0) AS earlier_sales,
 COALESCE(SUM(t.sales_value) FILTER(WHERE t.week_no BETWEEN s.end_week-s.window_weeks+1 AND s.end_week),0) AS later_sales
 FROM scenarios s JOIN journey.transaction_data t ON t.week_no BETWEEN s.end_week-2*s.window_weeks+1 AND s.end_week
 AND(s.policy='all_source_lines' OR t.quantity>0) GROUP BY 1,2,3,4
), all_households AS (
 SELECT s.*,h.household_key,COALESCE(t.earlier_sales,0) AS earlier_sales,COALESCE(t.later_sales,0) AS later_sales
 FROM scenarios s CROSS JOIN journey_analysis.households h LEFT JOIN totals t
 ON t.household_key=h.household_key AND t.window_weeks=s.window_weeks AND t.policy=s.policy
)
SELECT window_weeks,policy,end_week-2*window_weeks+1 AS earlier_start_week,end_week-window_weeks AS earlier_end_week,
 end_week-window_weeks+1 AS later_start_week,end_week AS later_end_week,
 COUNT(*) AS households,COUNT(*) FILTER(WHERE later_sales>earlier_sales) AS increasing_households,
 COUNT(*) FILTER(WHERE later_sales<earlier_sales) AS decreasing_households,
 COUNT(*) FILTER(WHERE later_sales=earlier_sales) AS unchanged_households,
 COUNT(*) FILTER(WHERE earlier_sales=0) AS zero_baseline_households,
 ROUND(SUM(earlier_sales),2) AS earlier_sales,ROUND(SUM(later_sales),2) AS later_sales,
 ROUND(100.0*(SUM(later_sales)-SUM(earlier_sales))/NULLIF(SUM(earlier_sales),0),2) AS aggregate_change_pct
FROM all_households GROUP BY window_weeks,policy,end_week ORDER BY window_weeks,policy;

-- My result:
-- My interpretation:
-- Limitation / next question:

-- ============================================================================
-- Q22_category_penetration: Which grocery categories reach and repeatedly appear among observed grocery-buying households?
-- ============================================================================

-- SQL concept: Distinct units and conditional rates
-- Penetration denominator is households with any eligible grocery purchase. Repeat means purchases on at least two observed days; it is not a follow-up-adjusted repurchase probability.

WITH household_categories AS (
 SELECT household_key,department,commodity,COUNT(DISTINCT day) AS purchase_days
 FROM journey_prepared.lines WHERE is_grocery_purchase GROUP BY 1,2,3
), population AS (SELECT COUNT(DISTINCT household_key) AS grocery_households FROM household_categories)
SELECT department,commodity,COUNT(*) AS category_buying_households,p.grocery_households,
 ROUND(100.0*COUNT(*)/NULLIF(p.grocery_households,0),2) AS household_penetration_pct,
 COUNT(*) FILTER(WHERE purchase_days>=2) AS households_buying_on_multiple_days,
 ROUND(100.0*COUNT(*) FILTER(WHERE purchase_days>=2)/NULLIF(COUNT(*),0),2) AS observed_repeat_day_buyer_pct
FROM household_categories CROSS JOIN population p GROUP BY department,commodity,p.grocery_households
ORDER BY COUNT(*) DESC,department,commodity;

-- My result:
-- My interpretation:
-- Limitation / next question:

-- ============================================================================
-- C. Campaign participation — descriptive associations
-- ============================================================================


-- ============================================================================
-- Q11_campaign_participation: Which campaigns have higher observed household redemption participation?
-- ============================================================================

-- SQL concept: EXISTS and denominators
-- This is household participation among assigned households, not redeemed coupons divided by issued coupons. Incomplete campaigns have no full-period rate.

WITH bounds AS (SELECT MIN(day) AS first_day,MAX(day) AS last_day FROM journey.transaction_data),
assigned AS (
 SELECT c.campaign,c.description,c.start_day,c.end_day,a.household_key,
 EXISTS (SELECT 1 FROM journey.coupon_redempt r WHERE r.campaign=a.campaign
 AND r.household_key=a.household_key AND r.day BETWEEN c.start_day AND c.end_day
 AND r.day BETWEEN b.first_day AND b.last_day) AS redeemed,
 c.start_day>=b.first_day AND c.end_day<=b.last_day AS fully_observed
 FROM journey.campaign_table a JOIN journey.campaign_desc c USING(campaign) CROSS JOIN bounds b
)
SELECT campaign,description,start_day,end_day,fully_observed,COUNT(*) AS assigned_households,
 COUNT(*) FILTER (WHERE redeemed) AS observed_redeeming_households,
 CASE WHEN fully_observed THEN ROUND(100.0*COUNT(*) FILTER (WHERE redeemed)/NULLIF(COUNT(*),0),2) END
 AS complete_campaign_household_redemption_pct
FROM assigned GROUP BY campaign,description,start_day,end_day,fully_observed ORDER BY campaign;

-- My result:
-- My interpretation:
-- Limitation / next question:

-- ============================================================================
-- Q12_campaign_comparison: How do assigned households' sales differ before and during a campaign?
-- ============================================================================

-- SQL concept: Time windows and conditional aggregation
-- Equal windows and zero-purchase households are retained. Targeting, overlapping campaigns, seasonality and other changes prevent a causal interpretation.

WITH bounds AS (SELECT MIN(day) AS first_day,MAX(day) AS last_day FROM journey.transaction_data),
eligible AS (
 SELECT c.* FROM journey.campaign_desc c CROSS JOIN bounds b
 WHERE c.start_day-28>=b.first_day AND c.start_day+27<=b.last_day AND c.start_day+27<=c.end_day
), household_windows AS (
 SELECT a.campaign,a.household_key,
 COALESCE(SUM(d.retailer_sales) FILTER (WHERE d.day BETWEEN c.start_day-28 AND c.start_day-1),0) AS before_sales,
 COALESCE(SUM(d.retailer_sales) FILTER (WHERE d.day BETWEEN c.start_day AND c.start_day+27),0) AS during_sales
 FROM eligible c JOIN journey.campaign_table a USING(campaign)
 LEFT JOIN journey_analysis.daily_sales d ON d.household_key=a.household_key
 AND d.day BETWEEN c.start_day-28 AND c.start_day+27
 GROUP BY a.campaign,a.household_key
)
SELECT campaign,COUNT(*) AS assigned_households,ROUND(AVG(before_sales),2) AS mean_sales_previous_28_days,
 ROUND(AVG(during_sales),2) AS mean_sales_first_28_campaign_days,
 ROUND(AVG(during_sales-before_sales),2) AS mean_sales_difference,
 ROUND(100.0*(SUM(during_sales)-SUM(before_sales))/NULLIF(SUM(before_sales),0),2) AS aggregate_change_pct
FROM household_windows GROUP BY campaign ORDER BY campaign;

-- My result:
-- My interpretation:
-- Limitation / next question:

-- ============================================================================
-- D. Exploratory household groups and grocery basket affinity
-- ============================================================================


-- ============================================================================
-- Q13_rfm: How can the observed households be scored by recency, frequency and sales?
-- ============================================================================

-- SQL concept: Analytical windows
-- Scores are relative to this sample. NTILE can split ties; these are neither churn probabilities nor lifetime-value estimates.

SELECT household_key,recency_days,baskets,ROUND(retailer_sales,2) AS retailer_sales,
 recency_score,frequency_score,monetary_score FROM journey_analysis.rfm_scores ORDER BY household_key;

-- My result:
-- My interpretation:
-- Limitation / next question:

-- ============================================================================
-- Q19_rfm_segments: How large are the exploratory household groups and what purchasing do they represent?
-- ============================================================================

-- SQL concept: Segmentation and interpretation
-- Declared exploratory R/F group rules accompany the full RFM scores. Groups are within-sample descriptions; no group is labelled churned or guaranteed to respond to marketing.

WITH labelled AS (
 SELECT *,CASE WHEN recency_score>=4 AND frequency_score>=4 THEN 'Recent, frequent'
 WHEN recency_score<=2 AND frequency_score>=4 THEN 'Less recent, frequent'
 WHEN recency_score>=4 AND frequency_score<=2 THEN 'Recent, less frequent'
 ELSE 'Other score combinations' END AS segment FROM journey_analysis.rfm_scores
)
SELECT segment,COUNT(*) AS households,ROUND(100.0*COUNT(*)/SUM(COUNT(*)) OVER(),2) AS household_share_pct,
 ROUND(SUM(retailer_sales),2) AS retailer_sales,
 ROUND(100.0*SUM(retailer_sales)/NULLIF(SUM(SUM(retailer_sales)) OVER(),0),2) AS sales_share_pct,
 ROUND(AVG(baskets),2) AS mean_baskets,ROUND(AVG(recency_days),2) AS mean_recency_days
FROM labelled GROUP BY segment ORDER BY SUM(retailer_sales) DESC;

-- My result:
-- My interpretation:
-- Limitation / next question:

-- ============================================================================
-- Q14_basket_affinity: Which grocery category pairs occur together in eligible baskets?
-- ============================================================================

-- SQL concept: Self joins and association metrics
-- Top ten eligible department/category pairs, at least 100 shared baskets. Support/lift use all eligible grocery baskets, including those outside the top ten. Declared special categories are excluded by the documented scope.

WITH basket_categories AS MATERIALIZED (
 SELECT DISTINCT basket_id,department,commodity FROM journey_prepared.lines WHERE is_grocery_purchase
), category_counts AS (
 SELECT department,commodity,COUNT(*) AS baskets FROM basket_categories GROUP BY 1,2
), top_categories AS (SELECT * FROM category_counts ORDER BY baskets DESC,department,commodity LIMIT 10),
selected AS MATERIALIZED (
 SELECT b.* FROM basket_categories b JOIN top_categories t USING(department,commodity)
), pairs AS (
 SELECT a.department AS department_a,a.commodity AS category_a,b.department AS department_b,b.commodity AS category_b,
 COUNT(*) AS pair_baskets FROM selected a JOIN selected b ON a.basket_id=b.basket_id
 AND ROW(a.department,a.commodity)<ROW(b.department,b.commodity) GROUP BY 1,2,3,4
), population AS (SELECT COUNT(DISTINCT basket_id) AS eligible_baskets FROM basket_categories)
SELECT p.department_a,p.category_a,p.department_b,p.category_b,p.pair_baskets,
 a.baskets AS category_a_baskets,b.baskets AS category_b_baskets,n.eligible_baskets,
 ROUND(100.0*p.pair_baskets/NULLIF(n.eligible_baskets,0),2) AS support_pct,
 ROUND(100.0*p.pair_baskets/NULLIF(a.baskets,0),2) AS confidence_a_to_b_pct,
 ROUND(p.pair_baskets::numeric*n.eligible_baskets/NULLIF(a.baskets::numeric*b.baskets,0),3) AS lift
FROM pairs p JOIN category_counts a ON a.department=p.department_a AND a.commodity=p.category_a
JOIN category_counts b ON b.department=p.department_b AND b.commodity=p.category_b CROSS JOIN population n
WHERE p.pair_baskets>=100 ORDER BY lift DESC,pair_baskets DESC,department_a,category_a,department_b,category_b;

-- My result:
-- My interpretation:
-- Limitation / next question:

-- FINISH: select three supported findings and document evidence, interpretation,
-- proposed follow-up and limitations in docs/business_findings.md.
-- Workbook 6 is an optional promotion extension, not a prerequisite for this work.
