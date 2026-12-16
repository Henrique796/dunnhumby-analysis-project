# Dunnhumby retail purchasing analysis

A SQL-only PostgreSQL portfolio project exploring observed purchasing patterns, household engagement and campaign participation. The conclusions below can be read without running a database; the SQL and saved results show how to reproduce them.

**Status:** this summary and the full report were prepared from the independently validated reference exports. The assistant drafted the interpretations. The learner's own database import, execution and explanation are not yet verified.

## What the data represents

The historical sample contains **2,500 households, 276,484 baskets and 2,595,732 receipt lines**, across relative days 1-711. Observed retailer receipts total **$8,057,463.08**. GROCERY contributes **50.81%** of sample sales.

These are retailer receipts, not profit or necessarily customer cash paid. The sample does not describe the retailer's entire business or current performance.

## Three conclusions

### 1. The average basket is higher than the middle basket

| Measure | Observed value |
| --- | --- |
| Mean basket sales | $29.14 |
| Median basket sales | $17.07 |
| 90th percentile | $70.65 |

**Interpretation:** the mean alone gives an incomplete picture of a typical purchase occasion. Show the median and spread alongside it when selecting basket-value benchmarks. These summaries do not explain why basket values differ.

[SQL: Q04](sql/04_BASIC_ANALYSIS.sql) | [Result](results/Q04_basket_distribution.csv)

### 2. Recent recorded sales increased, but the size depends on the comparison

| Adjacent periods | Earlier receipts | Later receipts | Change |
| --- | --- | --- | --- |
| 13 weeks: 76-88 vs 89-101 | $1,142,013.50 | $1,203,724.94 | +5.40% |
| 26 weeks: 50-75 vs 76-101 | $2,287,199.56 | $2,345,738.44 | +2.56% |

**Interpretation:** both selected comparisons are positive, but there is no single period-independent growth figure. The period pairs differ; these are not annualized or identical-horizon rates. The positive-quantity sensitivity gives the same rounded percentages here. This does not establish why purchases changed or equal household observation.

[SQL: Q10/Q20](sql/05_ADVANCED_ANALYSIS.sql) | [Result](results/Q20_sensitivity.csv)

### 3. A grocery category pair is associated in eligible baskets

Cold cereal and tropical fruit share **8,463** of **230,649** eligible grocery baskets. Support is **3.67%**; confidence from cereal to fruit is **33.68%**; lift is **2.392**.

**Interpretation:** within that declared population, the pair appears about 2.39 times as often as the independence reference. It is a hypothesis worth validating across stores/time before considering a controlled test. Lift does not mean an expected 2.39-fold sales improvement. Candidate selection and scope are documented.

[SQL: Q14](sql/05_ADVANCED_ANALYSIS.sql) | [Result](results/Q14_basket_affinity.csv)

## Read the complete analysis

The [structured findings report](docs/business_findings.md) covers **all 22 business questions**, each with measured results, interpretation, practical follow-up, limitations, and links to the SQL/result evidence.

Demographics cover only 32.04% of households; campaign comparisons are observational; and 77.87% of the sales-positive cells in the scoped promotion query have no matching promotion record. These limitations are part of the analysis, not reasons to label unknown observations as zero or infer causal effects.

## Reproduce the project

Use the six numbered SQL workbooks in sql/ with PostgreSQL and pgAdmin. No Python or notebook software is required.

1. [Setup/import](sql/01_SETUP_AND_IMPORT.sql): create/inspect source tables, import seven core CSVs and verify counts.
2. [Understanding/quality](sql/02_DATA_UNDERSTANDING_AND_QUALITY.sql): review the variables, keys, anomalies and coverage.
3. [Preparation](sql/03_DATA_PREPARATION.sql): create prepared/reporting views and reconcile totals.
4. [Basic analysis](sql/04_BASIC_ANALYSIS.sql): five baseline questions.
5. [Advanced analysis](sql/05_ADVANCED_ANALYSIS.sql): sixteen further questions.
6. [Promotions - optional](sql/06_PROMOTIONS_OPTIONAL.sql): load/check the large promotion file and explore its limited context.

The source CSVs remain at C:/Users/gotss/Desktop/Dados; workbook 1 documents native COPY and import/file-access alternatives. Inspect existing tables before creating or importing anything again. Source: [Kaggle](https://www.kaggle.com/datasets/frtgnn/dunnhumby-the-complete-journey) / [Dunnhumby](https://www.dunnhumby.com/source-files/). Raw source CSVs are excluded from this repository.

The repository contains six SQL workbooks, the saved query results in CSV format, and three supporting documents: the [business findings](docs/business_findings.md), [data dictionary](docs/data_dictionary.md) and [metric definitions](docs/metric_definitions.md).
