/*
06_business_insights.sql
Day 6.2 - Derived figures used in docs/business_insights.md.

SCOPE
- Reads schema mart only. Temporary tables (#) disappear when the session closes.
- The base figures of Q1-Q11 come from 05_data_analysis.sql. This script only adds figures that 05 does not print,
  with one result set per insight. Codes I1-I6 match the insight numbers.
- Table S at the end checks whether each main conclusion still holds in both scenarios.

TWO SCENARIOS
- All lines:       all 10,194 rows, the main figures of the project (D2).
- Without repeats: excludes the 313 suspected repeats, only to see whether a conclusion changes (Day 2.3, scenario C).

HOW TO RUN (after 04)
- SSMS: open the file and click Execute.
- PowerShell: sqlcmd -S "<server>\<instance>" -E -b -W -s "|" -i sql\06_business_insights.sql
*/

USE FMCG_Sales;

SET NOCOUNT ON;

IF OBJECT_ID(N'mart.FactSales') IS NULL OR OBJECT_ID(N'mart.FactTarget') IS NULL
    THROW 50060, 'Mart tables not found. Run 04_data_modeling.sql first.', 1;

/* One row per sales line and scenario. */
DROP TABLE IF EXISTS #lines;
SELECT
    s.scenario, d.[Year] AS sales_year, d.[Month Number] AS month_number, g.[Region] AS region,
    p.[Division] AS division, p.[Product Display Name] AS product_name,
    f.[Inferred Order Key] AS order_key, f.[Units] AS units, f.[Sales] AS sales, f.[Gross Profit] AS gross_profit
INTO #lines
FROM mart.FactSales AS f
INNER JOIN mart.DimDate AS d ON d.[Date] = f.[Order Date]
INNER JOIN mart.DimGeography AS g ON g.[Geography Key] = f.[Geography Key]
INNER JOIN mart.DimProduct AS p ON p.[Product ID] = f.[Product ID]
INNER JOIN (VALUES ('All lines', 1), ('Without repeats', 0)) AS s (scenario, keep_repeats)
    ON s.keep_repeats = 1 OR f.[Is Surplus Repeat] = 0;

/* One row per year and scenario, with the figures of the previous year. */
DROP TABLE IF EXISTS #year;
WITH yearly AS (
    SELECT
        scenario, sales_year,
        CAST(SUM(sales) AS DECIMAL(18, 2)) AS sales,
        CAST(SUM(gross_profit) AS DECIMAL(18, 2)) AS gross_profit,
        COUNT(DISTINCT order_key) AS orders
    FROM #lines
    GROUP BY scenario, sales_year
)
SELECT
    *,
    LAG(sales) OVER (PARTITION BY scenario ORDER BY sales_year) AS previous_sales,
    LAG(orders) OVER (PARTITION BY scenario ORDER BY sales_year) AS previous_orders
INTO #year
FROM yearly;

/* ===========================================================================
   I1. Sales growth split by estimated orders and value per order (AOV)
   Orders effect = (orders this year - last year) x AOV last year.
   AOV effect    = (AOV this year - last year) x orders this year.
   The two parts add up exactly to the change in sales. This is an arithmetic split and does not prove a cause.
=========================================================================== */
SELECT
    'I1' AS insight, scenario, sales_year, sales - previous_sales AS sales_change,
    CAST((orders - previous_orders) * previous_sales / previous_orders AS DECIMAL(18, 2)) AS orders_effect,
    CAST(sales - orders * previous_sales / previous_orders AS DECIMAL(18, 2)) AS aov_effect
FROM #year
WHERE previous_sales IS NOT NULL
ORDER BY scenario, sales_year;

/* ===========================================================================
   I2. September, November and December as a group, in each year
   Compares the average month of this group with the average month of the other nine.
=========================================================================== */
WITH season AS (
    SELECT
        scenario, sales_year,
        CAST(SUM(CASE WHEN month_number IN (9, 11, 12) THEN sales ELSE 0 END) AS DECIMAL(18, 2)) AS peak_sales,
        CAST(SUM(sales) AS DECIMAL(18, 2)) AS total_sales,
        SUM(CASE WHEN month_number IN (9, 11, 12) THEN units ELSE 0 END) AS peak_units,
        SUM(units) AS total_units
    FROM #lines
    GROUP BY scenario, sales_year
)
SELECT
    'I2' AS insight, scenario, sales_year, peak_sales,
    CAST(100 * peak_sales / total_sales AS DECIMAL(9, 2)) AS peak_sales_share_pct,
    CAST((peak_sales / 3) / ((total_sales - peak_sales) / 9) AS DECIMAL(9, 2)) AS peak_to_other_month_sales,
    peak_units,
    CAST(100.0 * peak_units / total_units AS DECIMAL(9, 2)) AS peak_units_share_pct,
    CAST((peak_units / 3.0) / ((total_units - peak_units) / 9.0) AS DECIMAL(9, 2)) AS peak_to_other_month_units
FROM season
ORDER BY scenario, sales_year;

/* ===========================================================================
   I3. Regions compared with the growth pace of the company, 2024
   gap_to_company_pace = 2024 sales - 2023 sales x (1 + company growth).
   A negative number means that the region grew more slowly than the company. The four regions add up to 0.
=========================================================================== */
WITH regional AS (
    SELECT
        scenario, region,
        CAST(SUM(CASE WHEN sales_year = 2023 THEN sales ELSE 0 END) AS DECIMAL(18, 2)) AS sales_2023,
        CAST(SUM(CASE WHEN sales_year = 2024 THEN sales ELSE 0 END) AS DECIMAL(18, 2)) AS sales_2024
    FROM #lines
    GROUP BY scenario, region
)
SELECT
    'I3' AS insight, r.scenario, r.region, r.sales_2023, r.sales_2024,
    CAST(100 * (r.sales_2024 / r.sales_2023 - 1) AS DECIMAL(9, 2)) AS yoy_sales_pct,
    CAST(100 * (r.sales_2024 - r.sales_2023) / (y.sales - y.previous_sales) AS DECIMAL(9, 2)) AS share_of_increase_pct,
    CAST(r.sales_2024 - r.sales_2023 * y.sales / y.previous_sales AS DECIMAL(18, 2)) AS gap_to_company_pace
FROM regional AS r
INNER JOIN #year AS y ON y.scenario = r.scenario AND y.sales_year = 2024
ORDER BY r.scenario, gap_to_company_pace;

/* ===========================================================================
   I4. Dependence on Chocolate, 2024
   The last two columns are an illustration: how much company gross profit would fall if Chocolate sales fell by 10%
   and everything else stayed the same. This is not a forecast.
=========================================================================== */
WITH chocolate AS (
    SELECT
        scenario,
        CAST(SUM(CASE WHEN sales_year = 2023 THEN sales ELSE 0 END) AS DECIMAL(18, 2)) AS sales_2023,
        CAST(SUM(CASE WHEN sales_year = 2024 THEN sales ELSE 0 END) AS DECIMAL(18, 2)) AS sales_2024,
        CAST(SUM(CASE WHEN sales_year = 2024 THEN gross_profit ELSE 0 END) AS DECIMAL(18, 2)) AS gross_profit_2024
    FROM #lines
    WHERE division = 'Chocolate'
    GROUP BY scenario
)
SELECT
    'I4' AS insight, c.scenario,
    CAST(100 * c.sales_2024 / y.sales AS DECIMAL(9, 2)) AS sales_share_pct,
    CAST(100 * c.gross_profit_2024 / y.gross_profit AS DECIMAL(9, 2)) AS gross_profit_share_pct,
    CAST(100 * (c.sales_2024 - c.sales_2023) / (y.sales - y.previous_sales) AS DECIMAL(9, 2)) AS share_of_increase_pct,
    CAST(-0.1 * c.gross_profit_2024 AS DECIMAL(18, 2)) AS gross_profit_change_if_minus_10_pct,
    CAST(-10 * c.gross_profit_2024 / y.gross_profit AS DECIMAL(9, 2)) AS company_gross_profit_change_pct
FROM chocolate AS c
INNER JOIN #year AS y ON y.scenario = c.scenario AND y.sales_year = 2024
ORDER BY c.scenario;

/* ===========================================================================
   I5. Gross profit gap of the products below the overall margin, 2024
   HYPOTHETICAL SCENARIO, not profit that was actually lost.
   gross_profit_gap = sales x overall margin - gross profit: the difference if the product had the overall margin
   and the same sales. value_of_1_pp = 1% of sales: the value of each percentage point of margin.
   Customer reactions to a price change are not included.
=========================================================================== */
WITH product AS (
    SELECT
        scenario, product_name, COUNT(*) AS sales_lines,
        SUM(units) AS units,
        CAST(SUM(sales) AS DECIMAL(18, 2)) AS sales,
        CAST(SUM(gross_profit) AS DECIMAL(18, 2)) AS gross_profit
    FROM #lines
    WHERE sales_year = 2024
    GROUP BY scenario, product_name
)
SELECT
    'I5' AS insight, p.scenario, p.product_name, p.sales_lines, p.units, p.sales,
    CAST(100 * p.gross_profit / p.sales AS DECIMAL(9, 2)) AS margin_pct,
    CAST(p.sales * y.gross_profit / y.sales - p.gross_profit AS DECIMAL(18, 2)) AS gross_profit_gap,
    CAST(100 * (p.sales * y.gross_profit / y.sales - p.gross_profit) / y.gross_profit AS DECIMAL(9, 2)) AS gap_share_of_company_gp_pct,
    CAST(p.sales / 100 AS DECIMAL(18, 2)) AS value_of_1_pp
FROM product AS p
INNER JOIN #year AS y ON y.scenario = p.scenario AND y.sales_year = 2024
WHERE p.gross_profit / p.sales < y.gross_profit / y.sales
ORDER BY p.scenario, gross_profit_gap DESC;

/* ===========================================================================
   I6. 2024 targets compared with the sales of earlier years
   Only compares targets with past sales. The source does not say how the targets were set, so nothing is concluded about whether they are right.
=========================================================================== */
WITH division_year AS (
    SELECT
        l.scenario,
        CASE WHEN GROUPING(l.division) = 1 THEN 'All divisions' ELSE l.division END AS division,
        l.sales_year, CAST(SUM(l.sales) AS DECIMAL(18, 2)) AS sales
    FROM #lines AS l
    GROUP BY GROUPING SETS ((l.scenario, l.division, l.sales_year), (l.scenario, l.sales_year))
    UNION ALL
    SELECT scenario, 'Chocolate + Other', sales_year, CAST(SUM(sales) AS DECIMAL(18, 2))
    FROM #lines
    WHERE division <> 'Sugar'
    GROUP BY scenario, sales_year
),
pivoted AS (
    SELECT
        scenario, division,
        MAX(CASE WHEN sales_year = 2023 THEN sales END) AS sales_2023,
        MAX(CASE WHEN sales_year = 2024 THEN sales END) AS sales_2024,
        MAX(sales) AS best_year_sales
    FROM division_year
    GROUP BY scenario, division
),
targets AS (
    SELECT [Division] AS division, CAST([Target] AS DECIMAL(18, 2)) AS target FROM mart.FactTarget WHERE [Target Year] = 2024
    UNION ALL
    SELECT 'All divisions', CAST(SUM([Target]) AS DECIMAL(18, 2)) FROM mart.FactTarget WHERE [Target Year] = 2024
    UNION ALL
    SELECT 'Chocolate + Other', CAST(SUM([Target]) AS DECIMAL(18, 2)) FROM mart.FactTarget WHERE [Target Year] = 2024 AND [Division] <> 'Sugar'
)
SELECT
    'I6' AS insight, p.scenario, p.division, p.sales_2023, t.target, p.sales_2024,
    CAST(100 * (t.target / p.sales_2023 - 1) AS DECIMAL(9, 2)) AS target_vs_2023_pct,
    CAST(100 * p.sales_2024 / t.target AS DECIMAL(9, 2)) AS achievement_pct,
    p.best_year_sales,
    CAST(t.target / p.best_year_sales AS DECIMAL(9, 2)) AS target_to_best_year
FROM pivoted AS p
INNER JOIN targets AS t ON t.division = p.division
ORDER BY p.scenario, p.division;

/* ===========================================================================
   S. SENSITIVITY: does each main conclusion still hold without the 313 suspected repeats?
   One row per conclusion. measured is the figure being assessed, described in square brackets.
   Totals are cast to FLOAT before dividing. SUM returns DECIMAL(38, 2), and dividing two such values keeps only 6 decimals.
   HOLDS = true in both scenarios. CHANGES = no longer true without the suspected repeats.
=========================================================================== */
DROP TABLE IF EXISTS #conclusions;
CREATE TABLE #conclusions (
    code VARCHAR(5) NOT NULL, scenario VARCHAR(20) NOT NULL, conclusion VARCHAR(200) NOT NULL,
    measured DECIMAL(18, 4) NULL, holds BIT NOT NULL
);

/* Insight 1 */
WITH effects AS (
    SELECT scenario, sales_year, sales, previous_sales, orders, previous_orders,
        (orders - previous_orders) * previous_sales / previous_orders AS orders_effect,
        sales - orders * previous_sales / previous_orders AS aov_effect
    FROM #year
    WHERE previous_sales IS NOT NULL
)
INSERT INTO #conclusions
SELECT 'S1.1', scenario, 'Orders effect positive and AOV effect negative in 2023 and 2024 [AOV effect 2024]',
    MAX(CASE WHEN sales_year = 2024 THEN aov_effect END), MIN(CASE WHEN orders_effect > 0 AND aov_effect < 0 THEN 1 ELSE 0 END)
FROM effects WHERE sales_year IN (2023, 2024) GROUP BY scenario
UNION ALL
SELECT 'S1.2', scenario, 'Orders grew in 2022 while sales moved less than 1% [YoY sales 2022, %]',
    100 * (sales / previous_sales - 1), CASE WHEN orders > previous_orders AND ABS(sales / previous_sales - 1) < 0.01 THEN 1 ELSE 0 END
FROM effects WHERE sales_year = 2022;

/* Insight 2. Monthly average = sales of the year / 12, calculated separately for each year. */
WITH monthly AS (
    SELECT scenario, sales_year, month_number, CAST(SUM(sales) AS FLOAT) AS sales
    FROM #lines
    GROUP BY scenario, sales_year, month_number
),
ranked AS (
    SELECT *,
        CASE WHEN sales > SUM(sales) OVER (PARTITION BY scenario, sales_year) / 12 THEN 1 ELSE 0 END AS above_average,
        ROW_NUMBER() OVER (PARTITION BY scenario, sales_year ORDER BY sales) AS lowest_rank
    FROM monthly
),
ratio AS (
    SELECT scenario, sales_year,
        (SUM(CASE WHEN month_number IN (9, 11, 12) THEN sales END) / 3) / (SUM(CASE WHEN month_number NOT IN (9, 11, 12) THEN sales END) / 9) AS peak_ratio
    FROM monthly
    GROUP BY scenario, sales_year
)
INSERT INTO #conclusions
SELECT 'S2.1', scenario, 'Sep, Nov and Dec above the monthly average of their own year, 4 of 4 years [months above, of 12]',
    SUM(above_average), CASE WHEN SUM(above_average) = 12 THEN 1 ELSE 0 END
FROM ranked WHERE month_number IN (9, 11, 12) GROUP BY scenario
UNION ALL
SELECT 'S2.2', scenario, 'Feb lowest and Jan second lowest, 4 of 4 years [matching months, of 8]',
    COUNT(*), CASE WHEN COUNT(*) = 8 THEN 1 ELSE 0 END
FROM ranked WHERE (month_number = 2 AND lowest_rank = 1) OR (month_number = 1 AND lowest_rank = 2) GROUP BY scenario
UNION ALL
SELECT 'S2.3', scenario, 'Average peak month at least twice the average of the other nine months, every year [lowest ratio]',
    MIN(peak_ratio), CASE WHEN MIN(peak_ratio) >= 2 THEN 1 ELSE 0 END
FROM ratio GROUP BY scenario
UNION ALL
SELECT 'S2.4', scenario, 'Oct above the monthly average in only 2 of 4 years [years above]',
    SUM(above_average), CASE WHEN SUM(above_average) = 2 THEN 1 ELSE 0 END
FROM ranked WHERE month_number = 10 GROUP BY scenario;

/* Insight 3 */
WITH region_year AS (
    SELECT scenario, region, sales_year, CAST(SUM(sales) AS FLOAT) AS sales,
        CAST(SUM(CASE WHEN month_number <= 3 THEN sales END) AS FLOAT) AS q1, CAST(SUM(CASE WHEN month_number >= 10 THEN sales END) AS FLOAT) AS q4,
        CAST(SUM(CASE WHEN month_number <= 6 THEN sales END) AS FLOAT) AS h1, CAST(SUM(CASE WHEN month_number >= 7 THEN sales END) AS FLOAT) AS h2
    FROM #lines
    GROUP BY scenario, region, sales_year
),
compared AS (
    SELECT r.*, y.sales AS company, y.previous_sales AS company_previous, r.sales / y.sales AS share,
        LAG(r.sales) OVER (PARTITION BY r.scenario, r.region ORDER BY r.sales_year) AS previous,
        LAG(r.sales / y.sales) OVER (PARTITION BY r.scenario, r.region ORDER BY r.sales_year) AS previous_share,
        r.q1 / LAG(r.q1) OVER (PARTITION BY r.scenario, r.region ORDER BY r.sales_year) - 1 AS q1_growth,
        r.q4 / LAG(r.q4) OVER (PARTITION BY r.scenario, r.region ORDER BY r.sales_year) - 1 AS q4_growth,
        r.h1 / LAG(r.h1) OVER (PARTITION BY r.scenario, r.region ORDER BY r.sales_year) - 1 AS h1_growth,
        r.h2 / LAG(r.h2) OVER (PARTITION BY r.scenario, r.region ORDER BY r.sales_year) - 1 AS h2_growth
    FROM region_year AS r
    INNER JOIN #year AS y ON y.scenario = r.scenario AND y.sales_year = r.sales_year
),
ranked AS (
    SELECT *,
        sales - previous * company / company_previous AS gap,
        RANK() OVER (PARTITION BY scenario ORDER BY sales DESC) AS sales_rank,
        RANK() OVER (PARTITION BY scenario ORDER BY sales / previous DESC) AS growth_rank,
        RANK() OVER (PARTITION BY scenario ORDER BY sales - previous * company / company_previous) AS gap_rank
    FROM compared
    WHERE sales_year = 2024
)
INSERT INTO #conclusions
SELECT 'S3.1', scenario, 'Pacific has the largest sales and the fastest growth in 2024 [YoY sales, %]',
    100 * (sales / previous - 1), CASE WHEN sales_rank = 1 AND growth_rank = 1 THEN 1 ELSE 0 END
FROM ranked WHERE region = 'Pacific'
UNION ALL
SELECT 'S3.2', scenario, 'Interior has the largest shortfall against the company pace [gap]',
    gap, CASE WHEN gap < 0 AND gap_rank = 1 THEN 1 ELSE 0 END
FROM ranked WHERE region = 'Interior'
UNION ALL
SELECT 'S3.3', scenario, 'Gulf has the second largest shortfall and the slowest growth [gap]',
    gap, CASE WHEN gap < 0 AND gap_rank = 2 AND growth_rank = 4 THEN 1 ELSE 0 END
FROM ranked WHERE region = 'Gulf'
UNION ALL
SELECT 'S3.4', scenario, 'Gulf sales share falls every year from 2021 to 2024 [share 2024, %]',
    MAX(CASE WHEN sales_year = 2024 THEN 100 * share END), MIN(CASE WHEN share < previous_share THEN 1 ELSE 0 END)
FROM compared WHERE region = 'Gulf' AND previous_share IS NOT NULL GROUP BY scenario
UNION ALL
SELECT 'S3.5', scenario, 'Gulf falls in Q1 2024 and grows in Q4 2024 [YoY sales Q1, %]',
    100 * q1_growth, CASE WHEN q1_growth < 0 AND q4_growth > 0 THEN 1 ELSE 0 END
FROM ranked WHERE region = 'Gulf'
UNION ALL
SELECT 'S3.6', scenario, 'Interior grows more slowly in the second half of 2024 than in the first [YoY sales second half, %]',
    100 * h2_growth, CASE WHEN h2_growth < h1_growth THEN 1 ELSE 0 END
FROM ranked WHERE region = 'Interior';

/* Insights 4 and 5 share one product table. Pairing every product with every year keeps products that had no sales in a year. */
DROP TABLE IF EXISTS #product;
SELECT p.scenario, p.product_name, p.division, p.margin, y.sales_year,
    COALESCE(s.sales, 0) AS sales, COALESCE(s.gross_profit, 0) AS gross_profit,
    y.sales AS company_sales, y.gross_profit AS company_gross_profit
INTO #product
FROM (SELECT scenario, product_name, division, CAST(SUM(gross_profit) AS FLOAT) / SUM(sales) AS margin FROM #lines GROUP BY scenario, product_name, division) AS p
INNER JOIN #year AS y ON y.scenario = p.scenario
LEFT JOIN (SELECT scenario, product_name, sales_year, CAST(SUM(sales) AS FLOAT) AS sales, CAST(SUM(gross_profit) AS FLOAT) AS gross_profit
           FROM #lines GROUP BY scenario, product_name, sales_year) AS s
    ON s.scenario = p.scenario AND s.product_name = p.product_name AND s.sales_year = y.sales_year;

WITH chocolate AS (
    SELECT scenario, sales_year, SUM(sales) / MAX(company_sales) AS sales_share, SUM(gross_profit) / MAX(company_gross_profit) AS gross_profit_share,
        MAX(sales) / MAX(company_sales) AS largest_product_share
    FROM #product WHERE division = 'Chocolate' GROUP BY scenario, sales_year
)
INSERT INTO #conclusions
SELECT 'S4.1', scenario, 'Chocolate above 90% of sales in every year [lowest share, %]',
    100 * MIN(sales_share), CASE WHEN MIN(sales_share) > 0.9 THEN 1 ELSE 0 END
FROM chocolate GROUP BY scenario
UNION ALL
SELECT 'S4.2', scenario, 'Chocolate above 90% of gross profit in 2024 [share, %]',
    100 * gross_profit_share, CASE WHEN gross_profit_share > 0.9 THEN 1 ELSE 0 END
FROM chocolate WHERE sales_year = 2024
UNION ALL
SELECT 'S4.3', scenario, 'No single product above 25% of sales in 2024 [largest share, %]',
    100 * largest_product_share, CASE WHEN largest_product_share < 0.25 THEN 1 ELSE 0 END
FROM chocolate WHERE sales_year = 2024;

WITH products_2024 AS (
    SELECT c.scenario, c.product_name, c.sales,
        c.sales * c.company_gross_profit / c.company_sales - c.gross_profit AS gap,
        100 * (c.sales / c.company_sales - b.sales / b.company_sales) * (c.margin - b.company_gross_profit / b.company_sales) AS mix_effect
    FROM #product AS c
    INNER JOIN #product AS b ON b.scenario = c.scenario AND b.product_name = c.product_name AND b.sales_year = 2023
    WHERE c.sales_year = 2024
),
ranked AS (
    SELECT *, RANK() OVER (PARTITION BY scenario ORDER BY gap DESC) AS gap_rank, RANK() OVER (PARTITION BY scenario ORDER BY mix_effect) AS mix_rank
    FROM products_2024
)
INSERT INTO #conclusions
SELECT 'S5.1', scenario, 'Lickable Wallpaper has the largest hypothetical gross profit gap [gap]', gap, CASE WHEN gap_rank = 1 THEN 1 ELSE 0 END
FROM ranked WHERE product_name = 'Lickable Wallpaper'
UNION ALL
SELECT 'S5.2', scenario, 'Lickable Wallpaper has the most negative margin mix effect [pp]', mix_effect, CASE WHEN mix_rank = 1 AND mix_effect < 0 THEN 1 ELSE 0 END
FROM ranked WHERE product_name = 'Lickable Wallpaper'
UNION ALL
SELECT 'S5.3', m.scenario, 'One margin point on Milk Chocolate or Triple Dazzle Caramel is worth over 2.5 times one on Lickable Wallpaper [lower ratio]',
    MIN(m.sales / l.sales), CASE WHEN MIN(m.sales / l.sales) > 2.5 THEN 1 ELSE 0 END
FROM ranked AS m
INNER JOIN ranked AS l ON l.scenario = m.scenario AND l.product_name = 'Lickable Wallpaper'
WHERE m.product_name IN ('Wonka Bar - Milk Chocolate', 'Wonka Bar - Triple Dazzle Caramel')
GROUP BY m.scenario;

/* Insight 6 */
WITH division_year AS (
    SELECT l.scenario, l.division, l.sales_year, CAST(SUM(l.sales) AS FLOAT) AS sales FROM #lines AS l GROUP BY l.scenario, l.division, l.sales_year
),
cumulative AS (
    SELECT scenario, month_number, SUM(SUM(sales)) OVER (PARTITION BY scenario ORDER BY month_number ROWS UNBOUNDED PRECEDING) AS sales
    FROM #lines WHERE sales_year = 2024 AND division = 'Chocolate' GROUP BY scenario, month_number
)
INSERT INTO #conclusions
SELECT 'S6.1', scenario, 'The company reaches its 2024 target [achievement, %]', 100 * sales / t.target, CASE WHEN sales >= t.target THEN 1 ELSE 0 END
FROM #year CROSS JOIN (SELECT SUM([Target]) AS target FROM mart.FactTarget WHERE [Target Year] = 2024) AS t
WHERE sales_year = 2024
UNION ALL
SELECT 'S6.2', d.scenario, 'The Chocolate target is below Chocolate sales of 2023 [target vs 2023, %]', 100 * (t.[Target] / d.sales - 1), CASE WHEN t.[Target] < d.sales THEN 1 ELSE 0 END
FROM division_year AS d INNER JOIN mart.FactTarget AS t ON t.[Division] = d.division AND t.[Target Year] = 2024
WHERE d.division = 'Chocolate' AND d.sales_year = 2023
UNION ALL
SELECT 'S6.3', d.scenario, 'The Sugar target is over 10 times the best year of Sugar [ratio]', MAX(t.[Target]) / MAX(d.sales), CASE WHEN MAX(t.[Target]) > 10 * MAX(d.sales) THEN 1 ELSE 0 END
FROM division_year AS d INNER JOIN mart.FactTarget AS t ON t.[Division] = d.division AND t.[Target Year] = 2024
WHERE d.division = 'Sugar' GROUP BY d.scenario
UNION ALL
SELECT 'S6.4', c.scenario, 'Chocolate passes its full-year target in October 2024 [month]', MIN(c.month_number), CASE WHEN MIN(c.month_number) = 10 THEN 1 ELSE 0 END
FROM cumulative AS c INNER JOIN mart.FactTarget AS t ON t.[Division] = 'Chocolate' AND t.[Target Year] = 2024
WHERE c.sales >= t.[Target] GROUP BY c.scenario;

SELECT
    code AS conclusion_code, conclusion,
    MAX(CASE WHEN scenario = 'All lines' THEN measured END) AS all_lines,
    MAX(CASE WHEN scenario = 'Without repeats' THEN measured END) AS without_repeats,
    CASE WHEN COUNT(*) = 2 AND MIN(CAST(holds AS INT)) = 1 THEN 'HOLDS' ELSE 'CHANGES' END AS result
FROM #conclusions
GROUP BY code, conclusion
ORDER BY code;

/* ===========================================================================
   CHECKS. The script stops with an error on any difference.
=========================================================================== */
IF (SELECT COUNT(*) FROM #lines WHERE scenario = 'All lines') <> 10194
   OR (SELECT COUNT(*) FROM #lines WHERE scenario = 'Without repeats') <> 9881
   OR (SELECT sales FROM #year WHERE scenario = 'All lines' AND sales_year = 2024) <> 46968.11
   OR (SELECT sales FROM #year WHERE scenario = 'Without repeats' AND sales_year = 2024) <> 45831.21
    THROW 50061, 'Totals differ from data_validation.md. Do not use these results.', 1;

IF (SELECT COUNT(*) FROM #conclusions WHERE scenario = 'All lines' AND holds = 1) <> 22
    THROW 50062, 'A conclusion of business_insights.md is not supported by the data.', 1;

PRINT 'Business insight figures completed.';
