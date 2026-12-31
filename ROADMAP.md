# Kế hoạch triển khai FMCG Sales Performance Analysis

Kế hoạch gồm 7 ngày với tổng cộng 31 giờ, sử dụng bộ dữ liệu US Candy Distributor của Maven Analytics. Portfolio gồm báo cáo Power BI ba trang, script SQL có thể chạy lại, tài liệu nghiệp vụ và các nhận định kinh doanh đã kiểm chứng.

| Ngày | Trọng tâm | Số giờ |
| --- | --- | ---: |
| 1 | Tìm hiểu nghiệp vụ và dữ liệu | 4 |
| 2 | Làm sạch và mô hình hóa dữ liệu | 5 |
| 3 | Phân tích khám phá dữ liệu bằng SQL | 4 |
| 4 | DAX và trang Sales Overview | 5 |
| 5 | Phân tích sản phẩm và chỉ tiêu | 5 |
| 6 | Kiểm chứng số liệu và viết nhận định kinh doanh | 4 |
| 7 | Hoàn thiện tài liệu và portfolio | 4 |
| | **Tổng cộng** | **31** |

## Ngày 1 — Tìm hiểu nghiệp vụ và dữ liệu

- Xác định người đọc báo cáo, câu hỏi nghiệp vụ và phạm vi của từng trang.
- Đọc từ điển nguồn và kiểm tra các tệp để xác định ý nghĩa các trường, mỗi dòng đại diện cho điều gì, khóa và phạm vi thời gian. Xác minh mức chi tiết và kỳ áp dụng của chỉ tiêu. Ghi lại những điểm còn chưa rõ.
- Ghi định nghĩa KPI dựa trên các trường đã xác minh, gồm quy tắc tổng hợp và cách KPI thay đổi khi áp dụng bộ lọc.
- **Đầu ra** — Yêu cầu nghiệp vụ, từ điển dữ liệu dự án và định nghĩa KPI có ghi những câu hỏi còn mở.
- **Tiến độ**
  - [x] Data Understanding — hoàn thành ngày 2026-12-31, kết quả ở [docs/data_profiling.md](docs/data_profiling.md).
  - [x] Business Understanding — hoàn thành ngày 2026-12-31, kết quả ở [docs/business_requirements.md](docs/business_requirements.md), [docs/kpi_definitions.md](docs/kpi_definitions.md) và [docs/data_dictionary.md](docs/data_dictionary.md).
  - [x] **Hoàn thành Day 1** ngày 2026-12-31.

## Ngày 2 — Làm sạch và mô hình hóa dữ liệu

- Tạo bảng và nạp dữ liệu nguồn vào SQL Server. Kiểm tra số dòng, chuyển đổi kiểu dữ liệu, giá trị thiếu, khóa trùng và các bản ghi không khớp khi nối bảng.
- Ghi rõ lý do của các quy tắc làm sạch rồi áp dụng bằng SQL. Mô hình hóa doanh số và chỉ tiêu theo mức chi tiết của từng bảng, sau đó kiểm tra kiểu quan hệ giữa các bảng, chẳng hạn quan hệ một-nhiều.
- **Đầu ra** — Các script từ `01_create_tables.sql` đến `04_data_modeling.sql`, kèm tài liệu mô tả quyết định làm sạch và quan hệ giữa các bảng.
- **Tiến độ**
  - [x] Database Setup & Data Loading — hoàn thành ngày 2026-12-31, script [01_create_tables.sql](sql/01_create_tables.sql).
  - [x] Data Quality Assessment — hoàn thành ngày 2026-12-31, script [02_data_quality.sql](sql/02_data_quality.sql), kết quả ở [docs/data_validation.md](docs/data_validation.md).
  - [x] Data Cleaning và Sensitivity Analysis — hoàn thành ngày 2026-12-31, script [03_data_cleaning.sql](sql/03_data_cleaning.sql), kết quả ở [docs/data_validation.md](docs/data_validation.md).
  - [x] Data Modeling — hoàn thành ngày 2026-12-31, script [04_data_modeling.sql](sql/04_data_modeling.sql), thiết kế ở [docs/data_model.md](docs/data_model.md). B11–B14 cần nghiệm thu lại trong Power BI ở Day 4–5.
  - [x] **Hoàn thành Day 2** ngày 2026-12-31.

## Ngày 3 — Phân tích khám phá dữ liệu bằng SQL

- Dùng T-SQL để khám phá xu hướng doanh số và khả năng sinh lời của sản phẩm. Phân tích mức độ hoàn thành chỉ tiêu trong phạm vi dữ liệu cho phép so sánh.
- Lưu số liệu tổng và một số kết quả theo nhóm để đối chiếu với Power BI. Ghi bộ lọc và khoảng thời gian dùng trong từng phép so sánh.
- **Đầu ra** — `05_data_analysis.sql` với các truy vấn có thể chạy lại và kết quả SQL dùng để kiểm chứng báo cáo.
- **Tiến độ**
  - [x] Bảy câu hỏi Must và bốn câu hỏi Should — hoàn thành ngày 2026-12-31, script [05_data_analysis.sql](sql/05_data_analysis.sql), kết quả và điều kiện lọc ở [docs/analysis_results.md](docs/analysis_results.md).
  - [x] Kiểm chứng kết quả SQL — hoàn thành ngày 2026-12-31, kết quả ở [docs/data_validation.md](docs/data_validation.md).
  - [x] Nhận định sơ bộ — hoàn thành ngày 2026-12-31, nay đã được thay bằng [bản chính thức](docs/business_insights_vi.md) viết ở Day 6, sau khi đối chiếu Power BI.
  - [x] **Hoàn thành Day 3** ngày 2026-12-31.

## Ngày 4 — DAX và trang Sales Overview

- Kết nối mô hình Power BI với dữ liệu đã chuẩn bị trong SQL Server. Kiểm tra quan hệ giữa các bảng và cách bộ lọc ảnh hưởng đến kết quả.
- Viết measure DAX theo các định nghĩa doanh số đã xác minh và xây dựng trang **Sales Overview**. Đối chiếu các số liệu chính và xu hướng với SQL.
- **Đầu ra** — Trang Sales Overview và các measure DAX được sử dụng trên trang.
- **Tiến độ**
  - [x] 4.1 Kết nối SQL Server và thiết lập mô hình Power BI — hoàn thành ngày 2026-12-31, dự án ở [dashboard/](dashboard/README.md), kết quả đối chiếu ở [docs/data_validation.md](docs/data_validation.md).
  - [x] 4.2 Viết measure DAX và đối chiếu với SQL — hoàn thành ngày 2026-12-31, giải thích ở [docs/dax_measures.md](docs/dax_measures.md), kết quả đối chiếu ở [docs/data_validation.md](docs/data_validation.md).
  - [x] 4.3 Thiết kế trang Sales Overview — hoàn thành ngày 2026-12-31, mô tả trang ở [dashboard/](dashboard/README.md), kết quả thử bộ lọc ở [docs/data_validation.md](docs/data_validation.md).
  - [x] **Hoàn thành Day 4** ngày 2026-12-31.

## Ngày 5 — Phân tích sản phẩm và chỉ tiêu

- Xây dựng trang **Product Performance** để so sánh doanh số và khả năng sinh lời giữa các nhóm sản phẩm phù hợp.
- Xây dựng trang **Target Performance** để so sánh kết quả thực tế với chỉ tiêu ở cùng mức tổng hợp và kỳ đã xác minh. Ghi cách xử lý trường hợp thiếu chỉ tiêu hoặc bộ lọc nằm ngoài phạm vi áp dụng của chỉ tiêu.
- **Đầu ra** — Hai trang Product Performance và Target Performance, hoàn tất báo cáo ba trang.
- **Tiến độ**
  - [x] 5.1 Viết measure DAX cho hai trang và đối chiếu với SQL — hoàn thành ngày 2026-12-31, giải thích ở [docs/dax_measures.md](docs/dax_measures.md), kết quả đối chiếu ở [docs/data_validation.md](docs/data_validation.md).
  - [x] 5.2 Thiết kế trang Product Performance — hoàn thành ngày 2026-12-31, mô tả trang ở [dashboard/](dashboard/README.md), kết quả thử bộ lọc ở [docs/data_validation.md](docs/data_validation.md).
  - [x] 5.3 Thiết kế trang Target Performance — hoàn thành ngày 2026-12-31, mô tả trang ở [dashboard/](dashboard/README.md), kết quả thử bộ lọc ở [docs/data_validation.md](docs/data_validation.md).

## Ngày 6 — Kiểm chứng số liệu và viết nhận định kinh doanh

- Đối chiếu Power BI và SQL theo cùng điều kiện lọc và kỳ. Dùng Excel để kiểm tra mẫu một số bản ghi hoặc số liệu tổng hợp, thử các tương tác trên báo cáo và xử lý hoặc ghi lại chênh lệch.
- Viết nhận định dựa trên kết quả đã kiểm chứng, nêu rõ chỉ số, nhóm được phân tích, thời gian, ý nghĩa đối với quyết định kinh doanh và giới hạn.
- **Đầu ra** — `docs/data_validation.md`, `excel/sales_validation.xlsx` và `docs/business_insights.md`.
- **Tiến độ**
  - [x] 6.1 Data Validation — hoàn thành ngày 2026-12-31, workbook ở [excel/](excel/README.md), kết quả đối chiếu ở [docs/data_validation.md](docs/data_validation.md).
  - [x] 6.2 Business Insights — hoàn thành ngày 2026-12-31, nhận định ở [bản tiếng Việt](docs/business_insights_vi.md) và [bản tiếng Anh](docs/business_insights.md), số suy ra ở [06_business_insights.sql](sql/06_business_insights.sql).

## Ngày 7 — Hoàn thiện tài liệu và portfolio

- Hoàn thiện `README.md` với mục tiêu nghiệp vụ, nguồn dữ liệu, hướng dẫn thiết lập, thứ tự chạy SQL, ảnh chụp báo cáo và liên kết đến tài liệu liên quan.
- Rà soát dự án từ góc nhìn nhà tuyển dụng và kiểm tra xem người khác có thể hiểu và tái lập phân tích hay không. Xác định các tệp có thể chia sẻ trước khi chuẩn bị portfolio trên GitHub.
- Chuyển `README.md` và Business Insights sang tiếng Anh cho nhà tuyển dụng. Các tài liệu còn lại giữ tiếng Việt.
- **Đầu ra** — Repository đã rà soát, README, ảnh chụp và tệp báo cáo. Chỉ commit hoặc push sau khi người dùng xác nhận rõ ràng.
- **Tiến độ**
  - [x] 7.1 Portfolio Documentation & Presentation — hoàn thành ngày 2026-12-31, kết quả ở [README.md](README.md) và [Business Insights tiếng Anh](docs/business_insights.md).
  - [x] 7.2 Final Review & Portfolio Preparation — hoàn thành ngày 2026-12-31, kết quả thử tái lập ở [docs/data_validation.md](docs/data_validation.md).
  - [x] **Hoàn thành Day 7** ngày 2026-12-31.
