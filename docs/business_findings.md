# Business findings and interpretation

Prepared on 15 December 2026 from the saved, independently validated PostgreSQL reference results. This report was drafted by the assistant. It does not claim that the learner has already executed or personally reviewed every query. Review the calculations and interpretations before presenting them as your own portfolio analysis.

## Business objective and population

Describe purchasing patterns, household engagement and recorded campaign participation in a historical retail sample. The data covers 2,500 observed households and relative study days 1-711. Findings concern the sample, not all of the retailer's activity or current performance.

All amounts below are the dataset's dollar-denominated retailer receipts. SALES_VALUE is not profit and can differ from customer cash paid when manufacturer coupons apply. Preparation and metric rules remain in the companion documentation.

## Three main findings

| Finding | Measured evidence | What it means |
| --- | --- | --- |
| A single average does not describe the typical basket well | Mean $29.14; median $17.07; P90 $70.65 | Report the median and spread alongside the mean when describing purchase occasions. |
| Recorded sales growth depends on the comparison period | +5.40% across adjacent 13-week periods; +2.56% across adjacent 26-week periods | Both selected comparisons are positive, but the magnitude is sensitive to the period. |
| A grocery category pair is associated within eligible baskets | Cold cereal / tropical fruit: 8,463 shared baskets; support 3.67%; lift 2.392 | The pair occurs about 2.39 times as often as the independence reference within the declared population. It is a hypothesis for further investigation, not an expected sales uplift. |

The report links each conclusion to its SQL and saved result. CSVs are evidence tables; the paragraphs explain their analytical meaning. No reader needs to run SQL to read these findings.


## Reading the evidence

Every question below contains a measured result, interpretation, practical follow-up and limitation. Suggested follow-ups are hypotheses or next investigations; they were not implemented or shown to improve outcomes. All observed receipt lines remain in overall sales. Grocery affinity and category reach use their separately defined eligible population.


## Q01 - What is the size and purchasing activity of this sample?

**Measured result:** The sample contains 2,595,732 receipt lines, 276,484 baskets, 2,500 households, 582 stores and 92,339 purchased products. Total retailer receipts are $8,057,463.08.

**Interpretation:** These counts establish the scale and the units used throughout the analysis. Receipt-line count measures product entries, whereas distinct baskets measure purchase occasions; the two are not interchangeable.

**Practical implication / follow-up:** Use basket-level denominators for visit/basket metrics and household-level aggregation for household comparisons. Keep this baseline as a control total for later joins.

**Limitation:** These are totals for a selected historical household sample. They are not company-wide revenue, profit or a count of individual people.

**Evidence:** [Saved result](../results/Q01_headline.csv) | [SQL workbook](../sql/04_BASIC_ANALYSIS.sql). Query ID: Q01.

## Q02 - How do purchasing activity and sales vary by week?

**Measured result:** The highest-sales complete observed week is week 92: $113,192.87, 3,362 baskets and 1,428 active households. Week 1 has only five observed days and 88 active households; week 102 has six observed days.

**Interpretation:** Observed sales combine differences in activity, basket frequency and basket value. The early ramp-up in active households and partial endpoints make a simple first-to-last comparison difficult to interpret.

**Practical implication / follow-up:** Compare complete weeks, display active-household counts and inspect the decomposition in Q16 before describing changes in purchasing.

**Limitation:** Seven observed days do not establish equal household follow-up. Relative week numbers cannot identify calendar seasons or holidays without a verified date mapping.

**Evidence:** [Saved result](../results/Q02_weekly_activity.csv) | [SQL workbook](../sql/04_BASIC_ANALYSIS.sql). Query ID: Q02.

## Q03 - Which departments contribute the most retailer sales?

**Measured result:** GROCERY contributes $4,093,814.14, or 50.81% of all sample retailer sales. DRUG GM contributes 13.10%.

**Interpretation:** Recorded retailer sales are concentrated in the broad grocery department, making it a sensible starting point for more detailed category questions.

**Practical implication / follow-up:** Prioritize grocery category investigation and compare both the absolute sales contribution and share of the sample.

**Limitation:** Sales share does not measure margin or profitability. All recorded categories remain in the denominator, and baskets spanning departments must not be added as if their counts were mutually exclusive.

**Evidence:** [Saved result](../results/Q03_departments.csv) | [SQL workbook](../sql/04_BASIC_ANALYSIS.sql). Query ID: Q03.

## Q04 - What does a typical basket look like?

**Measured result:** Mean basket sales are $29.14, median $17.07 and P90 $70.65. The mean line count is 9.39.

**Interpretation:** The middle of the observed basket-value distribution is below the mean. Reporting only the mean would give an incomplete description of a typical purchase occasion.

**Practical implication / follow-up:** Show the median and an upper percentile alongside the average. Investigate basket-value bands before choosing a single basket-value benchmark.

**Limitation:** These summaries do not explain why baskets differ. They describe retailer receipts, not profit or comparable physical quantities of products.

**Evidence:** [Saved result](../results/Q04_basket_distribution.csv) | [SQL workbook](../sql/04_BASIC_ANALYSIS.sql). Query ID: Q04.

## Q05 - At which hours do baskets occur?

**Measured result:** The busiest recorded hour is 17:00-17:59, with 27,446 baskets (9.93% of baskets with valid recorded times) and mean basket sales of $30.20.

**Interpretation:** The pooled sample has a clear concentration of recorded purchase occasions in this hour. Transaction volume and basket value answer different questions and should be shown separately.

**Practical implication / follow-up:** Validate the pattern by store and comparable observation period before using it as an input to availability or staffing planning.

**Limitation:** Store characteristics and source timezone are not supplied. A pooled historical hour profile does not justify a staffing decision for every store.

**Evidence:** [Saved result](../results/Q05_hourly_activity.csv) | [SQL workbook](../sql/04_BASIC_ANALYSIS.sql). Query ID: Q05.

## Q06 - How does household purchasing differ across recorded income bands?

**Measured result:** Income attributes are available for 801 of 2,500 households (32.04%); 1,699 remain in Demographics unavailable. The 200-249K income band contains only 5 households.

**Interpretation:** Income comparisons describe a partially observed subset with uneven group sizes. A mean from a very small band should not be read as a general income/spending relationship.

**Practical implication / follow-up:** Show household counts and missing-demographic coverage alongside each band, and use Q21 to assess how the covered subset differs from the rest.

**Limitation:** This analysis does not show that income causes purchasing differences. Demographic availability is not assumed random, and the subset is not assumed representative.

**Evidence:** [Saved result](../results/Q06_demographics.csv) | [SQL workbook](../sql/05_ADVANCED_ANALYSIS.sql). Query ID: Q06.

## Q07 - How much do sales change between adjacent observed weeks?

**Measured result:** The largest displayed adjacent-full-week increase is 37.61% in week 10. Growth is left NULL for incomplete or nonadjacent comparisons.

**Interpretation:** Requiring complete weeks prevents partial-period totals from being treated as equivalent, but the early sample ramp-up still affects what a large percentage means.

**Practical implication / follow-up:** Inspect active households, basket frequency and basket values for unusually large changes before calling them growth in underlying demand.

**Limitation:** NULL is not zero growth. Even a complete-week comparison is observational and cannot establish the reason for a change.

**Evidence:** [Saved result](../results/Q07_weekly_change.csv) | [SQL workbook](../sql/05_ADVANCED_ANALYSIS.sql). Query ID: Q07.

## Q08 - What is the four-week sales trend across complete weeks?

**Measured result:** At week 101, the four-complete-week average is $94,445.97, while that week's retailer sales are $84,407.25.

**Interpretation:** The current weekly total is below the trailing average. The smoother provides context that is less dependent on one weekly total, while still reflecting recent observations.

**Practical implication / follow-up:** Use the rolling series to identify periods worth investigating together with weekly activity, rather than reacting to one total alone.

**Limitation:** A trailing average is not a forecast and does not establish a seasonal or causal explanation. Initial/incomplete frames remain NULL until four complete adjacent weeks exist.

**Evidence:** [Saved result](../results/Q08_rolling_sales.csv) | [SQL workbook](../sql/05_ADVANCED_ANALYSIS.sql). Query ID: Q08.

## Q09 - What are the three highest-selling categories within each department?

**Measured result:** Within GROCERY, the top three categories are SOFT DRINKS ($327,647.30), FLUID MILK PRODUCTS ($205,356.05) and CHEESE ($189,528.18).

**Interpretation:** Ranking inside departments reveals their leading categories without letting the largest department dominate every position in a global ranking.

**Practical implication / follow-up:** Use this to choose categories for deeper purchasing/availability investigation and retain both labels when reporting a category.

**Limitation:** Ranks describe retailer sales, not margin. Some other departments contain special or operationally named entries, so a high rank alone does not establish a merchandise opportunity.

**Evidence:** [Saved result](../results/Q09_category_ranking.csv) | [SQL workbook](../sql/05_ADVANCED_ANALYSIS.sql). Query ID: Q09.

## Q10 - Which households increase or reduce purchases across recent adjacent full periods?

**Measured result:** Across weeks 76-88 versus 89-101, 1297 households have higher recorded sales, 1127 lower and 76 unchanged. All 2,500 households remain; 176 have zero earlier-period sales.

**Interpretation:** A positive aggregate change does not mean every household increased purchasing. The household-level comparison exposes variation hidden by the total.

**Practical implication / follow-up:** Investigate the category contributions in Q18 and review zero-baseline households separately when explaining percentage changes.

**Limitation:** These are changes in recorded retailer receipts, not verified changes in total household spending. Zero baseline yields NULL percentage change; it is not proof of a newly acquired customer or churn.

**Evidence:** [Saved result](../results/Q10_household_change.csv) | [SQL workbook](../sql/05_ADVANCED_ANALYSIS.sql). Query ID: Q10.

## Q11 - Which campaigns have higher observed household redemption participation?

**Measured result:** Campaign 18 has 214 observed redeeming households among 1133 assigned households: 18.89%. Campaign 24 has seven observed redeemers among 100 assigned, but its full-period rate is withheld because it ends after transaction coverage.

**Interpretation:** The metric measures whether assigned households recorded at least one in-window redemption. Incomplete follow-up prevents an equivalent full-campaign percentage for campaign 24.

**Practical implication / follow-up:** Compare recipient counts, campaign duration and targeting context before deciding which campaigns merit further investigation.

**Limitation:** This is household participation, not coupons redeemed divided by coupons issued, causal campaign lift, or return on investment. Campaign types and audiences are not randomized or directly interchangeable.

**Evidence:** [Saved result](../results/Q11_campaign_participation.csv) | [SQL workbook](../sql/05_ADVANCED_ANALYSIS.sql). Query ID: Q11.

## Q12 - How do assigned households' sales differ before and during a campaign?

**Measured result:** Across 30 campaign summaries, 18 show higher mean assigned-household receipts in the first 28 campaign days than in the preceding 28 days; 12 show lower values.

**Interpretation:** Observed before/during differences are mixed. Equal window lengths improve comparability, but an increase after campaign start is not sufficient evidence that the campaign produced it.

**Practical implication / follow-up:** Inspect recipient baselines and overlapping campaigns; use a suitable experimental or explicitly justified evaluation design before estimating incremental impact.

**Limitation:** Households can appear in multiple campaigns and windows can overlap. Do not sum campaign changes into a company-wide effect or treat the count of positive campaigns as the share of customers helped.

**Evidence:** [Saved result](../results/Q12_campaign_comparison.csv) | [SQL workbook](../sql/05_ADVANCED_ANALYSIS.sql). Query ID: Q12.

## Q13 - How can the observed households be scored by recency, frequency and sales?

**Measured result:** The score table covers all 2,500 households. Recency ranges from 0 to 657 days and basket count from 1 to 1300; each metric is scored in five within-sample groups.

**Interpretation:** Recency, frequency and retailer receipts describe different aspects of recorded engagement. The scores provide a compact descriptive profile rather than a prediction.

**Practical implication / follow-up:** Read the underlying metric values alongside scores and use the explicit group summaries in Q19 to explain their scale.

**Limitation:** NTILE can split equal values across groups using household ID as a tie-breaker. Different observation spans and the selected sample limit interpretation; scores do not estimate churn probability or lifetime value.

**Evidence:** [Saved result](../results/Q13_rfm.csv) | [SQL workbook](../sql/05_ADVANCED_ANALYSIS.sql). Query ID: Q13.

## Q14 - Which grocery category pairs occur together in eligible baskets?

**Measured result:** GROCERY / COLD CEREAL and PRODUCE / TROPICAL FRUIT share 8,463 of 230,649 eligible grocery baskets: support 3.67%, confidence from cereal to fruit 33.68%, and lift 2.392.

**Interpretation:** Within the declared eligible population, the pair appears about 2.39 times as often as the independence reference. This is a category association worth investigating.

**Practical implication / follow-up:** Consider it a hypothesis for a controlled category-placement or cross-category promotion test, after validating store and time variation.

**Limitation:** Lift is not an expected sales multiplier. Candidates were restricted to the ten most frequent eligible department/category pairs and at least 100 shared baskets. The result is neither a global best-pair search nor evidence of causation.

**Evidence:** [Saved result](../results/Q14_basket_affinity.csv) | [SQL workbook](../sql/05_ADVANCED_ANALYSIS.sql). Query ID: Q14.

## Q15 - How do sales-positive product/store/week cells differ by recorded promotion status?

**Measured result:** For weeks 9-21, 200,123 of 256,982 sales-positive product/store/week cells (77.87%) have no matching promotion record. Recorded matched-group mean sales range from $2.97 to $3.36 per sales-positive cell.

**Interpretation:** Coverage is the dominant issue in this comparison. Missing records cannot be classified as unpromoted, and the different matched groups also contain different products/stores.

**Practical implication / follow-up:** Establish a documented exposure universe and an appropriate comparison population before attempting an effectiveness analysis; retain the current output as a coverage-aware descriptive exercise.

**Limitation:** Zero-sales cells are excluded by this query. The data/query does not provide a valid untreated counterfactual, so these means do not estimate promotional uplift or efficiency.

**Evidence:** [Saved result](../results/Q15_promotion_extension.csv) | [SQL workbook](../sql/06_PROMOTIONS_OPTIONAL.sql). Query ID: Q15.

## Q16 - Does weekly sales variation accompany household activity, visit frequency or basket value?

**Measured result:** Week 92 has 1,428 active households, 3,362 baskets, 2.354 baskets per active household and $33.67 sales per basket. Total receipts are $113,192.87.

**Interpretation:** Sales can be expressed through activity, visits per active household and basket value. This separates several ways the same total can arise and makes temporal comparisons more informative.

**Practical implication / follow-up:** Examine which components change together when investigating a weekly sales difference, with the observed-day count displayed.

**Limitation:** The decomposition is an accounting identity, not proof of causal drivers. Multiplying the displayed rounded components may differ from the exact unrounded reconstruction.

**Evidence:** [Saved result](../results/Q16_sales_decomposition.csv) | [SQL workbook](../sql/05_ADVANCED_ANALYSIS.sql). Query ID: Q16.

## Q17 - How often do observed households return, and how long are the recorded gaps?

**Measured result:** 2,497 households have at least two recorded baskets. The median of household-specific median inter-basket gaps is 5 days.

**Interpretation:** Repeated observed visits are common over this long sample period. The five-day value summarizes households equally among those with observable intervals, rather than pooling every interval with equal weight.

**Practical implication / follow-up:** Investigate gap distributions and household observation spans before choosing any engagement benchmark or testing contact timing.

**Limitation:** Same-day returns are zero-day intervals; the first basket has no preceding gap. Time before first/after last purchase is censored, shopping elsewhere is unobserved, and this frequent-shopper sample is not a general retention benchmark.

**Evidence:** [Saved result](../results/Q17_repeat_intervals.csv) | [SQL workbook](../sql/05_ADVANCED_ANALYSIS.sql). Query ID: Q17.

## Q18 - Which categories accompany increasing or decreasing household sales?

**Measured result:** Within decreasing households, KIOSK-GAS / COUPON/MISC ITEMS contributes $-10,286.16. The largest absolute contribution among increasing households is MEAT / BEEF, at $9,093.54.

**Interpretation:** Breaking the same-period household change into category amounts shows where the recorded change is accounted for. The complete category contributions reconcile to the household totals.

**Practical implication / follow-up:** Use the contribution ranking to select categories for further investigation, then inspect volumes, prices where interpretable, and observation context.

**Limitation:** The groups are defined by their observed outcome. Contributions do not explain causal reasons for change. Special category names require department context; COUPON/MISC ITEMS in a fuel-related department is not automatically only a coupon adjustment.

**Evidence:** [Saved result](../results/Q18_category_contribution.csv) | [SQL workbook](../sql/05_ADVANCED_ANALYSIS.sql). Query ID: Q18.

## Q19 - How large are the exploratory household groups and what purchasing do they represent?

**Measured result:** The Recent, frequent R/F group contains 639 households (25.56%) and represents 48.96% of all sample retailer sales, with mean 226.31 recorded baskets.

**Interpretation:** A smaller share of households accounts for a large sales share under the declared descriptive group rules. This gives the score table a readable profile.

**Practical implication / follow-up:** Use the groups to organize further analysis and evaluate proposed actions through additional evidence, rather than treating a label as a response prediction.

**Limitation:** Frequency is part of the group definition, so high observed purchasing partly follows how the group was constructed. These are exploratory R/F-based groups from the RFM table, not a validated customer-value model.

**Evidence:** [Saved result](../results/Q19_rfm_segments.csv) | [SQL workbook](../sql/05_ADVANCED_ANALYSIS.sql). Query ID: Q19.

## Q20 - How do comparison length and zero-quantity treatment affect the recorded sales comparison?

**Measured result:** All-source sales change is +5.40% for weeks 76-88 versus 89-101 and +2.56% for weeks 50-75 versus 76-101. Keeping positive-quantity lines only produces the same rounded percentages in these two scenarios.

**Interpretation:** The direction is positive in both selected comparisons, but magnitude depends on the period. Zero-quantity handling has little influence on this particular aggregate result.

**Practical implication / follow-up:** Present the comparison windows alongside the percentages and retain the scenario results when explaining robustness.

**Limitation:** The 13/26-week scenarios use different period pairs, not annualized or identical-horizon growth rates. Two scenarios do not prove robustness to every definition, and the result does not justify dropping flagged records generally.

**Evidence:** [Saved result](../results/Q20_sensitivity.csv) | [SQL workbook](../sql/05_ADVANCED_ANALYSIS.sql). Query ID: Q20.

## Q21 - How does recorded purchasing differ between households with and without demographics?

**Measured result:** Households with demographics have mean receipts of $5,615.13 and 175.20 baskets, versus $2,095.20 and 80.13 for those without. Coverage is 801 of 2,500 households.

**Interpretation:** The demographic subset differs materially in recorded activity from the uncovered group. Treating its income-band summaries as representative of all households would be an unsupported assumption.

**Practical implication / follow-up:** Show coverage and activity diagnostics with demographic comparisons, and report overall purchasing on the full household universe first.

**Limitation:** These differences do not establish why demographic data is missing or that missingness causes purchasing differences. Observation span, selection and other factors may contribute.

**Evidence:** [Saved result](../results/Q21_demographic_selection.csv) | [SQL workbook](../sql/05_ADVANCED_ANALYSIS.sql). Query ID: Q21.

## Q22 - Which grocery categories reach and repeatedly appear among observed grocery-buying households?

**Measured result:** GROCERY / FLUID MILK PRODUCTS reaches 2,421 of 2,500 observed grocery-buying households (96.84%). Of those category buyers, 2,312 buy on multiple recorded days (95.50%).

**Interpretation:** This category has broad observed reach and repeated purchase-day presence within the declared historical grocery population.

**Practical implication / follow-up:** Use reach and repeat-day presence to choose categories for deeper availability/demand investigation, stating both denominators.

**Limitation:** Repeat is defined as purchases on at least two observed days. It is not a follow-up-adjusted retention probability, short-term repeat rate or evidence of loyalty caused by a campaign.

**Evidence:** [Saved result](../results/Q22_category_penetration.csv) | [SQL workbook](../sql/05_ADVANCED_ANALYSIS.sql). Query ID: Q22.

## Recommended next investigations

1. Use basket-value bands and departmental/category context to understand the difference between the mean and median.
2. Keep period definitions and the 13/26-week sensitivity table visible when discussing changes in recorded sales.
3. Validate the grocery-pair association across stores/time before proposing a controlled test; do not convert lift into an expected sales uplift.
4. Treat demographic coverage and promotion matching as analytical limitations. Address their observation/comparison populations before making wider claims.

These are proposed investigations, not actions already taken or improvements already achieved.

## Scope and authorship check

The SQL and CSV evidence were independently executed and validated in a temporary PostgreSQL database. This report interprets those reference exports; no fresh SQL execution or change to the user's live database was performed to write it. The learner should verify their own import, run the queries they present and review the reasoning. The project is not yet a claim of completed independent learner execution.
