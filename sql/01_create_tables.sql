/*
01_create_tables.sql
Day 2.1 - Tạo database, schema staging và nạp bốn tệp CSV nguồn.

Script này CHỈ nạp dữ liệu đúng như nguồn, không làm sạch và không sửa giá trị.
Chạy lại bao nhiêu lần cũng cho cùng kết quả, không nhân đôi dữ liệu.

YÊU CẦU
- SQL Server 2017 trở lên (FORMAT = 'CSV' có từ phiên bản này).
- Tài khoản có quyền tạo database và quyền ADMINISTER BULK OPERATIONS.
- SQL Server chạy trên cùng máy với thư mục data\raw, vì BULK INSERT đọc tệp từ phía server.

CÁCH CHẠY 1 - PowerShell, đứng tại thư mục gốc của repository
    $env:DataPath = (Resolve-Path data\raw).Path
    sqlcmd -S "<server>\<instance>" -E -b -i sql\01_create_tables.sql
    DataPath: sqlcmd đọc biến môi trường này để biết thư mục chứa CSV, kể cả khi đường dẫn có khoảng trắng.
    -E: đăng nhập bằng tài khoản Windows, không cần mật khẩu.
    -b: trả về mã lỗi khi script thất bại.

CÁCH CHẠY 2 - SSMS
    1. Bật menu Query > SQLCMD Mode.
    2. Bỏ hai dấu gạch ở đầu dòng :setvar bên dưới và điền đường dẫn tới data\raw trên máy.
    3. Nhấn Execute. Hoàn tác dòng :setvar trước khi commit để không đưa đường dẫn cá nhân lên Git.
*/
--:setvar DataPath "C:\path\to\repository\data\raw"

:on error exit
GO

/* Bước 1. Tạo database nếu chưa có. Không bao giờ xóa database. */
IF DB_ID(N'FMCG_Sales') IS NULL
    CREATE DATABASE FMCG_Sales;
GO

USE FMCG_Sales;
GO

/*
Bước 2-4 nằm trong một transaction: hoặc cả bốn bảng được nạp đủ, hoặc giữ nguyên trạng thái cũ.
XACT_ABORT ON: gặp lỗi bất kỳ thì dừng và rollback toàn bộ.
*/
SET NOCOUNT ON;
SET XACT_ABORT ON;

IF DB_NAME() <> N'FMCG_Sales'
    THROW 50000, 'Wrong database context. Expected FMCG_Sales.', 1;

BEGIN TRANSACTION;

/* Bước 2. Tạo schema staging và dựng lại đúng bốn bảng của dự án. */
IF SCHEMA_ID(N'stg') IS NULL
    EXEC (N'CREATE SCHEMA stg');

DROP TABLE IF EXISTS stg.Candy_Sales;
DROP TABLE IF EXISTS stg.Candy_Products;
DROP TABLE IF EXISTS stg.Candy_Factories;
DROP TABLE IF EXISTS stg.Candy_Targets;

/*
Tên cột và thứ tự cột giống hệt CSV, vì BULK INSERT ghép cột theo vị trí.
Các cột cho phép NULL và chưa có khóa chính, để bước kiểm tra chất lượng (02) tự phát hiện
giá trị thiếu hoặc khóa trùng thay vì bị chặn ngay lúc nạp.
*/
CREATE TABLE stg.Candy_Sales (
    [Row ID]         INT            NULL,
    [Order ID]       VARCHAR(40)    NULL,
    [Order Date]     DATE           NULL,
    [Ship Date]      DATE           NULL,
    [Ship Mode]      VARCHAR(20)    NULL,
    [Customer ID]    VARCHAR(10)    NULL,  -- mã định danh, không dùng để tính toán
    [Country/Region] VARCHAR(50)    NULL,
    [City]           VARCHAR(50)    NULL,
    [State/Province] VARCHAR(50)    NULL,
    [Postal Code]    VARCHAR(10)    NULL,  -- văn bản để giữ số 0 đầu và mã Canada
    [Division]       VARCHAR(20)    NULL,
    [Region]         VARCHAR(20)    NULL,
    [Product ID]     VARCHAR(20)    NULL,
    [Product Name]   VARCHAR(100)   NULL,
    [Sales]          DECIMAL(10, 2) NULL,  -- DECIMAL lưu chính xác, FLOAT chỉ lưu gần đúng
    [Units]          INT            NULL,
    [Gross Profit]   DECIMAL(10, 2) NULL,
    [Cost]           DECIMAL(10, 2) NULL
);

CREATE TABLE stg.Candy_Products (
    [Division]     VARCHAR(20)    NULL,
    [Product Name] VARCHAR(100)   NULL,
    [Factory]      VARCHAR(50)    NULL,
    [Product ID]   VARCHAR(20)    NULL,
    [Unit Price]   DECIMAL(10, 2) NULL,
    [Unit Cost]    DECIMAL(10, 2) NULL
);

CREATE TABLE stg.Candy_Factories (
    [Factory]   VARCHAR(50)   NULL,
    [Latitude]  DECIMAL(9, 6) NULL,
    [Longitude] DECIMAL(9, 6) NULL
);

CREATE TABLE stg.Candy_Targets (
    [Division] VARCHAR(20)    NULL,
    [Target]   DECIMAL(12, 2) NULL
);

/*
Bước 3. Nạp dữ liệu.
FORMAT = 'CSV'         đọc theo chuẩn CSV, hiểu cả ô nằm trong dấu nháy kép
FIRSTROW = 2           bỏ dòng tiêu đề
ROWTERMINATOR 0x0d0a   tệp nguồn xuống dòng kiểu Windows (CRLF)
CODEPAGE 65001         tệp nguồn mã hóa UTF-8
MAXERRORS = 0          một dòng lỗi cũng dừng, không âm thầm bỏ qua (mặc định bỏ qua tối đa 10 lỗi)
KEEPNULLS              ô trống được nạp thành NULL
*/
BULK INSERT stg.Candy_Sales
FROM '$(DataPath)\Candy_Sales.csv'
WITH (FORMAT = 'CSV', FIRSTROW = 2, ROWTERMINATOR = '0x0d0a', CODEPAGE = '65001', MAXERRORS = 0, KEEPNULLS, TABLOCK);

BULK INSERT stg.Candy_Products
FROM '$(DataPath)\Candy_Products.csv'
WITH (FORMAT = 'CSV', FIRSTROW = 2, ROWTERMINATOR = '0x0d0a', CODEPAGE = '65001', MAXERRORS = 0, KEEPNULLS, TABLOCK);

BULK INSERT stg.Candy_Factories
FROM '$(DataPath)\Candy_Factories.csv'
WITH (FORMAT = 'CSV', FIRSTROW = 2, ROWTERMINATOR = '0x0d0a', CODEPAGE = '65001', MAXERRORS = 0, KEEPNULLS, TABLOCK);

BULK INSERT stg.Candy_Targets
FROM '$(DataPath)\Candy_Targets.csv'
WITH (FORMAT = 'CSV', FIRSTROW = 2, ROWTERMINATOR = '0x0d0a', CODEPAGE = '65001', MAXERRORS = 0, KEEPNULLS, TABLOCK);

/* Bước 4. Đối chiếu số dòng với CSV gốc. Lệch bất kỳ bảng nào thì rollback. */
DECLARE @RowCheck TABLE (
    table_name    VARCHAR(30) NOT NULL,
    expected_rows INT         NOT NULL,
    loaded_rows   INT         NOT NULL
);

INSERT INTO @RowCheck (table_name, expected_rows, loaded_rows)
SELECT 'stg.Candy_Sales',     10194, COUNT(*) FROM stg.Candy_Sales
UNION ALL
SELECT 'stg.Candy_Products',     15, COUNT(*) FROM stg.Candy_Products
UNION ALL
SELECT 'stg.Candy_Factories',     5, COUNT(*) FROM stg.Candy_Factories
UNION ALL
SELECT 'stg.Candy_Targets',       3, COUNT(*) FROM stg.Candy_Targets;

SELECT
    table_name,
    expected_rows,
    loaded_rows,
    CASE WHEN expected_rows = loaded_rows THEN 'OK' ELSE 'MISMATCH' END AS row_check
FROM @RowCheck
ORDER BY expected_rows DESC;

IF EXISTS (SELECT 1 FROM @RowCheck WHERE expected_rows <> loaded_rows)
    THROW 50001, 'Row count mismatch. The load was rolled back.', 1;

COMMIT TRANSACTION;

PRINT 'Load completed.';
GO
