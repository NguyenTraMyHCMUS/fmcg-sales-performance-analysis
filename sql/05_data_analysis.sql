/*
05_data_analysis.sql
Day 3 - Phân tích khám phá dữ liệu, trả lời các câu hỏi nghiệp vụ Q1-Q11.

PHẠM VI
- Chỉ đọc schema mart. Kết quả trung gian nằm trong bảng tạm (#), tự mất khi đóng phiên làm việc.
- Dữ liệu: đủ 10.194 dòng, gồm cả 313 dòng nghi trùng (D2). Thời gian theo Order Date (D1).
- Kỳ chính là năm 2024, so với năm 2023 (B2). Mỗi câu ghi rõ bộ lọc và mẫu số ngay phía trên truy vấn.
- Công thức KPI (M1-M14, O1-O5) nằm trong docs/kpi_definitions.md.

THỨ TỰ
    Bước 0       Bảng sản phẩm theo năm, dùng chung cho Q5, Q6, Q7, Q8, Q10
    Must         Q1, Q2, Q3, Q5, Q6, Q9, Q10
    Should       Q4, Q7, Q8, Q11
    Đối chiếu    KPI theo từng bộ lọc, dùng để so với Power BI ở Day 4-5
    Kiểm tra     So kết quả với giá trị đã tính độc lập ở Day 1. Lệch thì script báo lỗi

CÁCH TÍNH TỶ LỆ
- Mọi tỷ lệ lấy tổng chia tổng, không lấy trung bình các tỷ lệ con.
- Tổng được đưa về DECIMAL(18, 2) trước khi chia. Nếu để SUM trả về DECIMAL(38, 2), SQL Server chỉ giữ
  6 chữ số lẻ trong kết quả chia. Chỉ làm tròn ở câu SELECT hiển thị.
- NULLIF(mẫu số, 0) làm tỷ lệ để trống khi mẫu số bằng 0, thay vì gây lỗi chia cho 0.

CÁCH CHẠY (sau 04, không cần bật SQLCMD Mode)
- SSMS: mở tệp và nhấn Execute để chạy cả tệp.
- PowerShell: sqlcmd -S "<server>\<instance>" -E -b -W -s "|" -i sql\05_data_analysis.sql
- Cảnh báo "Null value is eliminated by an aggregate" là bình thường: CASE trả về NULL cho các năm khác khi xoay cột.
*/

USE FMCG_Sales;

SET NOCOUNT ON;

IF OBJECT_ID(N'mart.FactSales') IS NULL OR OBJECT_ID(N'mart.FactTarget') IS NULL
    THROW 50040, 'Mart tables not found. Run 04_data_modeling.sql first.', 1;

/* ===========================================================================
   BƯỚC 0. SẢN PHẨM THEO NĂM
   Mỗi dòng: một sản phẩm trong một năm, đủ 15 x 4 = 60 dòng.

   CROSS JOIN tạo sẵn mọi cặp năm - sản phẩm, rồi LEFT JOIN doanh số vào. Nhờ vậy:
   - Sản phẩm không có giao dịch vẫn có mặt với doanh số 0 và biên để trống (B14).
   - LAG ở Q7 luôn lùi đúng một năm. Nếu thiếu dòng của một năm, LAG sẽ lấy nhầm năm trước nữa.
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
   Q1 (Must). Doanh số, sản lượng và lợi nhuận gộp năm 2024 thay đổi thế nào so với năm 2023?
   KPI: M1-M7. Bộ lọc: không có, toàn công ty. Đọc dòng 2024.

   LAG lấy giá trị của dòng trước theo thứ tự năm. Năm 2021 không có năm trước nên tăng trưởng để trống.
   Bảng tạm có thêm số đơn ước tính để dùng lại ở Q4.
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
   Q2 (Must). Doanh số biến động ra sao theo tháng, và có mẫu mùa vụ lặp lại giữa các năm không?
   KPI: M1, M5. Bộ lọc: không có. Luôn đủ bốn năm (B12).

   Doanh số chung mỗi năm khác nhau, nên mỗi tháng được so với trung bình tháng CỦA CHÍNH NĂM ĐÓ và được
   xếp hạng trong năm đó. "Lặp lại" nghĩa là tháng cao hơn trung bình ở 4/4 năm hoặc 0/4 năm.
   Mỗi tháng chỉ có bốn quan sát, nên kết quả ở mức mô tả. Không tính chỉ số mùa vụ.
=========================================================================== */
DROP TABLE IF EXISTS #q2_month;
WITH monthly AS (
    /* Bắt đầu từ DimDate để đủ 48 tháng, nhờ đó LAG(…, 12) luôn là cùng tháng của năm trước. */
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

/* Kết quả 2a. Xoay các năm thành cột bằng CASE bên trong hàm tổng hợp. */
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

/* Kết quả 2b. Cùng dữ liệu ở cấp quý, kèm tỷ trọng của quý trong năm. */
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
   Q3 (Must). Khu vực nào đóng góp nhiều nhất và khu vực nào tăng hoặc giảm so với năm trước?
   KPI: M1, M5, M8. Bộ lọc: không có. Mẫu số tỷ trọng: doanh số toàn công ty của cùng năm.

   PARTITION BY region giữ LAG trong từng khu vực. Thiếu nó, dòng 2021 của khu vực này sẽ so với
   dòng 2024 của khu vực khác.
   Khu vực được xem theo năm và quý, vì 47/192 ô khu vực - tháng có dưới 30 dòng.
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

/* Kết quả 3a. Theo năm. */
SELECT
    'Q3a' AS question, sales_year, region, sales_lines, total_sales,
    CAST(100 * sales_share AS DECIMAL(9, 2)) AS sales_share_pct,
    sales_change,
    CAST(100 * sales_growth AS DECIMAL(9, 2)) AS yoy_sales_pct
FROM #q3_region
ORDER BY sales_year DESC, total_sales DESC;

/* Kết quả 3b. Từng quý năm 2024 so với cùng quý năm 2023, để xem mức tăng có đều trong năm không. */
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
   Q5 (Must). Sản phẩm nào đóng góp nhiều doanh số và lợi nhuận gộp nhất, và mức độ tập trung ra sao?
   KPI: M1, M3, M8, M9, M10. Bộ lọc: năm 2024. Mẫu số: toàn bộ sản phẩm của cùng năm (B13).

   Mẫu số và thứ hạng được tính trên đủ 15 sản phẩm TRƯỚC khi chọn Top 5 hoặc lọc biên thấp.
   Hàm cửa sổ làm được việc này vì nó giữ nguyên các dòng, khác với GROUP BY gộp chúng lại.
   - ROW_NUMBER có thêm product_id để thứ hạng ổn định khi doanh số bằng nhau.
   - ROWS UNBOUNDED PRECEDING cộng từ dòng đầu đến dòng đang xét. Mặc định của SQL Server là RANGE,
     sẽ cộng gộp các dòng có cùng giá trị sắp xếp.
   - Sản phẩm không có doanh số không được xếp hạng (mục 3.3 của kpi_definitions.md).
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

/* Kết quả 5a. Đủ 15 sản phẩm của năm 2024. */
SELECT
    'Q5a' AS question, sales_rank, product_name, division, sales_lines, total_sales, gross_profit,
    CAST(100 * sales_share AS DECIMAL(9, 2)) AS sales_share_pct,
    CAST(100 * cumulative_share AS DECIMAL(9, 2)) AS cumulative_share_pct,
    CAST(100 * gross_profit_share AS DECIMAL(9, 2)) AS gross_profit_share_pct,
    sample_note
FROM #product_rank
WHERE sales_year = 2024
ORDER BY total_sales DESC, product_id;

/* Kết quả 5b. Mức độ tập trung từng năm. Top 5 được xếp hạng lại trong mỗi năm. */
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
   Q6 (Must). Sản phẩm nào có biên lợi nhuận gộp thấp hơn biên chung, và doanh số của chúng là bao nhiêu?
   KPI: M1, M4, M8, S1. Bộ lọc: năm 2024. Biên chung: tính trên toàn bộ sản phẩm (B10, B13).

   overall_margin đã được tính ở Q5 trước khi WHERE lọc, nên danh sách này không làm đổi đường chuẩn.
   Sản phẩm không có doanh số có biên NULL. Phép so sánh với NULL không đúng cũng không sai, nên
   Fun Dip tự động không nằm trong danh sách.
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
   Q9 (Must). Mỗi Division hoàn thành bao nhiêu phần trăm chỉ tiêu 2024, chênh lệch bao nhiêu?
   KPI: M11-M14. Phạm vi cố định: năm 2024, gồm Hoa Kỳ và Canada (B6, B11).

   Hai bảng Fact khác grain, nên mỗi bảng được gộp về cấp Division TRƯỚC khi nối. Nối thẳng từng dòng bán
   hàng với chỉ tiêu làm tổng chỉ tiêu thành 88.461.000 thay vì 45.000.
   GROUPING SETS ((division), ()) thêm dòng toàn công ty. Mức hoàn thành ở dòng này được tính lại từ
   hai tổng, không phải trung bình của ba Division.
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
   Q10 (Must). Sản phẩm nào tạo nên doanh số 2024 của mỗi Division?
   KPI: M11, M8. Phạm vi: năm 2024, Hoa Kỳ và Canada. Mẫu số: doanh số 2024 của chính Division đó.

   Mẫu số ở đây khác Q5. PARTITION BY division cho mỗi Division một tổng riêng, tương ứng với việc chọn
   Division đó trong bộ lọc. Chỉ hiển thị thực tế, không đặt chỉ tiêu cạnh sản phẩm (D7).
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
   Q4 (Should). Thay đổi doanh số đến từ số đơn ước tính hay từ giá trị mỗi đơn?
   KPI: O1-O3. Bộ lọc: không có, toàn công ty.

   Doanh số = số đơn x giá trị mỗi đơn, nên (1 + tăng doanh số) = (1 + tăng số đơn) x (1 + tăng giá trị đơn).
   Số đơn dùng khóa suy luận (D3, A6), nên giữ chữ "estimated".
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
   Q7 (Should). Biên lợi nhuận gộp chung thay đổi do cơ cấu sản phẩm như thế nào?
   KPI: O4. Bộ lọc: năm 2024 so với năm 2023 ở kết quả 7a, mọi cặp năm ở kết quả 7b.

   Biên của từng sản phẩm không đổi trong bốn năm, nên biên chung chỉ đổi khi tỷ trọng sản phẩm đổi.
   Ảnh hưởng = (tỷ trọng năm nay - tỷ trọng năm trước) x (biên sản phẩm - biên chung năm trước).
   MAX(margin) OVER lấy biên ở năm có bán, để sản phẩm không bán trong một năm vẫn tính được phần tỷ trọng đổi.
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
   Q8 (Should). Doanh số gắn với từng nhà máy theo danh mục sản phẩm là bao nhiêu?
   KPI: M1, M8. Bộ lọc: năm 2024. Mẫu số: toàn bộ doanh số 2024.
   Nhà máy lấy từ danh mục (D10, A5), nên đây không phải sản lượng hay năng suất thực tế của nhà máy.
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
   Q11 (Should). Doanh số lũy kế 2024 của mỗi Division chạm mốc chỉ tiêu năm vào tháng nào?
   KPI: O5, M12. Phạm vi cố định: năm 2024, Hoa Kỳ và Canada.

   Lũy kế chỉ so với một mốc chỉ tiêu cả năm, không chia chỉ tiêu theo tháng (B8).
   Khung 12 tháng x 3 Division giữ lại tháng không có giao dịch, để lũy kế của Sugar không bị đứt.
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

/* Kết quả 11a. Doanh số lũy kế. */
SELECT
    'Q11a' AS question, sales_month,
    MAX(CASE WHEN division = 'Chocolate' THEN cumulative_sales END) AS chocolate,
    MAX(CASE WHEN division = 'Other' THEN cumulative_sales END) AS other,
    MAX(CASE WHEN division = 'Sugar' THEN cumulative_sales END) AS sugar,
    MAX(CASE WHEN division = 'All divisions' THEN cumulative_sales END) AS all_divisions
FROM #q11_cumulative
GROUP BY sales_month
ORDER BY sales_month;

/* Kết quả 11b. Tháng đầu tiên có lũy kế từ mức chỉ tiêu trở lên. LEFT JOIN giữ lại Division chưa chạm mốc. */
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
   ĐỐI CHIẾU VỚI POWER BI
   Mỗi dòng: bộ KPI của trang Sales Overview khi người đọc chọn một năm và một bộ lọc.

   CROSS APPLY (VALUES …) cho mỗi dòng bán hàng tham gia vào năm nhóm: không lọc, theo Country, theo Region,
   theo Division và một bộ lọc kết hợp. Dòng bị lặp có chủ đích, nhưng mỗi nhóm chỉ chứa nó một lần,
   nên số liệu trong từng nhóm đúng. Không được cộng các nhóm với nhau.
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
   KIỂM TRA KẾT QUẢ
   Đọc lại chính các bảng tạm đã trả lời câu hỏi, không tính lại bằng truy vấn khác.
   - Reference: so với giá trị trong kpi_definitions.md, tính độc lập từ CSV ở Day 1.
   - Consistency: các phần cộng lại phải bằng tổng, và các công thức phải khớp nhau.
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

/* Q1 và Q4: từng năm so với bảng giá trị đối chiếu của Day 1. */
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

/* Q5 và Q6. */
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

/* Q9: từng Division và toàn công ty. */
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

/* Bảng đối chiếu: mỗi loại bộ lọc phải cộng lại bằng tổng của năm. */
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
