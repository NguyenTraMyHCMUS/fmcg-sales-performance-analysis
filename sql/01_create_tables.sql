/*
01_create_tables.sql
Day 2.1 - Create the database and the staging schema, and load the four source CSV files.

This script ONLY loads the data exactly as supplied. It does not clean or change any value.
It can be run any number of times with the same result and never duplicates data.

REQUIREMENTS
- SQL Server 2017 or later (FORMAT = 'CSV' was added in that version).
- An account that can create a database and has the ADMINISTER BULK OPERATIONS permission.
- SQL Server running on the machine that holds data\raw, because BULK INSERT reads files on the server side.

OPTION 1 - PowerShell, from the root folder of the repository
    $env:DataPath = (Resolve-Path data\raw).Path
    sqlcmd -S "<server>\<instance>" -E -b -i sql\01_create_tables.sql
    DataPath: sqlcmd reads this environment variable to find the CSV folder, even when the path contains spaces.
    -E: signs in with the Windows account, so no password is needed.
    -b: returns an error code when the script fails.

OPTION 2 - SSMS
    1. Turn on Query > SQLCMD Mode.
    2. Remove the two dashes in front of the :setvar line below and enter the path of data\raw on your machine.
    3. Click Execute. Undo the :setvar line before committing, so that no personal path reaches Git.
*/
--:setvar DataPath "C:\path\to\repository\data\raw"

:on error exit
GO

/* Step 1. Create the database if it does not exist. The database is never dropped. */
IF DB_ID(N'FMCG_Sales') IS NULL
    CREATE DATABASE FMCG_Sales;
GO

USE FMCG_Sales;
GO

/*
Steps 2-4 run in one transaction: either all four tables are fully loaded, or the previous state is kept.
XACT_ABORT ON: any error stops the script and rolls everything back.
*/
SET NOCOUNT ON;
SET XACT_ABORT ON;

IF DB_NAME() <> N'FMCG_Sales'
    THROW 50000, 'Wrong database context. Expected FMCG_Sales.', 1;

BEGIN TRANSACTION;

/* Step 2. Create the staging schema and rebuild only the four tables of this project. */
IF SCHEMA_ID(N'stg') IS NULL
    EXEC (N'CREATE SCHEMA stg');

DROP TABLE IF EXISTS stg.Candy_Sales;
DROP TABLE IF EXISTS stg.Candy_Products;
DROP TABLE IF EXISTS stg.Candy_Factories;
DROP TABLE IF EXISTS stg.Candy_Targets;

/*
Column names and column order match the CSV files, because BULK INSERT maps columns by position.
Columns allow NULL and there is no primary key yet, so that the quality checks (02) can find
missing values or duplicate keys instead of being blocked while loading.
*/
CREATE TABLE stg.Candy_Sales (
    [Row ID]         INT            NULL,
    [Order ID]       VARCHAR(40)    NULL,
    [Order Date]     DATE           NULL,
    [Ship Date]      DATE           NULL,
    [Ship Mode]      VARCHAR(20)    NULL,
    [Customer ID]    VARCHAR(10)    NULL,  -- identifier, not used in calculations
    [Country/Region] VARCHAR(50)    NULL,
    [City]           VARCHAR(50)    NULL,
    [State/Province] VARCHAR(50)    NULL,
    [Postal Code]    VARCHAR(10)    NULL,  -- text, to keep leading zeros and Canadian codes
    [Division]       VARCHAR(20)    NULL,
    [Region]         VARCHAR(20)    NULL,
    [Product ID]     VARCHAR(20)    NULL,
    [Product Name]   VARCHAR(100)   NULL,
    [Sales]          DECIMAL(10, 2) NULL,  -- DECIMAL is exact, FLOAT is only approximate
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
Step 3. Load the data.
FORMAT = 'CSV'         reads standard CSV, including fields in double quotes
FIRSTROW = 2           skips the header row
ROWTERMINATOR 0x0d0a   the source files use Windows line endings (CRLF)
CODEPAGE 65001         the source files are encoded in UTF-8
MAXERRORS = 0          stops at the first bad row instead of skipping it silently (the default skips up to 10)
KEEPNULLS              loads empty fields as NULL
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

/* Step 4. Compare the row counts with the source CSV files. Any difference rolls everything back. */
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
