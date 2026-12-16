# Metric definitions

These are explicit exploratory project choices, not official retailer reporting rules.

## Population and source treatment

The analysis concerns 2,500 observed households in this historical sample, not the retailer's full customer base. One transaction row is a receipt line. One basket represents one observed purchase occasion. Verify consistent household/day/store/week/time within baskets before using their reporting view. Missing product/demographic matches are retained through LEFT JOIN.

Raw source values are preserved. Reporting category labels use BTRIM and group blank descriptions as Unknown. Placeholder descriptions remain visible except in the explicitly restricted basket-affinity query. No general deletion, winsorization or ABS transformation is applied.

## Financial metrics

- Retailer sales: SUM(sales_value). Amount received by the retailer for observed product lines. It is not profit or total company revenue.
- Manufacturer-coupon reimbursement means retailer sales can differ from customer cash paid. Do not label sales_value as customer spending without explaining this distinction. See the [original user guide, page 4](https://raw.githubusercontent.com/Lanbig/CSC465-visualization-project/master/Dataset/dunnhumby%20-%20The%20Complete%20Journey%20User%20Guide.pdf#page=4).
- Average basket sales: SUM(sales_value) divided by COUNT(DISTINCT basket_id), including zero-value baskets.
- Median/P90 basket sales: percentiles of one aggregate sales value per basket, rather than percentiles of receipt-line values.
- Sales per household: aggregate lines to household level first, then compare households. Demographic means use households as the unit, not receipt lines.
- Financial fields use NUMERIC without forced source rounding. Presentation rounds totals/means to two decimal places. Positive retail discounts are flagged, not converted with ABS.
- Division by quantity is deliberately avoided in this first version. Any later unit-price metric must exclude zero quantity explicitly and address incomparable measurement units.

## Time comparisons

Use the supplied relative DAY and WEEK_NO values. Full-week growth is shown only when adjacent weeks each have seven observed days. Rolling averages require four adjacent full weeks; the initial frames remain NULL. No purchase activity is imputed outside measured coverage.

Q10 now compares recent adjacent 13-week periods: weeks 76-88 versus 89-101. All observed households remain, including zero sales in either period. A zero baseline yields NULL percentage change. This replaces the earlier first-versus-last comparison, whose early period was heavily affected by the observation ramp-up. Recent periods reduce that issue but still do not establish equal household follow-up.

Q20 compares both 13-week and 26-week adjacent periods ending at week 101, with either all source lines or positive-quantity lines. All weeks in these scenarios were checked to have seven observed days. Positive-quantity treatment is a sensitivity scenario, not the default sales rule. A different file must have sufficient complete weeks before these same scenarios can be reused.

## Demographics

801 households have attributes: 32.04% of the 2,500. The other 1,699 remain in a separate Demographics unavailable group. Recorded Unknown values are different from no demographic record. Always report group household counts. The subset is not assumed to be representative.

## Campaign participation

Unit: one household/campaign assignment. Denominator: assigned households for that campaign. Numerator: assigned households with at least one redemption for the same campaign during the inclusive campaign window and observed transaction-day range. Multiple redemptions count once per household/campaign through EXISTS.

Full-campaign rates are shown only when the entire campaign window lies inside observed days 1-711. Campaign 24 ends on day 719, so its observed numerator is shown but its full-campaign percentage remains NULL. Missing rates are not zero rates.

This metric is household redemption participation, not the share of individual issued coupons redeemed. Coupon definitions are eligibility mappings and contain repeated source rows. Do not multiply mapping-row count by household count to invent issued-coupon denominators. TypeA targeting and different campaign populations also limit comparisons.

Q12 compares the 28 days before campaign start with the first 28 campaign days, requiring complete windows and at least 28 campaign days. Retain all assigned households, including no purchases. These paired descriptive comparisons do not estimate causal campaign effects: targeting, overlapping campaigns, sample observation, seasonality and other changes remain possible explanations.

## Advanced extensions

RFM uses recency at the sample's final observed day, basket count and retailer sales. Scores 1-5 come from NTILE; tied values can be split using household ID as a deterministic tie-breaker. Scores are relative to the sample and do not estimate churn probability or lifetime value.

Basket affinity uses distinct (basket_id, department, commodity) combinations among eligible grocery purchases. Eligibility is defined in the [preparation SQL workbook](../sql/03_DATA_PREPARATION.sql). Candidate pairs come from the ten most frequent eligible department/category pairs; at least 100 shared baskets are required. The denominator for support/lift is every basket with at least one eligible grocery purchase, including baskets not containing the top ten categories. Support is pair baskets / eligible baskets; confidence A to B is pair baskets / A baskets; lift is pair baskets × eligible baskets / (A baskets × B baskets). Thresholds and department scope are exploratory choices, not significance tests.

Promotion analysis first aggregates source states to product/store/week with BOOL_OR flags. Missing matches remain unknown. Q15 uses weeks 9-21 and only cells with positive recorded sales, so its means are conditional on purchases. They cannot establish uplift. The 115-store, weeks 9-101 promotion file does not cover every transaction store/week.


## Deeper purchasing analysis

Weekly decomposition uses the identity retailer sales = active households × baskets per active household × sales per basket. Compute from unrounded amounts; display rounding of the components may prevent exact reconstruction from the displayed components alone. Partial weeks retain their observed-day counts. This identity describes purchasing activity and does not establish causal drivers.

Q17 orders each household's baskets by relative day, transaction time and basket ID. The first basket has a NULL preceding gap; multiple same-day baskets yield zero-day gaps. Household means/medians describe observed intervals and omit censored time before first/after last purchase. First/last observed dates are not enrolment, acquisition or churn dates.

Q18 groups households by the sign of their recent sales change and computes all department/category contributions over the same periods. Raw categories, including special entries, remain so the contributions reconcile to the total change. These groups are defined by the observed outcome; category contributions are arithmetic descriptions, not causal explanations.

Q19 describes declared R/F-based groups from the RFM-score view. Recent/frequent requires R>=4 and F>=4; less-recent/frequent requires R<=2 and F>=4; recent/less-frequent requires R>=4 and F<=2; all others form a separate group. Monetary scores remain available in Q13, and group sales shares use all observed retailer sales. These exploratory labels do not imply response propensity or customer lifetime value.

Q21 compares household-level recorded purchasing between demographic coverage groups. It does not explain the mechanism of missing demographics. Q22 penetration uses all observed households with any eligible grocery purchase as its denominator. Repeat-day purchasing means the category appears on at least two distinct observed days. The rate is conditional on observed buyers and follow-up; it is not an acquisition-cohort retention estimate.
