# Từ điển dữ liệu — FMCG Sales Performance Analysis

**Trạng thái:** đã được người dùng xác nhận ngày 2026-12-31. Kiểu dữ liệu ở mục 2–5 và các trường ở mục 7 đã được triển khai ở Day 2.

Tài liệu mô tả các trường trong dữ liệu nguồn (mục 2–6) và các trường tạo thêm trong quá trình xử lý (mục 7). Tên trường nguồn được giữ nguyên tiếng Anh. Mã D, A và L được dẫn từ [data_profiling.md](data_profiling.md), mục 10. Mã B được dẫn từ [business_requirements.md](business_requirements.md), mục 9. Từ điển gốc của Maven nằm ở [candy_distributor_data_dictionary.csv](../data/raw/candy_distributor_data_dictionary.csv).

## 1. Tổng quan

| Bảng nguồn | Mỗi dòng là | Số dòng | Khóa | Vai trò trong dự án |
| --- | --- | ---: | --- | --- |
| `Candy_Sales` | Một dòng bán hàng của một sản phẩm | 10.194 | `Row ID` | Doanh số, sản lượng, lợi nhuận gộp |
| `Candy_Products` | Một sản phẩm | 15 | `Product ID` | Danh mục, giá, chi phí, Division chuẩn, nhà máy |
| `Candy_Factories` | Một nhà máy | 5 | `Factory` | Tên và tọa độ nhà máy |
| `Candy_Targets` | Chỉ tiêu 2024 của một Division | 3 | `Division` | Chỉ tiêu doanh số |
| `uszips` | Một mã ZIP Hoa Kỳ | 33.787 | `zip` | Chỉ kiểm chứng địa lý Hoa Kỳ (D9), không vào pipeline chính |

**Quy ước đọc bảng**

- Cột “Kiểu đề xuất” ở mục 2–5 là kiểu đang dùng trong SQL Server, cho cả hai schema `stg` và `clean`. Bảng `uszips` không được nạp.
- Bốn bảng nghiệp vụ không có ô trống và chỉ chứa ký tự ASCII, nên `VARCHAR` là đủ. Độ dài đề xuất có chừa thêm so với độ dài lớn nhất quan sát được.
- Cột “Dùng” cho biết trường có phục vụ KPI hoặc bộ lọc trong [kpi_definitions.md](kpi_definitions.md) hay không.

## 2. Candy_Sales

| Trường | Kiểu đề xuất | Ý nghĩa nghiệp vụ | Dùng | Lưu ý chất lượng |
| --- | --- | --- | --- | --- |
| `Row ID` | `INT` | Mã duy nhất của dòng bán hàng. **Khóa chính** | Sales Lines | Duy nhất, đủ dãy 1–10.194 |
| `Order ID` | `VARCHAR(40)` | Mã gồm quốc gia, năm, `Customer ID` và `Product ID` | Nguồn của Inferred Order Key | Từ điển gốc ghi “Unique order identifier”, nhưng thực tế không duy nhất (8.549 giá trị) và không đại diện cho một đơn hàng (L3) |
| `Order Date` | `DATE` | Ngày đặt hàng. **Trục thời gian chính** (D1) | Có | 2021-01-03 đến 2024-12-30, định dạng `YYYY-MM-DD` |
| `Ship Date` | `DATE` | Ngày gửi hàng theo nguồn | Không | Muộn hơn `Order Date` 2.000–2.011 ngày. Giữ lại nhưng không dùng (D1, L1) |
| `Ship Mode` | `VARCHAR(20)` | Phương thức giao: Standard Class, Second Class, First Class, Same Day | Không | Dùng khi kiểm tra khóa đơn hàng |
| `Customer ID` | `VARCHAR(10)` | Từ điển gốc ghi là mã khách hàng. Thực tế hoạt động như số đơn hàng | Đối soát khóa đơn hàng | Không dùng cho KPI khách hàng (D8, L4) |
| `Country/Region` | `VARCHAR(50)` | Quốc gia: United States hoặc Canada | Có | Canada có 200 dòng, có dấu hiệu lặp mẫu đơn (L9) |
| `City` | `VARCHAR(50)` | Thành phố của khách hàng | Không | 1.215 dòng Hoa Kỳ khác tên trong bảng ZIP (L8). Hai đơn có cả Calgary và Edmonton |
| `State/Province` | `VARCHAR(50)` | Bang hoặc tỉnh | Không | 59 giá trị |
| `Postal Code` | `VARCHAR(10)` | Mã bưu chính | Không | **Phải giữ dạng văn bản.** 449 dòng có mã bắt đầu bằng 0. Mã Canada chỉ có 3 ký tự |
| `Division` | `VARCHAR(20)` | Division ghi trên giao dịch | Chỉ đối soát | Sáu dòng của `OTH-FIZ-56000` ghi Sugar trong khi danh mục ghi Other (D4) |
| `Region` | `VARCHAR(20)` | Khu vực bán hàng: Pacific, Atlantic, Interior, Gulf | Có | Quy tắc gán khu vực không có trong nguồn |
| `Product ID` | `VARCHAR(20)` | Mã sản phẩm. **Khóa ngoại** đến `Candy_Products` | Có | Khớp danh mục trên mọi dòng |
| `Product Name` | `VARCHAR(100)` | Tên sản phẩm | Lấy từ Products | Khớp danh mục trên mọi dòng |
| `Sales` | `DECIMAL(10,2)` | Doanh số của **dòng** này | Có | Từ điển gốc ghi “of order”, nhưng giá trị là của từng dòng. Bằng `Units × Unit Price` trên mọi dòng |
| `Units` | `INT` | Số đơn vị bán ra của dòng | Có | 1–14 |
| `Gross Profit` | `DECIMAL(10,2)` | Lợi nhuận gộp của dòng | Có | Bằng `Sales − Cost` trên mọi dòng |
| `Cost` | `DECIMAL(10,2)` | Chi phí sản xuất của dòng | Kiểm tra Gross Profit | Bằng `Units × Unit Cost` trên mọi dòng |

**Vấn đề ở cấp bảng:** 313 dòng dư giống một dòng khác ở mọi cột ngoài `Row ID`. Các dòng này được giữ trong số liệu chính (D2, L2). Nguồn không có đơn vị tiền tệ (D6, L5).

## 3. Candy_Products

| Trường | Kiểu đề xuất | Ý nghĩa nghiệp vụ | Dùng | Lưu ý chất lượng |
| --- | --- | --- | --- | --- |
| `Division` | `VARCHAR(20)` | Ngành hàng. **Phân loại chuẩn của dự án** (D4) | Có | Chocolate 5 sản phẩm, Sugar 6, Other 4 |
| `Product Name` | `VARCHAR(100)` | Tên sản phẩm | Có | Một tên viết không đều: `Wonka Bar -Scrumdiddlyumptious` thiếu khoảng trắng sau dấu gạch |
| `Factory` | `VARCHAR(50)` | Nhà máy sản xuất. **Khóa ngoại** đến `Candy_Factories` | Có | Là nhà máy theo danh mục, không phải nơi gửi thực tế (D10, A5) |
| `Product ID` | `VARCHAR(20)` | Mã sản phẩm. **Khóa chính** | Có | Duy nhất 15/15. Danh sách sản phẩm trong báo cáo lấy từ đây, để giữ cả sản phẩm không có giao dịch trong kỳ (B14) |
| `Unit Price` | `DECIMAL(10,2)` | Giá bán một đơn vị | Kiểm tra Sales | Không đổi trong bốn năm |
| `Unit Cost` | `DECIMAL(10,2)` | Chi phí sản xuất một đơn vị | Kiểm tra Cost | Không đổi trong bốn năm |

## 4. Candy_Factories

| Trường | Kiểu đề xuất | Ý nghĩa nghiệp vụ | Dùng | Lưu ý chất lượng |
| --- | --- | --- | --- | --- |
| `Factory` | `VARCHAR(50)` | Tên nhà máy. **Khóa chính** | Có | Duy nhất 5/5. Tên có dấu nháy đơn, cần chú ý khi viết SQL |
| `Latitude` | `DECIMAL(9,6)` | Vĩ độ | Không | Nằm trong giới hạn hợp lệ |
| `Longitude` | `DECIMAL(9,6)` | Kinh độ | Không | Nằm trong giới hạn hợp lệ |

## 5. Candy_Targets

| Trường | Kiểu đề xuất | Ý nghĩa nghiệp vụ | Dùng | Lưu ý chất lượng |
| --- | --- | --- | --- | --- |
| `Division` | `VARCHAR(20)` | Division được giao chỉ tiêu. **Khóa chính** | Có | Duy nhất 3/3, khớp ba Division của Products |
| `Target` | `DECIMAL(12,2)` | Chỉ tiêu doanh số **cả năm 2024** | Có | Tệp không có cột năm. Năm 2024 lấy từ từ điển gốc. Không nêu lịch tài chính, quốc gia hay đơn vị tiền (A1–A3). Cơ cấu lệch xa doanh số thực tế (L11) |

## 6. uszips (chỉ dùng cục bộ)

Tệp này không được đưa lên Git và không thuộc pipeline chính (D9). Hai trường đánh dấu * có trong CSV nhưng từ điển Maven không mô tả.

| Trường | Kiểu đề xuất | Ý nghĩa | Lưu ý |
| --- | --- | --- | --- |
| `zip` | `CHAR(5)` | Mã ZIP. **Khóa chính** | Giữ dạng văn bản, 2.582 mã bắt đầu bằng 0 |
| `lat`, `lng` | `DECIMAL(9,6)` | Tọa độ của mã ZIP | |
| `city` | `VARCHAR(50)` | Tên thành phố chính thức theo USPS | Có thể khác tên trong Sales (L8) |
| `state_id`, `state_name` | `CHAR(2)`, `VARCHAR(50)` | Mã và tên bang | Khớp Sales trên 9.994 dòng Hoa Kỳ |
| `zcta` | `BIT` | Có phải ZIP Code Tabulation Area không | Luôn là TRUE |
| `parent_zcta` | `CHAR(5)` | ZCTA chứa mã ZIP này | Luôn trống |
| `population` | `INT` | Dân số ước tính | 17 ô trống |
| `density` | `DECIMAL(10,1)` | Dân số trên mỗi km² | 17 ô trống |
| `county_fips`, `county_name` | `CHAR(5)`, `NVARCHAR(50)` | County chính | Tên có ký tự ngoài ASCII |
| `county_weights` | `NVARCHAR(200)` | Tỷ trọng của từng county, dạng JSON | |
| `county_names_all`*, `county_fips_all`* | `NVARCHAR(100)`, `VARCHAR(50)` | Danh sách county liên quan | Phân cách bằng dấu gạch đứng |
| `imprecise`, `military` | `BIT` | Tọa độ ước lượng, mã quân đội | Luôn là FALSE |
| `timezone` | `VARCHAR(50)` | Múi giờ | |

## 7. Trường tạo thêm khi xử lý

Các trường này **không có trong dữ liệu nguồn**.

### 7.1 Đã tạo trong schema `clean`

Tạo bằng [03_data_cleaning.sql](../sql/03_data_cleaning.sql). Quy tắc và kết quả kiểm tra nằm trong [data_validation.md](data_validation.md), phần Day 2 – Data Cleaning. Trong `clean.Candy_Sales`, cột `Division` của nguồn được đổi tên thành `Source Division`, và mọi cột nguồn khác giữ nguyên tên và giá trị.

| Bảng | Trường | Kiểu | Cách tạo | Mục đích | Căn cứ |
| --- | --- | --- | --- | --- | --- |
| Candy_Sales | `Source Division` | `VARCHAR(20)` | Đổi tên từ `Candy_Sales.Division`, giữ nguyên giá trị | Đối soát | D4 |
| Candy_Sales | `Standard Division` | `VARCHAR(20)` | `Candy_Products.Division` tra qua `Product ID` | Phân tích theo Division và so với chỉ tiêu | D4 |
| Candy_Sales | `Is Division Mismatch` | `BIT` | 1 khi `Source Division` khác `Standard Division` | Theo dõi sáu dòng khác biệt | D4 |
| Candy_Sales | `Inferred Order Key` | `VARCHAR(20)` | Bỏ phần `-<Product ID>` ở cuối `Order ID` | Estimated Orders, Estimated AOV | D3, A6 |
| Candy_Sales | `Is In Repeated Group` | `BIT` | 1 khi có ít nhất một dòng khác giống ở mọi cột nguồn ngoài `Row ID` | Xem trọn nhóm trùng nội dung, gồm cả dòng đầu tiên | D2 |
| Candy_Sales | `Is Surplus Repeat` | `BIT` | 1 từ dòng thứ hai trở đi trong nhóm, xếp theo `Row ID` | Sensitivity Analysis. Không dùng để loại dòng khỏi số liệu chính | D2 |
| Candy_Sales | `Is Likely Technical Repeat` | `BIT` | 1 cho `Row ID` 392 và 1700, với điều kiện là dòng dư | Sensitivity Analysis. Có khả năng lặp kỹ thuật, nguồn chưa xác nhận | L2 |
| Candy_Targets | `Target Year` | `SMALLINT` | Gán 2024 cho ba dòng chỉ tiêu | Ghi rõ kỳ áp dụng. Cùng `Division` tạo thành khóa chính | D5, A1 |

Số dòng đã kiểm tra: 5.111 `Inferred Order Key` phân biệt, 6 dòng có `Is Division Mismatch` bằng 1, và 620, 313, 2 dòng lần lượt cho ba cờ trùng.

### 7.2 Các bảng trong schema `mart`

Tạo bằng [04_data_modeling.sql](../sql/04_data_modeling.sql). Lý do thiết kế và sơ đồ quan hệ nằm trong [data_model.md](data_model.md). Mọi cột đều `NOT NULL`. PK là khóa chính, FK là khóa ngoại.

**FactSales** — mỗi dòng là một dòng bán hàng của một sản phẩm.

| Cột | Kiểu | Khóa | Nguồn và ý nghĩa |
| --- | --- | --- | --- |
| `Row ID` | `INT` | PK | `clean.Candy_Sales`. Dùng để tra ngược về nguồn |
| `Order Date` | `DATE` | FK → DimDate | Ngày đặt hàng (D1) |
| `Product ID` | `VARCHAR(20)` | FK → DimProduct | Mã sản phẩm |
| `Geography Key` | `INT` | FK → DimGeography | Tra từ quốc gia, khu vực, bang, thành phố và mã bưu chính |
| `Inferred Order Key` | `VARCHAR(20)` | | Khóa đơn hàng suy luận, dùng để tính Estimated Orders và Estimated AOV (D3, A6) |
| `Units` | `INT` | | Số đơn vị bán ra |
| `Sales`, `Cost`, `Gross Profit` | `DECIMAL(10,2)` | | Doanh số, chi phí sản xuất và lợi nhuận gộp của dòng |
| `Is Surplus Repeat`, `Is Likely Technical Repeat` | `BIT` | | Cờ cảnh báo ở mục 7.1. Không dùng để loại dòng (D2) |

**FactTarget** — mỗi dòng là chỉ tiêu cả năm của một Division.

| Cột | Kiểu | Khóa | Nguồn và ý nghĩa |
| --- | --- | --- | --- |
| `Division` | `VARCHAR(20)` | PK, FK → DimDivision | Division được giao chỉ tiêu |
| `Target Year` | `SMALLINT` | PK | Luôn là 2024 (D5, A1). Không nối với DimDate |
| `Target` | `DECIMAL(12,2)` | | Chỉ tiêu doanh số cả năm |

**DimDate** — mỗi dòng là một ngày, từ 2021-01-01 đến 2024-12-31.

| Cột | Kiểu | Khóa | Ý nghĩa và ví dụ |
| --- | --- | --- | --- |
| `Date` | `DATE` | PK | 2024-03-15 |
| `Year` | `SMALLINT` | | 2024 |
| `Quarter Number`, `Quarter` | `TINYINT`, `CHAR(2)` | | 1, `Q1` |
| `Month Number` | `TINYINT` | | 3. Dùng để sắp xếp tên tháng |
| `Month Name`, `Month Short Name` | `VARCHAR(9)`, `CHAR(3)` | | `March`, `Mar` |
| `Month Start` | `DATE` | | 2024-03-01. Dùng làm trục thời gian liên tục |
| `Year Quarter`, `Year Month` | `CHAR(7)` | | `2024 Q1`, `2024-03` |

**DimProduct** — mỗi dòng là một sản phẩm trong danh mục, kể cả sản phẩm không có giao dịch.

| Cột | Kiểu | Khóa | Nguồn và ý nghĩa |
| --- | --- | --- | --- |
| `Product ID` | `VARCHAR(20)` | PK | Mã sản phẩm |
| `Product Name` | `VARCHAR(100)` | | Tên gốc, giữ để đối soát |
| `Product Display Name` | `VARCHAR(100)` | Duy nhất | Tên hiển thị trên báo cáo. Chỉ khác tên gốc ở `Wonka Bar - Scrumdiddlyumptious` |
| `Division` | `VARCHAR(20)` | FK → DimDivision | Division chuẩn (D4) |
| `Factory` | `VARCHAR(50)` | | Nhà máy theo danh mục (D10, A5) |
| `Unit Price`, `Unit Cost` | `DECIMAL(10,2)` | | Giá bán và chi phí sản xuất một đơn vị |

**DimDivision** — mỗi dòng là một Division. Chỉ có cột `Division` (`VARCHAR(20)`, PK).

**DimGeography** — mỗi dòng là một tổ hợp duy nhất của năm thuộc tính địa lý nguồn.

| Cột | Kiểu | Khóa | Nguồn và ý nghĩa |
| --- | --- | --- | --- |
| `Geography Key` | `INT` | PK | Khóa thay thế, chỉ dùng trong mô hình |
| `Country/Region`, `State/Province`, `City` | `VARCHAR(50)` | Tổ hợp duy nhất của năm cột | Giữ nguyên giá trị nguồn |
| `Region` | `VARCHAR(20)` | Như trên | Khu vực bán hàng. Báo cáo dùng cột này và `Country/Region` |
| `Postal Code` | `VARCHAR(10)` | Như trên | Văn bản, để giữ số 0 đầu và mã Canada |

## 8. Quan hệ trong dữ liệu nguồn

Các quan hệ dưới đây được quan sát từ dữ liệu nguồn. Quan hệ của mô hình phân tích nằm trong [data_model.md](data_model.md), mục 3.

| Từ | Đến | Qua trường | Kiểu | Kết quả kiểm tra |
| --- | --- | --- | --- | --- |
| `Candy_Sales` | `Candy_Products` | `Product ID` | Nhiều–một | Khớp 10.194/10.194 dòng |
| `Candy_Products` | `Candy_Factories` | `Factory` | Nhiều–một | Khớp 15/15 sản phẩm |
| `Candy_Products` | `Candy_Targets` | `Division` | Nhiều–một | Khớp 15/15 sản phẩm |
| `Candy_Sales` (Hoa Kỳ) | `uszips` | `Postal Code` = `zip` | Nhiều–một | Khớp 9.994/9.994 dòng, chỉ để kiểm chứng |

**Rủi ro nhân số liệu:** chỉ tiêu ở cấp Division và năm, còn Sales ở cấp dòng. Nối trực tiếp hai bảng rồi cộng `Target` sẽ lặp chỉ tiêu theo từng dòng bán hàng. Phải tổng hợp Sales về cấp Division trước khi so sánh.
