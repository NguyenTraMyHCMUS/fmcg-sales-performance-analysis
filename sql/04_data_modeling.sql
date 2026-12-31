/*
04_data_modeling.sql
Day 2.4 - Analytical model in schema mart, the source for Power BI.

    DimDate ------------------------------> FactSales <---- DimGeography
    DimDivision ----> DimProduct ---------> FactSales
    DimDivision ------------------------------------------> FactTarget
    (arrows go from the "one" side to the "many" side, which is also the direction of filters)

PRINCIPLES
- Reads schema clean only. All results are written to schema mart.
- FactSales keeps all 10,194 rows, including the suspected repeats (D2).
- The two Fact tables are not joined to each other. Targets stay at Division and year level (D7).
- Can be run repeatedly: the six mart tables are rebuilt from clean in one transaction.

HOW TO RUN (after 01, 02 and 03, SQLCMD Mode is not needed)
- SSMS: open the file and click Execute to run the whole file.
- PowerShell: sqlcmd -S "<server>\<instance>" -E -b -W -s "|" -i sql\04_data_modeling.sql

The design decisions are explained in docs/data_model.md.
*/

USE FMCG_Sales;

SET NOCOUNT ON;
SET XACT_ABORT ON;  -- any error stops the script and rolls everything back

IF OBJECT_ID(N'clean.Candy_Sales') IS NULL
   OR OBJECT_ID(N'clean.Candy_Products') IS NULL
   OR OBJECT_ID(N'clean.Candy_Targets') IS NULL
    THROW 50030, 'Clean tables not found. Run 03_data_cleaning.sql first.', 1;

BEGIN TRANSACTION;

/* ===========================================================================
   STEP 1. CREATE THE SCHEMA AND TABLES
   Because of the foreign keys, Fact tables are dropped first, then DimProduct, then the other Dim tables.
=========================================================================== */
IF SCHEMA_ID(N'mart') IS NULL
    EXEC (N'CREATE SCHEMA mart');

DROP TABLE IF EXISTS mart.FactSales;
DROP TABLE IF EXISTS mart.FactTarget;
DROP TABLE IF EXISTS mart.DimProduct;
DROP TABLE IF EXISTS mart.DimDivision;
DROP TABLE IF EXISTS mart.DimGeography;
DROP TABLE IF EXISTS mart.DimDate;

/* One row per calendar date. */
CREATE TABLE mart.DimDate (
    [Date]              DATE        NOT NULL CONSTRAINT PK_mart_DimDate PRIMARY KEY,
    [Year]              SMALLINT    NOT NULL,
    [Quarter Number]    TINYINT     NOT NULL,
    [Quarter]           CHAR(2)     NOT NULL,  -- Q1
    [Month Number]      TINYINT     NOT NULL,  -- used to sort Month Name
    [Month Name]        VARCHAR(9)  NOT NULL,  -- January
    [Month Short Name]  CHAR(3)     NOT NULL,  -- Jan
    [Month Start]       DATE        NOT NULL,  -- first day of the month, a continuous time axis
    [Year Quarter]      CHAR(7)     NOT NULL,  -- 2024 Q1
    [Year Month]        CHAR(7)     NOT NULL   -- 2024-01
);

/* One row per Division. This shared table filters products, sales and targets. */
CREATE TABLE mart.DimDivision (
    [Division] VARCHAR(20) NOT NULL CONSTRAINT PK_mart_DimDivision PRIMARY KEY
);

/* One row per product in the catalog, including products without transactions. */
CREATE TABLE mart.DimProduct (
    [Product ID]           VARCHAR(20)    NOT NULL CONSTRAINT PK_mart_DimProduct PRIMARY KEY,
    [Product Name]         VARCHAR(100)   NOT NULL,  -- original name, for reconciliation
    [Product Display Name] VARCHAR(100)   NOT NULL CONSTRAINT UQ_mart_DimProduct_Display_Name UNIQUE,
    [Division]             VARCHAR(20)    NOT NULL
        CONSTRAINT FK_mart_DimProduct_DimDivision REFERENCES mart.DimDivision ([Division]),
    [Factory]              VARCHAR(50)    NOT NULL,
    [Unit Price]           DECIMAL(10, 2) NOT NULL,
    [Unit Cost]            DECIMAL(10, 2) NOT NULL
);

/* One row per combination of country, region, state, city and postal code. */
CREATE TABLE mart.DimGeography (
    [Geography Key]  INT         NOT NULL CONSTRAINT PK_mart_DimGeography PRIMARY KEY,
    [Country/Region] VARCHAR(50) NOT NULL,
    [Region]         VARCHAR(20) NOT NULL,
    [State/Province] VARCHAR(50) NOT NULL,
    [City]           VARCHAR(50) NOT NULL,
    [Postal Code]    VARCHAR(10) NOT NULL,
    CONSTRAINT UQ_mart_DimGeography UNIQUE ([Country/Region], [Region], [State/Province], [City], [Postal Code])
);

/* One row per sales line of a product. */
CREATE TABLE mart.FactSales (
    [Row ID]                     INT            NOT NULL CONSTRAINT PK_mart_FactSales PRIMARY KEY,
    [Order Date]                 DATE           NOT NULL
        CONSTRAINT FK_mart_FactSales_DimDate REFERENCES mart.DimDate ([Date]),
    [Product ID]                 VARCHAR(20)    NOT NULL
        CONSTRAINT FK_mart_FactSales_DimProduct REFERENCES mart.DimProduct ([Product ID]),
    [Geography Key]              INT            NOT NULL
        CONSTRAINT FK_mart_FactSales_DimGeography REFERENCES mart.DimGeography ([Geography Key]),
    [Inferred Order Key]         VARCHAR(20)    NOT NULL,  -- used only to count Estimated Orders
    [Units]                      INT            NOT NULL,
    [Sales]                      DECIMAL(10, 2) NOT NULL,
    [Cost]                       DECIMAL(10, 2) NOT NULL,
    [Gross Profit]               DECIMAL(10, 2) NOT NULL,
    [Is Surplus Repeat]          BIT            NOT NULL,  -- warning flag, not used to exclude rows
    [Is Likely Technical Repeat] BIT            NOT NULL
);

/* One row per Division with its full-year target. There is no foreign key to DimDate. */
CREATE TABLE mart.FactTarget (
    [Division]    VARCHAR(20)    NOT NULL
        CONSTRAINT FK_mart_FactTarget_DimDivision REFERENCES mart.DimDivision ([Division]),
    [Target Year] SMALLINT       NOT NULL,
    [Target]      DECIMAL(12, 2) NOT NULL,
    CONSTRAINT PK_mart_FactTarget PRIMARY KEY ([Division], [Target Year])
);
GO

/* The transaction is still open in this batch. If the previous batch failed, the transaction was rolled back and the script stops here. */
IF @@TRANCOUNT = 0
    THROW 50031, 'Table creation failed. Nothing was changed.', 1;

/* ===========================================================================
   STEP 2. LOAD THE DIM TABLES
=========================================================================== */

/*
DimDate has every date from 2021-01-01 to 2024-12-31, including days without orders, because DAX time functions need
a continuous range of full years. Cross joining four tables of 10 digits gives 0-9999, which is added to the first date.
Month names use CHOOSE instead of DATENAME, because DATENAME depends on the language of the session.
*/
WITH digits AS (
    SELECT d FROM (VALUES (0), (1), (2), (3), (4), (5), (6), (7), (8), (9)) AS v (d)
),
calendar AS (
    SELECT DATEADD(DAY, a.d + 10 * b.d + 100 * c.d + 1000 * e.d, CAST('2021-01-01' AS DATE)) AS calendar_date
    FROM digits AS a CROSS JOIN digits AS b CROSS JOIN digits AS c CROSS JOIN digits AS e
),
named AS (
    SELECT
        calendar_date,
        YEAR(calendar_date) AS year_number,
        DATEPART(QUARTER, calendar_date) AS quarter_number,
        MONTH(calendar_date) AS month_number,
        CHOOSE(MONTH(calendar_date), 'January', 'February', 'March', 'April', 'May', 'June', 'July',
               'August', 'September', 'October', 'November', 'December') AS month_name
    FROM calendar
    WHERE calendar_date <= '2024-12-31'
)
INSERT INTO mart.DimDate (
    [Date], [Year], [Quarter Number], [Quarter], [Month Number], [Month Name], [Month Short Name], [Month Start],
    [Year Quarter], [Year Month]
)
SELECT
    calendar_date, year_number, quarter_number, CONCAT('Q', quarter_number), month_number, month_name,
    LEFT(month_name, 3), DATEFROMPARTS(year_number, month_number, 1),
    CONCAT(year_number, ' Q', quarter_number), CONVERT(CHAR(7), calendar_date, 23)
FROM named;

INSERT INTO mart.DimDivision ([Division])
SELECT DISTINCT [Division]
FROM clean.Candy_Products;

/* Fixes the spacing of exactly one name. The original name stays in Product Name. */
INSERT INTO mart.DimProduct (
    [Product ID], [Product Name], [Product Display Name], [Division], [Factory], [Unit Price], [Unit Cost]
)
SELECT
    [Product ID],
    [Product Name],
    CASE [Product Name]
        WHEN 'Wonka Bar -Scrumdiddlyumptious' THEN 'Wonka Bar - Scrumdiddlyumptious'
        ELSE [Product Name]
    END,
    [Division], [Factory], [Unit Price], [Unit Cost]
FROM clean.Candy_Products;

/*
Geography has no code in the source, and postal codes are not unique (92024 has two cities), so a surrogate key is needed.
ROW_NUMBER uses a fixed order, so running again on the same data gives the same keys.
*/
INSERT INTO mart.DimGeography ([Geography Key], [Country/Region], [Region], [State/Province], [City], [Postal Code])
SELECT
    ROW_NUMBER() OVER (ORDER BY [Country/Region], [Region], [State/Province], [City], [Postal Code]),
    [Country/Region], [Region], [State/Province], [City], [Postal Code]
FROM (
    SELECT DISTINCT [Country/Region], [Region], [State/Province], [City], [Postal Code]
    FROM clean.Candy_Sales
) AS places;

/* ===========================================================================
   STEP 3. LOAD THE FACT TABLES
   LEFT JOIN keeps rows without a matching geography. Geography Key would then be NULL and be stopped by NOT NULL,
   instead of the row being lost without notice.
=========================================================================== */
INSERT INTO mart.FactSales (
    [Row ID], [Order Date], [Product ID], [Geography Key], [Inferred Order Key], [Units], [Sales], [Cost],
    [Gross Profit], [Is Surplus Repeat], [Is Likely Technical Repeat]
)
SELECT
    s.[Row ID], s.[Order Date], s.[Product ID], g.[Geography Key], s.[Inferred Order Key], s.[Units], s.[Sales], s.[Cost],
    s.[Gross Profit], s.[Is Surplus Repeat], s.[Is Likely Technical Repeat]
FROM clean.Candy_Sales AS s
LEFT JOIN mart.DimGeography AS g
    ON  g.[Country/Region] = s.[Country/Region]
    AND g.[Region] = s.[Region]
    AND g.[State/Province] = s.[State/Province]
    AND g.[City] = s.[City]
    AND g.[Postal Code] = s.[Postal Code];

INSERT INTO mart.FactTarget ([Division], [Target Year], [Target])
SELECT [Division], [Target Year], [Target]
FROM clean.Candy_Targets;

/* ===========================================================================
   STEP 4. CHECKS BEFORE COMMIT
=========================================================================== */
DROP TABLE IF EXISTS #model_checks;
CREATE TABLE #model_checks (
    seq            INT IDENTITY(1, 1) NOT NULL,
    check_group    VARCHAR(20)  NOT NULL,
    check_name     VARCHAR(100) NOT NULL,
    expected_value VARCHAR(30)  NULL,
    actual_value   VARCHAR(30)  NULL,
    status AS CASE WHEN actual_value = expected_value THEN 'PASS' ELSE 'FAIL' END
);

/* 4.1 Row count of each table. */
INSERT INTO #model_checks (check_group, check_name, expected_value, actual_value)
SELECT 'Rows', 'FactSales, same as clean', (SELECT CAST(COUNT(*) AS VARCHAR(30)) FROM clean.Candy_Sales), (SELECT CAST(COUNT(*) AS VARCHAR(30)) FROM mart.FactSales)
UNION ALL
SELECT 'Rows', 'FactTarget, same as clean', (SELECT CAST(COUNT(*) AS VARCHAR(30)) FROM clean.Candy_Targets), (SELECT CAST(COUNT(*) AS VARCHAR(30)) FROM mart.FactTarget)
UNION ALL
SELECT 'Rows', 'DimProduct, same as clean', (SELECT CAST(COUNT(*) AS VARCHAR(30)) FROM clean.Candy_Products), (SELECT CAST(COUNT(*) AS VARCHAR(30)) FROM mart.DimProduct)
UNION ALL
SELECT 'Rows', 'DimDivision', '3', (SELECT CAST(COUNT(*) AS VARCHAR(30)) FROM mart.DimDivision)
UNION ALL
SELECT 'Rows', 'DimGeography', '655', (SELECT CAST(COUNT(*) AS VARCHAR(30)) FROM mart.DimGeography)
UNION ALL
SELECT 'Rows', 'DimDate, 2021-01-01 to 2024-12-31', '1461', (SELECT CAST(COUNT(*) AS VARCHAR(30)) FROM mart.DimDate)
UNION ALL
SELECT 'Rows', 'Factories in DimProduct', '5', (SELECT CAST(COUNT(DISTINCT [Factory]) AS VARCHAR(30)) FROM mart.DimProduct)
UNION ALL
SELECT 'Rows', 'Surplus repeat rows kept in FactSales', '313', (SELECT CAST(COUNT(*) AS VARCHAR(30)) FROM mart.FactSales WHERE [Is Surplus Repeat] = 1);

/* 4.2 Totals, clean compared with mart. Sales are summed after joining every Dim table, to reveal a join that multiplies rows. */
INSERT INTO #model_checks (check_group, check_name, expected_value, actual_value)
SELECT 'Totals', v.check_name, v.before_value, v.after_value
FROM (SELECT SUM([Sales]) AS sales, SUM([Units]) AS units, SUM([Cost]) AS cost, SUM([Gross Profit]) AS gp FROM clean.Candy_Sales) AS b
CROSS JOIN (
    SELECT SUM(f.[Sales]) AS sales, SUM(f.[Units]) AS units, SUM(f.[Cost]) AS cost, SUM(f.[Gross Profit]) AS gp
    FROM mart.FactSales AS f
    INNER JOIN mart.DimDate AS d ON d.[Date] = f.[Order Date]
    INNER JOIN mart.DimProduct AS p ON p.[Product ID] = f.[Product ID]
    INNER JOIN mart.DimDivision AS v ON v.[Division] = p.[Division]
    INNER JOIN mart.DimGeography AS g ON g.[Geography Key] = f.[Geography Key]
) AS a
CROSS APPLY (VALUES
    ('Sales, after joining all dimensions',        CAST(b.sales AS VARCHAR(30)), CAST(a.sales AS VARCHAR(30))),
    ('Units, after joining all dimensions',        CAST(b.units AS VARCHAR(30)), CAST(a.units AS VARCHAR(30))),
    ('Cost, after joining all dimensions',         CAST(b.cost AS VARCHAR(30)),  CAST(a.cost AS VARCHAR(30))),
    ('Gross Profit, after joining all dimensions', CAST(b.gp AS VARCHAR(30)),    CAST(a.gp AS VARCHAR(30)))
) AS v (check_name, before_value, after_value)
UNION ALL
SELECT 'Totals', 'Target', (SELECT CAST(SUM([Target]) AS VARCHAR(30)) FROM clean.Candy_Targets), (SELECT CAST(SUM([Target]) AS VARCHAR(30)) FROM mart.FactTarget)
UNION ALL
SELECT 'Totals', 'Estimated Orders, all years', '5111', (SELECT CAST(COUNT(DISTINCT [Inferred Order Key]) AS VARCHAR(30)) FROM mart.FactSales)
UNION ALL
SELECT 'Totals', 'Estimated Orders, 2024', '1723',
    (SELECT CAST(COUNT(DISTINCT f.[Inferred Order Key]) AS VARCHAR(30))
     FROM mart.FactSales AS f INNER JOIN mart.DimDate AS d ON d.[Date] = f.[Order Date] WHERE d.[Year] = 2024);

/* 4.3 Rebuild the columns of clean from the model and compare row by row. 0 means that the model changed no value. */
INSERT INTO #model_checks (check_group, check_name, expected_value, actual_value)
SELECT 'Content', 'Sales rows that differ after rebuilding clean from the model', '0', CAST(COUNT(*) AS VARCHAR(30))
FROM (
    SELECT
        [Row ID], [Order Date], [Product ID], [Product Name], [Standard Division], [Country/Region], [Region],
        [State/Province], [City], [Postal Code], [Inferred Order Key], [Units], [Sales], [Cost], [Gross Profit],
        [Is Surplus Repeat], [Is Likely Technical Repeat]
    FROM clean.Candy_Sales
    EXCEPT
    SELECT
        f.[Row ID], f.[Order Date], f.[Product ID], p.[Product Name], p.[Division], g.[Country/Region], g.[Region],
        g.[State/Province], g.[City], g.[Postal Code], f.[Inferred Order Key], f.[Units], f.[Sales], f.[Cost], f.[Gross Profit],
        f.[Is Surplus Repeat], f.[Is Likely Technical Repeat]
    FROM mart.FactSales AS f
    INNER JOIN mart.DimProduct AS p ON p.[Product ID] = f.[Product ID]
    INNER JOIN mart.DimGeography AS g ON g.[Geography Key] = f.[Geography Key]
) AS changed_rows
UNION ALL
SELECT 'Content', 'Products whose source columns differ from clean', '0', CAST(COUNT(*) AS VARCHAR(30))
FROM (
    SELECT [Product ID], [Product Name], [Division], [Factory], [Unit Price], [Unit Cost] FROM clean.Candy_Products
    EXCEPT
    SELECT [Product ID], [Product Name], [Division], [Factory], [Unit Price], [Unit Cost] FROM mart.DimProduct
) AS changed_rows
UNION ALL
SELECT 'Content', 'Targets that differ from clean', '0', CAST(COUNT(*) AS VARCHAR(30))
FROM (
    SELECT [Division], [Target Year], [Target] FROM clean.Candy_Targets
    EXCEPT
    SELECT [Division], [Target Year], [Target] FROM mart.FactTarget
) AS changed_rows
UNION ALL
SELECT 'Content', 'Product Display Names that differ from Product Name', '1', CAST(COUNT(*) AS VARCHAR(30))
FROM mart.DimProduct
WHERE [Product Display Name] <> [Product Name]
UNION ALL
SELECT 'Content', 'DimDate: missing days between first and last date', '0',
    CAST(DATEDIFF(DAY, MIN([Date]), MAX([Date])) + 1 - COUNT(*) AS VARCHAR(30))
FROM mart.DimDate
UNION ALL
SELECT 'Content', 'DimDate: first and last date', '2021-01-01 2024-12-31', CONCAT(MIN([Date]), ' ', MAX([Date]))
FROM mart.DimDate;

/*
4.4 Shape of the model, read from the real foreign keys in the database.
The recursive query walks from each parent table down to its child tables, the direction in which filters flow in Power BI.
If one table can reach another by two paths, filtering becomes ambiguous.
*/
WITH relationships AS (
    SELECT referenced_object_id AS parent_id, parent_object_id AS child_id
    FROM sys.foreign_keys
    WHERE schema_id = SCHEMA_ID(N'mart')
),
filter_paths AS (
    SELECT parent_id AS start_id, child_id AS end_id FROM relationships
    UNION ALL
    SELECT p.start_id, r.child_id
    FROM filter_paths AS p
    INNER JOIN relationships AS r ON r.parent_id = p.end_id
)
INSERT INTO #model_checks (check_group, check_name, expected_value, actual_value)
SELECT 'Shape', 'Table pairs connected by more than one filter path', '0', CAST(COUNT(*) AS VARCHAR(30))
FROM (SELECT start_id, end_id FROM filter_paths GROUP BY start_id, end_id HAVING COUNT(*) > 1) AS ambiguous
UNION ALL
SELECT 'Shape', 'Tables that filter FactSales', '4', CAST(COUNT(DISTINCT start_id) AS VARCHAR(30))
FROM filter_paths WHERE end_id = OBJECT_ID(N'mart.FactSales')
UNION ALL
SELECT 'Shape', 'Tables that filter FactTarget (DimDivision only)', '1', CAST(COUNT(DISTINCT start_id) AS VARCHAR(30))
FROM filter_paths WHERE end_id = OBJECT_ID(N'mart.FactTarget')
UNION ALL
SELECT 'Shape', 'Relationships that start from a Fact table', '0', CAST(COUNT(*) AS VARCHAR(30))
FROM relationships WHERE parent_id IN (OBJECT_ID(N'mart.FactSales'), OBJECT_ID(N'mart.FactTarget'));

INSERT INTO #model_checks (check_group, check_name, expected_value, actual_value)
SELECT 'Keys', 'Primary keys in mart', '6', CAST(COUNT(*) AS VARCHAR(30))
FROM sys.key_constraints WHERE type = 'PK' AND schema_id = SCHEMA_ID(N'mart')
UNION ALL
SELECT 'Keys', 'Trusted foreign keys in mart', '5', CAST(COUNT(*) AS VARCHAR(30))
FROM sys.foreign_keys WHERE schema_id = SCHEMA_ID(N'mart') AND is_not_trusted = 0 AND is_disabled = 0;

/*
4.5 Support for B11-B14.
SQL can check that the model HAS the data and relationships needed for correct results. The behavior of slicers, cross-filtering
and Top N depends on DAX measures and visual settings, so it must be checked again in Power BI on Day 4-5.

#product_2024 starts from DimProduct and LEFT JOINs sales, so it has all 15 products (B14).
Sales are summed in the subquery first, so that the year condition does not remove products without transactions.
*/
DROP TABLE IF EXISTS #product_2024;
SELECT
    v.[Division] AS division,
    p.[Product ID] AS product_id,
    p.[Product Display Name] AS product_display_name,
    COALESCE(s.sales_lines, 0) AS sales_lines,
    COALESCE(s.total_sales, 0) AS total_sales,
    COALESCE(s.gross_profit, 0) AS gross_profit,
    s.gross_profit / NULLIF(s.total_sales, 0) AS margin,
    CASE WHEN s.sales_lines IS NULL THEN 'No sales in period' ELSE 'Has sales' END AS sales_status
INTO #product_2024
FROM mart.DimDivision AS v
INNER JOIN mart.DimProduct AS p ON p.[Division] = v.[Division]
LEFT JOIN (
    SELECT
        f.[Product ID],
        COUNT(*) AS sales_lines,
        CAST(SUM(f.[Sales]) AS DECIMAL(18, 2)) AS total_sales,
        CAST(SUM(f.[Gross Profit]) AS DECIMAL(18, 2)) AS gross_profit
    FROM mart.FactSales AS f
    INNER JOIN mart.DimDate AS d ON d.[Date] = f.[Order Date]
    WHERE d.[Year] = 2024
    GROUP BY f.[Product ID]
) AS s ON s.[Product ID] = p.[Product ID];

/* Sales and targets are aggregated to Division level separately and then placed side by side. The two Fact tables are not joined. */
DROP TABLE IF EXISTS #division_2024;
SELECT
    v.[Division] AS division,
    s.catalog_products,
    s.sales_lines,
    s.actual_sales,
    t.sales_target
INTO #division_2024
FROM mart.DimDivision AS v
LEFT JOIN (
    SELECT division, COUNT(*) AS catalog_products, SUM(sales_lines) AS sales_lines, SUM(total_sales) AS actual_sales
    FROM #product_2024 GROUP BY division
) AS s ON s.division = v.[Division]
LEFT JOIN (
    SELECT [Division], SUM([Target]) AS sales_target FROM mart.FactTarget WHERE [Target Year] = 2024 GROUP BY [Division]
) AS t ON t.[Division] = v.[Division];

INSERT INTO #model_checks (check_group, check_name, expected_value, actual_value)
SELECT 'B11', v.check_name, v.expected_value, v.actual_value
FROM (
    SELECT SUM(actual_sales) AS actual_sales, SUM(sales_target) AS sales_target, COUNT(sales_target) AS divisions,
           SUM(CASE WHEN division = 'Sugar' THEN catalog_products END) AS sugar_products,
           SUM(CASE WHEN division = 'Sugar' THEN actual_sales END) AS sugar_sales,
           SUM(CASE WHEN division = 'Sugar' THEN sales_target END) AS sugar_target
    FROM #division_2024
) AS t
CROSS APPLY (VALUES
    ('Company actual sales 2024',                    '46968.11', CAST(CAST(t.actual_sales AS DECIMAL(18, 2)) AS VARCHAR(30))),
    ('Company target 2024',                          '45000.00', CAST(CAST(t.sales_target AS DECIMAL(18, 2)) AS VARCHAR(30))),
    ('Company target achievement %',                 '104.37',   CAST(CAST(100.0 * t.actual_sales / t.sales_target AS DECIMAL(9, 2)) AS VARCHAR(30))),
    ('Divisions with a target',                      '3',        CAST(t.divisions AS VARCHAR(30))),
    ('Sugar: products in the catalog, incl. Fun Dip', '6',       CAST(t.sugar_products AS VARCHAR(30))),
    ('Sugar: actual sales 2024',                     '117.40',   CAST(CAST(t.sugar_sales AS DECIMAL(18, 2)) AS VARCHAR(30))),
    ('Sugar: target 2024',                           '15000.00', CAST(CAST(t.sugar_target AS DECIMAL(18, 2)) AS VARCHAR(30)))
) AS v (check_name, expected_value, actual_value);

INSERT INTO #model_checks (check_group, check_name, expected_value, actual_value)
SELECT 'B12', 'Calendar months that have sales in all four years', '12', CAST(COUNT(*) AS VARCHAR(30))
FROM (
    SELECT d.[Month Number]
    FROM mart.FactSales AS f INNER JOIN mart.DimDate AS d ON d.[Date] = f.[Order Date]
    GROUP BY d.[Month Number]
    HAVING COUNT(DISTINCT d.[Year]) = 4
) AS months_in_all_years
UNION ALL
/* YoY: both years have all 12 months in DimDate, so the 2024 total is compared directly with 2023. */
SELECT 'YoY', 'Sales growth 2024 vs 2023, %', '27.43',
    CAST(CAST(100.0 * (SUM(CASE WHEN d.[Year] = 2024 THEN f.[Sales] END) / SUM(CASE WHEN d.[Year] = 2023 THEN f.[Sales] END) - 1) AS DECIMAL(9, 2)) AS VARCHAR(30))
FROM mart.FactSales AS f INNER JOIN mart.DimDate AS d ON d.[Date] = f.[Order Date]
WHERE d.[Year] IN (2023, 2024);

/* B13: the denominator and the overall margin use window functions over all 15 products, before picking the Top 5 or filtering low margins. */
WITH shares AS (
    SELECT
        total_sales, margin,
        ROW_NUMBER() OVER (ORDER BY total_sales DESC, product_id) AS sales_rank,
        SUM(total_sales) OVER () AS scope_sales,
        SUM(gross_profit) OVER () / SUM(total_sales) OVER () AS scope_margin
    FROM #product_2024
)
INSERT INTO #model_checks (check_group, check_name, expected_value, actual_value)
SELECT 'B13', v.check_name, v.expected_value, v.actual_value
FROM (
    SELECT
        100.0 * SUM(CASE WHEN sales_rank <= 5 THEN total_sales END) / MAX(scope_sales) AS top5_share,
        100.0 * MAX(scope_margin) AS scope_margin,
        SUM(CASE WHEN margin < scope_margin THEN 1 ELSE 0 END) AS below_scope_margin
    FROM shares
) AS t
CROSS APPLY (VALUES
    ('Top 5 sales share 2024, % of all products',      '92.36', CAST(CAST(t.top5_share AS DECIMAL(9, 2)) AS VARCHAR(30))),
    ('Overall margin 2024, % of all products',         '65.90', CAST(CAST(t.scope_margin AS DECIMAL(9, 2)) AS VARCHAR(30))),
    ('Products below the overall margin 2024',         '9',     CAST(t.below_scope_margin AS VARCHAR(30)))
) AS v (check_name, expected_value, actual_value);

INSERT INTO #model_checks (check_group, check_name, expected_value, actual_value)
SELECT 'B14', 'Products listed for 2024', '15', CAST(COUNT(*) AS VARCHAR(30)) FROM #product_2024
UNION ALL
SELECT 'B14', 'Product with zero sales and no margin in 2024', 'Fun Dip', MAX(product_display_name)
FROM #product_2024 WHERE sales_status = 'No sales in period' AND total_sales = 0 AND margin IS NULL
UNION ALL
SELECT 'B14', 'Products without sales in 2024', '1', CAST(COUNT(*) AS VARCHAR(30))
FROM #product_2024 WHERE sales_status = 'No sales in period';

/* RESULT 1. All checks. */
SELECT check_group, check_name, expected_value, actual_value, status FROM #model_checks ORDER BY seq;

IF EXISTS (SELECT 1 FROM #model_checks WHERE status = 'FAIL')
    THROW 50032, 'Model checks failed. All changes were rolled back.', 1;

COMMIT TRANSACTION;
PRINT 'Data modeling completed.';

/* RESULT 2. Relationships of the model, used to set up Power BI on Day 4. */
SELECT
    OBJECT_NAME(fk.referenced_object_id) AS one_side,
    COL_NAME(c.referenced_object_id, c.referenced_column_id) AS one_side_column,
    OBJECT_NAME(fk.parent_object_id) AS many_side,
    COL_NAME(c.parent_object_id, c.parent_column_id) AS many_side_column
FROM sys.foreign_keys AS fk
INNER JOIN sys.foreign_key_columns AS c ON c.constraint_object_id = fk.object_id
WHERE fk.schema_id = SCHEMA_ID(N'mart')
ORDER BY many_side, one_side;

/* RESULT 3. A Division filter applies consistently to the catalog, sales and the 2024 target. */
SELECT
    division, catalog_products, sales_lines, actual_sales, sales_target,
    CAST(100.0 * actual_sales / NULLIF(sales_target, 0) AS DECIMAL(9, 2)) AS achievement_pct
FROM #division_2024
ORDER BY division;

/* RESULT 4. Selecting Sugar still shows all six products. Margin is blank when there are no sales. */
SELECT
    product_display_name, sales_lines, total_sales,
    CAST(100.0 * margin AS DECIMAL(9, 2)) AS margin_pct,
    sales_status
FROM #product_2024
WHERE division = 'Sugar'
ORDER BY total_sales DESC, product_id;
