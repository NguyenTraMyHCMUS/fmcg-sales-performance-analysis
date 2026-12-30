/*
03_data_cleaning.sql
Day 2.3 - Tạo dữ liệu đã làm sạch trong schema clean và phân tích độ nhạy với các dòng nghi trùng.

NGUYÊN TẮC
- Chỉ đọc schema stg. Mọi kết quả ghi vào schema clean.
- Giữ đủ 10.194 dòng Sales và giữ nguyên mọi giá trị nguồn. "Làm sạch" ở đây là chuẩn hóa Division,
  tạo khóa đơn hàng, gắn cờ và đặt khóa. Không xóa dòng, không sửa số liệu.
- Chạy lại được nhiều lần: bốn bảng clean được dựng lại từ stg trong một transaction.

CÁCH CHẠY (sau 01 và 02, không cần bật SQLCMD Mode)
- SSMS: mở tệp và nhấn Execute để chạy cả tệp.
- PowerShell: sqlcmd -S "<server>\<instance>" -E -b -W -s "|" -i sql\03_data_cleaning.sql

Mã D, B, A, L được giải thích trong docs/data_profiling.md và docs/business_requirements.md.
*/

USE FMCG_Sales;

SET NOCOUNT ON;
SET XACT_ABORT ON;  -- gặp lỗi bất kỳ thì dừng và rollback toàn bộ

IF OBJECT_ID(N'stg.Candy_Sales') IS NULL
   OR OBJECT_ID(N'stg.Candy_Products') IS NULL
   OR OBJECT_ID(N'stg.Candy_Factories') IS NULL
   OR OBJECT_ID(N'stg.Candy_Targets') IS NULL
    THROW 50020, 'Staging tables not found. Run 01_create_tables.sql first.', 1;

BEGIN TRANSACTION;

/* ===========================================================================
   BƯỚC 1. TẠO SCHEMA VÀ BẢNG
   Khác với stg, các bảng clean có NOT NULL, khóa chính (PK) và khóa ngoại (FK).
   Dữ liệu sai quy tắc sẽ bị SQL Server từ chối ngay khi ghi.
   Xóa bảng con trước bảng cha vì có khóa ngoại.
=========================================================================== */
IF SCHEMA_ID(N'clean') IS NULL
    EXEC (N'CREATE SCHEMA clean');

DROP TABLE IF EXISTS clean.Candy_Sales;
DROP TABLE IF EXISTS clean.Candy_Products;
DROP TABLE IF EXISTS clean.Candy_Factories;
DROP TABLE IF EXISTS clean.Candy_Targets;

CREATE TABLE clean.Candy_Factories (
    [Factory]   VARCHAR(50)   NOT NULL CONSTRAINT PK_clean_Candy_Factories PRIMARY KEY,
    [Latitude]  DECIMAL(9, 6) NOT NULL,
    [Longitude] DECIMAL(9, 6) NOT NULL
);

CREATE TABLE clean.Candy_Products (
    [Division]     VARCHAR(20)    NOT NULL,  -- phân loại chuẩn của dự án (D4)
    [Product Name] VARCHAR(100)   NOT NULL,
    [Factory]      VARCHAR(50)    NOT NULL
        CONSTRAINT FK_clean_Candy_Products_Factory REFERENCES clean.Candy_Factories ([Factory]),
    [Product ID]   VARCHAR(20)    NOT NULL CONSTRAINT PK_clean_Candy_Products PRIMARY KEY,
    [Unit Price]   DECIMAL(10, 2) NOT NULL,
    [Unit Cost]    DECIMAL(10, 2) NOT NULL
);

CREATE TABLE clean.Candy_Targets (
    [Division]    VARCHAR(20)    NOT NULL,
    [Target Year] SMALLINT       NOT NULL,   -- cột thêm vào, nguồn không có (D5, A1)
    [Target]      DECIMAL(12, 2) NOT NULL,
    CONSTRAINT PK_clean_Candy_Targets PRIMARY KEY ([Division], [Target Year])
);

CREATE TABLE clean.Candy_Sales (
    -- Cột nguồn, giữ nguyên giá trị
    [Row ID]             INT            NOT NULL CONSTRAINT PK_clean_Candy_Sales PRIMARY KEY,
    [Order ID]           VARCHAR(40)    NOT NULL,
    [Order Date]         DATE           NOT NULL,
    [Ship Date]          DATE           NOT NULL,
    [Ship Mode]          VARCHAR(20)    NOT NULL,
    [Customer ID]        VARCHAR(10)    NOT NULL,
    [Country/Region]     VARCHAR(50)    NOT NULL,
    [City]               VARCHAR(50)    NOT NULL,
    [State/Province]     VARCHAR(50)    NOT NULL,
    [Postal Code]        VARCHAR(10)    NOT NULL,
    [Source Division]    VARCHAR(20)    NOT NULL,  -- là cột Division của stg, chỉ đổi tên
    [Region]             VARCHAR(20)    NOT NULL,
    [Product ID]         VARCHAR(20)    NOT NULL
        CONSTRAINT FK_clean_Candy_Sales_Product REFERENCES clean.Candy_Products ([Product ID]),
    [Product Name]       VARCHAR(100)   NOT NULL,
    [Sales]              DECIMAL(10, 2) NOT NULL,
    [Units]              INT            NOT NULL,
    [Gross Profit]       DECIMAL(10, 2) NOT NULL,
    [Cost]               DECIMAL(10, 2) NOT NULL,
    -- Cột tạo thêm
    [Standard Division]          VARCHAR(20) NOT NULL,
    [Is Division Mismatch]       BIT         NOT NULL,
    [Inferred Order Key]         VARCHAR(20) NOT NULL,
    [Is In Repeated Group]       BIT         NOT NULL,
    [Is Surplus Repeat]          BIT         NOT NULL,
    [Is Likely Technical Repeat] BIT         NOT NULL
);
GO

/*
Tách phần tạo bảng khỏi phần dùng bảng, để SQL Server biên dịch theo cấu trúc bảng mới.
Transaction vẫn mở khi sang phần này. Nếu phần trên lỗi thì transaction đã bị hủy và script dừng ở đây.
*/
IF @@TRANCOUNT = 0
    THROW 50021, 'Table creation failed. Nothing was changed.', 1;

/* ===========================================================================
   BƯỚC 2. NẠP DANH MỤC VÀ CHỈ TIÊU
=========================================================================== */
INSERT INTO clean.Candy_Factories ([Factory], [Latitude], [Longitude])
SELECT [Factory], [Latitude], [Longitude]
FROM stg.Candy_Factories;

INSERT INTO clean.Candy_Products ([Division], [Product Name], [Factory], [Product ID], [Unit Price], [Unit Cost])
SELECT [Division], [Product Name], [Factory], [Product ID], [Unit Price], [Unit Cost]
FROM stg.Candy_Products;

/* Từ điển gốc ghi "Sales Target 2024", nên cả ba chỉ tiêu nhận năm 2024. */
INSERT INTO clean.Candy_Targets ([Division], [Target Year], [Target])
SELECT [Division], 2024, [Target]
FROM stg.Candy_Targets;

/* ===========================================================================
   BƯỚC 3. NẠP SALES VÀ TẠO CÁC CỘT SUY LUẬN

   repeat_no    số thứ tự trong nhóm các dòng giống nhau ở 17 cột ngoài Row ID, xếp theo Row ID.
   repeat_count số dòng của nhóm đó.

   Ba cờ trùng, từ rộng đến hẹp:
   - Is In Repeated Group        dòng có ít nhất một dòng khác giống hệt nội dung. Gồm cả dòng đầu tiên.
   - Is Surplus Repeat           dòng dư, tức dòng thứ hai trở đi. CHƯA kết luận là lỗi (D2).
   - Is Likely Technical Repeat  dòng dư có bằng chứng riêng cho thấy có thể lặp kỹ thuật (L2).

   LEFT JOIN giữ lại dòng Sales không có sản phẩm. Khi đó Standard Division là NULL, vi phạm NOT NULL
   và script báo lỗi. INNER JOIN sẽ âm thầm làm mất dòng.
=========================================================================== */
WITH numbered AS (
    SELECT
        s.*,
        ROW_NUMBER() OVER (
            PARTITION BY
                [Order ID], [Order Date], [Ship Date], [Ship Mode], [Customer ID], [Country/Region], [City],
                [State/Province], [Postal Code], [Division], [Region], [Product ID], [Product Name], [Sales],
                [Units], [Gross Profit], [Cost]
            ORDER BY [Row ID]
        ) AS repeat_no,
        COUNT(*) OVER (
            PARTITION BY
                [Order ID], [Order Date], [Ship Date], [Ship Mode], [Customer ID], [Country/Region], [City],
                [State/Province], [Postal Code], [Division], [Region], [Product ID], [Product Name], [Sales],
                [Units], [Gross Profit], [Cost]
        ) AS repeat_count
    FROM stg.Candy_Sales AS s
)
INSERT INTO clean.Candy_Sales (
    [Row ID], [Order ID], [Order Date], [Ship Date], [Ship Mode], [Customer ID], [Country/Region], [City],
    [State/Province], [Postal Code], [Source Division], [Region], [Product ID], [Product Name], [Sales], [Units],
    [Gross Profit], [Cost],
    [Standard Division], [Is Division Mismatch], [Inferred Order Key],
    [Is In Repeated Group], [Is Surplus Repeat], [Is Likely Technical Repeat]
)
SELECT
    n.[Row ID], n.[Order ID], n.[Order Date], n.[Ship Date], n.[Ship Mode], n.[Customer ID], n.[Country/Region], n.[City],
    n.[State/Province], n.[Postal Code], n.[Division], n.[Region], n.[Product ID], n.[Product Name], n.[Sales], n.[Units],
    n.[Gross Profit], n.[Cost],
    p.[Division],
    CASE WHEN n.[Division] COLLATE Latin1_General_BIN2 <> p.[Division] THEN 1 ELSE 0 END,
    /* Bỏ phần -<Product ID> ở cuối Order ID (D3). Mã sai mẫu cho NULL và bị NOT NULL chặn lại. */
    CASE
        WHEN n.[Order ID] LIKE '%-' + n.[Product ID]
        THEN LEFT(n.[Order ID], LEN(n.[Order ID]) - LEN(n.[Product ID]) - 1)
    END,
    CASE WHEN n.repeat_count > 1 THEN 1 ELSE 0 END,
    CASE WHEN n.repeat_no > 1 THEN 1 ELSE 0 END,
    /*
    Hai Row ID này không suy ra được từ dữ liệu Maven. Chúng đến từ khảo sát Day 1 (profiling 6.8).
    Điều kiện repeat_no > 1 bảo đảm cờ chỉ bật khi dòng thật sự là dòng dư.
    */
    CASE WHEN n.repeat_no > 1 AND n.[Row ID] IN (392, 1700) THEN 1 ELSE 0 END
FROM numbered AS n
LEFT JOIN stg.Candy_Products AS p
    ON p.[Product ID] = n.[Product ID];

/* ===========================================================================
   BƯỚC 4. KIỂM TRA TRƯỚC KHI COMMIT
   expected_value là giá trị ở stg (trước khi làm sạch) hoặc số đã chốt ở Day 1.
   actual_value là giá trị ở clean (sau khi làm sạch).
=========================================================================== */
DROP TABLE IF EXISTS #cleaning_checks;
CREATE TABLE #cleaning_checks (
    seq            INT IDENTITY(1, 1) NOT NULL,
    check_name     VARCHAR(100) NOT NULL,
    expected_value VARCHAR(30)  NULL,
    actual_value   VARCHAR(30)  NULL,
    status AS CASE WHEN actual_value = expected_value THEN 'PASS' ELSE 'FAIL' END
);

/* 4.1 Số dòng và số tổng, trước và sau. */
INSERT INTO #cleaning_checks (check_name, expected_value, actual_value)
SELECT c.check_name, c.before_value, c.after_value
FROM (SELECT COUNT(*) AS n, SUM([Sales]) AS sales, SUM([Cost]) AS cost, SUM([Units]) AS units, SUM([Gross Profit]) AS gp FROM stg.Candy_Sales) AS b
CROSS JOIN (SELECT COUNT(*) AS n, SUM([Sales]) AS sales, SUM([Cost]) AS cost, SUM([Units]) AS units, SUM([Gross Profit]) AS gp FROM clean.Candy_Sales) AS a
CROSS APPLY (VALUES
    ('Sales: rows, before and after',         CAST(b.n AS VARCHAR(30)),     CAST(a.n AS VARCHAR(30))),
    ('Sales: total Sales, before and after',  CAST(b.sales AS VARCHAR(30)), CAST(a.sales AS VARCHAR(30))),
    ('Sales: total Cost, before and after',   CAST(b.cost AS VARCHAR(30)),  CAST(a.cost AS VARCHAR(30))),
    ('Sales: total Units, before and after',  CAST(b.units AS VARCHAR(30)), CAST(a.units AS VARCHAR(30))),
    ('Sales: total Gross Profit, before and after', CAST(b.gp AS VARCHAR(30)), CAST(a.gp AS VARCHAR(30)))
) AS c (check_name, before_value, after_value);

INSERT INTO #cleaning_checks (check_name, expected_value, actual_value)
SELECT 'Products: rows, before and after', (SELECT CAST(COUNT(*) AS VARCHAR(30)) FROM stg.Candy_Products), (SELECT CAST(COUNT(*) AS VARCHAR(30)) FROM clean.Candy_Products)
UNION ALL
SELECT 'Factories: rows, before and after', (SELECT CAST(COUNT(*) AS VARCHAR(30)) FROM stg.Candy_Factories), (SELECT CAST(COUNT(*) AS VARCHAR(30)) FROM clean.Candy_Factories)
UNION ALL
SELECT 'Targets: rows, before and after', (SELECT CAST(COUNT(*) AS VARCHAR(30)) FROM stg.Candy_Targets), (SELECT CAST(COUNT(*) AS VARCHAR(30)) FROM clean.Candy_Targets)
UNION ALL
SELECT 'Targets: total Target, before and after', (SELECT CAST(SUM([Target]) AS VARCHAR(30)) FROM stg.Candy_Targets), (SELECT CAST(SUM([Target]) AS VARCHAR(30)) FROM clean.Candy_Targets);

/*
4.2 So từng giá trị nguồn. EXCEPT trả về các dòng có ở stg mà không có y hệt ở clean.
Vì Row ID duy nhất và số dòng bằng nhau, kết quả 0 nghĩa là không giá trị nào bị đổi.
*/
INSERT INTO #cleaning_checks (check_name, expected_value, actual_value)
SELECT 'Sales: rows with any changed source value', '0', CAST(COUNT(*) AS VARCHAR(30))
FROM (
    SELECT
        [Row ID], [Order ID] COLLATE Latin1_General_BIN2 AS c1, [Order Date], [Ship Date], [Ship Mode] COLLATE Latin1_General_BIN2 AS c2,
        [Customer ID], [Country/Region] COLLATE Latin1_General_BIN2 AS c3, [City] COLLATE Latin1_General_BIN2 AS c4,
        [State/Province] COLLATE Latin1_General_BIN2 AS c5, [Postal Code] COLLATE Latin1_General_BIN2 AS c6,
        [Division] COLLATE Latin1_General_BIN2 AS c7, [Region] COLLATE Latin1_General_BIN2 AS c8,
        [Product ID] COLLATE Latin1_General_BIN2 AS c9, [Product Name] COLLATE Latin1_General_BIN2 AS c10,
        [Sales], [Units], [Gross Profit], [Cost]
    FROM stg.Candy_Sales
    EXCEPT
    SELECT
        [Row ID], [Order ID] COLLATE Latin1_General_BIN2, [Order Date], [Ship Date], [Ship Mode] COLLATE Latin1_General_BIN2,
        [Customer ID], [Country/Region] COLLATE Latin1_General_BIN2, [City] COLLATE Latin1_General_BIN2,
        [State/Province] COLLATE Latin1_General_BIN2, [Postal Code] COLLATE Latin1_General_BIN2,
        [Source Division] COLLATE Latin1_General_BIN2, [Region] COLLATE Latin1_General_BIN2,
        [Product ID] COLLATE Latin1_General_BIN2, [Product Name] COLLATE Latin1_General_BIN2,
        [Sales], [Units], [Gross Profit], [Cost]
    FROM clean.Candy_Sales
) AS changed_rows
UNION ALL
SELECT 'Products: rows with any changed source value', '0', CAST(COUNT(*) AS VARCHAR(30))
FROM (
    SELECT [Division], [Product Name], [Factory], [Product ID], [Unit Price], [Unit Cost] FROM stg.Candy_Products
    EXCEPT
    SELECT [Division], [Product Name], [Factory], [Product ID], [Unit Price], [Unit Cost] FROM clean.Candy_Products
) AS changed_rows
UNION ALL
SELECT 'Factories: rows with any changed source value', '0', CAST(COUNT(*) AS VARCHAR(30))
FROM (
    SELECT [Factory], [Latitude], [Longitude] FROM stg.Candy_Factories
    EXCEPT
    SELECT [Factory], [Latitude], [Longitude] FROM clean.Candy_Factories
) AS changed_rows
UNION ALL
SELECT 'Targets: rows with any changed source value', '0', CAST(COUNT(*) AS VARCHAR(30))
FROM (
    SELECT [Division], [Target] FROM stg.Candy_Targets
    EXCEPT
    SELECT [Division], [Target] FROM clean.Candy_Targets
) AS changed_rows;

/* 4.3 Khóa và toàn vẹn tham chiếu. Khóa ngoại phải ở trạng thái được tin cậy (đã kiểm tra mọi dòng). */
INSERT INTO #cleaning_checks (check_name, expected_value, actual_value)
SELECT 'Primary keys in clean', '4', CAST(COUNT(*) AS VARCHAR(30))
FROM sys.key_constraints WHERE type = 'PK' AND schema_id = SCHEMA_ID(N'clean') AND name LIKE 'PK[_]clean[_]Candy[_]%'
UNION ALL
SELECT 'Trusted foreign keys in clean', '2', CAST(COUNT(*) AS VARCHAR(30))
FROM sys.foreign_keys WHERE schema_id = SCHEMA_ID(N'clean') AND name LIKE 'FK[_]clean[_]Candy[_]%' AND is_not_trusted = 0
UNION ALL
SELECT 'Products without a 2024 target', '0', CAST(COUNT(*) AS VARCHAR(30))
FROM clean.Candy_Products AS p
WHERE NOT EXISTS (SELECT 1 FROM clean.Candy_Targets AS t WHERE t.[Division] = p.[Division] AND t.[Target Year] = 2024)
UNION ALL
SELECT 'Rows after joining Sales, Products, Factories, Targets', '10194', CAST(COUNT(*) AS VARCHAR(30))
FROM clean.Candy_Sales AS s
INNER JOIN clean.Candy_Products AS p ON p.[Product ID] = s.[Product ID]
INNER JOIN clean.Candy_Factories AS f ON f.[Factory] = p.[Factory]
INNER JOIN clean.Candy_Targets AS t ON t.[Division] = p.[Division] AND t.[Target Year] = 2024;

/* 4.4 Division chuẩn, khóa đơn hàng và các cờ. */
INSERT INTO #cleaning_checks (check_name, expected_value, actual_value)
SELECT c.check_name, c.expected_value, CAST(c.actual_value AS VARCHAR(30))
FROM (
    SELECT
        SUM(CASE WHEN s.[Standard Division] <> p.[Division] THEN 1 ELSE 0 END) AS wrong_standard_division,
        SUM(CAST(s.[Is Division Mismatch] AS INT)) AS mismatch_rows,
        SUM(CASE WHEN s.[Is Division Mismatch] = 1 AND s.[Source Division] = 'Sugar' AND s.[Standard Division] = 'Other'
                  AND s.[Product ID] = 'OTH-FIZ-56000' THEN 1 ELSE 0 END) AS known_mismatch_rows,
        COUNT(DISTINCT s.[Inferred Order Key]) AS orders_all,
        COUNT(DISTINCT CASE WHEN YEAR(s.[Order Date]) = 2024 THEN s.[Inferred Order Key] END) AS orders_2024,
        SUM(CAST(s.[Is In Repeated Group] AS INT)) AS rows_in_groups,
        SUM(CASE WHEN s.[Is In Repeated Group] = 1 AND s.[Is Surplus Repeat] = 0 THEN 1 ELSE 0 END) AS repeated_groups,
        SUM(CAST(s.[Is Surplus Repeat] AS INT)) AS surplus_rows,
        SUM(CAST(s.[Is Likely Technical Repeat] AS INT)) AS technical_rows,
        SUM(CASE WHEN s.[Is Likely Technical Repeat] > s.[Is Surplus Repeat]
                   OR s.[Is Surplus Repeat] > s.[Is In Repeated Group] THEN 1 ELSE 0 END) AS flag_conflicts
    FROM clean.Candy_Sales AS s
    INNER JOIN clean.Candy_Products AS p ON p.[Product ID] = s.[Product ID]
) AS t
CROSS APPLY (VALUES
    ('Rows whose Standard Division differs from Products',        '0',    t.wrong_standard_division),
    ('Is Division Mismatch = 1',                                  '6',    t.mismatch_rows),
    ('Mismatch rows that are OTH-FIZ-56000, Sugar to Other',      '6',    t.known_mismatch_rows),
    ('Estimated Orders, all years',                               '5111', t.orders_all),
    ('Estimated Orders, 2024',                                    '1723', t.orders_2024),
    ('Is In Repeated Group = 1 (307 first rows + 313 surplus)',   '620',  t.rows_in_groups),
    ('Repeated groups',                                           '307',  t.repeated_groups),
    ('Is Surplus Repeat = 1',                                     '313',  t.surplus_rows),
    ('Is Likely Technical Repeat = 1',                            '2',    t.technical_rows),
    ('Rows whose three repeat flags contradict each other',       '0',    t.flag_conflicts)
) AS c (check_name, expected_value, actual_value)
UNION ALL
/*
Đối soát khóa suy luận với khóa kết hợp. Quan hệ là một-một khi cả ba số bằng nhau: số khóa suy luận
(ở trên), số khóa kết hợp và số cặp hai khóa. Thiếu số khóa kết hợp thì chỉ biết mỗi khóa suy luận ứng với
một khóa kết hợp, chưa biết chiều ngược lại.
*/
SELECT 'Distinct Country + Customer ID + Order Date', '5111', CAST(COUNT(*) AS VARCHAR(30))
FROM (SELECT DISTINCT [Country/Region], [Customer ID], [Order Date] FROM clean.Candy_Sales) AS composite_keys
UNION ALL
SELECT 'Distinct pairs: order key and Country + Customer ID + Order Date', '5111', CAST(COUNT(*) AS VARCHAR(30))
FROM (SELECT DISTINCT [Inferred Order Key], [Country/Region], [Customer ID], [Order Date] FROM clean.Candy_Sales) AS key_pairs;

/* KẾT QUẢ 1. Bảng kiểm tra trước và sau khi làm sạch. */
SELECT check_name, expected_value, actual_value, status FROM #cleaning_checks ORDER BY seq;

IF EXISTS (SELECT 1 FROM #cleaning_checks WHERE status = 'FAIL')
    THROW 50022, 'Cleaning checks failed. All changes were rolled back.', 1;

COMMIT TRANSACTION;
PRINT 'Data cleaning completed.';

/* ===========================================================================
   BƯỚC 5. SENSITIVITY ANALYSIS
   Câu hỏi: nếu các dòng nghi trùng là lỗi, các KPI thay đổi bao nhiêu?
   Kết quả chỉ đo mức ảnh hưởng. Lý do giữ các dòng này là chưa đủ bằng chứng xác định lỗi kỹ thuật (D2),
   không phải vì KPI hay trạng thái chỉ tiêu ít thay đổi.
       A  giữ toàn bộ dòng (bộ dữ liệu chính)
       B  loại các dòng có Is Likely Technical Repeat = 1 (Row ID 392 và 1700, đều thuộc năm 2021)
       C  loại các dòng có Is Surplus Repeat = 1
   Các kịch bản chỉ nằm trong bảng tạm. clean.Candy_Sales không đổi.
=========================================================================== */
DROP TABLE IF EXISTS #scenario_sales;
SELECT
    c.scenario, YEAR(s.[Order Date]) AS order_year, s.[Standard Division] AS division,
    s.[Inferred Order Key] AS order_key, s.[Sales] AS sales, s.[Units] AS units, s.[Gross Profit] AS gross_profit
INTO #scenario_sales
FROM clean.Candy_Sales AS s
CROSS JOIN (VALUES ('A'), ('B'), ('C')) AS c (scenario)
WHERE c.scenario = 'A'
   OR (c.scenario = 'B' AND s.[Is Likely Technical Repeat] = 0)
   OR (c.scenario = 'C' AND s.[Is Surplus Repeat] = 0);

/*
KẾT QUẢ 2. KPI theo kịch bản và kỳ, kèm chênh lệch so với kịch bản A.
kpi được nối với chính nó: k là kịch bản đang xét, a là kịch bản A của cùng kỳ.
Biên lợi nhuận và AOV tính lại từ số tổng, không lấy trung bình.
*/
WITH kpi AS (
    SELECT
        scenario,
        COALESCE(CAST(order_year AS VARCHAR(4)), 'All') AS period,
        COUNT(*) AS sales_lines,
        CAST(SUM(sales) AS DECIMAL(18, 2)) AS total_sales,
        SUM(units) AS total_units,
        CAST(SUM(gross_profit) AS DECIMAL(18, 2)) AS gross_profit,
        CAST(100.0 * SUM(gross_profit) / NULLIF(SUM(sales), 0) AS DECIMAL(9, 4)) AS margin_pct,
        COUNT(DISTINCT order_key) AS estimated_orders,
        CAST(SUM(sales) / NULLIF(COUNT(DISTINCT order_key), 0) AS DECIMAL(18, 4)) AS estimated_aov
    FROM #scenario_sales
    GROUP BY GROUPING SETS ((scenario, order_year), (scenario))
)
SELECT
    k.period, k.scenario, k.sales_lines, k.total_sales, k.total_units, k.gross_profit, k.margin_pct, k.estimated_orders,
    CAST(k.estimated_aov AS DECIMAL(18, 2)) AS estimated_aov,
    k.total_sales - a.total_sales AS sales_diff,
    CAST(100.0 * (k.total_sales - a.total_sales) / a.total_sales AS DECIMAL(9, 2)) AS sales_diff_pct,
    CAST(100.0 * (k.total_units - a.total_units) / a.total_units AS DECIMAL(9, 2)) AS units_diff_pct,
    CAST(100.0 * (k.gross_profit - a.gross_profit) / a.gross_profit AS DECIMAL(9, 2)) AS gross_profit_diff_pct,
    k.margin_pct - a.margin_pct AS margin_diff_points,
    k.estimated_orders - a.estimated_orders AS orders_diff,
    CAST(100.0 * (k.estimated_aov - a.estimated_aov) / a.estimated_aov AS DECIMAL(9, 2)) AS aov_diff_pct
FROM kpi AS k
INNER JOIN kpi AS a ON a.period = k.period AND a.scenario = 'A'
ORDER BY CASE WHEN k.period = 'All' THEN 0 ELSE 1 END, k.period, k.scenario;

/*
KẾT QUẢ 3. Mức hoàn thành chỉ tiêu, chỉ cho năm 2024, ở cấp Division và toàn công ty (B6).
Tổng hợp Sales về cấp Division TRƯỚC khi nối với Targets, để chỉ tiêu không bị lặp theo dòng bán hàng.
*/
WITH actuals AS (
    SELECT scenario, division, SUM(sales) AS actual_sales
    FROM #scenario_sales
    WHERE order_year = 2024
    GROUP BY scenario, division
),
compared AS (
    SELECT c.scenario, t.[Division] AS division, t.[Target] AS target, COALESCE(a.actual_sales, 0) AS actual_sales
    FROM clean.Candy_Targets AS t
    CROSS JOIN (VALUES ('A'), ('B'), ('C')) AS c (scenario)
    LEFT JOIN actuals AS a ON a.scenario = c.scenario AND a.division = t.[Division]
    WHERE t.[Target Year] = 2024
)
SELECT
    CASE WHEN GROUPING(division) = 1 THEN 'Total company' ELSE division END AS division,
    scenario,
    CAST(SUM(actual_sales) AS DECIMAL(18, 2)) AS actual_sales_2024,
    SUM(target) AS sales_target_2024,
    CAST(SUM(actual_sales) - SUM(target) AS DECIMAL(18, 2)) AS target_variance,
    CAST(100.0 * SUM(actual_sales) / NULLIF(SUM(target), 0) AS DECIMAL(9, 2)) AS target_achievement_pct,
    CASE WHEN SUM(actual_sales) >= SUM(target) THEN 'Achieved' ELSE 'Not Achieved' END AS target_status
FROM compared
GROUP BY GROUPING SETS ((scenario, division), (scenario))
ORDER BY GROUPING(division) DESC, division, scenario;
