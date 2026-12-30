/*
04_data_modeling.sql
Day 2.4 - Mô hình phân tích trong schema mart, dùng làm nguồn cho Power BI.

    DimDate ------------------------------> FactSales <---- DimGeography
    DimDivision ----> DimProduct ---------> FactSales
    DimDivision ------------------------------------------> FactTarget
    (mũi tên đi từ phía "một" sang phía "nhiều", cũng là hướng bộ lọc truyền đi)

NGUYÊN TẮC
- Chỉ đọc schema clean. Mọi kết quả ghi vào schema mart.
- FactSales giữ đủ 10.194 dòng, gồm cả các dòng nghi trùng (D2).
- Hai bảng Fact không nối với nhau. Chỉ tiêu giữ ở cấp Division và năm (D7).
- Chạy lại được nhiều lần: sáu bảng mart được dựng lại từ clean trong một transaction.

CÁCH CHẠY (sau 01, 02, 03, không cần bật SQLCMD Mode)
- SSMS: mở tệp và nhấn Execute để chạy cả tệp.
- PowerShell: sqlcmd -S "<server>\<instance>" -E -b -W -s "|" -i sql\04_data_modeling.sql

Lý do thiết kế nằm trong docs/data_model.md.
*/

USE FMCG_Sales;

SET NOCOUNT ON;
SET XACT_ABORT ON;  -- gặp lỗi bất kỳ thì dừng và rollback toàn bộ

IF OBJECT_ID(N'clean.Candy_Sales') IS NULL
   OR OBJECT_ID(N'clean.Candy_Products') IS NULL
   OR OBJECT_ID(N'clean.Candy_Targets') IS NULL
    THROW 50030, 'Clean tables not found. Run 03_data_cleaning.sql first.', 1;

BEGIN TRANSACTION;

/* ===========================================================================
   BƯỚC 1. TẠO SCHEMA VÀ BẢNG
   Xóa bảng Fact trước, rồi DimProduct, rồi các bảng Dim còn lại, vì có khóa ngoại.
=========================================================================== */
IF SCHEMA_ID(N'mart') IS NULL
    EXEC (N'CREATE SCHEMA mart');

DROP TABLE IF EXISTS mart.FactSales;
DROP TABLE IF EXISTS mart.FactTarget;
DROP TABLE IF EXISTS mart.DimProduct;
DROP TABLE IF EXISTS mart.DimDivision;
DROP TABLE IF EXISTS mart.DimGeography;
DROP TABLE IF EXISTS mart.DimDate;

/* Mỗi dòng: một ngày dương lịch. */
CREATE TABLE mart.DimDate (
    [Date]              DATE        NOT NULL CONSTRAINT PK_mart_DimDate PRIMARY KEY,
    [Year]              SMALLINT    NOT NULL,
    [Quarter Number]    TINYINT     NOT NULL,
    [Quarter]           CHAR(2)     NOT NULL,  -- Q1
    [Month Number]      TINYINT     NOT NULL,  -- dùng để sắp xếp Month Name
    [Month Name]        VARCHAR(9)  NOT NULL,  -- January
    [Month Short Name]  CHAR(3)     NOT NULL,  -- Jan
    [Month Start]       DATE        NOT NULL,  -- ngày đầu tháng, làm trục thời gian liên tục
    [Year Quarter]      CHAR(7)     NOT NULL,  -- 2024 Q1
    [Year Month]        CHAR(7)     NOT NULL   -- 2024-01
);

/* Mỗi dòng: một Division. Bảng chung lọc được cả sản phẩm, doanh số và chỉ tiêu. */
CREATE TABLE mart.DimDivision (
    [Division] VARCHAR(20) NOT NULL CONSTRAINT PK_mart_DimDivision PRIMARY KEY
);

/* Mỗi dòng: một sản phẩm trong danh mục, kể cả sản phẩm không có giao dịch. */
CREATE TABLE mart.DimProduct (
    [Product ID]           VARCHAR(20)    NOT NULL CONSTRAINT PK_mart_DimProduct PRIMARY KEY,
    [Product Name]         VARCHAR(100)   NOT NULL,  -- tên gốc, để đối soát
    [Product Display Name] VARCHAR(100)   NOT NULL CONSTRAINT UQ_mart_DimProduct_Display_Name UNIQUE,
    [Division]             VARCHAR(20)    NOT NULL
        CONSTRAINT FK_mart_DimProduct_DimDivision REFERENCES mart.DimDivision ([Division]),
    [Factory]              VARCHAR(50)    NOT NULL,
    [Unit Price]           DECIMAL(10, 2) NOT NULL,
    [Unit Cost]            DECIMAL(10, 2) NOT NULL
);

/* Mỗi dòng: một tổ hợp quốc gia, khu vực, bang, thành phố và mã bưu chính. */
CREATE TABLE mart.DimGeography (
    [Geography Key]  INT         NOT NULL CONSTRAINT PK_mart_DimGeography PRIMARY KEY,
    [Country/Region] VARCHAR(50) NOT NULL,
    [Region]         VARCHAR(20) NOT NULL,
    [State/Province] VARCHAR(50) NOT NULL,
    [City]           VARCHAR(50) NOT NULL,
    [Postal Code]    VARCHAR(10) NOT NULL,
    CONSTRAINT UQ_mart_DimGeography UNIQUE ([Country/Region], [Region], [State/Province], [City], [Postal Code])
);

/* Mỗi dòng: một dòng bán hàng của một sản phẩm. */
CREATE TABLE mart.FactSales (
    [Row ID]                     INT            NOT NULL CONSTRAINT PK_mart_FactSales PRIMARY KEY,
    [Order Date]                 DATE           NOT NULL
        CONSTRAINT FK_mart_FactSales_DimDate REFERENCES mart.DimDate ([Date]),
    [Product ID]                 VARCHAR(20)    NOT NULL
        CONSTRAINT FK_mart_FactSales_DimProduct REFERENCES mart.DimProduct ([Product ID]),
    [Geography Key]              INT            NOT NULL
        CONSTRAINT FK_mart_FactSales_DimGeography REFERENCES mart.DimGeography ([Geography Key]),
    [Inferred Order Key]         VARCHAR(20)    NOT NULL,  -- chỉ dùng để đếm Estimated Orders
    [Units]                      INT            NOT NULL,
    [Sales]                      DECIMAL(10, 2) NOT NULL,
    [Cost]                       DECIMAL(10, 2) NOT NULL,
    [Gross Profit]               DECIMAL(10, 2) NOT NULL,
    [Is Surplus Repeat]          BIT            NOT NULL,  -- cờ cảnh báo, không dùng để loại dòng
    [Is Likely Technical Repeat] BIT            NOT NULL
);

/* Mỗi dòng: chỉ tiêu cả năm của một Division. Không có khóa ngoại tới DimDate. */
CREATE TABLE mart.FactTarget (
    [Division]    VARCHAR(20)    NOT NULL
        CONSTRAINT FK_mart_FactTarget_DimDivision REFERENCES mart.DimDivision ([Division]),
    [Target Year] SMALLINT       NOT NULL,
    [Target]      DECIMAL(12, 2) NOT NULL,
    CONSTRAINT PK_mart_FactTarget PRIMARY KEY ([Division], [Target Year])
);
GO

/* Transaction vẫn mở khi sang phần này. Nếu phần trên lỗi thì transaction đã bị hủy và script dừng ở đây. */
IF @@TRANCOUNT = 0
    THROW 50031, 'Table creation failed. Nothing was changed.', 1;

/* ===========================================================================
   BƯỚC 2. NẠP CÁC BẢNG DIM
=========================================================================== */

/*
DimDate đủ mọi ngày từ 2021-01-01 đến 2024-12-31, kể cả ngày không có đơn, vì hàm thời gian của DAX cần
dãy ngày liên tục và trọn năm. Nối chéo bốn bảng 10 chữ số tạo ra dãy số 0-9999, rồi cộng vào ngày đầu.
Tên tháng lấy bằng CHOOSE thay vì DATENAME, vì DATENAME đổi theo ngôn ngữ của phiên đăng nhập.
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

/* Chỉ sửa khoảng trắng của đúng một tên. Tên gốc giữ ở Product Name. */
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
Địa lý không có mã sẵn, và mã bưu chính không duy nhất (92024 có hai thành phố), nên cần khóa thay thế.
ROW_NUMBER đánh số theo thứ tự cố định, nên chạy lại trên cùng dữ liệu cho cùng khóa.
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
   BƯỚC 3. NẠP CÁC BẢNG FACT
   LEFT JOIN giữ lại dòng không khớp địa lý. Khi đó Geography Key là NULL và bị NOT NULL chặn lại,
   thay vì mất dòng mà không báo.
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
   BƯỚC 4. KIỂM TRA TRƯỚC KHI COMMIT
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

/* 4.1 Số dòng của từng bảng. */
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

/* 4.2 Số tổng, clean so với mart. Doanh số được cộng sau khi nối mọi bảng Dim, để lộ ra nếu phép nối nhân dòng. */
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

/* 4.3 Dựng lại các cột của clean từ mô hình rồi so từng dòng. 0 nghĩa là mô hình không làm sai giá trị nào. */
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
4.4 Hình dạng mô hình, đọc từ khóa ngoại thật trong database.
Truy vấn đệ quy đi từ mỗi bảng cha xuống các bảng con, cũng là hướng bộ lọc truyền trong Power BI.
Nếu một bảng tới được cùng một bảng khác bằng hai đường, bộ lọc sẽ mơ hồ.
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
4.5 Khả năng đáp ứng B11-B14.
SQL kiểm tra được mô hình CÓ ĐỦ dữ liệu và quan hệ để tính đúng. Hành vi của slicer, cross-filter và Top N
phụ thuộc vào measure DAX và cách thiết lập biểu đồ, nên phải kiểm tra lại trong Power BI ở Day 4-5.

#product_2024 bắt đầu từ DimProduct và LEFT JOIN doanh số, nên có đủ 15 sản phẩm (B14).
Doanh số được cộng trong bảng con trước, để điều kiện năm không loại mất sản phẩm không có giao dịch.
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

/* Doanh số và chỉ tiêu được tổng hợp riêng về cấp Division rồi mới đặt cạnh nhau, không nối hai bảng Fact. */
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
/* YoY: hai năm đều đủ 12 tháng trong DimDate, nên so thẳng tổng của năm 2024 với năm 2023. */
SELECT 'YoY', 'Sales growth 2024 vs 2023, %', '27.43',
    CAST(CAST(100.0 * (SUM(CASE WHEN d.[Year] = 2024 THEN f.[Sales] END) / SUM(CASE WHEN d.[Year] = 2023 THEN f.[Sales] END) - 1) AS DECIMAL(9, 2)) AS VARCHAR(30))
FROM mart.FactSales AS f INNER JOIN mart.DimDate AS d ON d.[Date] = f.[Order Date]
WHERE d.[Year] IN (2023, 2024);

/* B13: mẫu số và biên chung tính trên cả 15 sản phẩm bằng hàm cửa sổ, trước khi chọn Top 5 hoặc lọc biên thấp. */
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

/* KẾT QUẢ 1. Toàn bộ phép kiểm tra. */
SELECT check_group, check_name, expected_value, actual_value, status FROM #model_checks ORDER BY seq;

IF EXISTS (SELECT 1 FROM #model_checks WHERE status = 'FAIL')
    THROW 50032, 'Model checks failed. All changes were rolled back.', 1;

COMMIT TRANSACTION;
PRINT 'Data modeling completed.';

/* KẾT QUẢ 2. Các quan hệ của mô hình, dùng khi thiết lập Power BI ở Day 4. */
SELECT
    OBJECT_NAME(fk.referenced_object_id) AS one_side,
    COL_NAME(c.referenced_object_id, c.referenced_column_id) AS one_side_column,
    OBJECT_NAME(fk.parent_object_id) AS many_side,
    COL_NAME(c.parent_object_id, c.parent_column_id) AS many_side_column
FROM sys.foreign_keys AS fk
INNER JOIN sys.foreign_key_columns AS c ON c.constraint_object_id = fk.object_id
WHERE fk.schema_id = SCHEMA_ID(N'mart')
ORDER BY many_side, one_side;

/* KẾT QUẢ 3. Lọc theo Division tác động đồng nhất đến danh mục, doanh số và chỉ tiêu 2024. */
SELECT
    division, catalog_products, sales_lines, actual_sales, sales_target,
    CAST(100.0 * actual_sales / NULLIF(sales_target, 0) AS DECIMAL(9, 2)) AS achievement_pct
FROM #division_2024
ORDER BY division;

/* KẾT QUẢ 4. Chọn Sugar vẫn thấy đủ sáu sản phẩm. Biên để trống khi không có doanh số. */
SELECT
    product_display_name, sales_lines, total_sales,
    CAST(100.0 * margin AS DECIMAL(9, 2)) AS margin_pct,
    sales_status
FROM #product_2024
WHERE division = 'Sugar'
ORDER BY total_sales DESC, product_id;
