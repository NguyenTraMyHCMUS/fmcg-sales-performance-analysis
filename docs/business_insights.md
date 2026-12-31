# Business Insights — FMCG Sales Performance Analysis

[Vietnamese version](business_insights_vi.md)

**Data:** US Candy Distributor, 10,194 sales lines in the United States and Canada, by order date from 2021 to 2024. The main period is 2024, compared with 2023. The source does not state a currency, so amounts carry no symbol.

## Summary

| No. | Insight | Decision it supports | Can it start now? |
| ---: | --- | --- | --- |
| 1 | 2024 sales grew along with the number of orders, while value per order fell slightly | Which metrics to track for growth | Yes |
| 2 | The average month in the September, November and December group sells more than twice the average of the other nine months, in all four years | Monthly planning of stock and staff | Yes, as a first draft of the plan |
| 3 | Pacific accounts for 44.15% of the increase, while Interior and Gulf grew more slowly than the company | Which regions to review first | More data is needed before moving budget |
| 4 | More than 90% of sales and gross profit come from five Chocolate products | Supply priorities and contingency planning | Yes, starting with a review |
| 5 | Lickable Wallpaper has the largest hypothetical profit gap, but it equals only 1.50% of company gross profit | Where to review costs | Detailed costs are needed before changing prices |
| 6 | The company met its target, but Division targets are far from the previous year's sales | Understand the basis of the targets before using them to judge results | Yes, by asking whoever set the targets |

## How to read this document

- **Query codes.** Q1–Q11 are result sets of [05_data_analysis.sql](../sql/05_data_analysis.sql). I1–I6 and S1–S6 are result sets of [06_business_insights.sql](../sql/06_business_insights.sql). The code is in the first column of each result set.
- **Validation.** Figures from Q1–Q11 were reconciled between SQL and Excel, and with Power BI where the report has a matching figure. Figures from I1–I6 and S1–S6 are recalculated independently from the CSV files by [verify_insights.py](../scripts/validation/verify_insights.py). Results are in the Day 6 section of [data_validation.md](data_validation.md) (in Vietnamese).
- **Relationships between figures.** The data shows what happened, not why. Recommended actions are the analyst's suggestions.
- Codes A, D and L refer to assumptions, decisions and limitations in section 10 of [data_profiling.md](data_profiling.md) (in Vietnamese).

## 1. 2024 sales grew along with the number of orders, while value per order fell slightly

**Period:** 2024 compared with 2023, with earlier years for context. **Scope:** whole company. **Queries:** Q1, Q4, I1.

**Figures**

- Sales grew 27.43%, or 10,108.79. Units grew 27.14% and gross profit grew 27.16%.
- Estimated orders rose from 1,340 to 1,723 (28.58%). Estimated value per order fell from 27.51 to 27.26 (−0.90%).
- Splitting the increase arithmetically, the part from orders is +10,535.16 and the part from value per order is −426.37. The pattern was the same in 2023, with +7,904.81 and −48.14.
- 2022 was different: the part from orders was +1,687.74 (orders grew 5.83%) but the part from value per order was −1,638.64 (down 5.35%). Sales grew only 0.17%.

**Business meaning.** In the last two years of growth, value per order did not contribute to the increase. By watching orders alone, the company could miss a year like 2022, when orders grew but sales barely moved.

**Recommended actions**

1. Track orders and value per order side by side every quarter. When orders grow faster than sales, look at which products made up the orders of that quarter.
2. To raise value per order, test on a small scale first with a comparison group, for example with add-on suggestions.

**Additional data needed.** Reliable customer IDs, official order numbers, sales channels and a promotion calendar. Only then is it possible to tell whether orders grew from new or existing customers.

**Limitations.** Orders rely on a key inferred from `Order ID` that the source does not confirm (A6, L3). `Customer ID` is not reliable enough for customer analysis (L4).

## 2. September, November and December are the peak months in all four years

**Period:** 48 months, from 2021 to 2024. **Scope:** whole company. **Queries:** Q2a, I2.

**Figures**

Every comparison stays within one calendar year. Only then is the pattern checked across years.

| Metric | Calculation | Result over four years |
| --- | --- | --- |
| Above the monthly average | Sales of the month compared with sales of the year divided by 12 | September, November and December: 4/4 years. October: 2/4 years |
| Sales share | Sales of the three months divided by sales of the year | 42.30–45.15% |
| Units share | Units of the three months divided by units of the year | 41.98–45.05% |
| Peak ratio | Average monthly sales of these three months divided by average monthly sales of the other nine | 2.20–2.47 times |

- February is the lowest month and January the second lowest, in all four years.
- In 2024 alone, the three months sold 5,347 units, or 41.98% of the units of the year.
- The peak ratio is an average for the group. It does not mean that each month in the group sells more than twice each of the other months.

**Business meaning.** If the pattern continues, a plan split evenly over 12 months would be below demand in the three peak months and above it in January and February. Comparing a month with the month before is also misleading, because the difference may only be seasonal.

**Recommended actions**

1. Plan stock and staff month by month. Use about 2.2–2.5 times the average of the other nine months as a starting point for September, November and December, then adjust for actual stock and capacity.
2. Plan October separately instead of grouping it with the two months that follow.
3. Judge monthly results against the same month of the previous year.

**Additional data needed.** Stock levels, stockouts, lead times, warehouse capacity and a promotion calendar.

**Limitations.** September, November and December were selected after looking at the data, because they are above average in all four years. Each month has only four observations, so this describes the past and is not a forecast. The source gives no reasons, so the pattern is not attributed to holidays or promotions. Time is based on the order date, because the ship date in the source is not usable (L1).

## 3. Pacific accounts for 44.15% of the increase, while Interior and Gulf grew more slowly than the company

**Period:** 2024 compared with 2023, with shares since 2021 for context. **Scope:** four regions, United States and Canada. **Queries:** Q1, Q3a, Q3b, I3.

**Figures**

| Region | 2024 sales | Growth vs 2023 | Share of company increase | Gap to company pace |
| --- | ---: | ---: | ---: | ---: |
| Pacific | 16,011.93 | 38.65% | 44.15% | +1,296.32 |
| Atlantic | 13,477.66 | 25.26% | 26.89% | −232.54 |
| Interior | 10,585.87 | 20.87% | 18.08% | −573.94 |
| Gulf | 6,892.65 | 18.97% | 10.87% | −489.84 |

The last column is actual sales minus what the region would have sold if it had grown 27.43%, like the whole company.

- **Gulf** had the slowest percentage growth, and its share fell every year, from 16.75% in 2021 to 14.68% in 2024.
- **Interior** has the largest gap in value, but the gap only appeared in 2024. In 2023 it was the fastest-growing region, at 37.99%.
- Growth was uneven within 2024. Interior grew 102.98% in Q1 but only 0.47% in Q3. Gulf fell 20.81% in Q1 and then grew 52.44% in Q4.

**Business meaning.** Interior and Gulf are both behind the company pace, but they are different situations. Gulf has lost share over several years, while Interior slowed in the second half of one year. One solution for both regions may therefore not fit.

**Recommended actions**

1. For Gulf, review coverage and sales plans across all four years.
2. For Interior, review Q3 and Q4 of 2024 to find out why the pace of the early part of the year did not continue.
3. Do not move budget between regions based on growth rates alone.

**Additional data needed.** Market size, targets and selling costs by region, number of salespeople, sales channels and number of active customers.

**Limitations.** Growing more slowly than the company does not mean poor performance, because there is no market size to compare with. A region has few sales lines per quarter (Gulf had 54 in Q1 2024), so quarterly percentages move easily.

## 4. More than 90% of sales and gross profit come from five Chocolate products

**Period:** 2024, with concentration since 2021 for context. **Scope:** 15 products in the catalog. **Queries:** Q5a, Q5b, Q8, I4.

**Figures**

- The five Chocolate products account for 92.36% of sales and 94.55% of gross profit in 2024. Over four years, their share of sales stayed between 91.03% and 95.73%.
- The group accounts for 90.88% of the increase in sales in 2024.
- No product dominates within the group. Each product has between 16.56% and 20.30% of sales.
- According to the catalog, all five products belong to two factories: Lot's O' Nuts (53.43% of sales) and Wicked Choccy's (38.93%).
- Illustration: if Chocolate sales fell 10% and everything else stayed the same, gross profit would fall by 2,926.28, or 9.45% of the company total.

**Business meaning.** The risk lies in the product group and its two factories, not in a single product. The other ten products make up only 7.64% of sales, so they could hardly offset a sharp fall in Chocolate.

**Recommended actions**

1. Give priority to monitoring the availability of these five products, especially before September.
2. Confirm whether the two factories have a backup plan for disruptions.
3. Clarify the role of the other ten products before deciding to expand or drop them. Low sales alone are not enough reason to drop a product.

**Additional data needed.** Stock levels and stockouts, output and capacity of each factory, sources of ingredients and number of outlets selling each product.

**Limitations.** Factories come from the product catalog, not from production data (A5). The source does not say whether the other ten products sell little because of demand, distribution or intent. Eight of them have fewer than 30 sales lines in 2024, so no trend is reported for individual products.

## 5. Lickable Wallpaper has the largest hypothetical profit gap, but it equals only 1.50% of company gross profit

**Period:** 2024. Margin change is measured against 2023. **Scope:** nine products with a gross profit margin below the overall margin of 65.90%. **Queries:** Q5a, Q6, Q7a, Q7b, I5.

**Figures**

> **The profit gap is a hypothetical scenario, not profit that was actually lost.** It answers one question: if the product had the overall margin of 65.90% and the same sales, how much higher would gross profit be? The data does not show whether that margin is achievable.

The four products with the largest gaps:

| Product | Sales | Margin | Profit gap (hypothetical) | Value of 1 percentage point of margin (hypothetical) |
| --- | ---: | ---: | ---: | ---: |
| Lickable Wallpaper | 2,920.00 | 50.00% | 464.21 | 29.20 |
| Kazookles | 312.00 | 7.69% | 181.60 | 3.12 |
| Milk Chocolate | 8,752.25 | 64.92% | 85.28 | 87.52 |
| Triple Dazzle Caramel | 9,532.50 | 65.33% | 53.78 | 95.33 |

- The hypothetical gap equals 1.50% of actual company gross profit for Lickable Wallpaper and 0.59% for Kazookles.
- Actual gross profit of Lickable Wallpaper in 2024 is 1,460.00.
- The overall margin fell 0.1390 percentage points from 2023. In the split by product mix, Lickable Wallpaper is the largest negative part, at −0.1094 points, as its share rose from 5.53% to 6.22%.

**Business meaning.** There are two different directions. Among products with at least 1% of sales, Lickable Wallpaper is the furthest below the overall margin. For Milk Chocolate and Triple Dazzle Caramel, each percentage point of margin is worth about three times as much as for Lickable Wallpaper. A low margin is not a reason to stop selling either: Lickable Wallpaper still has a positive gross profit.

**Recommended actions**

1. Ask for the detailed costs of Lickable Wallpaper first, to see what makes up the unit cost of 10.00 on a price of 20.00. Prices and unit costs come from the product catalog.
2. Check whether the price of 3.25 and the unit cost of 3.00 for Kazookles were entered correctly.
3. Look for cost savings in Triple Dazzle Caramel and Milk Chocolate, because each percentage point of margin is worth more there.
4. Do not raise prices before a small-scale test.

**Additional data needed.** Production costs by component, price history, discounts, and shipping and marketing costs by product.

**Limitations.** Lickable Wallpaper has only 39 sales lines in 2024 and Kazookles has 24. Gross profit subtracts production cost only (L5). Prices did not change over the four years, so the data does not show how customers would react to a price change.

## 6. The company met its target, but Division targets are far from the previous year's sales

**Period:** 2024, with targets compared with 2023 sales. **Scope:** three Divisions, United States and Canada. **Queries:** Q9, Q11b, I6.

**Figures**

| | 2023 sales | 2024 target | Target vs 2023 | 2024 sales | Achievement |
| --- | ---: | ---: | ---: | ---: | ---: |
| Chocolate | 34,193.38 | 27,000.00 | −21.04% | 43,379.96 | 160.67% |
| Other | 2,480.50 | 3,000.00 | +20.94% | 3,470.75 | 115.69% |
| Sugar | 185.44 | 15,000.00 | +7,988.87% | 117.40 | 0.78% |
| Company | 36,859.32 | 45,000.00 | +22.09% | 46,968.11 | 104.37% |

- The Sugar target is one third of the total target, and 80.89 times the best year of that Division.
- The Chocolate target is below 2023 sales. Chocolate reached its full-year target as early as October.
- Chocolate exceeded its target by 16,379.96, while Sugar fell short by 14,882.60. Without Sugar, the other two Divisions reached 156.17%.

**Business meaning.** The company figure of 104.37% does not show two gaps in opposite directions at Division level. The 160.67% of Chocolate is measured against a target below the previous year's sales. The 0.78% of Sugar is measured against a target many times higher than it has ever sold. The data does not say how the targets were set, so **it is not possible to conclude whether they are right or wrong**. The gaps may have a business reason, such as a plan to expand Sugar or to shift focus away from Chocolate. Achievement by Division should therefore be used to judge results only once the basis of the targets is understood.

**Recommended actions**

1. Ask whoever set the targets about the basis for 15,000 for Sugar and 27,000 for Chocolate, including the business plan, the product classification and the growth assumptions.
2. For the next period, record the assumptions next to each target, together with the previous year's sales for easy comparison.
3. When reporting the company result, always show the three Divisions with it.

**Additional data needed.** How the targets were set and when they were approved, the business plan for Sugar, targets by month and region, and the fiscal calendar.

**Limitations**

- The previous year's sales are only a reference point, not the only way to set a target.
- The source has a single full-year target for each Division. The calendar year and the inclusion of Canada are assumptions (A1, A2). For the United States alone, sales are 45,959.35 and achievement is 102.13%.
- The company surplus is sensitive to the 313 suspected repeated rows. Without them, the surplus falls from 1,968.11 to 831.21 and achievement falls to 101.85% (I6, scenario Without repeats).
- Sugar has only 13 sales lines in 2024.

## Sensitivity to the 313 suspected repeated rows

The main figures keep all 313 suspected repeats (D2). Table S of script `06` assesses 22 conclusions in two scenarios, with and without these rows. All 22 conclusions hold (`HOLDS`). The table below shows the main ones.

| Insight | Conclusion assessed | Figure used | All rows | Without repeats | Code |
| ---: | --- | --- | ---: | ---: | --- |
| 1 | Value per order is the negative part of growth in 2023 and 2024 | Part from value per order, 2024 | −426.37 | −298.91 | S1.1 |
| 1 | In 2022, orders grew but sales changed by less than 1% | Sales growth in 2022 | 0.17% | −0.55% | S1.2 |
| 2 | The peak ratio is at least 2 in every year | Lowest ratio of the four years | 2.20 | 2.20 | S2.3 |
| 3 | Interior is furthest behind the company pace | Gap of Interior | −573.94 | −585.61 | S3.2 |
| 3 | Gulf is second furthest behind and has the slowest growth | Gap of Gulf | −489.84 | −543.76 | S3.3 |
| 4 | Chocolate has more than 90% of sales in every year | Lowest share of the four years | 91.03% | 90.84% | S4.1 |
| 5 | Lickable Wallpaper has the largest hypothetical gap | Hypothetical profit gap | 464.21 | 462.89 | S5.1 |
| 6 | The company meets its target | Achievement | 104.37% | 101.85% | S6.1 |
| 6 | The Chocolate target is below 2023 sales | Target vs 2023 | −21.04% | −18.70% | S6.2 |

The two most sensitive figures are 2022 growth, which turns from a slight increase into a slight decrease, and the company surplus over target, which falls by more than half. This table covers only the effect of the suspected repeats, not other assumptions such as A1, A2 or A6.

## What is deliberately not concluded

| Figure | Reason |
| --- | --- |
| Canada grew 59.87% | Only 67 sales lines in 2024, with signs of copied order patterns (L9) |
| Sugar fell 36.69% | A comparison between 13 and 12 sales lines |
| May fell 3.70% and July fell 2.44% in 2024 | Small decreases based on a single pair of years, not enough to call a trend |
| Which targets are right or wrong | The source does not say how the targets were set |
| Which factory performs better | Factories are assigned through the catalog only, with no production data (A5) |

## General limitations

- This is a sample data set from Maven Analytics (L10). The insights illustrate an analysis method and do not describe a real company.
- Every year-over-year rate uses the previous year as the denominator. Every share uses the total of the same year as the denominator.
