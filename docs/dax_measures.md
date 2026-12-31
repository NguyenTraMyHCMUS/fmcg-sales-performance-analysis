# Measure DAX — FMCG Sales Performance Analysis

Tài liệu giải thích các measure của ba trang báo cáo. Định nghĩa nghiệp vụ nằm trong [kpi_definitions.md](kpi_definitions.md), mã nguồn nằm trong [_Measures.tmdl](../dashboard/FMCG_Sales_Performance.SemanticModel/definition/tables/_Measures.tmdl), kết quả đối chiếu nằm trong [data_validation.md](data_validation.md), phần Day 4 và Day 5. Mục 2–4 viết ở Day 4 cho trang Sales Overview. Mục 5 viết ở Day 5 cho hai trang Product Performance và Target Performance.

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
| 4 Sample size | Sample Warning | S1, B3 | Ghép hai ghi chú trên để hiển thị trên trang. Thêm “Small prior year” khi chỉ năm trước có dưới 30 dòng |
| 5 Orders (estimated) | Estimated Orders | O1 | Đếm phân biệt `Inferred Order Key` |
| 5 Orders (estimated) | Estimated AOV | O2 | Total Sales chia Estimated Orders |
| 5 Orders (estimated) | YoY Estimated Orders Growth %, YoY Estimated AOV Growth % | O3 | Như M5. Riêng AOV để trống khi kỳ này không có đơn hàng |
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
| Kỳ này bằng 0, kỳ trước có doanh số, ví dụ Fun Dip năm 2024 | −100%, kèm “Small sample”. Riêng YoY Estimated AOV Growth % để trống |

**Vì sao AOV khác doanh số:** không có đơn hàng thì doanh số là 0, nên −100% là đúng. AOV khi đó là 0 chia 0, tức là không xác định. DAX coi BLANK là 0 trong phép trừ, nên nếu không kiểm tra riêng, công thức sẽ báo AOV giảm 100%.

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

## 5. Trang Product Performance và Target Performance

### 5.1 Danh sách measure

| Folder | Measure | KPI | Cách tính |
| --- | --- | --- | --- |
| 3 Share | Gross Profit Share % | M9 | Gross Profit chia Scope Gross Profit |
| 3 Share | Product Rank | M10 | Thứ hạng theo Total Sales trong phạm vi chuẩn, bằng nhau thì xếp theo `Product ID` |
| 3 Share | Cumulative Sales Share % | M10 | Tỷ trọng của sản phẩm cộng mọi sản phẩm xếp trên |
| 3 Share | Top 5 Sales Share % | M10 | Tỷ trọng của năm sản phẩm bán nhiều nhất, xếp hạng lại theo từng phạm vi |
| 6 Margin analysis | Overall Margin % | Q6 | Biên chung của phạm vi chuẩn |
| 6 Margin analysis | Margin vs Overall (pp) | Q6 | Biên của sản phẩm trừ biên chung, theo điểm phần trăm |
| 6 Margin analysis | Margin Mix Effect (pp) | O4 | Ảnh hưởng của thay đổi cơ cấu sản phẩm đến biên chung |
| 6 Margin analysis | Margin Label | M4, B14 | Biên dưới dạng chữ, hiện “–” khi sản phẩm không có doanh số. Chỉ dùng để hiển thị trong bảng |
| 7 Target 2024 | Actual Sales 2024 | M11 | Doanh số cả năm 2024, gồm Hoa Kỳ và Canada |
| 7 Target 2024 | Sales Target 2024, Target Variance, Target Achievement %, Target Status | M12–M14, B5 | Chỉ có ở cấp Division hoặc toàn công ty |
| 7 Target 2024 | Bốn measure bắt đầu bằng Company | B11 | Giống M11–M14, nhưng luôn là toàn công ty |
| 7 Target 2024 | Share of Division % | Q10 | Doanh số của sản phẩm chia doanh số của chính Division đó |
| 7 Target 2024 | Sample Note 2024 | S1, B3 | Ghi chú cỡ mẫu cho phạm vi cố định của trang Target |
| 7 Target 2024 | Product Detail Scope | B11 | Dòng chữ cho biết phần chi tiết đang hiện Division nào. Chỉ dùng để hiển thị |
| 8 Cumulative 2024 | Cumulative Sales 2024 | O5 | Doanh số từ đầu năm đến hết tháng đang xét |
| 8 Cumulative 2024 | Annual Target Line 2024 | B8 | Đường ngang của biểu đồ Q11, luôn là chỉ tiêu cả năm |
| 8 Cumulative 2024 | Target Reached Month | Q11 | Tháng đầu tiên có lũy kế từ mức chỉ tiêu trở lên |
| 8 Cumulative 2024 | Cumulative Note 2024 | Q11, B3 | Phụ đề của từng biểu đồ lũy kế: mốc chỉ tiêu, tháng chạm mốc và cảnh báo cỡ mẫu. Chỉ dùng để hiển thị |
| Helpers (ẩn) | Scope Gross Profit | B13 | Mẫu số của Gross Profit Share % |
| Helpers (ẩn) | Below Overall Margin, Show Product | B10, B13 | Bộ lọc của danh sách Q6 và của nút Top 5 |
| Helpers (ẩn) | Fixed Scope Level, Target Level, Target Reference Level | B7, D7 | Kiểm tra cấp đang xét có hợp lệ không |
| Helpers (ẩn) | Actual for Target | M13, M14 | Doanh số dùng để so với chỉ tiêu, bỏ qua sản phẩm đang được bấm |

Q8 không cần measure mới: biểu đồ dùng `Factory` với Total Sales và Sales Share %.

### 5.2 Thứ hạng, tỷ trọng lũy kế và Top 5

```dax
VAR Products =
    CALCULATETABLE (
        ADDCOLUMNS ( VALUES ( DimProduct[Product ID] ), "@Sales", [Total Sales] ),
        REMOVEFILTERS ( DimProduct[Product ID], …, DimProduct[Unit Cost] ),
        ALLSELECTED ( DimDivision ),
        ALLSELECTED ( DimGeography )
    )
```

- **Bảng tạm** này liệt kê mọi sản phẩm trong phạm vi chuẩn kèm doanh số. Cả ba measure đều bắt đầu từ nó, nên thứ hạng không đổi khi bật Top 5, bấm vào nhà máy hoặc bấm vào sản phẩm khác.
- **Context transition:** `[Total Sales]` nằm trong `ADDCOLUMNS` được tính riêng cho từng sản phẩm, vì gọi một measure sẽ biến dòng đang duyệt thành bộ lọc.
- **Thứ hạng** là số sản phẩm có doanh số lớn hơn, cộng các sản phẩm bằng doanh số có `Product ID` nhỏ hơn hoặc bằng. Năm 2024, Everlasting Gobstopper và SweeTARTS cùng bán 30,00. Nếu không có quy tắc phụ, cả hai cùng hạng 10 và tỷ trọng lũy kế bị sai.
- **Không dùng `RANKX`** vì thứ hạng bằng nhau vẫn cần xử lý thêm, và Cumulative Sales Share % cần cùng một điều kiện để cộng dồn.
- Sản phẩm không có doanh số không có thứ hạng.
- **Dòng tổng luôn để trống**, kể cả khi bảng chỉ còn một sản phẩm. `SELECTEDVALUE` vẫn trả về sản phẩm đó ở dòng tổng, nên hai measure dùng thêm `ISINSCOPE` để kiểm tra đang ở dòng sản phẩm hay không.

**Nút All products / Top 5** đọc lựa chọn từ bảng `Product View` qua `SELECTEDVALUE`. Bảng này không nối với bảng nào, nên việc chọn không lọc dữ liệu. Biểu đồ dùng `Show Product = 1` làm bộ lọc để quyết định dòng nào được hiện.

### 5.3 Biên thấp hơn biên chung (Q6)

`Overall Margin %` chia hai measure phạm vi chuẩn cho nhau, nên không đổi khi bảng chỉ hiện các sản phẩm biên thấp. Năm 2024 là 65,90%, và chín sản phẩm nằm dưới mức này. `Below Overall Margin` làm tròn chênh lệch đến 10 chữ số trước khi so với 0, để phòng sai số của số thực khi hai biên bằng nhau. Trong các phạm vi đã thử, bước làm tròn này chưa làm thay đổi kết quả.

### 5.4 Margin Mix Effect (Q7)

```dax
( DIVIDE ( SalesNow, ScopeNow ) - DIVIDE ( SalesPrior, ScopePrior ) )
    * ( ProductMargin - OverallPrior ) * 100
```

- **Cách đọc:** sản phẩm có biên thấp mà tăng tỷ trọng sẽ kéo biên chung xuống. Lickable Wallpaper có biên 50%, tỷ trọng tăng từ 5,53% lên 6,22%, nên làm biên chung giảm 0,11 điểm phần trăm.
- **Dòng tổng** dùng `SUMX` cộng từng sản phẩm, và bằng đúng thay đổi của biên chung: −0,1390 trong năm 2024.
- **Dòng tổng chỉ hiện khi có đủ sản phẩm của phạm vi đang chọn.** Khi bật Top 5 hoặc bấm vào một nhà máy, tổng của nhóm còn lại không phải là biến động của biên chung, nên ô tổng để trống. Ví dụ, các sản phẩm của Secret Factory cộng lại là −0,16, trong khi biên chung chỉ giảm 0,14. Từng dòng sản phẩm vẫn giữ giá trị.
- **Phạm vi được tính trước bằng `VAR`, bên ngoài `SUMX`.** `ALLSELECTED` khó đoán khi nằm trong vòng lặp, nên không gọi ở đó.
- **Sản phẩm chỉ bán ở một trong hai năm** lấy biên của năm có bán, qua `COALESCE`. Vì vậy Fun Dip năm 2024 vẫn có ảnh hưởng 0,0085.
- **Để trống** khi không chọn đúng một năm, khi là năm 2021, hoặc khi phạm vi đang chọn không có doanh số ở một trong hai kỳ.

### 5.5 Chỉ tiêu (Q9, Q10)

**Phân biệt cấp đang xét với bộ lọc.** Đây là điểm quan trọng nhất của nhóm measure này.

| Tình huống | Kết quả | Lý do |
| --- | --- | --- |
| Tháng, quý, năm, khu vực hoặc sản phẩm **nằm trên dòng, cột hoặc trục** của biểu đồ | Chỉ tiêu để trống | Không phân bổ chỉ tiêu xuống các cấp này (D7) |
| Year, Country, Region hoặc sản phẩm **được chọn ở nơi khác** | Số không đổi | Phạm vi trang Target cố định (B11) |

`ISINSCOPE` phân biệt được hai tình huống: hàm chỉ trả về TRUE khi cột đang được dùng để chia nhóm trong biểu đồ. `ISFILTERED` trả về TRUE ở cả hai, nên không dùng được. `Target Level` kiểm tra mọi cột của DimDate, DimGeography và DimProduct.

- **Cùng phạm vi ở hai vế:** thực tế và chỉ tiêu đều là cả năm 2024, gồm Hoa Kỳ và Canada. `Actual for Target` bỏ sản phẩm đang được bấm, nên không có trường hợp lấy doanh số một sản phẩm so với chỉ tiêu của cả Division.
- **Measure Company** gỡ bộ lọc Division bằng `REMOVEFILTERS`. Đây là lớp bảo vệ thứ hai của B11, bên cạnh việc tắt tương tác trên trang. Chọn Sugar, bốn thẻ vẫn là 46.968,11, 45.000, +1.968,11 và 104,37%.
- **Biểu đồ ba Division vẫn cần tắt tương tác** với slicer Division. Division vừa nằm trên trục vừa nằm trong slicer, nên DAX không tách được hai vai trò này, giống trường hợp Year ở B12.
- **Mức hoàn thành** là tổng chia tổng: 104,37%. Trung bình ba Division cho 92,38%, là kết quả sai.
- **Share of Division %** bỏ mọi bộ lọc sản phẩm rồi đưa lại Division của dòng đang xét bằng `VALUES ( DimProduct[Division] )`. Kazookles chiếm 8,99% của Other, trong khi Sales Share % của nó là 0,66% toàn công ty. Dòng tổng để trống khi có nhiều Division, vì không có một mẫu số chung.

### 5.6 Lũy kế 2024 (Q11)

- `Cumulative Sales 2024` tìm ngày cuối của tháng đang xét trong năm 2024 rồi cộng từ ngày 1 tháng 1 đến ngày đó. Tháng không có giao dịch vẫn giữ giá trị của tháng trước, ví dụ Sugar tháng 2.
- `Annual Target Line 2024` là measure duy nhất hiện chỉ tiêu trên trục tháng. Mọi tháng có cùng một giá trị là chỉ tiêu cả năm, nên đây là đường mốc, không phải chỉ tiêu tháng (B8). Chỉ dùng trong biểu đồ này.
- `Target Reached Month` duyệt 12 tháng và lấy tháng nhỏ nhất đạt mốc: Chocolate là Oct 2024, Other là Nov 2024, Sugar là “Not reached in 2024”.
- **Trục thời gian** của ba biểu đồ dùng `Month Start` với bộ lọc năm 2024 đặt sẵn trong từng biểu đồ. Trục ngày liên tục hiện đủ 12 tháng trong khung hẹp, còn trục tên tháng buộc phải cuộn ngang.

### 5.7 Cho người xem biết phần chi tiết đang lọc theo gì

Slicer Division và biểu đồ Actual vs target cùng lọc bảng sản phẩm. Power BI lấy phần giao của hai lựa chọn, nên có hai tình huống dễ gây hiểu nhầm:

- Chỉ bấm Sugar trên biểu đồ: slicer vẫn ghi “All”, trong khi bảng chỉ còn sản phẩm của Sugar.
- Slicer chọn Chocolate, biểu đồ chọn Sugar: phần giao rỗng, bảng trống.

`Product Detail Scope` đọc số Division còn lại trong ngữ cảnh lọc và được dùng làm tiêu đề động của bảng. Kết quả là “Showing all Divisions, 15 products”, “Showing only Sugar, 6 products” hoặc “No match: the slicer and the chart select different Divisions. Clear one.”

## 6. Giới hạn

- Ba measure `Product Rank`, `Cumulative Sales Share %` và `Top 5 Sales Share %` đều dựng lại bảng tạm ở mục 5.2. Với 15 sản phẩm, truy vấn của cả bảng sản phẩm mất khoảng 0,15 giây trên máy phát triển, nên ưu tiên dễ đọc hơn tối ưu.
- Margin Mix Effect chỉ đúng khi biên của từng sản phẩm không đổi giữa hai năm, như trong dữ liệu hiện tại.
- Biên và AOV không tính được sẽ trả về trống. Trên thẻ KPI, ký hiệu “–” theo B14 được đặt trong định dạng (Show blank as), nên measure vẫn trả về số hoặc trống. Bảng không có tùy chọn này, nên cột Margin của bảng sản phẩm dùng `Margin Label`. Measure này trả về chữ, không dùng để tính tiếp hoặc sắp xếp. Các ô không tính được khác trong bảng để trống.
- `YoY Sample Note` dựa trên số dòng bán hàng, dùng chung cho mọi chỉ số tăng trưởng.
- Estimated Orders dùng khóa suy luận (A6).
