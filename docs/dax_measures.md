# Measure DAX — FMCG Sales Performance Analysis

Tài liệu giải thích các measure dùng cho trang Sales Overview. Định nghĩa nghiệp vụ nằm trong [kpi_definitions.md](kpi_definitions.md), mã nguồn nằm trong [_Measures.tmdl](../dashboard/FMCG_Sales_Performance.SemanticModel/definition/tables/_Measures.tmdl), kết quả đối chiếu nằm trong [data_validation.md](data_validation.md), phần Day 4. Measure của hai trang Product Performance và Target Performance sẽ được bổ sung ở Day 5.

## 1. Tổ chức

- Mọi measure nằm trong bảng riêng `_Measures`, chia theo display folder. Bảng chỉ có một cột ẩn vì mỗi bảng cần ít nhất một cột.
- Các cột số của FactSales được ẩn. Người dựng báo cáo chỉ thấy measure, nên không vô tình dùng cách cộng mặc định của cột.
- Cột `Gross Profit` của SQL được đổi tên thành `Gross Profit Amount` trong Power BI, vì KPI đã dùng tên Gross Profit.
- Khi viết DAX, cột luôn kèm tên bảng (`FactSales[Sales]`), measure thì không (`[Total Sales]`).

## 2. Danh sách measure

| Folder | Measure | KPI | Cách tính |
| --- | --- | --- | --- |
| 1 Sales | Total Sales | M1 | Tổng `Sales` |
| 1 Sales | Total Units | M2 | Tổng `Units` |
| 1 Sales | Gross Profit | M3 | Tổng `Gross Profit Amount` |
| 1 Sales | Gross Profit Margin % | M4 | Gross Profit chia Total Sales |
| 2 Growth | YoY Sales Growth % | M5 | So Total Sales với cùng kỳ năm trước |
| 2 Growth | YoY Units Growth % | M6 | Tương tự với Total Units |
| 2 Growth | YoY Gross Profit Growth % | M7 | Tương tự với Gross Profit |
| 3 Share | Sales Share % | M8 | Total Sales chia Scope Sales |
| 4 Sample size | Sales Lines | S1 | Số dòng của FactSales |
| 4 Sample size | Sample Note | S1, B3 | “No sales in period” khi không có dòng nào, “Small sample” khi dưới 30 dòng |
| 4 Sample size | YoY Sample Note | S1, B3 | “Small sample” khi kỳ này hoặc kỳ trước có dưới 30 dòng |
| 4 Sample size | Sample Warning | S1, B3 | Ghép hai ghi chú trên để hiển thị trên trang. Thêm “Small prior-year sample” khi chỉ năm trước có dưới 30 dòng |
| 5 Orders (estimated) | Estimated Orders | O1 | Đếm phân biệt `Inferred Order Key` |
| 5 Orders (estimated) | Estimated AOV | O2 | Total Sales chia Estimated Orders |
| 5 Orders (estimated) | YoY Estimated Orders Growth %, YoY Estimated AOV Growth % | O3 | Như M5 |
| Helpers (ẩn) | Valid Scope | – | Còn ít nhất một ngày và một sản phẩm trong phạm vi lọc hay không |
| Helpers (ẩn) | Scope Sales | B13 | Mẫu số của Sales Share % |

## 3. Cách hoạt động

### 3.1 Phân biệt 0 và trống

```dax
Valid Scope = NOT ISEMPTY ( DimDate ) && NOT ISEMPTY ( DimProduct )

Total Sales = IF ( [Valid Scope], SUM ( FactSales[Sales] ) + 0 )
```

`SUM` trả về BLANK khi không có dòng nào. Cộng thêm 0 biến BLANK thành 0, đúng với B14: Fun Dip năm 2024 có doanh số 0. `Valid Scope` giữ kết quả trống trong hai trường hợp mà số 0 là sai:

- **Kỳ nằm ngoài 2021–2024.** Nhờ vậy năm 2021 không có “năm trước bằng 0”.
- **Sản phẩm không thuộc Division đang xét.** Nếu luôn cộng 0, bảng Division – sản phẩm sẽ hiện 45 dòng thay vì 15, với những dòng vô nghĩa như Sugar – Kazookles.

### 3.2 Tỷ lệ

```dax
Gross Profit Margin % = DIVIDE ( [Gross Profit], [Total Sales] )
```

Measure được tính lại ở từng ô, kể cả dòng tổng, nên biên luôn là tổng chia tổng: 65,91% trên toàn bộ dữ liệu. Lấy trung bình biên của từng dòng bán hàng cho 66,51%, là kết quả sai. `DIVIDE` trả về BLANK khi mẫu số bằng 0 hoặc trống.

`Estimated AOV` đổi doanh số sang số thực trước khi chia. Tiền chia cho số nguyên trong DAX cho kết quả kiểu tiền, chỉ giữ bốn chữ số lẻ, và sai số đó đi tiếp vào tỷ lệ tăng trưởng.

### 3.3 Tăng trưởng so với năm trước

```dax
YoY Sales Growth % =
VAR CurrentValue = [Total Sales]
RETURN
    IF (
        HASONEVALUE ( DimDate[Year] ),
        VAR PriorValue =
            CALCULATE ( [Total Sales], SAMEPERIODLASTYEAR ( DimDate[Date] ) )
        RETURN
            DIVIDE ( CurrentValue - PriorValue, PriorValue )
    )
```

`SAMEPERIODLASTYEAR` lùi các ngày đang xét một năm. `CALCULATE` thay bộ lọc ngày bằng kỳ đó và giữ nguyên Country, Region, Division.

| Ngữ cảnh | Kết quả |
| --- | --- |
| Một năm, hoặc quý và tháng trong một năm | Tính bình thường |
| Năm 2021 | Trống, vì không có dữ liệu năm 2020 |
| Chọn nhiều năm hoặc không chọn năm | Trống, vì không có một “năm trước” duy nhất |
| Kỳ trước bằng 0, ví dụ Nerds năm 2024 | Trống |
| Kỳ này bằng 0, kỳ trước có doanh số, ví dụ Fun Dip năm 2024 | −100%, kèm “Small sample” |

### 3.4 Tỷ trọng và mẫu số

```dax
Scope Sales =
CALCULATE (
    [Total Sales],
    REMOVEFILTERS ( DimProduct[Product ID], …, DimProduct[Unit Cost] ),
    ALLSELECTED ( DimDivision ),
    ALLSELECTED ( DimGeography )
)
```

- `REMOVEFILTERS` trên **từng cột** của DimProduct bỏ sản phẩm, nhà máy, Top N và sản phẩm được bấm ở biểu đồ khác.
- `ALLSELECTED` bỏ Region hoặc Division của dòng đang xét, nhưng giữ lựa chọn trong slicer.
- DimDate không bị động đến, nên mỗi năm, quý hoặc tháng có mẫu số riêng.

Hai cách viết gần giống nhưng sai, đã được thử trên mô hình:

| Cách viết | Vì sao sai | Kết quả sai |
| --- | --- | --- |
| `REMOVEFILTERS ( DimProduct )` | Bảng DimProduct kéo theo DimDivision ở phía “một” (expanded table), nên bộ lọc Division của người dùng cũng bị xóa | Chọn Chocolate, năm 2024: năm sản phẩm cộng lại 92,36% thay vì 100% |
| `ALLSELECTED ( DimProduct )` | Vẫn giữ bộ lọc Top N của biểu đồ | Top 5 năm 2024 cộng lại 100% thay vì 92,36% |

### 3.5 Đơn hàng ước tính

`DISTINCTCOUNT` đếm lại ở từng ô. Năm 2024 có 1.723 đơn, trong khi cộng ba Division cho 1.805 và cộng 15 sản phẩm cho 2.844, vì một đơn có thể nằm ở nhiều nhóm. Dòng tổng của Power BI hiển thị đúng 1.723.

## 4. Biểu đồ mùa vụ (B12)

**Phương án:** biểu đồ dùng `Month Short Name` làm trục, `Year` làm chú giải và `[Total Sales]` làm giá trị. Tương tác từ slicer Year đến biểu đồ này được đặt là **None** (Format > Edit interactions). Slicer Country, Region và Division vẫn tác động bình thường.

**Vì sao không dùng measure riêng:** cùng cột `Year` vừa nằm ở slicer vừa ở chú giải. Measure xóa bộ lọc Year sẽ xóa luôn năm của từng đường, làm bốn đường trùng nhau. Muốn làm bằng DAX phải thêm một bảng năm không nối với mô hình, phức tạp hơn cần thiết.

**Đã kiểm tra:** khi không có bộ lọc Year, truy vấn của biểu đồ trả về đủ 48 điểm và khớp SQL. Nếu slicer Year vẫn tác động, biểu đồ chỉ còn 12 điểm của một năm. Trên trang thật, biểu đồ giữ đủ bốn đường khi chọn từng năm, hai năm hoặc bỏ chọn năm.

**Lưu ý:** không đặt bộ lọc Year ở cấp trang hoặc cấp báo cáo. Edit interactions không chặn được các bộ lọc đó.

## 5. Giới hạn

- Biên và AOV không tính được sẽ trả về trống. Ký hiệu “–” theo B14 được đặt trong định dạng của thẻ KPI (Show blank as), nên measure vẫn trả về số hoặc trống, không trả về chữ. Bảng không có tùy chọn này, nên ô không tính được trong bảng để trống.
- `YoY Sample Note` dựa trên số dòng bán hàng, dùng chung cho mọi chỉ số tăng trưởng.
- Estimated Orders dùng khóa suy luận (A6).
