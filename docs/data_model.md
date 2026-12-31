# Mô hình dữ liệu — FMCG Sales Performance Analysis

Tài liệu mô tả mô hình phân tích trong schema `mart` của database `FMCG_Sales`, tạo bằng [04_data_modeling.sql](../sql/04_data_modeling.sql). Power BI sẽ đọc dữ liệu từ schema này. Kết quả kiểm tra nằm trong [data_validation.md](data_validation.md), phần Day 2 – Data Modeling. Mã D, A và L được dẫn từ [data_profiling.md](data_profiling.md), mục 10. Mã B được dẫn từ [business_requirements.md](business_requirements.md), mục 9.

## 1. Tổng quan

Mô hình gồm hai bảng Fact và bốn bảng Dim, theo dạng **Fact Constellation Schema có một nhánh Snowflake**.

- **Fact Constellation** (còn gọi là Galaxy Schema): FactSales và FactTarget có grain khác nhau và dùng chung DimDivision. Star Schema chỉ có một bảng Fact ở giữa, nên không mô tả đúng mô hình này.
- **Nhánh Snowflake:** DimDivision đứng trên DimProduct, thay vì nối thẳng vào FactSales. Nhờ vậy một bộ lọc Division tác động đồng nhất đến danh mục sản phẩm, doanh số và chỉ tiêu.

```mermaid
erDiagram
    DimDate ||--o{ FactSales : "Date = Order Date"
    DimGeography ||--o{ FactSales : "Geography Key"
    DimProduct ||--o{ FactSales : "Product ID"
    DimDivision ||--o{ DimProduct : "Division"
    DimDivision ||--o{ FactTarget : "Division"

    DimDate {
        date Date PK
        smallint Year
        char Quarter
        varchar Month_Name
        char Year_Month
    }
    DimGeography {
        int Geography_Key PK
        varchar Country_Region
        varchar Region
        varchar State_Province
        varchar City
        varchar Postal_Code
    }
    DimDivision {
        varchar Division PK
    }
    DimProduct {
        varchar Product_ID PK
        varchar Division FK
        varchar Product_Name
        varchar Product_Display_Name
        varchar Factory
    }
    FactSales {
        int Row_ID PK
        date Order_Date FK
        varchar Product_ID FK
        int Geography_Key FK
        varchar Inferred_Order_Key
        int Units
        decimal Sales
        decimal Cost
        decimal Gross_Profit
    }
    FactTarget {
        varchar Division PK, FK
        smallint Target_Year PK
        decimal Target
    }
```

Sơ đồ chỉ liệt kê các cột chính, với dấu gạch dưới thay cho khoảng trắng và dấu gạch chéo trong tên cột. Danh sách đầy đủ nằm trong [data_dictionary.md](data_dictionary.md), mục 7.2.

## 2. Các bảng

| Bảng | Mỗi dòng là (grain) | Số dòng | Khóa chính | Khóa ngoại |
| --- | --- | ---: | --- | --- |
| FactSales | Một dòng bán hàng của một sản phẩm | 10.194 | `Row ID` | `Order Date`, `Product ID`, `Geography Key` |
| FactTarget | Chỉ tiêu cả năm của một Division | 3 | `Division`, `Target Year` | `Division` |
| DimDate | Một ngày, từ 2021-01-01 đến 2024-12-31 | 1.461 | `Date` | – |
| DimProduct | Một sản phẩm trong danh mục | 15 | `Product ID` | `Division` |
| DimDivision | Một Division | 3 | `Division` | – |
| DimGeography | Một tổ hợp quốc gia, khu vực, bang, thành phố và mã bưu chính | 655 | `Geography Key` | – |

## 3. Quan hệ

Mọi quan hệ là một–nhiều và lọc một chiều, từ phía “một” sang phía “nhiều”.

| Phía một | Phía nhiều | Cột nối | Bộ lọc truyền đến |
| --- | --- | --- | --- |
| DimDate | FactSales | `Date` = `Order Date` | Doanh số |
| DimGeography | FactSales | `Geography Key` | Doanh số |
| DimProduct | FactSales | `Product ID` | Doanh số |
| DimDivision | DimProduct | `Division` | Danh mục sản phẩm, rồi tiếp đến doanh số |
| DimDivision | FactTarget | `Division` | Chỉ tiêu |

**Kết quả khi chọn một Division, năm 2024**

| Division | Sản phẩm trong danh mục | Doanh số | Chỉ tiêu |
| --- | ---: | ---: | ---: |
| Chocolate | 5 | 43.379,96 | 27.000 |
| Other | 4 | 3.470,75 | 3.000 |
| Sugar | 6, gồm Fun Dip với doanh số 0 | 117,40 | 15.000 |

**Những quan hệ cố ý không tạo**

| Không tạo | Lý do |
| --- | --- |
| FactSales – FactTarget | Khác grain. Nối trực tiếp làm chỉ tiêu lặp theo từng dòng bán hàng. Với năm 2024, tổng chỉ tiêu thành 88.461.000 thay vì 45.000 (xem bảng bên dưới) |
| DimDate – FactTarget | Chỉ tiêu ở cấp năm, còn DimDate ở cấp ngày. Nối qua `Year` tạo quan hệ nhiều–nhiều. Gán chỉ tiêu vào một ngày đại diện sẽ làm nó xuất hiện như chỉ tiêu của ngày hoặc tháng đó (D7) |
| DimProduct, DimGeography – FactTarget | Nguồn không có chỉ tiêu theo sản phẩm hoặc khu vực (D7) |
| DimDivision – FactSales | Tạo đường lọc thứ hai bên cạnh đường qua DimProduct. Hai đường cùng đến một bảng là đường lọc mơ hồ |

**Tổng chỉ tiêu bị nhân lên bao nhiêu khi JOIN sai, năm 2024.** Con số phụ thuộc vào Division dùng để nối, vì hai dòng Fizzy Lifting Drinks năm 2024 được nguồn ghi là Sugar, còn danh mục xếp vào Other (D4).

| Division dùng để nối | Chocolate (27.000) | Sugar (15.000) | Other (3.000) | Tổng chỉ tiêu sai |
| --- | ---: | ---: | ---: | ---: |
| Division gốc trong Sales (`stg`, `clean`) | 3.257 dòng | 15 dòng | 107 dòng | 88.485.000 |
| Division chuẩn từ danh mục (`mart`) | 3.257 dòng | 13 dòng | 109 dòng | 88.461.000 |

Chênh lệch 24.000 là hai dòng nhân với phần khác nhau giữa hai chỉ tiêu (15.000 − 3.000). Cả hai con số đều sai so với 45.000. Cách đúng là tổng hợp doanh số về cấp Division trước, rồi mới đặt cạnh chỉ tiêu.

## 4. Quyết định thiết kế

### 4.1 Vì sao DimDivision đứng trên DimProduct

Yêu cầu là chọn Sugar thì danh mục vẫn đủ sáu sản phẩm, doanh số chỉ tính Sugar và chỉ tiêu là 15.000.

| Phương án | Danh mục | Doanh số | Chỉ tiêu | Kết luận |
| --- | --- | --- | --- | --- |
| **DimDivision → DimProduct → FactSales, và DimDivision → FactTarget** | Lọc đúng | Lọc đúng | Lọc đúng | **Chọn** |
| DimDivision nối thẳng FactSales và FactTarget, không nối DimProduct | Không được lọc, vẫn hiện 15 sản phẩm | Lọc đúng | Lọc đúng | Loại |
| Nối DimDivision với cả DimProduct và FactSales | Lọc đúng | Hai đường lọc | Lọc đúng | Loại vì mơ hồ |
| Chỉ có Division trong DimProduct, nối thẳng sang FactTarget | Lọc đúng | Lọc đúng | Quan hệ nhiều–nhiều vì Division lặp trong DimProduct | Loại |

Cái giá là bộ lọc Division đi qua thêm một bảng. Với 15 sản phẩm, ảnh hưởng đến tốc độ không đáng kể.

### 4.2 Khóa tự nhiên và khóa thay thế

- **Dùng khóa tự nhiên** cho `Date`, `Product ID` và `Division`. Lựa chọn này phù hợp với **phạm vi bộ dữ liệu hiện tại**: một nguồn duy nhất, 15 sản phẩm và 3 Division, mã ngắn và không trùng, giá không đổi trong bốn năm, và danh mục chỉ có một phiên bản.
- **Khi nào cần đổi sang khóa thay thế:** khi gộp nhiều nguồn có mã trùng nhau, khi mã sản phẩm hoặc tên Division bị đổi, hoặc khi cần lưu lịch sử thay đổi của sản phẩm (Slowly Changing Dimension loại 2).
- **Dùng khóa thay thế** `Geography Key` cho địa lý. Grain của DimGeography là tổ hợp duy nhất của năm thuộc tính nguồn: `Country/Region`, `Region`, `State/Province`, `City` và `Postal Code`. Ràng buộc UNIQUE trên cả năm cột bảo đảm điều này. Nguồn không có mã địa điểm, và riêng mã bưu chính không duy nhất: `92024` có cả San Diego và Encinitas. Khóa được đánh số theo thứ tự cố định, nên chạy lại trên cùng dữ liệu cho cùng giá trị. Nếu dữ liệu địa lý thay đổi, số có thể đổi, vì vậy không dùng khóa này bên ngoài mô hình.
- **`Postal Code` vẫn là văn bản** (`VARCHAR(10)`). 449 dòng bán hàng ở Hoa Kỳ giữ được số 0 đầu, và mã Canada có chữ cái. Khi nạp vào Power BI cần giữ kiểu Text.

### 4.3 DimDate

- Bảng có đủ 1.461 ngày của bốn năm trọn vẹn, kể cả ngày không có đơn. Các hàm so sánh cùng kỳ trong DAX cần dãy ngày liên tục.
- `Month Number` dùng để sắp xếp tên tháng. `Month Start` dùng làm trục thời gian liên tục.
- Chỉ có một ngày được nối là `Order Date` (D1). `Ship Date` không vào mô hình (L1).

### 4.4 FactSales giữ những cột nào

- **Giữ đủ 10.194 dòng**, gồm 313 dòng nghi trùng, vì chưa đủ bằng chứng xác định lỗi kỹ thuật (D2). Hai cờ `Is Surplus Repeat` và `Is Likely Technical Repeat` đi kèm để kiểm tra khi cần, không dùng để lọc số liệu chính.
- **`Row ID` dùng để truy vết.** Mỗi dòng FactSales khớp đúng một dòng của `clean.Candy_Sales` và `stg.Candy_Sales` qua cột này.
- **`Inferred Order Key` nằm trong FactSales** để tính Estimated Orders và Estimated AOV. Khóa không có bảng Dim riêng vì không có thuộc tính nào khác cần phân tích. Cách làm này gọi là degenerate dimension.
- **Không đưa vào mô hình** những cột dễ bị dùng sai: `Order ID` (không phải mã đơn hàng, L3), `Customer ID` (D8), `Ship Date` và `Ship Mode` (D1), `Source Division` (D4). Khi cần đối soát, tra lại `clean.Candy_Sales` bằng `Row ID`.

### 4.5 Nhà máy và tên sản phẩm

- **Nhà máy là một cột của DimProduct.** Mỗi sản phẩm có đúng một nhà máy, và Q8 chỉ cần tên nhà máy, nên không cần bảng riêng. Tọa độ nhà máy vẫn ở `clean.Candy_Factories` vì không KPI nào dùng.
- **`Product Display Name`** sửa khoảng trắng của `Wonka Bar - Scrumdiddlyumptious` để hiển thị trên báo cáo. `Product Name` giữ tên gốc để đối soát. 14 tên còn lại giống nhau.

### 4.6 Bảng thay vì view

`mart` là các bảng thật, có khóa chính và khóa ngoại. SQL Server vì vậy từ chối dữ liệu sai quan hệ ngay khi nạp. Với khoảng 10 nghìn dòng, việc lưu thêm một bản sao không tốn kém. Đổi lại, khi chạy lại script 01–03 thì phải chạy lại script 04 để `mart` được cập nhật.

## 5. Đáp ứng B11–B14

**Trạng thái: mới được kiểm chứng ở tầng dữ liệu, chưa nghiệm thu.** SQL xác nhận mô hình có đủ dữ liệu và quan hệ để tính đúng. Hành vi của slicer, cross-filter và Top N phụ thuộc vào DAX và cách thiết lập biểu đồ. B11–B14 phải được nghiệm thu lại trong Power BI ở Day 4 và Day 5, theo tiêu chí 7–9 trong [business_requirements.md](business_requirements.md), mục 8.

| Quy định | Mô hình hỗ trợ thế nào | Việc còn lại trong Power BI |
| --- | --- | --- |
| B11. Phạm vi trang Target cố định | Thực tế và chỉ tiêu cùng tổng hợp được theo DimDivision. Bảng DimDivision giữ đủ ba Division | Cố định năm 2024 trong measure doanh số thực tế, gỡ bộ lọc Division ở KPI toàn công ty và tắt tương tác theo ma trận trong yêu cầu nghiệp vụ |
| B12. So sánh tháng giữa bốn năm | DimDate có `Year` và `Month Number` riêng, đủ 12 tháng của cả bốn năm | Biểu đồ bỏ qua bộ lọc Year |
| B13. Mẫu số cố định | Year, Country, Region và Division nằm ở các bảng Dim khác với cột sản phẩm, nên có thể gỡ bộ lọc sản phẩm mà giữ các bộ lọc kia | Measure gỡ ngữ cảnh sản phẩm nhưng giữ Division được chọn |
| B14. Sản phẩm không có giao dịch | DimProduct lấy từ danh mục, không lấy từ dòng bán hàng, nên luôn đủ 15 sản phẩm | Hiển thị doanh số 0, biên “–” và nhãn “No sales in period” |

**Bộ lọc không tác động đến chỉ tiêu.** Vì FactTarget chỉ nối với DimDivision, chọn Year, Country, Region hoặc sản phẩm không làm thay đổi chỉ tiêu. Nếu đặt chỉ tiêu cạnh một sản phẩm hoặc tháng, con số 15.000 của Sugar sẽ lặp lại ở từng dòng. Measure chỉ tiêu phải để trống trong các ngữ cảnh đó (M12–M14 trong [kpi_definitions.md](kpi_definitions.md), mục 3.4).

## 6. Thiết lập trong Power BI

Mô hình Power BI nằm trong [dashboard/](../dashboard/README.md) và đọc sáu bảng của schema `mart`. Cấu trúc và số liệu đã được đối chiếu với SQL Server ([data_validation.md](data_validation.md), phần Day 4).

| Thiết lập | Lựa chọn | Lý do |
| --- | --- | --- |
| Cách nạp dữ liệu | Import | Dữ liệu nhỏ và không cập nhật liên tục. Báo cáo chạy nhanh và mở được khi SQL Server không hoạt động |
| Kết nối | Hai tham số `ServerName` và `DatabaseName` | Đổi máy chủ ở một chỗ, không phải sửa từng bảng. Không ghi tên máy vào Git |
| Quan hệ | Năm quan hệ ở mục 3, chiều lọc Single | Mỗi bảng Fact chỉ nhận bộ lọc qua một đường |
| Tự dò quan hệ | Tắt | Power BI không tự thêm quan hệ ngoài thiết kế khi nạp lại dữ liệu |
| Bảng ngày | DimDate được đánh dấu là bảng ngày qua cột `Date`. Tắt Auto date/time | Các hàm so sánh cùng kỳ dùng một lịch duy nhất. Power BI không tạo thêm bảng ngày ẩn |
| Thứ tự tháng | `Month Name` và `Month Short Name` xếp theo `Month Number` | Nếu không, tháng sẽ xếp theo bảng chữ cái |
| Số tiền | Fixed decimal number | Lưu chính xác bốn chữ số lẻ, nên tổng không phát sinh sai số như kiểu số thực |
| `Postal Code` | Text | Giữ số 0 đầu và mã Canada có chữ cái |
| Cột cộng dồn | Chỉ `Units`, `Sales`, `Cost`, `Gross Profit Amount` và `Target` | Tránh Power BI tự cộng các cột như `Year` hoặc `Unit Price` |

**Các cột được ẩn** để tránh chọn nhầm khi dựng biểu đồ:

- Các cột khóa trong FactSales, DimProduct và DimGeography.
- `Division` trong DimProduct và FactTarget. Mọi slicer và biểu đồ dùng `Division` của DimDivision.
- `Product Name`. Báo cáo hiển thị `Product Display Name`.
- Hai cờ nghi trùng.
- `Month Number` và `Quarter Number`, chỉ dùng để sắp xếp hoặc tính toán.
- `Units`, `Sales`, `Cost` và `Gross Profit Amount` của FactSales. Báo cáo dùng measure thay cho các cột này.

**Tên cột khác SQL:** cột `Gross Profit` của `mart.FactSales` được đổi thành `Gross Profit Amount` trong Power BI để không trùng tên với measure Gross Profit. Đây là khác biệt duy nhất về tên cột.

**Bảng `Product View`** chỉ có hai dòng, All products và Top 5, và không nối với bảng nào. Bảng chỉ lưu lựa chọn của nút Top 5 trên trang Product Performance, không chứa dữ liệu bán hàng.

**Measure** nằm trong bảng riêng `_Measures` và được giải thích trong [dax_measures.md](dax_measures.md).

## 7. Giới hạn

- Estimated Orders là số đơn suy luận (A6) và không cộng dồn giữa sản phẩm hoặc Division.
- Chỉ tiêu theo năm dương lịch và gồm cả Canada là giả định (A1, A2).
- Division và nhà máy lấy từ danh mục hiện tại. Mô hình không theo dõi thay đổi theo thời gian.
