# Data dictionary

All 46 columns were inspected across the complete source files. CSV is a text format; the PostgreSQL types below are chosen storage types, not types stored inside a CSV. Source names are retained in the CSV dictionary; SQL uses lowercase names. The original files stay unchanged.

Examples are literal source values from the first three records. Null/blank counts and distinct counts cover the full files after typed import. Distinct counts exclude SQL NULL but include whitespace categories. Numeric ranges are numeric; TEXT ranges are lexical, so an income-band minimum is not a minimum income. SQL NULL counts are zero throughout these files, but whitespace and semantic Unknown values still need separate treatment.

Names and formats were measured locally. Meanings were cross-checked with the [original dataset documentation](https://github.com/dataseer-carl/data-lake/blob/master/dunnhumby_The-Complete-Journey/readme.md) and [Dunnhumby's user guide](https://raw.githubusercontent.com/Lanbig/CSC465-visualization-project/master/Dataset/dunnhumby%20-%20The%20Complete%20Journey%20User%20Guide.pdf#page=4). The [completejourney documentation](https://cran.r-project.org/web/packages/completejourney/vignettes/completejourney.html) also explains the financial fields; its packaged release has different coverage and renamed columns, so its counts and calendar dates are not used here.


## transaction_data

One recorded product line within a basket; basket/product combination is unique in this local file.

| Column | PostgreSQL | Meaning | Blank/null | Distinct | Observed range |
| --- | --- | --- | --- | --- | --- |
| household_key | INTEGER | Anonymized household identifier; not a person identifier. | 0 | 2500 | 1 to 2500 |
| BASKET_ID | BIGINT | Purchase-occasion identifier. Repeats across receipt lines. | 0 | 276484 | 26984851472 to 42305362535 |
| DAY | INTEGER | Relative study-day index; no calendar start date supplied. | 0 | 711 | 1 to 711 |
| PRODUCT_ID | INTEGER | Anonymized product identifier. | 0 | 92339 | 25671 to 18316298 |
| QUANTITY | INTEGER | Recorded product quantity; inspect zeros and unusually large values. | 0 | 11746 | 0 to 89638 |
| SALES_VALUE | NUMERIC | Dollar amount received by the retailer for the line, including manufacturer coupon reimbursement. | 0 | 5502 | 0 to 840 |
| STORE_ID | INTEGER | Anonymized store identifier; no location attributes supplied. | 0 | 582 | 1 to 34280 |
| RETAIL_DISC | NUMERIC | Signed discount associated with the retailer loyalty-card program. | 0 | 2414 | -180 to 3.99 |
| TRANS_TIME | INTEGER | Integer-encoded local transaction time in HHMM form; not elapsed minutes. | 0 | 1440 | 0 to 2359 |
| WEEK_NO | INTEGER | Relative study-week index. Use the supplied week/day mapping. | 0 | 102 | 1 to 102 |
| COUPON_DISC | NUMERIC | Signed manufacturer-coupon discount associated with the receipt line. | 0 | 415 | -55.93 to 0 |
| COUPON_MATCH_DISC | NUMERIC | Signed retailer match of a manufacturer coupon. | 0 | 80 | -7.7 to 0 |

## product

One product.

| Column | PostgreSQL | Meaning | Blank/null | Distinct | Observed range |
| --- | --- | --- | --- | --- | --- |
| PRODUCT_ID | INTEGER | Anonymized product identifier. | 0 | 92353 | 25671 to 18316298 |
| MANUFACTURER | INTEGER | Anonymized manufacturer identifier; not a manufacturer name. | 0 | 6476 | 1 to 6477 |
| DEPARTMENT | TEXT | Broad product grouping. | 15 | 44 |   to VIDEO RENTAL |
| BRAND | TEXT | National/private label classification; not an individual brand name. | 0 | 2 | National to Private |
| COMMODITY_DESC | TEXT | Product category description. | 15 | 308 |   to YOGURT |
| SUB_COMMODITY_DESC | TEXT | More detailed product category description. | 15 | 2383 |   to YOGURT NOT MULTI-PACKS |
| CURR_SIZE_OF_PRODUCT | TEXT | Mixed package-size labels and units; not one numeric measurement. | 30607 | 4345 |   to XLRG |

## hh_demographic

One household with recorded demographic attributes; partial coverage.

| Column | PostgreSQL | Meaning | Blank/null | Distinct | Observed range |
| --- | --- | --- | --- | --- | --- |
| AGE_DESC | TEXT | Recorded age band; exact age is unavailable. | 0 | 6 | 19-24 to 65+ |
| MARITAL_STATUS_CODE | TEXT | Recorded category code. Observed A, B and U; retain original codes. | 0 | 3 | A to U |
| INCOME_DESC | TEXT | Recorded household income band; not exact household income. | 0 | 12 | 100-124K to Under 15K |
| HOMEOWNER_DESC | TEXT | Recorded housing/ownership category, including Unknown. | 0 | 5 | Homeowner to Unknown |
| HH_COMP_DESC | TEXT | Recorded household-composition category. | 0 | 6 | 1 Adult Kids to Unknown |
| HOUSEHOLD_SIZE_DESC | TEXT | Household-size category, including open-ended 5+. | 0 | 5 | 1 to 5+ |
| KID_CATEGORY_DESC | TEXT | Children category; None/Unknown combines distinct possibilities. | 0 | 4 | 1 to None/Unknown |
| household_key | INTEGER | Anonymized household identifier; not a person identifier. | 0 | 801 | 1 to 2499 |

## campaign_desc

One campaign.

| Column | PostgreSQL | Meaning | Blank/null | Distinct | Observed range |
| --- | --- | --- | --- | --- | --- |
| DESCRIPTION | TEXT | Campaign type label: TypeA, TypeB or TypeC. | 0 | 3 | TypeA to TypeC |
| CAMPAIGN | INTEGER | Campaign identifier. | 0 | 30 | 1 to 30 |
| START_DAY | INTEGER | Inclusive campaign start expressed as a relative day index. | 0 | 27 | 224 to 659 |
| END_DAY | INTEGER | Inclusive campaign end expressed as a relative day index. | 0 | 28 | 264 to 719 |

## campaign_table

One household/campaign assignment.

| Column | PostgreSQL | Meaning | Blank/null | Distinct | Observed range |
| --- | --- | --- | --- | --- | --- |
| DESCRIPTION | TEXT | Campaign type label: TypeA, TypeB or TypeC. | 0 | 3 | TypeA to TypeC |
| household_key | INTEGER | Anonymized household identifier; not a person identifier. | 0 | 1584 | 1 to 2500 |
| CAMPAIGN | INTEGER | Campaign identifier. | 0 | 30 | 1 to 30 |

## coupon

Coupon/product/campaign relationship record, with repeated full rows in the source.

| Column | PostgreSQL | Meaning | Blank/null | Distinct | Observed range |
| --- | --- | --- | --- | --- | --- |
| COUPON_UPC | TEXT | Coupon identifier. Store as text; coupon definitions can map to many products. | 0 | 1135 | 10000085189 to 59986600074 |
| PRODUCT_ID | INTEGER | Anonymized product identifier. | 0 | 44133 | 25671 to 18148540 |
| CAMPAIGN | INTEGER | Campaign identifier. | 0 | 30 | 1 to 30 |

## coupon_redempt

One recorded household/day/coupon/campaign redemption event.

| Column | PostgreSQL | Meaning | Blank/null | Distinct | Observed range |
| --- | --- | --- | --- | --- | --- |
| household_key | INTEGER | Anonymized household identifier; not a person identifier. | 0 | 434 | 1 to 2500 |
| DAY | INTEGER | Relative study-day index; no calendar start date supplied. | 0 | 328 | 225 to 704 |
| COUPON_UPC | TEXT | Coupon identifier. Store as text; coupon definitions can map to many products. | 0 | 556 | 10000085320 to 58978500076 |
| CAMPAIGN | INTEGER | Campaign identifier. | 0 | 30 | 1 to 30 |

## causal_data

One recorded product/store/week promotion state; multiple states can share the same product/store/week.

| Column | PostgreSQL | Meaning | Blank/null | Distinct | Observed range |
| --- | --- | --- | --- | --- | --- |
| PRODUCT_ID | INTEGER | Anonymized product identifier. | 0 | 68377 | 26190 to 18244453 |
| STORE_ID | INTEGER | Anonymized store identifier; no location attributes supplied. | 0 | 115 | 286 to 34280 |
| WEEK_NO | INTEGER | Relative study-week index. Use the supplied week/day mapping. | 0 | 93 | 9 to 101 |
| display | TEXT | Categorical in-store display code, including 0 and A. | 0 | 10 | 0 to A |
| mailer | TEXT | Categorical mailer-placement code, including 0 and letter codes. | 0 | 11 | 0 to Z |

## Decisions that matter

- BASKET_ID exceeds the 32-bit INTEGER range; use BIGINT. Coupon identifiers stay TEXT.
- Monetary source values include a few long decimal representations. Unconstrained NUMERIC preserves them; round aggregate results for presentation. Do not silently round source values to two decimals on import.
- Keep TRANS_TIME as the original integer in the source table. For example, 5 means 00:05 and 1631 means 16:31. Validate minutes before deriving a time or hour.
- DAY and WEEK_NO are relative indexes. Week 1 has five observed days; week 102 has six. No real calendar dates, weekdays or month names are invented.
- Income, age, household size and children variables are categorical. Do not average their text labels or treat 5+ as exactly five.
- CURR_SIZE_OF_PRODUCT mixes units and has 30,607 whitespace-only values. It cannot safely support cross-product unit pricing without further standardization.
- BRAND has National/Private values. Product and manufacturer IDs do not identify named brands or companies.
- Marital-status codes actually contain U, not C. Keep the observed code until a source-specific mapping is verified.
- All source rows are retained, including zero sales, zero quantities, positive retail discounts and repeated coupon mappings.

## Prepared and derived fields

The 46-column source dictionary remains unchanged. The following fields are derived views, not additional source variables. Full transformation rules appear in the [preparation SQL workbook](../sql/03_DATA_PREPARATION.sql).

| View | Derived fields | Meaning |
| --- | --- | --- |
| journey_prepared.products | department, commodity, sub_commodity, brand, package_size | Trimmed labels; missing descriptions become Unknown and missing package size becomes NULL. Category identity uses department and commodity together. |
| journey_prepared.products | grocery_scope_reason (TEXT), is_grocery_category (BOOLEAN) | Explicit department/category eligibility rule, not a universal merchandise classification. |
| journey_prepared.lines | product_matched, has_zero_quantity, has_zero_sales, has_positive_retail_discount, has_valid_time (BOOLEAN) | Reusable flags; records are retained in the prepared view. |
| journey_prepared.lines | is_grocery_purchase (BOOLEAN) | Scoped product category plus positive quantity and nonnegative sales. |
| journey_prepared.coupon_eligibility | coupon_upc, product_id, campaign | Distinct eligibility combinations without editing the source mapping. |
| journey_analysis.baskets | line_count, distinct_products, retailer_sales | One basket's line/product counts and total retailer receipts. |
| journey_analysis.households | first_observed_day, last_observed_day, baskets, retailer_sales | Household aggregates over recorded activity; observation dates are not enrolment/exit dates. |
| journey_analysis.study_weeks | first_day, last_day, observed_days | Relative-day coverage per study week. |
| journey_analysis.comparison_periods | earlier_start_week, earlier_end_week, later_start_week, later_end_week | Boundaries of recent adjacent 13-week periods. |
| journey_analysis.household_period_sales | earlier_sales, later_sales | Period totals for every observed household, including zero purchases. |
| journey_analysis.rfm_scores | recency_days, recency_score, frequency_score, monetary_score | Within-sample exploratory recency/frequency/monetary measurements and quintile scores. |
