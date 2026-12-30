/*
02_data_quality.sql
Day 2.2 - Đánh giá chất lượng dữ liệu trong FMCG_Sales, schema stg.

Script CHỈ ĐỌC các bảng stg. Kết quả ghi vào bảng tạm (#), tự mất khi đóng kết nối.
Chạy sau 01_create_tables.sql. Không cần bật SQLCMD Mode.

CÁCH CHẠY
- SSMS: mở tệp và nhấn Execute.
- PowerShell: sqlcmd -S "<server>\<instance>" -E -b -W -s "|" -i sql\02_data_quality.sql

CÁCH ĐỌC KẾT QUẢ
check_type cho biết bản chất của phép kiểm tra, status là kết luận sau khi so kỳ vọng với thực tế.

    check_type   Khớp kỳ vọng   Lệch kỳ vọng   Ý nghĩa
    RULE         PASS           ERROR          Quy tắc bắt buộc. Lệch là lỗi dữ liệu, phải xử lý trước khi đi tiếp.
    REFERENCE    PASS           INVESTIGATE    Số liệu Day 1. Lệch thì điều tra, không sửa kỳ vọng cho khớp.
    WARNING      WARNING        INVESTIGATE    Bất thường đã biết, cần xử lý hoặc theo dõi ở bước sau.
    ACCEPTED     ACCEPTED       INVESTIGATE    Hạn chế đã được chấp nhận ở Day 1, chỉ giới hạn cách dùng dữ liệu.

Giá trị kỳ vọng lấy từ docs/data_profiling.md và docs/kpi_definitions.md. Cột basis ghi mục hoặc mã quyết định.

Thông báo "Null value is eliminated by an aggregate" là bình thường: các hàm đếm có chủ ý bỏ qua NULL.
*/

USE FMCG_Sales;

SET NOCOUNT ON;

IF OBJECT_ID(N'stg.Candy_Sales') IS NULL
   OR OBJECT_ID(N'stg.Candy_Products') IS NULL
   OR OBJECT_ID(N'stg.Candy_Factories') IS NULL
   OR OBJECT_ID(N'stg.Candy_Targets') IS NULL
    THROW 50010, 'Staging tables not found. Run 01_create_tables.sql first.', 1;

/* ---------------------------------------------------------------------------
   Bảng tạm ghi kết quả. status là cột tính toán, nên quy tắc phân loại nằm ở đúng một chỗ.
   Giá trị lưu dạng chuỗi để chứa được cả số đếm, số tiền và ngày.
--------------------------------------------------------------------------- */
DROP TABLE IF EXISTS #dq;
CREATE TABLE #dq (
    seq            INT IDENTITY(1, 1) NOT NULL,
    check_id       VARCHAR(6)   NOT NULL,
    check_name     VARCHAR(100) NOT NULL,
    check_type     VARCHAR(10)  NOT NULL,
    expected_value VARCHAR(30)  NOT NULL,
    actual_value   VARCHAR(30)  NULL,
    basis          VARCHAR(40)  NOT NULL,
    status AS CASE
        WHEN actual_value = expected_value AND check_type IN ('RULE', 'REFERENCE') THEN 'PASS'
        WHEN actual_value = expected_value THEN check_type
        WHEN check_type = 'RULE' THEN 'ERROR'
        ELSE 'INVESTIGATE'
    END
);

/* ===========================================================================
   NHÓM 1. SỐ DÒNG VÀ CẤU TRÚC
   Mục đích: chắc chắn dữ liệu trong SQL Server vẫn đủ và đúng thiết kế trước khi kiểm tra nội dung.
=========================================================================== */
INSERT INTO #dq (check_id, check_name, check_type, expected_value, actual_value, basis)
SELECT '1.1', 'Candy_Sales rows',     'RULE', '10194', CAST(COUNT(*) AS VARCHAR(30)), 'profiling 1' FROM stg.Candy_Sales
UNION ALL
SELECT '1.2', 'Candy_Products rows',  'RULE', '15',    CAST(COUNT(*) AS VARCHAR(30)), 'profiling 1' FROM stg.Candy_Products
UNION ALL
SELECT '1.3', 'Candy_Factories rows', 'RULE', '5',     CAST(COUNT(*) AS VARCHAR(30)), 'profiling 1' FROM stg.Candy_Factories
UNION ALL
SELECT '1.4', 'Candy_Targets rows',   'RULE', '3',     CAST(COUNT(*) AS VARCHAR(30)), 'profiling 1' FROM stg.Candy_Targets;

/* So cấu trúc thật với thiết kế. FULL OUTER JOIN bắt được cả cột thiếu, cột thừa lẫn sai kiểu. */
WITH expected AS (
    SELECT * FROM (VALUES
        ('Candy_Sales', 'Row ID', 'int'),            ('Candy_Sales', 'Order ID', 'varchar(40)'),
        ('Candy_Sales', 'Order Date', 'date'),       ('Candy_Sales', 'Ship Date', 'date'),
        ('Candy_Sales', 'Ship Mode', 'varchar(20)'), ('Candy_Sales', 'Customer ID', 'varchar(10)'),
        ('Candy_Sales', 'Country/Region', 'varchar(50)'), ('Candy_Sales', 'City', 'varchar(50)'),
        ('Candy_Sales', 'State/Province', 'varchar(50)'), ('Candy_Sales', 'Postal Code', 'varchar(10)'),
        ('Candy_Sales', 'Division', 'varchar(20)'),  ('Candy_Sales', 'Region', 'varchar(20)'),
        ('Candy_Sales', 'Product ID', 'varchar(20)'), ('Candy_Sales', 'Product Name', 'varchar(100)'),
        ('Candy_Sales', 'Sales', 'decimal(10,2)'),   ('Candy_Sales', 'Units', 'int'),
        ('Candy_Sales', 'Gross Profit', 'decimal(10,2)'), ('Candy_Sales', 'Cost', 'decimal(10,2)'),
        ('Candy_Products', 'Division', 'varchar(20)'), ('Candy_Products', 'Product Name', 'varchar(100)'),
        ('Candy_Products', 'Factory', 'varchar(50)'), ('Candy_Products', 'Product ID', 'varchar(20)'),
        ('Candy_Products', 'Unit Price', 'decimal(10,2)'), ('Candy_Products', 'Unit Cost', 'decimal(10,2)'),
        ('Candy_Factories', 'Factory', 'varchar(50)'), ('Candy_Factories', 'Latitude', 'decimal(9,6)'),
        ('Candy_Factories', 'Longitude', 'decimal(9,6)'),
        ('Candy_Targets', 'Division', 'varchar(20)'), ('Candy_Targets', 'Target', 'decimal(12,2)')
    ) AS v (table_name, column_name, data_type)
),
actual AS (
    SELECT
        TABLE_NAME AS table_name,
        COLUMN_NAME AS column_name,
        DATA_TYPE + CASE
            WHEN DATA_TYPE = 'varchar' THEN CONCAT('(', CHARACTER_MAXIMUM_LENGTH, ')')
            WHEN DATA_TYPE = 'decimal' THEN CONCAT('(', NUMERIC_PRECISION, ',', NUMERIC_SCALE, ')')
            ELSE ''
        END AS data_type
    FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_SCHEMA = 'stg' AND TABLE_NAME LIKE 'Candy[_]%'
)
INSERT INTO #dq (check_id, check_name, check_type, expected_value, actual_value, basis)
SELECT '1.5', 'Columns missing, extra or with a different type', 'RULE', '0', CAST(COUNT(*) AS VARCHAR(30)), 'data_dictionary 2-5'
FROM expected AS e
FULL OUTER JOIN actual AS a
    ON a.table_name = e.table_name AND a.column_name = e.column_name
WHERE e.column_name IS NULL OR a.column_name IS NULL OR a.data_type <> e.data_type;

/* ===========================================================================
   NHÓM 2. NULL, CHUỖI RỖNG VÀ KHÓA
   Mục đích: mọi cột đều đủ giá trị, và mỗi khóa nghiệp vụ xác định đúng một dòng.
   CROSS APPLY (VALUES ...) xoay các cột thành dòng, nên một truy vấn kiểm tra được mọi cột của bảng.
=========================================================================== */
DROP TABLE IF EXISTS #column_values;
CREATE TABLE #column_values (
    table_name   VARCHAR(20)  NOT NULL,
    column_name  VARCHAR(20)  NOT NULL,
    column_value VARCHAR(100) NULL
);

INSERT INTO #column_values (table_name, column_name, column_value)
SELECT 'Candy_Sales', v.column_name, v.column_value
FROM stg.Candy_Sales AS s
CROSS APPLY (VALUES
    ('Row ID', CAST(s.[Row ID] AS VARCHAR(100))), ('Order ID', s.[Order ID]),
    ('Order Date', CONVERT(VARCHAR(10), s.[Order Date], 23)), ('Ship Date', CONVERT(VARCHAR(10), s.[Ship Date], 23)),
    ('Ship Mode', s.[Ship Mode]), ('Customer ID', s.[Customer ID]), ('Country/Region', s.[Country/Region]),
    ('City', s.[City]), ('State/Province', s.[State/Province]), ('Postal Code', s.[Postal Code]),
    ('Division', s.[Division]), ('Region', s.[Region]), ('Product ID', s.[Product ID]),
    ('Product Name', s.[Product Name]), ('Sales', CAST(s.[Sales] AS VARCHAR(100))),
    ('Units', CAST(s.[Units] AS VARCHAR(100))), ('Gross Profit', CAST(s.[Gross Profit] AS VARCHAR(100))),
    ('Cost', CAST(s.[Cost] AS VARCHAR(100)))
) AS v (column_name, column_value);

INSERT INTO #column_values (table_name, column_name, column_value)
SELECT 'Candy_Products', v.column_name, v.column_value
FROM stg.Candy_Products AS p
CROSS APPLY (VALUES
    ('Division', CAST(p.[Division] AS VARCHAR(100))), ('Product Name', p.[Product Name]), ('Factory', p.[Factory]),
    ('Product ID', p.[Product ID]), ('Unit Price', CAST(p.[Unit Price] AS VARCHAR(100))),
    ('Unit Cost', CAST(p.[Unit Cost] AS VARCHAR(100)))
) AS v (column_name, column_value);

INSERT INTO #column_values (table_name, column_name, column_value)
SELECT 'Candy_Factories', v.column_name, v.column_value
FROM stg.Candy_Factories AS f
CROSS APPLY (VALUES
    ('Factory', CAST(f.[Factory] AS VARCHAR(100))), ('Latitude', CAST(f.[Latitude] AS VARCHAR(100))),
    ('Longitude', CAST(f.[Longitude] AS VARCHAR(100)))
) AS v (column_name, column_value);

INSERT INTO #column_values (table_name, column_name, column_value)
SELECT 'Candy_Targets', v.column_name, v.column_value
FROM stg.Candy_Targets AS t
CROSS APPLY (VALUES
    ('Division', CAST(t.[Division] AS VARCHAR(100))), ('Target', CAST(t.[Target] AS VARCHAR(100)))
) AS v (column_name, column_value);

/*
DATALENGTH đếm cả khoảng trắng cuối, còn LEN bỏ qua, nên phải dùng DATALENGTH để tìm khoảng trắng thừa.
Database so sánh chuỗi không phân biệt hoa thường. COLLATE ..._BIN2 so từng ký tự, nên lộ ra
các giá trị chỉ khác nhau cách viết hoa.
*/
WITH column_profile AS (
    SELECT
        table_name,
        column_name,
        SUM(CASE WHEN column_value IS NULL THEN 1 ELSE 0 END) AS null_values,
        SUM(CASE WHEN TRIM(column_value) = '' THEN 1 ELSE 0 END) AS blank_values,
        SUM(CASE WHEN UPPER(TRIM(column_value)) IN ('NULL', 'N/A', 'NA', 'NAN', 'NONE') THEN 1 ELSE 0 END) AS null_tokens,
        SUM(CASE WHEN DATALENGTH(column_value) <> DATALENGTH(TRIM(column_value)) THEN 1 ELSE 0 END) AS untrimmed_values,
        COUNT(DISTINCT column_value COLLATE Latin1_General_BIN2) - COUNT(DISTINCT column_value) AS case_variants
    FROM #column_values
    GROUP BY table_name, column_name
),
totals AS (
    SELECT
        COUNT(*) AS columns_checked, SUM(null_values) AS null_values, SUM(blank_values) AS blank_values,
        SUM(null_tokens) AS null_tokens, SUM(untrimmed_values) AS untrimmed_values, SUM(case_variants) AS case_variants
    FROM column_profile
)
INSERT INTO #dq (check_id, check_name, check_type, expected_value, actual_value, basis)
SELECT c.check_id, c.check_name, 'RULE', c.expected_value, CAST(c.actual_value AS VARCHAR(30)), 'profiling 1'
FROM totals AS t
CROSS APPLY (VALUES
    ('2.1', 'Columns covered by the checks below',                  '29', t.columns_checked),
    ('2.2', 'NULL values, all columns',                             '0',  t.null_values),
    ('2.3', 'Empty or space-only strings, all columns',             '0',  t.blank_values),
    ('2.4', 'Text placeholders for NULL (NULL, N/A, NaN...)',       '0',  t.null_tokens),
    ('2.5', 'Values with leading or trailing spaces',               '0',  t.untrimmed_values),
    ('2.6', 'Values that differ only by letter case',               '0',  t.case_variants)
) AS c (check_id, check_name, expected_value, actual_value);

/* Khóa duy nhất: số dòng trừ số giá trị phân biệt phải bằng 0. */
INSERT INTO #dq (check_id, check_name, check_type, expected_value, actual_value, basis)
SELECT '2.7', 'Row ID: surplus rows per key', 'RULE', '0', CAST(COUNT(*) - COUNT(DISTINCT [Row ID]) AS VARCHAR(30)), 'profiling 4' FROM stg.Candy_Sales
UNION ALL
SELECT '2.8', 'Row ID: range MIN-MAX has no gap', 'RULE', '1-10194', CONCAT(MIN([Row ID]), '-', MAX([Row ID])), 'profiling 4' FROM stg.Candy_Sales
UNION ALL
SELECT '2.9', 'Products.Product ID: surplus rows per key', 'RULE', '0', CAST(COUNT(*) - COUNT(DISTINCT [Product ID]) AS VARCHAR(30)), 'profiling 4' FROM stg.Candy_Products
UNION ALL
SELECT '2.10', 'Products.Product Name: surplus rows per name', 'RULE', '0', CAST(COUNT(*) - COUNT(DISTINCT [Product Name]) AS VARCHAR(30)), 'profiling 4' FROM stg.Candy_Products
UNION ALL
SELECT '2.11', 'Factories.Factory: surplus rows per key', 'RULE', '0', CAST(COUNT(*) - COUNT(DISTINCT [Factory]) AS VARCHAR(30)), 'profiling 4' FROM stg.Candy_Factories
UNION ALL
SELECT '2.12', 'Rows with an unknown Ship Mode, Country or Region', 'RULE', '0', CAST(COUNT(*) AS VARCHAR(30)), 'profiling 2'
FROM stg.Candy_Sales
WHERE [Ship Mode] NOT IN ('Standard Class', 'Second Class', 'First Class', 'Same Day')
   OR [Country/Region] NOT IN ('United States', 'Canada')
   OR [Region] NOT IN ('Pacific', 'Atlantic', 'Interior', 'Gulf');

/* ===========================================================================
   NHÓM 3. DÒNG TRÙNG
   Trùng toàn bộ (cả Row ID) là lỗi. Trùng nội dung khi bỏ Row ID chỉ là NGHI trùng: hai dòng của
   cùng một đơn có thể cùng sản phẩm và cùng số lượng. Quyết định D2 giữ 313 dòng này.
=========================================================================== */
WITH full_duplicates AS (
    SELECT COUNT(*) - 1 AS surplus_rows
    FROM stg.Candy_Sales
    GROUP BY
        [Row ID], [Order ID], [Order Date], [Ship Date], [Ship Mode], [Customer ID], [Country/Region], [City],
        [State/Province], [Postal Code], [Division], [Region], [Product ID], [Product Name], [Sales], [Units],
        [Gross Profit], [Cost]
    UNION ALL
    SELECT COUNT(*) - 1 FROM stg.Candy_Products
    GROUP BY [Division], [Product Name], [Factory], [Product ID], [Unit Price], [Unit Cost]
    UNION ALL
    SELECT COUNT(*) - 1 FROM stg.Candy_Factories GROUP BY [Factory], [Latitude], [Longitude]
    UNION ALL
    SELECT COUNT(*) - 1 FROM stg.Candy_Targets GROUP BY [Division], [Target]
)
INSERT INTO #dq (check_id, check_name, check_type, expected_value, actual_value, basis)
SELECT '3.1', 'Fully duplicated rows, all four tables', 'RULE', '0', CAST(SUM(surplus_rows) AS VARCHAR(30)), 'profiling 1'
FROM full_duplicates;

/*
Đánh số các dòng giống nhau ở 17 cột ngoài Row ID.
copy_no = 1 là dòng đầu tiên, copy_no > 1 là dòng dư. copies là số dòng của cả nhóm.
*/
DROP TABLE IF EXISTS #repeated_content;
SELECT
    [Row ID], [Order ID], [Order Date], [Division], [Product Name], [Units],
    ROW_NUMBER() OVER (
        PARTITION BY
            [Order ID], [Order Date], [Ship Date], [Ship Mode], [Customer ID], [Country/Region], [City],
            [State/Province], [Postal Code], [Division], [Region], [Product ID], [Product Name], [Sales], [Units],
            [Gross Profit], [Cost]
        ORDER BY [Row ID]
    ) AS copy_no,
    COUNT(*) OVER (
        PARTITION BY
            [Order ID], [Order Date], [Ship Date], [Ship Mode], [Customer ID], [Country/Region], [City],
            [State/Province], [Postal Code], [Division], [Region], [Product ID], [Product Name], [Sales], [Units],
            [Gross Profit], [Cost]
    ) AS copies
INTO #repeated_content
FROM stg.Candy_Sales;

WITH totals AS (
    SELECT
        SUM(CASE WHEN copies > 1 AND copy_no = 1 THEN 1 ELSE 0 END) AS repeated_groups,
        SUM(CASE WHEN copy_no > 1 THEN 1 ELSE 0 END) AS surplus_rows,
        SUM(CASE WHEN copy_no > 1 AND YEAR([Order Date]) = 2024 THEN 1 ELSE 0 END) AS surplus_rows_2024,
        SUM(CASE WHEN copy_no > 1 AND [Division] <> 'Chocolate' THEN 1 ELSE 0 END) AS surplus_not_chocolate,
        SUM(CASE WHEN copy_no > 1 AND [Row ID] IN (392, 1700) THEN 1 ELSE 0 END) AS likely_true_repeats
    FROM #repeated_content
)
INSERT INTO #dq (check_id, check_name, check_type, expected_value, actual_value, basis)
SELECT c.check_id, c.check_name, c.check_type, c.expected_value, CAST(c.actual_value AS VARCHAR(30)), c.basis
FROM totals AS t
CROSS APPLY (VALUES
    ('3.2', 'Groups with repeated content, Row ID excluded',       'WARNING',   '307', t.repeated_groups,       'D2, L2'),
    ('3.3', 'Surplus rows with repeated content',                  'WARNING',   '313', t.surplus_rows,          'D2, L2'),
    ('3.4', 'Surplus rows with repeated content, 2024',            'REFERENCE', '103', t.surplus_rows_2024,     'profiling 5'),
    ('3.5', 'Surplus rows outside Chocolate',                      'REFERENCE', '0',   t.surplus_not_chocolate, 'profiling 5'),
    ('3.6', 'Surplus rows that may be true repeats (392, 1700)',   'WARNING',   '2',   t.likely_true_repeats,   'L2')
) AS c (check_id, check_name, check_type, expected_value, actual_value, basis);

/* ===========================================================================
   NHÓM 4. TOÀN VẸN THAM CHIẾU
   Mục đích: mọi mã ở bảng con có trong bảng cha, và phép nối không làm nhân dòng.
   NOT EXISTS an toàn hơn NOT IN, vì NOT IN trả về rỗng nếu danh sách có NULL.
=========================================================================== */
INSERT INTO #dq (check_id, check_name, check_type, expected_value, actual_value, basis)
SELECT '4.1', 'Sales rows without a product', 'RULE', '0', CAST(COUNT(*) AS VARCHAR(30)), 'profiling 4'
FROM stg.Candy_Sales AS s
WHERE NOT EXISTS (SELECT 1 FROM stg.Candy_Products AS p WHERE p.[Product ID] = s.[Product ID])
UNION ALL
SELECT '4.2', 'Products without a factory', 'RULE', '0', CAST(COUNT(*) AS VARCHAR(30)), 'profiling 4'
FROM stg.Candy_Products AS p
WHERE NOT EXISTS (SELECT 1 FROM stg.Candy_Factories AS f WHERE f.[Factory] = p.[Factory])
UNION ALL
SELECT '4.3', 'Products without a division target', 'RULE', '0', CAST(COUNT(*) AS VARCHAR(30)), 'profiling 4'
FROM stg.Candy_Products AS p
WHERE NOT EXISTS (SELECT 1 FROM stg.Candy_Targets AS t WHERE t.[Division] = p.[Division])
UNION ALL
SELECT '4.4', 'Sales rows whose Division has no target', 'RULE', '0', CAST(COUNT(*) AS VARCHAR(30)), 'profiling 4'
FROM stg.Candy_Sales AS s
WHERE NOT EXISTS (SELECT 1 FROM stg.Candy_Targets AS t WHERE t.[Division] = s.[Division])
UNION ALL
SELECT '4.5', 'Factories without any product', 'REFERENCE', '0', CAST(COUNT(*) AS VARCHAR(30)), 'profiling 4'
FROM stg.Candy_Factories AS f
WHERE NOT EXISTS (SELECT 1 FROM stg.Candy_Products AS p WHERE p.[Factory] = f.[Factory])
UNION ALL
SELECT '4.6', 'Products without sales, all years', 'REFERENCE', '0', CAST(COUNT(*) AS VARCHAR(30)), 'profiling 7'
FROM stg.Candy_Products AS p
WHERE NOT EXISTS (SELECT 1 FROM stg.Candy_Sales AS s WHERE s.[Product ID] = p.[Product ID])
UNION ALL
SELECT '4.7', 'Products without sales in 2024 (Fun Dip)', 'ACCEPTED', '1', CAST(COUNT(*) AS VARCHAR(30)), 'B14'
FROM stg.Candy_Products AS p
WHERE NOT EXISTS (
    SELECT 1 FROM stg.Candy_Sales AS s
    WHERE s.[Product ID] = p.[Product ID] AND s.[Order Date] >= '2024-01-01' AND s.[Order Date] < '2025-01-01'
)
UNION ALL
/* Nối theo khóa cha duy nhất thì số dòng và tổng Sales phải giữ nguyên. */
SELECT '4.8', 'Rows after joining Sales, Products, Factories, Targets', 'RULE', '10194', CAST(COUNT(*) AS VARCHAR(30)), 'profiling 4'
FROM stg.Candy_Sales AS s
INNER JOIN stg.Candy_Products AS p ON p.[Product ID] = s.[Product ID]
INNER JOIN stg.Candy_Factories AS f ON f.[Factory] = p.[Factory]
INNER JOIN stg.Candy_Targets AS t ON t.[Division] = p.[Division];

/* ===========================================================================
   NHÓM 5. DIVISION VÀ PRODUCT NAME GIỮA SALES VÀ PRODUCTS
   Quyết định D4: Division chuẩn lấy từ Products, Division gốc của Sales giữ lại để đối soát.
=========================================================================== */
WITH compared AS (
    SELECT
        s.[Product ID],
        s.[Order Date],
        s.[Sales],
        CASE WHEN s.[Division] COLLATE Latin1_General_BIN2 <> p.[Division] THEN 1 ELSE 0 END AS division_differs,
        CASE WHEN s.[Product Name] COLLATE Latin1_General_BIN2 <> p.[Product Name] THEN 1 ELSE 0 END AS name_differs
    FROM stg.Candy_Sales AS s
    INNER JOIN stg.Candy_Products AS p ON p.[Product ID] = s.[Product ID]
),
totals AS (
    SELECT
        SUM(name_differs) AS name_rows,
        SUM(division_differs) AS division_rows,
        COUNT(DISTINCT CASE WHEN division_differs = 1 THEN [Product ID] END) AS division_products,
        SUM(CASE WHEN division_differs = 1 AND YEAR([Order Date]) = 2024 THEN 1 ELSE 0 END) AS division_rows_2024,
        SUM(CASE WHEN division_differs = 1 AND YEAR([Order Date]) = 2024 THEN [Sales] ELSE 0 END) AS division_sales_2024
    FROM compared
)
INSERT INTO #dq (check_id, check_name, check_type, expected_value, actual_value, basis)
SELECT c.check_id, c.check_name, c.check_type, c.expected_value, c.actual_value, c.basis
FROM totals AS t
CROSS APPLY (VALUES
    ('5.1', 'Rows whose Product Name differs from Products',  'RULE',      '0',     CAST(t.name_rows AS VARCHAR(30)),           'profiling 4'),
    ('5.2', 'Rows whose Division differs from Products',      'WARNING',   '6',     CAST(t.division_rows AS VARCHAR(30)),       'D4'),
    ('5.3', 'Products affected by the Division difference',   'REFERENCE', '1',     CAST(t.division_products AS VARCHAR(30)),   'profiling 5'),
    ('5.4', 'Affected rows in 2024',                          'REFERENCE', '2',     CAST(t.division_rows_2024 AS VARCHAR(30)),  'D4'),
    ('5.5', 'Affected Sales in 2024',                         'REFERENCE', '26.25', CAST(t.division_sales_2024 AS VARCHAR(30)), 'D4')
) AS c (check_id, check_name, check_type, expected_value, actual_value, basis);

/* ===========================================================================
   NHÓM 6. SỐ TIỀN VÀ SỐ LƯỢNG
   Mục đích: giá trị dương và tính lại được từ giá, chi phí trong danh mục.
   Các cột là DECIMAL nên so sánh bằng nhau là chính xác, không cần sai số cho phép.
   So sánh với NULL không trả về đúng hay sai, nên các phép này dựa vào kết quả nhóm 2 là không có NULL.
=========================================================================== */
WITH totals AS (
    SELECT
        SUM(CASE WHEN s.[Sales] <= 0 OR s.[Cost] <= 0 OR s.[Gross Profit] <= 0 THEN 1 ELSE 0 END) AS non_positive_amounts,
        SUM(CASE WHEN s.[Units] < 1 THEN 1 ELSE 0 END) AS invalid_units,
        SUM(CASE WHEN s.[Gross Profit] <> s.[Sales] - s.[Cost] THEN 1 ELSE 0 END) AS gross_profit_differs,
        SUM(CASE WHEN s.[Sales] <> s.[Units] * p.[Unit Price] THEN 1 ELSE 0 END) AS sales_differs,
        SUM(CASE WHEN s.[Cost] <> s.[Units] * p.[Unit Cost] THEN 1 ELSE 0 END) AS cost_differs,
        CONCAT(MIN(s.[Units]), '-', MAX(s.[Units])) AS units_range
    FROM stg.Candy_Sales AS s
    INNER JOIN stg.Candy_Products AS p ON p.[Product ID] = s.[Product ID]
)
INSERT INTO #dq (check_id, check_name, check_type, expected_value, actual_value, basis)
SELECT c.check_id, c.check_name, c.check_type, c.expected_value, c.actual_value, 'profiling 5'
FROM totals AS t
CROSS APPLY (VALUES
    ('6.1', 'Rows with Sales, Cost or Gross Profit <= 0',  'RULE',      '0',    CAST(t.non_positive_amounts AS VARCHAR(30))),
    ('6.2', 'Rows with Units < 1',                         'RULE',      '0',    CAST(t.invalid_units AS VARCHAR(30))),
    ('6.3', 'Rows where Gross Profit <> Sales - Cost',     'RULE',      '0',    CAST(t.gross_profit_differs AS VARCHAR(30))),
    ('6.4', 'Rows where Sales <> Units x Unit Price',      'RULE',      '0',    CAST(t.sales_differs AS VARCHAR(30))),
    ('6.5', 'Rows where Cost <> Units x Unit Cost',        'RULE',      '0',    CAST(t.cost_differs AS VARCHAR(30))),
    ('6.6', 'Range of Units',                              'REFERENCE', '1-14', t.units_range)
) AS c (check_id, check_name, check_type, expected_value, actual_value);

INSERT INTO #dq (check_id, check_name, check_type, expected_value, actual_value, basis)
SELECT '6.7', 'Products where Unit Cost <= 0 or Unit Price <= Unit Cost', 'RULE', '0', CAST(COUNT(*) AS VARCHAR(30)), 'profiling 5'
FROM stg.Candy_Products
WHERE [Unit Cost] <= 0 OR [Unit Price] <= [Unit Cost];

/* ===========================================================================
   NHÓM 7. NGÀY VÀ MÃ BƯU CHÍNH
   Order Date là trục thời gian. Ship Date giữ lại nhưng không dùng (D1).
   Postal Code phải giữ số 0 đầu: mã Hoa Kỳ có đúng 5 chữ số, mã Canada có dạng chữ-số-chữ.
=========================================================================== */
WITH totals AS (
    SELECT
        MIN([Order Date]) AS first_order, MAX([Order Date]) AS last_order,
        COUNT(DISTINCT CONVERT(CHAR(7), [Order Date], 23)) AS order_months,
        SUM(CASE WHEN [Ship Date] < [Order Date] THEN 1 ELSE 0 END) AS shipped_before_order,
        CONCAT(MIN(DATEDIFF(DAY, [Order Date], [Ship Date])), '-', MAX(DATEDIFF(DAY, [Order Date], [Ship Date]))) AS ship_gap_days,
        SUM(CASE WHEN DATEDIFF(DAY, [Order Date], [Ship Date]) >= 2000 THEN 1 ELSE 0 END) AS shipped_2000_days_later,
        SUM(CASE WHEN [Ship Mode] = 'Same Day' AND [Ship Date] <> [Order Date] THEN 1 ELSE 0 END) AS same_day_not_same_day,
        SUM(CASE WHEN [Country/Region] = 'United States'
                  AND [Postal Code] NOT LIKE '[0-9][0-9][0-9][0-9][0-9]' THEN 1 ELSE 0 END) AS invalid_us_codes,
        SUM(CASE WHEN [Country/Region] = 'United States' AND [Postal Code] LIKE '0%' THEN 1 ELSE 0 END) AS us_leading_zero,
        SUM(CASE WHEN [Country/Region] = 'Canada'
                  AND [Postal Code] NOT LIKE '[A-Z][0-9][A-Z]' THEN 1 ELSE 0 END) AS invalid_canada_codes,
        SUM(CASE WHEN [Country/Region] = 'Canada' AND LEN([Postal Code]) = 3 THEN 1 ELSE 0 END) AS canada_short_codes
    FROM stg.Candy_Sales
)
INSERT INTO #dq (check_id, check_name, check_type, expected_value, actual_value, basis)
SELECT c.check_id, c.check_name, c.check_type, c.expected_value, c.actual_value, c.basis
FROM totals AS t
CROSS APPLY (VALUES
    ('7.1',  'First Order Date',                                'REFERENCE', '2021-01-03', CONVERT(VARCHAR(30), t.first_order, 23),         'profiling 2'),
    ('7.2',  'Last Order Date',                                 'REFERENCE', '2024-12-30', CONVERT(VARCHAR(30), t.last_order, 23),          'profiling 2'),
    ('7.3',  'Months with orders',                              'REFERENCE', '48',         CAST(t.order_months AS VARCHAR(30)),             'profiling 7'),
    ('7.4',  'Rows shipped before the order',                   'RULE',      '0',          CAST(t.shipped_before_order AS VARCHAR(30)),     'profiling 5'),
    ('7.5',  'Rows shipped 2,000 days or more after the order', 'ACCEPTED',  '10194',      CAST(t.shipped_2000_days_later AS VARCHAR(30)),  'D1, L1'),
    ('7.6',  'Range of days from Order Date to Ship Date',      'ACCEPTED',  '2000-2011',  t.ship_gap_days,                                 'D1, L1'),
    ('7.7',  'Same Day rows not shipped on the order date',     'ACCEPTED',  '547',        CAST(t.same_day_not_same_day AS VARCHAR(30)),    'D1, L1'),
    ('7.8',  'US codes that are not exactly 5 digits',          'RULE',      '0',          CAST(t.invalid_us_codes AS VARCHAR(30)),         'profiling 2'),
    ('7.9',  'US codes that keep a leading zero',               'REFERENCE', '449',        CAST(t.us_leading_zero AS VARCHAR(30)),          'profiling 5'),
    ('7.10', 'Canadian codes not in letter-digit-letter form',  'RULE',      '0',          CAST(t.invalid_canada_codes AS VARCHAR(30)),     'profiling 2'),
    ('7.11', 'Canadian codes with only 3 characters',           'ACCEPTED',  '200',        CAST(t.canada_short_codes AS VARCHAR(30)),       'profiling 5')
) AS c (check_id, check_name, check_type, expected_value, actual_value, basis);

/* ===========================================================================
   NHÓM 8. ORDER ID VÀ KHÓA ĐƠN HÀNG SUY LUẬN
   Order ID có dạng <US|CA>-<năm>-<Customer ID>-<Product ID>, nên mỗi mã chỉ gắn với một sản phẩm.
   Khóa suy luận (D3) = Order ID bỏ phần -<Product ID> ở cuối.
   Đối soát bằng khóa kết hợp Country + Customer ID + Order Date, không phụ thuộc vào việc cắt chuỗi.
   Khóa ở đây chỉ nằm trong bảng tạm để kiểm tra, chưa phải cột chính thức của mô hình.
=========================================================================== */
DROP TABLE IF EXISTS #order_keys;
SELECT
    [Row ID], [Order ID], [Order Date], [Ship Date], [Ship Mode], [Customer ID], [Country/Region], [State/Province],
    [Region], [City], [Postal Code], [Product ID], [Units], [Sales],
    CASE
        WHEN [Order ID] LIKE '%-' + [Product ID]
        THEN LEFT([Order ID], LEN([Order ID]) - LEN([Product ID]) - 1)
    END AS inferred_order_key
INTO #order_keys
FROM stg.Candy_Sales;

INSERT INTO #dq (check_id, check_name, check_type, expected_value, actual_value, basis)
SELECT '8.1', 'Order IDs that do not match the four-part pattern', 'RULE', '0', CAST(COUNT(*) AS VARCHAR(30)), 'profiling 6.1'
FROM stg.Candy_Sales
WHERE [Order ID] <> CONCAT(
    CASE [Country/Region] WHEN 'United States' THEN 'US' WHEN 'Canada' THEN 'CA' END,
    '-', YEAR([Order Date]), '-', [Customer ID], '-', [Product ID]
)
UNION ALL
SELECT '8.2', 'Distinct Order ID values (not a unique key)', 'ACCEPTED', '8549', CAST(COUNT(DISTINCT [Order ID]) AS VARCHAR(30)), 'D3, L3' FROM #order_keys
UNION ALL
SELECT '8.3', 'Order IDs used on more than one row', 'ACCEPTED', '1373', CAST(COUNT(*) AS VARCHAR(30)), 'D3, L3'
FROM (SELECT [Order ID] FROM #order_keys GROUP BY [Order ID] HAVING COUNT(*) > 1) AS repeated_ids
UNION ALL
SELECT '8.4', 'Rows without an inferred order key', 'RULE', '0', CAST(COUNT(*) - COUNT(inferred_order_key) AS VARCHAR(30)), 'D3' FROM #order_keys
UNION ALL
SELECT '8.5', 'Distinct inferred order keys', 'REFERENCE', '5111', CAST(COUNT(DISTINCT inferred_order_key) AS VARCHAR(30)), 'profiling 6.5' FROM #order_keys
UNION ALL
SELECT '8.6', 'Distinct Country + Customer ID + Order Date', 'REFERENCE', '5111', CAST(COUNT(*) AS VARCHAR(30)), 'profiling 6.5'
FROM (SELECT DISTINCT [Country/Region], [Customer ID], [Order Date] FROM #order_keys) AS composite_keys
UNION ALL
/* Hai khóa và cặp khóa cùng có 5.111 giá trị: mỗi khóa này ứng với đúng một khóa kia. */
SELECT '8.7', 'Distinct pairs of the two keys (same = one-to-one)', 'REFERENCE', '5111', CAST(COUNT(*) AS VARCHAR(30)), 'profiling 6.5'
FROM (SELECT DISTINCT inferred_order_key, [Country/Region], [Customer ID], [Order Date] FROM #order_keys) AS key_pairs;

/* Trong một đơn, các thuộc tính cấp đơn hàng phải giống nhau trên mọi dòng. */
WITH order_profile AS (
    SELECT
        inferred_order_key,
        CASE WHEN COUNT(DISTINCT [Order Date]) > 1 OR COUNT(DISTINCT [Ship Date]) > 1 OR COUNT(DISTINCT [Ship Mode]) > 1
                  OR COUNT(DISTINCT [Customer ID]) > 1 OR COUNT(DISTINCT [Country/Region]) > 1
                  OR COUNT(DISTINCT [State/Province]) > 1 OR COUNT(DISTINCT [Region]) > 1
             THEN 1 ELSE 0 END AS is_inconsistent,
        CASE WHEN COUNT(DISTINCT [City]) > 1 OR COUNT(DISTINCT [Postal Code]) > 1 THEN 1 ELSE 0 END AS has_many_cities
    FROM #order_keys
    GROUP BY inferred_order_key
)
INSERT INTO #dq (check_id, check_name, check_type, expected_value, actual_value, basis)
SELECT c.check_id, c.check_name, c.check_type, c.expected_value, CAST(c.actual_value AS VARCHAR(30)), c.basis
FROM (SELECT SUM(is_inconsistent) AS inconsistent_orders, SUM(has_many_cities) AS many_city_orders FROM order_profile) AS t
CROSS APPLY (VALUES
    ('8.8', 'Orders with mixed date, shipping, customer or state', 'RULE',     '0', t.inconsistent_orders, 'profiling 6.3'),
    ('8.9', 'Orders with more than one city (Calgary, Edmonton)',  'ACCEPTED', '2', t.many_city_orders,    'profiling 6.6')
) AS c (check_id, check_name, check_type, expected_value, actual_value, basis);

INSERT INTO #dq (check_id, check_name, check_type, expected_value, actual_value, basis)
SELECT '8.10', 'Customer IDs linked to more than one order', 'ACCEPTED', '34', CAST(COUNT(*) AS VARCHAR(30)), 'D8, L4'
FROM (
    SELECT [Customer ID] FROM #order_keys GROUP BY [Customer ID] HAVING COUNT(DISTINCT inferred_order_key) > 1
) AS repeated_customers;

/* ===========================================================================
   NHÓM 9. CHỈ TIÊU
   Mục đích: mỗi Division có đúng một chỉ tiêu, và tập Division khớp với danh mục sản phẩm.
   Nguồn không có cột năm. Năm 2024 lấy từ từ điển gốc của Maven (A1).
=========================================================================== */
INSERT INTO #dq (check_id, check_name, check_type, expected_value, actual_value, basis)
SELECT '9.1', 'Targets.Division: surplus rows per key', 'RULE', '0', CAST(COUNT(*) - COUNT(DISTINCT [Division]) AS VARCHAR(30)), 'profiling 4' FROM stg.Candy_Targets
UNION ALL
SELECT '9.2', 'Targets <= 0', 'RULE', '0', CAST(COUNT(*) AS VARCHAR(30)), 'profiling 8' FROM stg.Candy_Targets WHERE [Target] <= 0
UNION ALL
SELECT '9.3', 'Divisions found in only one of Targets and Products', 'RULE', '0', CAST(COUNT(*) AS VARCHAR(30)), 'profiling 4'
FROM (SELECT DISTINCT [Division] FROM stg.Candy_Products) AS p
FULL OUTER JOIN stg.Candy_Targets AS t ON t.[Division] = p.[Division]
WHERE p.[Division] IS NULL OR t.[Division] IS NULL
UNION ALL
SELECT '9.4', 'Total target', 'REFERENCE', '45000.00', CAST(SUM([Target]) AS VARCHAR(30)), 'profiling 8' FROM stg.Candy_Targets
UNION ALL
SELECT '9.5', 'Target: Chocolate', 'REFERENCE', '27000.00', CAST(SUM([Target]) AS VARCHAR(30)), 'profiling 8' FROM stg.Candy_Targets WHERE [Division] = 'Chocolate'
UNION ALL
SELECT '9.6', 'Target: Sugar', 'REFERENCE', '15000.00', CAST(SUM([Target]) AS VARCHAR(30)), 'profiling 8' FROM stg.Candy_Targets WHERE [Division] = 'Sugar'
UNION ALL
SELECT '9.7', 'Target: Other', 'REFERENCE', '3000.00', CAST(SUM([Target]) AS VARCHAR(30)), 'profiling 8' FROM stg.Candy_Targets WHERE [Division] = 'Other'
UNION ALL
SELECT '9.8', 'Year or period columns in Targets', 'ACCEPTED', '0', CAST(COUNT(*) AS VARCHAR(30)), 'A1, L6'
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_SCHEMA = 'stg' AND TABLE_NAME = 'Candy_Targets' AND COLUMN_NAME NOT IN ('Division', 'Target');

/* ===========================================================================
   NHÓM 10. ĐỐI CHIẾU SỐ TỔNG VỚI DAY 1
   Day 1 tính từ CSV bằng Python, script này tính từ SQL Server. Hai cách độc lập phải ra cùng số.
   GROUPING SETS cho cả bốn năm và dòng tổng trong một truy vấn.
=========================================================================== */
WITH yearly AS (
    SELECT
        COALESCE(CAST(YEAR([Order Date]) AS VARCHAR(4)), 'All') AS period,
        COUNT(*) AS sales_lines,
        SUM([Sales]) AS total_sales,
        SUM([Units]) AS total_units,
        SUM([Gross Profit]) AS total_gross_profit
    FROM stg.Candy_Sales
    GROUP BY GROUPING SETS ((YEAR([Order Date])), ())
),
yearly_orders AS (
    SELECT
        COALESCE(CAST(YEAR([Order Date]) AS VARCHAR(4)), 'All') AS period,
        COUNT(DISTINCT inferred_order_key) AS orders
    FROM #order_keys
    GROUP BY GROUPING SETS ((YEAR([Order Date])), ())
),
expected AS (
    SELECT * FROM (VALUES
        (1, 'All',  '10194', '141783.63', '38654', '93442.80', '5111'),
        (2, '2021', '2051',  '28953.55',  '7813',  '18942.37', '995'),
        (3, '2022', '2130',  '29002.65',  '8086',  '19209.06', '1053'),
        (4, '2023', '2634',  '36859.32',  '10018', '24340.58', '1340'),
        (5, '2024', '3379',  '46968.11',  '12737', '30950.79', '1723')
    ) AS v (n, period, sales_lines, total_sales, total_units, total_gross_profit, orders)
)
INSERT INTO #dq (check_id, check_name, check_type, expected_value, actual_value, basis)
SELECT CONCAT('10.', (e.n - 1) * 5 + c.m), CONCAT(c.metric, ', ', e.period), 'REFERENCE', c.expected_value, c.actual_value, 'kpi_definitions 6'
FROM expected AS e
LEFT JOIN yearly AS y ON y.period = e.period
LEFT JOIN yearly_orders AS o ON o.period = e.period
CROSS APPLY (VALUES
    (1, 'Sales lines',        e.sales_lines,        CAST(y.sales_lines AS VARCHAR(30))),
    (2, 'Sales',              e.total_sales,        CAST(y.total_sales AS VARCHAR(30))),
    (3, 'Units',              e.total_units,        CAST(y.total_units AS VARCHAR(30))),
    (4, 'Gross Profit',       e.total_gross_profit, CAST(y.total_gross_profit AS VARCHAR(30))),
    (5, 'Estimated Orders',   e.orders,             CAST(o.orders AS VARCHAR(30)))
) AS c (m, metric, expected_value, actual_value)
ORDER BY e.n, c.m;

/* Doanh số và số dòng 2024 theo Division chuẩn (Products), cùng tổng Cost và AOV toàn kỳ. */
WITH division_2024 AS (
    SELECT p.[Division], COUNT(*) AS sales_lines, SUM(s.[Sales]) AS total_sales
    FROM stg.Candy_Sales AS s
    INNER JOIN stg.Candy_Products AS p ON p.[Product ID] = s.[Product ID]
    WHERE s.[Order Date] >= '2024-01-01' AND s.[Order Date] < '2025-01-01'
    GROUP BY p.[Division]
)
INSERT INTO #dq (check_id, check_name, check_type, expected_value, actual_value, basis)
SELECT c.check_id, c.check_name, 'REFERENCE', c.expected_value, c.actual_value, 'kpi_definitions 6'
FROM (VALUES
    ('10.26', 'Sales 2024, Chocolate (Products division)', '43379.96', (SELECT CAST(total_sales AS VARCHAR(30)) FROM division_2024 WHERE [Division] = 'Chocolate')),
    ('10.27', 'Sales 2024, Sugar (Products division)',     '117.40',   (SELECT CAST(total_sales AS VARCHAR(30)) FROM division_2024 WHERE [Division] = 'Sugar')),
    ('10.28', 'Sales 2024, Other (Products division)',     '3470.75',  (SELECT CAST(total_sales AS VARCHAR(30)) FROM division_2024 WHERE [Division] = 'Other')),
    ('10.29', 'Sales lines 2024, Sugar (Products division)', '13',     (SELECT CAST(sales_lines AS VARCHAR(30)) FROM division_2024 WHERE [Division] = 'Sugar')),
    ('10.30', 'Cost, All',                                 '48340.83', (SELECT CAST(SUM([Cost]) AS VARCHAR(30)) FROM stg.Candy_Sales)),
    ('10.31', 'Estimated AOV, All',                        '27.74',    (SELECT CAST(CAST(SUM([Sales]) / COUNT(DISTINCT inferred_order_key) AS DECIMAL(10, 2)) AS VARCHAR(30)) FROM #order_keys))
) AS c (check_id, check_name, expected_value, actual_value);

/* ===========================================================================
   KẾT QUẢ 1. Số phép kiểm tra theo kết luận.
   KẾT QUẢ 2. Toàn bộ phép kiểm tra.
=========================================================================== */
SELECT status, COUNT(*) AS checks FROM #dq GROUP BY status ORDER BY status;

SELECT check_id, check_name, check_type, expected_value, actual_value, status, basis FROM #dq ORDER BY seq;

/* ===========================================================================
   CHI TIẾT. Các bản ghi đứng sau những cảnh báo và hạn chế ở trên.
=========================================================================== */

/* Chi tiết A (3.2-3.3). Dòng nghi trùng tập trung ở sản phẩm nào. */
SELECT
    [Product Name],
    COUNT(*) AS sales_lines,
    SUM(CASE WHEN copy_no > 1 THEN 1 ELSE 0 END) AS surplus_rows,
    CAST(100.0 * SUM(CASE WHEN copy_no > 1 THEN 1 ELSE 0 END) / COUNT(*) AS DECIMAL(5, 2)) AS surplus_pct
FROM #repeated_content
GROUP BY [Product Name]
HAVING SUM(CASE WHEN copy_no > 1 THEN 1 ELSE 0 END) > 0
ORDER BY surplus_rows DESC;

/* Chi tiết B (3.6). Hai nhóm có thể lặp thật. */
SELECT [Row ID], [Order ID], [Order Date], [Product Name], [Units], copy_no, copies
FROM #repeated_content
WHERE [Row ID] IN (391, 392, 1699, 1700)
ORDER BY [Row ID];

/* Chi tiết C (5.2). Sáu dòng có Division khác danh mục. */
SELECT
    s.[Row ID], s.[Order Date], s.[Product ID], s.[Product Name],
    s.[Division] AS sales_division, p.[Division] AS products_division, s.[Sales]
FROM stg.Candy_Sales AS s
INNER JOIN stg.Candy_Products AS p ON p.[Product ID] = s.[Product ID]
WHERE s.[Division] <> p.[Division]
ORDER BY s.[Row ID];

/* Chi tiết D (7.5-7.7). Khoảng cách ngày gửi theo phương thức giao. */
SELECT
    [Ship Mode],
    COUNT(*) AS sales_lines,
    MIN(DATEDIFF(DAY, [Order Date], [Ship Date])) AS min_gap_days,
    MAX(DATEDIFF(DAY, [Order Date], [Ship Date])) AS max_gap_days
FROM stg.Candy_Sales
GROUP BY [Ship Mode]
ORDER BY min_gap_days, max_gap_days;

/* Chi tiết E (8.9). Hai đơn có cả Calgary và Edmonton. */
SELECT inferred_order_key, [Row ID], [City], [Postal Code], [Product ID], [Units]
FROM #order_keys
WHERE inferred_order_key IN (
    SELECT inferred_order_key FROM #order_keys GROUP BY inferred_order_key HAVING COUNT(DISTINCT [City]) > 1
)
ORDER BY inferred_order_key, [Row ID];

/*
Chi tiết F (nhóm 9). Vì sao không được nối chỉ tiêu vào từng dòng bán hàng rồi cộng.
Chỉ tiêu có một dòng cho mỗi Division, còn Sales có nhiều dòng cho mỗi Division.
*/
SELECT
    (SELECT SUM([Target]) FROM stg.Candy_Targets) AS correct_target,
    SUM(t.[Target]) AS target_after_row_level_join
FROM stg.Candy_Sales AS s
INNER JOIN stg.Candy_Targets AS t ON t.[Division] = s.[Division]
WHERE s.[Order Date] >= '2024-01-01' AND s.[Order Date] < '2025-01-01';

/* Dừng với mã lỗi nếu có vấn đề chưa rõ, để không vô tình chạy tiếp sang bước làm sạch. */
IF EXISTS (SELECT 1 FROM #dq WHERE status IN ('ERROR', 'INVESTIGATE'))
    THROW 50011, 'Data quality checks found ERROR or INVESTIGATE results. Review them before Day 2.3.', 1;

PRINT 'Data quality assessment completed. No ERROR or INVESTIGATE results.';
