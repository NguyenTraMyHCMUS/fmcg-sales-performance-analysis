/*
05_data_analysis.sql
Day 3 - Exploratory data analysis that answers business questions Q1-Q11.

SCOPE
- Reads schema mart only. Intermediate results are kept in temporary tables (#), which disappear when the session closes.
- Data: all 10,194 rows, including the 313 suspected repeats (D2). Time is based on Order Date (D1).
- The main period is 2024, compared with 2023 (B2). Each question states its filter and denominator right above the query.
- KPI formulas (M1-M14, O1-O5) are in docs/kpi_definitions.md.

ORDER
    Step 0       Product table by year, shared by Q5, Q6, Q7, Q8 and Q10
    Must         Q1, Q2, Q3, Q5, Q6, Q9, Q10
    Should       Q4, Q7, Q8, Q11
    Reference    KPIs by filter, used to compare with Power BI on Day 4-5
    Checks       Compare the results with values calculated independently on Day 1. The script fails on any difference

HOW RATIOS ARE CALCULATED
- Every ratio divides a total by a total. Ratios are never averaged.
- Totals are cast to DECIMAL(18, 2) before dividing. If SUM returns DECIMAL(38, 2), SQL Server keeps only
  6 decimals in the quotient. Rounding happens only in the final SELECT.
- NULLIF(denominator, 0) leaves a ratio blank when the denominator is 0, instead of causing a divide-by-zero error.

HOW TO RUN (after 04, SQLCMD Mode is not needed)
- SSMS: open the file and click Execute to run the whole file.
- PowerShell: sqlcmd -S "<server>\<instance>" -E -b -W -s "|" -i sql\05_data_analysis.sql
- The warning "Null value is eliminated by an aggregate" is normal: CASE returns NULL for the other years when pivoting.
*/

USE FMCG_Sales;

SET NOCOUNT ON;

IF OBJECT_ID(N'mart.FactSales') IS NULL OR OBJECT_ID(N'mart.FactTarget') IS NULL
    THROW 50040, 'Mart tables not found. Run 04_data_modeling.sql first.', 1;

/* ===========================================================================
   STEP 0. PRODUCTS BY YEAR
   One row per product and year, 15 x 4 = 60 rows.

   CROSS JOIN creates every pair of year and product, then sales are added with LEFT JOIN. As a result:
   - Products without transactions still appear, with sales of 0 and a blank margin (B14).
   - LAG in Q7 always goes back exactly one year. If a year were missing, LAG would take the wrong year.
=========================================================================== */
DROP TABLE IF EXISTS #product_year;
SELECT
    y.[Year] AS sales_year,
    p.[Product ID] AS product_id,
    p.[Product Display Name] AS product_name,
    p.[Division] AS division,
    p.[Factory] AS factory,
    COALESCE(s.sales_lines, 0) AS sales_lines,
    COALESCE(s.total_sales, 0) AS total_sales,
    COALESCE(s.gross_profit, 0) AS gross_profit,
    CAST(s.gross_profit / NULLIF(s.total_sales, 0) AS DECIMAL(18, 10)) AS margin
INTO #product_year
FROM (SELECT DISTINCT [Year] FROM mart.DimDate) AS y
CROSS JOIN mart.DimProduct AS p
LEFT JOIN (
    SELECT
        d.[Year],
        f.[Product ID],
        COUNT(*) AS sales_lines,
        CAST(SUM(f.[Sales]) AS DECIMAL(18, 2)) AS total_sales,
        CAST(SUM(f.[Gross Profit]) AS DECIMAL(18, 2)) AS gross_profit
    FROM mart.FactSales AS f
    INNER JOIN mart.DimDate AS d ON d.[Date] = f.[Order Date]
    GROUP BY d.[Year], f.[Product ID]
) AS s ON s.[Year] = y.[Year] AND s.[Product ID] = p.[Product ID];

/* ===========================================================================
   Q1 (Must). How did sales, units and gross profit change in 2024 compared with 2023?
   KPIs: M1-M7. Filter: none, whole company. Read the 2024 row.

   LAG returns the value of the previous row in year order. 2021 has no previous year, so its growth is blank.
   The temporary table also holds the estimated number of orders, which is reused in Q4.
=========================================================================== */
DROP TABLE IF EXISTS #q1_year;
WITH yearly AS (
    SELECT
        d.[Year] AS sales_year,
        CAST(SUM(f.[Sales]) AS DECIMAL(18, 2)) AS total_sales,
        CAST(SUM(f.[Units]) AS DECIMAL(18, 2)) AS total_units,
        CAST(SUM(f.[Gross Profit]) AS DECIMAL(18, 2)) AS gross_profit,
        CAST(COUNT(DISTINCT f.[Inferred Order Key]) AS DECIMAL(18, 2)) AS estimated_orders
    FROM mart.FactSales AS f
    INNER JOIN mart.DimDate AS d ON d.[Date] = f.[Order Date]
    GROUP BY d.[Year]
),
with_aov AS (
    SELECT *, CAST(total_sales / NULLIF(estimated_orders, 0) AS DECIMAL(18, 10)) AS estimated_aov
    FROM yearly
)
SELECT
    sales_year, total_sales, total_units, gross_profit, estimated_orders, estimated_aov,
    CAST(gross_profit / NULLIF(total_sales, 0) AS DECIMAL(18, 10)) AS margin,
    CAST(total_sales      / NULLIF(LAG(total_sales)      OVER (ORDER BY sales_year), 0) - 1 AS DECIMAL(18, 10)) AS sales_growth,
    CAST(total_units      / NULLIF(LAG(total_units)      OVER (ORDER BY sales_year), 0) - 1 AS DECIMAL(18, 10)) AS units_growth,
    CAST(gross_profit     / NULLIF(LAG(gross_profit)     OVER (ORDER BY sales_year), 0) - 1 AS DECIMAL(18, 10)) AS gross_profit_growth,
    CAST(estimated_orders / NULLIF(LAG(estimated_orders) OVER (ORDER BY sales_year), 0) - 1 AS DECIMAL(18, 10)) AS orders_growth,
    CAST(estimated_aov    / NULLIF(LAG(estimated_aov)    OVER (ORDER BY sales_year), 0) - 1 AS DECIMAL(18, 10)) AS aov_growth
INTO #q1_year
FROM with_aov;

SELECT
    'Q1' AS question, sales_year, total_sales, CAST(total_units AS INT) AS total_units, gross_profit,
    CAST(100 * margin AS DECIMAL(9, 2)) AS margin_pct,
    CAST(100 * sales_growth AS DECIMAL(9, 2)) AS yoy_sales_pct,
    CAST(100 * units_growth AS DECIMAL(9, 2)) AS yoy_units_pct,
    CAST(100 * gross_profit_growth AS DECIMAL(9, 2)) AS yoy_gross_profit_pct
FROM #q1_year
ORDER BY sales_year;

/* ===========================================================================
   Q2 (Must). How do sales vary by month, and does a seasonal pattern repeat across the years?
   KPIs: M1, M5. Filter: none. Always shows all four years (B12).

   Total sales differ between years, so each month is compared with the monthly average OF ITS OWN YEAR and
   ranked within that year. "Repeats" means that a month is above average in 4/4 years or in 0/4 years.
   Each month has only four observations, so the result is descriptive. No seasonal index is calculated.
=========================================================================== */
DROP TABLE IF EXISTS #q2_month;
WITH monthly AS (
    /* Starts from DimDate to have all 48 months, so that LAG(…, 12) is always the same month of the previous year. */
    SELECT
        d.[Month Start] AS month_start, d.[Year] AS sales_year, d.[Quarter Number] AS quarter_number,
        d.[Month Number] AS month_number, d.[Month Short Name] AS month_name,
        CAST(COALESCE(SUM(f.[Sales]), 0) AS DECIMAL(18, 2)) AS total_sales
    FROM mart.DimDate AS d
    LEFT JOIN mart.FactSales AS f ON f.[Order Date] = d.[Date]
    GROUP BY d.[Month Start], d.[Year], d.[Quarter Number], d.[Month Number], d.[Month Short Name]
)
SELECT
    *,
    AVG(total_sales) OVER (PARTITION BY sales_year) AS year_monthly_average,
    RANK() OVER (PARTITION BY sales_year ORDER BY total_sales DESC) AS rank_in_year,
    CAST(total_sales / NULLIF(LAG(total_sales, 12) OVER (ORDER BY month_start), 0) - 1 AS DECIMAL(18, 10)) AS sales_growth
INTO #q2_month
FROM monthly;

/* Result 2a. Pivot the years into columns with CASE inside the aggregate. */
SELECT
    'Q2a' AS question, month_number, month_name,
    MAX(CASE WHEN sales_year = 2021 THEN total_sales END) AS sales_2021,
    MAX(CASE WHEN sales_year = 2022 THEN total_sales END) AS sales_2022,
    MAX(CASE WHEN sales_year = 2023 THEN total_sales END) AS sales_2023,
    MAX(CASE WHEN sales_year = 2024 THEN total_sales END) AS sales_2024,
    CAST(100 * MAX(CASE WHEN sales_year = 2024 THEN sales_growth END) AS DECIMAL(9, 2)) AS yoy_2024_pct,
    SUM(CASE WHEN total_sales > year_monthly_average THEN 1 ELSE 0 END) AS years_above_average,
    MIN(rank_in_year) AS best_rank,
    MAX(rank_in_year) AS worst_rank
FROM #q2_month
GROUP BY month_number, month_name
ORDER BY month_number;

/* Result 2b. The same data by quarter, with each quarter's share of the year. */
DROP TABLE IF EXISTS #q2_quarter;
WITH quarterly AS (
    SELECT sales_year, quarter_number, CAST(SUM(total_sales) AS DECIMAL(18, 2)) AS total_sales
    FROM #q2_month
    GROUP BY sales_year, quarter_number
)
SELECT
    sales_year, quarter_number, total_sales,
    CAST(total_sales / CAST(SUM(total_sales) OVER (PARTITION BY sales_year) AS DECIMAL(18, 2)) AS DECIMAL(18, 10)) AS share_of_year,
    CAST(total_sales / NULLIF(LAG(total_sales, 4) OVER (ORDER BY sales_year, quarter_number), 0) - 1 AS DECIMAL(18, 10)) AS sales_growth
INTO #q2_quarter
FROM quarterly;

SELECT
    'Q2b' AS question, sales_year, CONCAT('Q', quarter_number) AS sales_quarter, total_sales,
    CAST(100 * share_of_year AS DECIMAL(9, 2)) AS share_of_year_pct,
    CAST(100 * sales_growth AS DECIMAL(9, 2)) AS yoy_sales_pct
FROM #q2_quarter
ORDER BY sales_year, quarter_number;

/* ===========================================================================
   Q3 (Must). Which region contributes most, and which regions grew or declined compared with the previous year?
   KPIs: M1, M5, M8. Filter: none. Denominator of the share: company sales of the same year.

   PARTITION BY region keeps LAG within one region. Without it, the 2021 row of one region would be compared with
   the 2024 row of another.
   Regions are viewed by year and quarter, because 47 of 192 region-month cells have fewer than 30 rows.
=========================================================================== */
DROP TABLE IF EXISTS #q3_region;
WITH regional AS (
    SELECT
        g.[Region] AS region, d.[Year] AS sales_year, COUNT(*) AS sales_lines,
        CAST(SUM(f.[Sales]) AS DECIMAL(18, 2)) AS total_sales
    FROM mart.FactSales AS f
    INNER JOIN mart.DimDate AS d ON d.[Date] = f.[Order Date]
    INNER JOIN mart.DimGeography AS g ON g.[Geography Key] = f.[Geography Key]
    GROUP BY g.[Region], d.[Year]
)
SELECT
    region, sales_year, sales_lines, total_sales,
    CAST(total_sales / CAST(SUM(total_sales) OVER (PARTITION BY sales_year) AS DECIMAL(18, 2)) AS DECIMAL(18, 10)) AS sales_share,
    total_sales - LAG(total_sales) OVER (PARTITION BY region ORDER BY sales_year) AS sales_change,
    CAST(total_sales / NULLIF(LAG(total_sales) OVER (PARTITION BY region ORDER BY sales_year), 0) - 1 AS DECIMAL(18, 10)) AS sales_growth
INTO #q3_region
FROM regional;

/* Result 3a. By year. */
SELECT
    'Q3a' AS question, sales_year, region, sales_lines, total_sales,
    CAST(100 * sales_share AS DECIMAL(9, 2)) AS sales_share_pct,
    sales_change,
    CAST(100 * sales_growth AS DECIMAL(9, 2)) AS yoy_sales_pct
FROM #q3_region
ORDER BY sales_year DESC, total_sales DESC;

/* Result 3b. Each quarter of 2024 compared with the same quarter of 2023, to see whether growth is even within the year. */
SELECT
    'Q3b' AS question, g.[Region] AS region, d.[Quarter] AS sales_quarter,
    SUM(CASE WHEN d.[Year] = 2023 THEN f.[Sales] END) AS sales_2023,
    SUM(CASE WHEN d.[Year] = 2024 THEN f.[Sales] END) AS sales_2024,
    CAST(100 * (CAST(SUM(CASE WHEN d.[Year] = 2024 THEN f.[Sales] END) AS DECIMAL(18, 2))
        / NULLIF(CAST(SUM(CASE WHEN d.[Year] = 2023 THEN f.[Sales] END) AS DECIMAL(18, 2)), 0) - 1) AS DECIMAL(9, 2)) AS yoy_sales_pct
FROM mart.FactSales AS f
INNER JOIN mart.DimDate AS d ON d.[Date] = f.[Order Date]
INNER JOIN mart.DimGeography AS g ON g.[Geography Key] = f.[Geography Key]
WHERE d.[Year] IN (2023, 2024)
GROUP BY g.[Region], d.[Quarter]
ORDER BY region, sales_quarter;

/* ===========================================================================
   Q5 (Must). Which products contribute the most sales and gross profit, and how concentrated are the results?
   KPIs: M1, M3, M8, M9, M10. Filter: year 2024. Denominator: all products of the same year (B13).

   The denominator and the ranks use all 15 products BEFORE picking the Top 5 or filtering low margins.
   Window functions make this possible because they keep the rows, while GROUP BY collapses them.
   - ROW_NUMBER also sorts by product_id, so that ranks are stable when sales are equal.
   - ROWS UNBOUNDED PRECEDING adds from the first row to the current row. SQL Server's default is RANGE,
     which adds rows with the same sort value together.
   - Products without sales are not ranked (section 3.3 of kpi_definitions.md).
=========================================================================== */
DROP TABLE IF EXISTS #product_rank;
WITH scope AS (
    SELECT
        *,
        CAST(SUM(total_sales) OVER (PARTITION BY sales_year) AS DECIMAL(18, 2)) AS scope_sales,
        CAST(SUM(gross_profit) OVER (PARTITION BY sales_year) AS DECIMAL(18, 2)) AS scope_gross_profit,
        CAST(SUM(total_sales) OVER (PARTITION BY sales_year ORDER BY total_sales DESC, product_id
            ROWS UNBOUNDED PRECEDING) AS DECIMAL(18, 2)) AS running_sales,
        ROW_NUMBER() OVER (PARTITION BY sales_year ORDER BY total_sales DESC, product_id) AS row_number_in_year
    FROM #product_year
)
SELECT
    sales_year, product_id, product_name, division, factory, sales_lines, total_sales, gross_profit, margin,
    CAST(scope_gross_profit / NULLIF(scope_sales, 0) AS DECIMAL(18, 10)) AS overall_margin,
    CAST(total_sales / NULLIF(scope_sales, 0) AS DECIMAL(18, 10)) AS sales_share,
    CAST(gross_profit / NULLIF(scope_gross_profit, 0) AS DECIMAL(18, 10)) AS gross_profit_share,
    CASE WHEN total_sales > 0 THEN row_number_in_year END AS sales_rank,
    CASE WHEN total_sales > 0 THEN CAST(running_sales / NULLIF(scope_sales, 0) AS DECIMAL(18, 10)) END AS cumulative_share,
    CASE
        WHEN sales_lines = 0 THEN 'No sales in period'
        WHEN sales_lines < 30 THEN 'Small sample'
        ELSE ''
    END AS sample_note
INTO #product_rank
FROM scope;

/* Result 5a. All 15 products in 2024. */
SELECT
    'Q5a' AS question, sales_rank, product_name, division, sales_lines, total_sales, gross_profit,
    CAST(100 * sales_share AS DECIMAL(9, 2)) AS sales_share_pct,
    CAST(100 * cumulative_share AS DECIMAL(9, 2)) AS cumulative_share_pct,
    CAST(100 * gross_profit_share AS DECIMAL(9, 2)) AS gross_profit_share_pct,
    sample_note
FROM #product_rank
WHERE sales_year = 2024
ORDER BY total_sales DESC, product_id;

/* Result 5b. Concentration in each year. The Top 5 is ranked again within each year. */
SELECT
    'Q5b' AS question, sales_year,
    SUM(CASE WHEN sales_lines > 0 THEN 1 ELSE 0 END) AS products_with_sales,
    CAST(100 * MAX(CASE WHEN sales_rank = 1 THEN cumulative_share END) AS DECIMAL(9, 2)) AS top1_share_pct,
    CAST(100 * MAX(CASE WHEN sales_rank = 5 THEN cumulative_share END) AS DECIMAL(9, 2)) AS top5_share_pct,
    CAST(100 * SUM(CASE WHEN sales_rank <= 5 THEN gross_profit_share END) AS DECIMAL(9, 2)) AS top5_gross_profit_share_pct,
    SUM(CASE WHEN sales_rank <= 5 AND division = 'Chocolate' THEN 1 ELSE 0 END) AS chocolate_products_in_top5
FROM #product_rank
GROUP BY sales_year
ORDER BY sales_year;

/* ===========================================================================
   Q6 (Must). Which products have a gross profit margin below the overall margin, and how much do they sell?
   KPIs: M1, M4, M8, S1. Filter: year 2024. Overall margin: calculated on all products (B10, B13).

   overall_margin was calculated in Q5 before the WHERE filter, so this list does not change the benchmark.
   Products without sales have a NULL margin. A comparison with NULL is neither true nor false, so
   Fun Dip is left out of the list automatically.
=========================================================================== */
SELECT
    'Q6' AS question, product_name, division, sales_lines, total_sales,
    CAST(100 * sales_share AS DECIMAL(9, 2)) AS sales_share_pct,
    CAST(100 * margin AS DECIMAL(9, 2)) AS margin_pct,
    CAST(100 * overall_margin AS DECIMAL(9, 2)) AS overall_margin_pct,
    CAST(100 * (margin - overall_margin) AS DECIMAL(9, 2)) AS margin_gap_pp,
    CAST(100 * gross_profit_share AS DECIMAL(9, 2)) AS gross_profit_share_pct,
    sample_note
FROM #product_rank
WHERE sales_year = 2024
  AND margin < overall_margin
ORDER BY total_sales DESC, product_id;

/* ===========================================================================
   Q9 (Must). What percentage of its 2024 target did each Division achieve, and what is the variance?
   KPIs: M11-M14. Fixed scope: year 2024, United States and Canada (B6, B11).

   The two Fact tables have different grains, so each one is aggregated to Division level BEFORE joining. Joining each sales
   row directly to its target would turn the total target into 88,461,000 instead of 45,000.
   GROUPING SETS ((division), ()) adds the company row. Achievement on that row is recalculated from
   the two totals. It is not the average of the three Divisions.
=========================================================================== */
DROP TABLE IF EXISTS #q9_target;
WITH actuals AS (
    SELECT p.[Division] AS division, COUNT(*) AS sales_lines, SUM(f.[Sales]) AS actual_sales
    FROM mart.FactSales AS f
    INNER JOIN mart.DimDate AS d ON d.[Date] = f.[Order Date]
    INNER JOIN mart.DimProduct AS p ON p.[Product ID] = f.[Product ID]
    WHERE d.[Year] = 2024
    GROUP BY p.[Division]
),
targets AS (
    SELECT [Division] AS division, SUM([Target]) AS sales_target
    FROM mart.FactTarget
    WHERE [Target Year] = 2024
    GROUP BY [Division]
)
SELECT
    CASE WHEN GROUPING(v.[Division]) = 1 THEN 'All divisions' ELSE v.[Division] END AS division,
    GROUPING(v.[Division]) AS is_total,
    SUM(COALESCE(a.sales_lines, 0)) AS sales_lines,
    CAST(SUM(COALESCE(a.actual_sales, 0)) AS DECIMAL(18, 2)) AS actual_sales,
    CAST(SUM(t.sales_target) AS DECIMAL(18, 2)) AS sales_target
INTO #q9_target
FROM mart.DimDivision AS v
LEFT JOIN actuals AS a ON a.division = v.[Division]
LEFT JOIN targets AS t ON t.division = v.[Division]
GROUP BY GROUPING SETS ((v.[Division]), ());

SELECT
    'Q9' AS question, division, sales_lines, actual_sales, sales_target,
    actual_sales - sales_target AS target_variance,
    CAST(100 * (actual_sales / NULLIF(sales_target, 0)) AS DECIMAL(9, 2)) AS achievement_pct,
    CASE
        WHEN sales_target IS NULL OR sales_target = 0 THEN NULL
        WHEN actual_sales >= sales_target THEN 'Achieved'
        ELSE 'Not Achieved'
    END AS target_status,
    CASE WHEN sales_lines < 30 THEN 'Small sample' ELSE '' END AS sample_note
FROM #q9_target
ORDER BY is_total, actual_sales DESC;

/* ===========================================================================
   Q10 (Must). Which products make up the 2024 sales of each Division?
   KPIs: M11, M8. Scope: year 2024, United States and Canada. Denominator: 2024 sales of the same Division.

   The denominator differs from Q5. PARTITION BY division gives each Division its own total, which matches selecting
   that Division in the filter. Only actual sales are shown, with no target next to a product (D7).
=========================================================================== */
DROP TABLE IF EXISTS #q10_division_product;
SELECT
    division, product_id, product_name, sales_lines, total_sales, sample_note,
    CAST(total_sales / NULLIF(CAST(SUM(total_sales) OVER (PARTITION BY division) AS DECIMAL(18, 2)), 0) AS DECIMAL(18, 10)) AS share_of_division
INTO #q10_division_product
FROM #product_rank
WHERE sales_year = 2024;

SELECT
    'Q10' AS question, division, product_name, sales_lines, total_sales,
    CAST(100 * share_of_division AS DECIMAL(9, 2)) AS share_of_division_pct,
    sample_note
FROM #q10_division_product
ORDER BY division, total_sales DESC, product_id;

/* ===========================================================================
   Q4 (Should). Does the change in sales come from the estimated number of orders or from the value per order?
   KPIs: O1-O3. Filter: none, whole company.

   Sales = orders x value per order, so (1 + sales growth) = (1 + order growth) x (1 + growth of value per order).
   Orders are counted with the inferred key (D3, A6), so the word "estimated" is kept.
=========================================================================== */
SELECT
    'Q4' AS question, sales_year,
    CAST(estimated_orders AS INT) AS estimated_orders,
    CAST(estimated_aov AS DECIMAL(9, 2)) AS estimated_aov,
    CAST(100 * sales_growth AS DECIMAL(9, 2)) AS yoy_sales_pct,
    CAST(100 * orders_growth AS DECIMAL(9, 2)) AS yoy_orders_pct,
    CAST(100 * aov_growth AS DECIMAL(9, 2)) AS yoy_aov_pct
FROM #q1_year
ORDER BY sales_year;

/* ===========================================================================
   Q7 (Should). How does the product mix change the overall gross profit margin?
   KPI: O4. Filter: 2024 compared with 2023 in result 7a, every pair of years in result 7b.

   The margin of each product is constant over the four years, so the overall margin changes only when product shares change.
   Effect = (share this year - share last year) x (product margin - overall margin last year).
   MAX(margin) OVER takes the margin from a year with sales, so that a product unsold in one year still has a share effect.
=========================================================================== */
DROP TABLE IF EXISTS #q7_mix;
WITH with_previous AS (
    SELECT
        sales_year, product_id, product_name, sales_share, overall_margin,
        MAX(margin) OVER (PARTITION BY product_id) AS product_margin,
        LAG(sales_share) OVER (PARTITION BY product_id ORDER BY sales_year) AS previous_share,
        LAG(overall_margin) OVER (PARTITION BY product_id ORDER BY sales_year) AS previous_overall_margin
    FROM #product_rank
)
SELECT
    *,
    sales_share - previous_share AS share_change,
    CAST((sales_share - previous_share) * (product_margin - previous_overall_margin) AS DECIMAL(18, 10)) AS mix_effect
INTO #q7_mix
FROM with_previous
WHERE previous_share IS NOT NULL;

SELECT
    'Q7a' AS question, product_name,
    CAST(100 * product_margin AS DECIMAL(9, 2)) AS margin_pct,
    CAST(100 * previous_share AS DECIMAL(9, 2)) AS share_2023_pct,
    CAST(100 * sales_share AS DECIMAL(9, 2)) AS share_2024_pct,
    CAST(100 * share_change AS DECIMAL(9, 2)) AS share_change_pp,
    CAST(100 * mix_effect AS DECIMAL(9, 4)) AS mix_effect_pp
FROM #q7_mix
WHERE sales_year = 2024
ORDER BY mix_effect, product_id;

SELECT
    'Q7b' AS question, sales_year,
    CAST(100 * MAX(previous_overall_margin) AS DECIMAL(9, 4)) AS previous_margin_pct,
    CAST(100 * MAX(overall_margin) AS DECIMAL(9, 4)) AS margin_pct,
    CAST(100 * (MAX(overall_margin) - MAX(previous_overall_margin)) AS DECIMAL(9, 4)) AS margin_change_pp,
    CAST(100 * SUM(mix_effect) AS DECIMAL(9, 4)) AS total_mix_effect_pp
FROM #q7_mix
GROUP BY sales_year
ORDER BY sales_year;

/* ===========================================================================
   Q8 (Should). How much sales is linked to each factory through the product catalog?
   KPIs: M1, M8. Filter: year 2024. Denominator: all sales of 2024.
   Factories come from the catalog (D10, A5), so this is not the real output or productivity of a factory.
=========================================================================== */
SELECT
    'Q8' AS question, factory,
    COUNT(*) AS catalog_products,
    SUM(CASE WHEN sales_lines > 0 THEN 1 ELSE 0 END) AS products_with_sales,
    SUM(sales_lines) AS sales_lines,
    SUM(total_sales) AS total_sales,
    CAST(100 * SUM(sales_share) AS DECIMAL(9, 2)) AS sales_share_pct
FROM #product_rank
WHERE sales_year = 2024
GROUP BY factory
ORDER BY total_sales DESC;

/* ===========================================================================
   Q11 (Should). In which month do the cumulative 2024 sales of each Division reach the full-year target?
   KPIs: O5, M12. Fixed scope: year 2024, United States and Canada.

   Cumulative sales are compared only with one full-year target, which is not split by month (B8).
   The frame of 12 months x 3 Divisions keeps months without transactions, so the cumulative line of Sugar has no gaps.
=========================================================================== */
DROP TABLE IF EXISTS #q11_cumulative;
WITH month_division AS (
    SELECT m.[Month Number] AS month_number, m.[Year Month] AS sales_month, v.[Division] AS division
    FROM (SELECT DISTINCT [Month Number], [Year Month] FROM mart.DimDate WHERE [Year] = 2024) AS m
    CROSS JOIN mart.DimDivision AS v
),
monthly_actuals AS (
    SELECT d.[Year Month] AS sales_month, p.[Division] AS division, SUM(f.[Sales]) AS total_sales
    FROM mart.FactSales AS f
    INNER JOIN mart.DimDate AS d ON d.[Date] = f.[Order Date]
    INNER JOIN mart.DimProduct AS p ON p.[Product ID] = f.[Product ID]
    WHERE d.[Year] = 2024
    GROUP BY d.[Year Month], p.[Division]
),
monthly_sales AS (
    SELECT
        md.month_number, md.sales_month,
        CASE WHEN GROUPING(md.division) = 1 THEN 'All divisions' ELSE md.division END AS division,
        SUM(COALESCE(a.total_sales, 0)) AS total_sales
    FROM month_division AS md
    LEFT JOIN monthly_actuals AS a ON a.sales_month = md.sales_month AND a.division = md.division
    GROUP BY GROUPING SETS ((md.month_number, md.sales_month, md.division), (md.month_number, md.sales_month))
)
SELECT
    month_number, sales_month, division,
    CAST(SUM(total_sales) OVER (PARTITION BY division ORDER BY month_number ROWS UNBOUNDED PRECEDING) AS DECIMAL(18, 2)) AS cumulative_sales
INTO #q11_cumulative
FROM monthly_sales;

/* Result 11a. Cumulative sales. */
SELECT
    'Q11a' AS question, sales_month,
    MAX(CASE WHEN division = 'Chocolate' THEN cumulative_sales END) AS chocolate,
    MAX(CASE WHEN division = 'Other' THEN cumulative_sales END) AS other,
    MAX(CASE WHEN division = 'Sugar' THEN cumulative_sales END) AS sugar,
    MAX(CASE WHEN division = 'All divisions' THEN cumulative_sales END) AS all_divisions
FROM #q11_cumulative
GROUP BY sales_month
ORDER BY sales_month;

/* Result 11b. First month in which cumulative sales reach the target. LEFT JOIN keeps Divisions that did not reach it. */
DROP TABLE IF EXISTS #q11_reached;
SELECT t.division, t.is_total, t.sales_target, MIN(c.sales_month) AS month_reached
INTO #q11_reached
FROM #q9_target AS t
LEFT JOIN #q11_cumulative AS c ON c.division = t.division AND c.cumulative_sales >= t.sales_target
GROUP BY t.division, t.is_total, t.sales_target;

SELECT 'Q11b' AS question, division, sales_target, COALESCE(month_reached, 'Not reached in 2024') AS month_reached
FROM #q11_reached
ORDER BY is_total, division;

/* ===========================================================================
   REFERENCE FOR POWER BI
   One row: the KPIs of the Sales Overview page when the reader selects one year and one filter.

   CROSS APPLY (VALUES …) puts each sales row into five groups: no filter, by Country, by Region,
   by Division and one combined filter. Rows are repeated on purpose, but each group contains a row only once,
   so the figures within a group are correct. Groups must not be added together.
=========================================================================== */
DROP TABLE IF EXISTS #filter_reference;
WITH filtered AS (
    SELECT
        s.filter_field, s.filter_value, d.[Year] AS sales_year, COUNT(*) AS sales_lines,
        CAST(SUM(f.[Sales]) AS DECIMAL(18, 2)) AS total_sales,
        CAST(SUM(f.[Units]) AS DECIMAL(18, 2)) AS total_units,
        CAST(SUM(f.[Gross Profit]) AS DECIMAL(18, 2)) AS gross_profit,
        CAST(COUNT(DISTINCT f.[Inferred Order Key]) AS DECIMAL(18, 2)) AS estimated_orders
    FROM mart.FactSales AS f
    INNER JOIN mart.DimDate AS d ON d.[Date] = f.[Order Date]
    INNER JOIN mart.DimProduct AS p ON p.[Product ID] = f.[Product ID]
    INNER JOIN mart.DimGeography AS g ON g.[Geography Key] = f.[Geography Key]
    CROSS APPLY (VALUES
        (1, 'None',              'All data'),
        (2, 'Country',           g.[Country/Region]),
        (3, 'Region',            g.[Region]),
        (4, 'Division',          p.[Division]),
        (5, 'Region + Division', CASE WHEN g.[Region] = 'Pacific' AND p.[Division] = 'Chocolate' THEN 'Pacific + Chocolate' END)
    ) AS s (sort_order, filter_field, filter_value)
    WHERE s.filter_value IS NOT NULL
    GROUP BY s.sort_order, s.filter_field, s.filter_value, d.[Year]
)
SELECT
    *,
    LAG(sales_lines) OVER (PARTITION BY filter_field, filter_value ORDER BY sales_year) AS previous_sales_lines,
    CAST(total_sales  / NULLIF(LAG(total_sales)  OVER (PARTITION BY filter_field, filter_value ORDER BY sales_year), 0) - 1 AS DECIMAL(18, 10)) AS sales_growth,
    CAST(total_units  / NULLIF(LAG(total_units)  OVER (PARTITION BY filter_field, filter_value ORDER BY sales_year), 0) - 1 AS DECIMAL(18, 10)) AS units_growth,
    CAST(gross_profit / NULLIF(LAG(gross_profit) OVER (PARTITION BY filter_field, filter_value ORDER BY sales_year), 0) - 1 AS DECIMAL(18, 10)) AS gross_profit_growth
INTO #filter_reference
FROM filtered;

SELECT
    'Reference' AS question, sales_year, filter_field, filter_value, sales_lines, total_sales,
    CAST(total_units AS INT) AS total_units, gross_profit,
    CAST(100 * (gross_profit / NULLIF(total_sales, 0)) AS DECIMAL(9, 2)) AS margin_pct,
    CAST(100 * sales_growth AS DECIMAL(9, 2)) AS yoy_sales_pct,
    CAST(100 * units_growth AS DECIMAL(9, 2)) AS yoy_units_pct,
    CAST(100 * gross_profit_growth AS DECIMAL(9, 2)) AS yoy_gross_profit_pct,
    CAST(estimated_orders AS INT) AS estimated_orders,
    CAST(total_sales / NULLIF(estimated_orders, 0) AS DECIMAL(9, 2)) AS estimated_aov,
    CASE WHEN sales_lines < 30 OR previous_sales_lines < 30 THEN 'Small sample' ELSE '' END AS sample_note
FROM #filter_reference
ORDER BY sales_year DESC, filter_field, filter_value;

/* ===========================================================================
   CHECKS ON THE RESULTS
   Reads the same temporary tables that answered the questions, without recalculating them in another query.
   - Reference: compares with the values in kpi_definitions.md, calculated independently from the CSV files on Day 1.
   - Consistency: parts must add up to totals, and formulas must agree with each other.
=========================================================================== */
DROP TABLE IF EXISTS #analysis_checks;
CREATE TABLE #analysis_checks (
    seq            INT IDENTITY(1, 1) NOT NULL,
    question       VARCHAR(10)    NOT NULL,
    check_type     VARCHAR(15)    NOT NULL,
    check_name     VARCHAR(100)   NOT NULL,
    expected_value DECIMAL(18, 4) NOT NULL,
    actual_value   DECIMAL(18, 4) NULL,
    status AS CASE WHEN actual_value = expected_value THEN 'PASS' ELSE 'FAIL' END
);

/* Q1 and Q4: each year compared with the Day 1 reference table. */
INSERT INTO #analysis_checks (question, check_type, check_name, expected_value, actual_value)
SELECT v.question, 'Reference', CONCAT(v.metric, ', ', e.sales_year), v.expected_value, v.actual_value
FROM (VALUES
    (2021, 28953.55, 7813,  18942.37, 65.42, 995,  29.10),
    (2022, 29002.65, 8086,  19209.06, 66.23, 1053, 27.54),
    (2023, 36859.32, 10018, 24340.58, 66.04, 1340, 27.51),
    (2024, 46968.11, 12737, 30950.79, 65.90, 1723, 27.26)
) AS e (sales_year, sales, units, gross_profit, margin_pct, orders, aov)
LEFT JOIN #q1_year AS q ON q.sales_year = e.sales_year
CROSS APPLY (VALUES
    ('Q1', 'Total Sales',          e.sales,        q.total_sales),
    ('Q1', 'Total Units',          e.units,        q.total_units),
    ('Q1', 'Gross Profit',         e.gross_profit, q.gross_profit),
    ('Q1', 'Gross Profit Margin %', e.margin_pct,  ROUND(100 * q.margin, 2)),
    ('Q4', 'Estimated Orders',     e.orders,       q.estimated_orders),
    ('Q4', 'Estimated AOV',        e.aov,          ROUND(q.estimated_aov, 2))
) AS v (question, metric, expected_value, actual_value);

INSERT INTO #analysis_checks (question, check_type, check_name, expected_value, actual_value)
SELECT v.question, 'Reference', v.check_name, v.expected_value, v.actual_value
FROM #q1_year AS q
CROSS APPLY (VALUES
    ('Q1', 'YoY Sales Growth %, 2024',            27.43, ROUND(100 * q.sales_growth, 2)),
    ('Q1', 'YoY Units Growth %, 2024',            27.14, ROUND(100 * q.units_growth, 2)),
    ('Q1', 'YoY Gross Profit Growth %, 2024',     27.16, ROUND(100 * q.gross_profit_growth, 2)),
    ('Q4', 'YoY Estimated Orders Growth %, 2024', 28.58, ROUND(100 * q.orders_growth, 2)),
    ('Q4', 'YoY Estimated AOV Growth %, 2024',    -0.90, ROUND(100 * q.aov_growth, 2))
) AS v (question, check_name, expected_value, actual_value)
WHERE q.sales_year = 2024;

INSERT INTO #analysis_checks (question, check_type, check_name, expected_value, actual_value)
SELECT 'Q1', 'Consistency', 'Years without a previous year (2021 only)', 1, COUNT(*) FROM #q1_year WHERE sales_growth IS NULL
UNION ALL
SELECT 'Q4', 'Consistency', 'Years where growth of orders x AOV differs from sales growth', 0, COUNT(*)
FROM #q1_year WHERE ABS((1 + orders_growth) * (1 + aov_growth) - (1 + sales_growth)) > 0.000001
UNION ALL
SELECT 'Q2', 'Consistency', 'Months listed', 48, COUNT(*) FROM #q2_month
UNION ALL
SELECT 'Q2', 'Reference', 'Sum of 48 months', 141783.63, SUM(total_sales) FROM #q2_month
UNION ALL
SELECT 'Q2', 'Consistency', 'Quarter shares that do not add up to 100% of a year', 0, COUNT(*)
FROM (SELECT sales_year FROM #q2_quarter GROUP BY sales_year HAVING ABS(SUM(share_of_year) - 1) > 0.000001) AS bad_years
UNION ALL
SELECT 'Q3', 'Consistency', 'Region and year pairs', 16, COUNT(*) FROM #q3_region
UNION ALL
SELECT 'Q3', 'Consistency', 'Sum of regions, 2024', 46968.11, SUM(total_sales) FROM #q3_region WHERE sales_year = 2024
UNION ALL
SELECT 'Q3', 'Consistency', 'Sum of region changes, 2024 vs 2023', 10108.79, SUM(sales_change) FROM #q3_region WHERE sales_year = 2024
UNION ALL
SELECT 'Q3', 'Consistency', 'Sum of region shares, 2024, %', 100, ROUND(100 * SUM(sales_share), 4) FROM #q3_region WHERE sales_year = 2024;

/* Q5 and Q6. */
INSERT INTO #analysis_checks (question, check_type, check_name, expected_value, actual_value)
SELECT 'Q5', 'Consistency', 'Products listed for 2024', 15, COUNT(*) FROM #product_rank WHERE sales_year = 2024
UNION ALL
SELECT 'Q5', 'Consistency', 'Products without sales in 2024, not ranked and without margin', 1, COUNT(*)
FROM #product_rank WHERE sales_year = 2024 AND total_sales = 0 AND sales_rank IS NULL AND margin IS NULL
UNION ALL
SELECT 'Q5', 'Consistency', 'Sum of product sales, 2024', 46968.11, SUM(total_sales) FROM #product_rank WHERE sales_year = 2024
UNION ALL
SELECT 'Q5', 'Consistency', 'Sum of gross profit shares, 2024, %', 100, ROUND(100 * SUM(gross_profit_share), 4) FROM #product_rank WHERE sales_year = 2024
UNION ALL
SELECT 'Q5', 'Reference', 'Sales Share % of the top product, 2024', 20.30, ROUND(100 * MAX(cumulative_share), 2) FROM #product_rank WHERE sales_year = 2024 AND sales_rank = 1
UNION ALL
SELECT 'Q5', 'Reference', 'Cumulative Sales Share % at rank 5, 2024', 92.36, ROUND(100 * MAX(cumulative_share), 2) FROM #product_rank WHERE sales_year = 2024 AND sales_rank = 5
UNION ALL
SELECT 'Q6', 'Reference', 'Overall margin on all products, 2024, %', 65.90, ROUND(100 * MAX(overall_margin), 2) FROM #product_rank WHERE sales_year = 2024
UNION ALL
SELECT 'Q6', 'Reference', 'Products below the overall margin, 2024', 9, COUNT(*) FROM #product_rank WHERE sales_year = 2024 AND margin < overall_margin
UNION ALL
SELECT 'Q6', 'Consistency', 'Products whose margin changes between years', 0, COUNT(*)
FROM (SELECT product_id FROM #product_rank GROUP BY product_id HAVING ROUND(MIN(margin), 6) <> ROUND(MAX(margin), 6)) AS changed;

/* Q9: each Division and the whole company. */
INSERT INTO #analysis_checks (question, check_type, check_name, expected_value, actual_value)
SELECT 'Q9', 'Reference', CONCAT(v.metric, ', ', e.division), v.expected_value, v.actual_value
FROM (VALUES
    ('Chocolate',     43379.96, 27000, 160.67),
    ('Other',         3470.75,  3000,  115.69),
    ('Sugar',         117.40,   15000, 0.78),
    ('All divisions', 46968.11, 45000, 104.37)
) AS e (division, actual_sales, sales_target, achievement_pct)
LEFT JOIN #q9_target AS q ON q.division = e.division
CROSS APPLY (VALUES
    ('Actual Sales 2024',    e.actual_sales,    q.actual_sales),
    ('Sales Target 2024',    e.sales_target,    q.sales_target),
    ('Target Achievement %', e.achievement_pct, ROUND(100 * (q.actual_sales / q.sales_target), 2))
) AS v (metric, expected_value, actual_value);

INSERT INTO #analysis_checks (question, check_type, check_name, expected_value, actual_value)
SELECT 'Q10', 'Consistency', 'Products listed', 15, COUNT(*) FROM #q10_division_product
UNION ALL
SELECT 'Q10', 'Consistency', 'Sugar products listed, incl. Fun Dip', 6, COUNT(*) FROM #q10_division_product WHERE division = 'Sugar'
UNION ALL
SELECT 'Q10', 'Consistency', 'Divisions whose products do not add up to Q9', 0, COUNT(*)
FROM (SELECT division, SUM(total_sales) AS total_sales FROM #q10_division_product GROUP BY division) AS p
FULL JOIN (SELECT division, actual_sales FROM #q9_target WHERE is_total = 0) AS t ON t.division = p.division
WHERE p.total_sales IS NULL OR t.actual_sales IS NULL OR p.total_sales <> t.actual_sales
UNION ALL
SELECT 'Q7', 'Reference', 'Change of overall margin 2024 vs 2023, pp', -0.1390,
    ROUND(100 * (MAX(overall_margin) - MAX(previous_overall_margin)), 4) FROM #q7_mix WHERE sales_year = 2024
UNION ALL
SELECT 'Q7', 'Reference', 'Sum of mix effects 2024 vs 2023, pp', -0.1390, ROUND(100 * SUM(mix_effect), 4) FROM #q7_mix WHERE sales_year = 2024
UNION ALL
SELECT 'Q8', 'Consistency', 'Factories in 2024', 5, COUNT(DISTINCT factory) FROM #product_rank WHERE sales_year = 2024
UNION ALL
SELECT 'Q11', 'Consistency', 'Months x (3 divisions + total)', 48, COUNT(*) FROM #q11_cumulative
UNION ALL
SELECT 'Q11', 'Consistency', 'Divisions whose December total differs from Q9', 0, COUNT(*)
FROM #q9_target AS t
LEFT JOIN #q11_cumulative AS c ON c.division = t.division AND c.month_number = 12
WHERE c.cumulative_sales IS NULL OR c.cumulative_sales <> t.actual_sales
UNION ALL
SELECT 'Q11', 'Consistency', 'Reached status that contradicts Q9', 0, COUNT(*)
FROM #q11_reached AS r
INNER JOIN #q9_target AS t ON t.division = r.division
WHERE (r.month_reached IS NOT NULL AND t.actual_sales < t.sales_target)
   OR (r.month_reached IS NULL AND t.actual_sales >= t.sales_target);

/* Reference table: each type of filter must add up to the total of the year. */
INSERT INTO #analysis_checks (question, check_type, check_name, expected_value, actual_value)
SELECT 'Reference', 'Consistency', CONCAT('Sum of sales by ', filter_field, ', 2024'), 46968.11, SUM(total_sales)
FROM #filter_reference
WHERE sales_year = 2024 AND filter_field IN ('None', 'Country', 'Region', 'Division')
GROUP BY filter_field
UNION ALL
SELECT 'Reference', 'Consistency', 'Filters that do not have all four years', 0, COUNT(*)
FROM (SELECT filter_value FROM #filter_reference GROUP BY filter_field, filter_value HAVING COUNT(*) <> 4) AS incomplete;

SELECT question, check_type, check_name, expected_value, actual_value, status FROM #analysis_checks ORDER BY seq;

IF EXISTS (SELECT 1 FROM #analysis_checks WHERE status = 'FAIL')
    THROW 50041, 'Analysis checks failed. Do not use these results.', 1;

PRINT 'Data analysis completed.';
