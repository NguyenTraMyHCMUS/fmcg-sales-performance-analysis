# Định nghĩa KPI — FMCG Sales Performance Analysis

**Trạng thái:** đã được người dùng xác nhận ngày 2026-12-31.

Tài liệu định nghĩa cách tính từng KPI trước khi triển khai bằng SQL và DAX. Câu hỏi Q1–Q11 và quyết định B1–B14 nằm trong [business_requirements.md](business_requirements.md). Quyết định D1–D10, giả định A1–A6 và hạn chế L1–L11 nằm trong [data_profiling.md](data_profiling.md), mục 10. Ý nghĩa từng trường nằm trong [data_dictionary.md](data_dictionary.md).

## 1. Danh mục KPI

**Bắt buộc** là KPI cần để trả lời một câu hỏi Must. **Tùy chọn** là KPI chỉ phục vụ câu hỏi Should.

| Mã | Tên KPI | Loại | Cộng dồn được? | Câu hỏi | Trang |
| --- | --- | --- | --- | --- | --- |
| M1 | Total Sales | Bắt buộc | Có | Q1, Q2, Q3, Q5, Q6, Q8 | Sales Overview, Product Performance |
| M2 | Total Units | Bắt buộc | Có | Q1 | Sales Overview |
| M3 | Gross Profit | Bắt buộc | Có | Q1, Q5 | Sales Overview, Product Performance |
| M4 | Gross Profit Margin % | Bắt buộc | **Không** | Q6, Q7 | Sales Overview, Product Performance |
| M5 | YoY Sales Growth % | Bắt buộc | **Không** | Q1, Q3 | Sales Overview |
| M6 | YoY Units Growth % | Bắt buộc | **Không** | Q1 | Sales Overview |
| M7 | YoY Gross Profit Growth % | Bắt buộc | **Không** | Q1 | Sales Overview |
| M8 | Sales Share % | Bắt buộc | Có, khi cùng mẫu số | Q3, Q5, Q6 | Sales Overview, Product Performance |
| M9 | Gross Profit Share % | Bắt buộc | Có, khi cùng mẫu số | Q5 | Product Performance |
| M10 | Cumulative Sales Share % | Bắt buộc | **Không** | Q5 | Product Performance |
| M11 | Actual Sales 2024 | Bắt buộc | Có | Q9, Q10 | Target Performance |
| M12 | Sales Target 2024 | Bắt buộc | Có, giữa các Division | Q9, Q11 | Target Performance |
| M13 | Target Variance | Bắt buộc | Có, giữa các Division | Q9 | Target Performance |
| M14 | Target Achievement % | Bắt buộc | **Không** | Q9 | Target Performance |
| S1 | Sales Lines | Hỗ trợ | Có | Cảnh báo cỡ mẫu nhỏ | Cả ba trang |
| O1 | Estimated Orders | Tùy chọn | **Không**, giữa sản phẩm, Division, nhà máy | Q4 | Sales Overview |
| O2 | Estimated AOV | Tùy chọn | **Không** | Q4 | Sales Overview |
| O3 | YoY Estimated Orders Growth %, YoY Estimated AOV Growth % | Tùy chọn | **Không** | Q4 | Sales Overview |
| O4 | Margin Mix Effect (pp) | Tùy chọn | Có, giữa các sản phẩm | Q7 | Product Performance |
| O5 | Cumulative Sales 2024 | Tùy chọn | **Không**, giữa các tháng | Q11 | Target Performance |

Q8 không cần KPI riêng. Câu hỏi này dùng Total Sales theo nhà máy của danh mục sản phẩm.

## 2. Quy tắc chung

Các quy tắc này áp dụng cho mọi KPI, trừ khi phần riêng của KPI ghi khác.

| Chủ đề | Quy tắc |
| --- | --- |
| Dữ liệu tính | Toàn bộ 10.194 dòng của `Candy_Sales`, gồm 313 dòng nghi trùng (D2) và hai đơn có địa lý bất thường. |
| Thời gian | Theo `Order Date` (D1), năm dương lịch. |
| Division và Factory | Lấy từ `Candy_Products` qua `Product ID` (D4, D10). |
| Bộ lọc của Sales Overview và Product Performance | KPI thay đổi theo bốn bộ lọc nghiệp vụ: Year, Country, Region và Division. Mặc định là năm 2024 (B2). Ngoại lệ: biểu đồ so sánh tháng của Q2 luôn hiển thị cả bốn năm (B12). |
| Bộ lọc của Target Performance | Cố định năm 2024, gồm Hoa Kỳ và Canada (B6). Chọn Division chỉ thay đổi phần chi tiết sản phẩm, không thay đổi KPI toàn công ty hoặc biểu đồ ba Division (B11). |
| Mẫu số và đường chuẩn | Giữ bốn bộ lọc nghiệp vụ. Bỏ qua sản phẩm đang xét, Top N, danh sách biên thấp và cross-filter theo sản phẩm (B13, mục 3.3). |
| Giá trị thiếu | Các trường dùng để tính KPI hiện không có ô trống. Nếu sau này có, ghi nhận và xử lý ở bước kiểm tra dữ liệu, không tự thay bằng 0. |
| Không phát sinh giao dịch trong kỳ | Khi kỳ nằm trong phạm vi dữ liệu 2021–2024, các KPI cộng dồn và Estimated Orders bằng 0. Biên lợi nhuận và AOV để trống (B14, mục 3.6). |
| Kỳ nằm ngoài 2021–2024 | Mọi KPI để trống, vì không có dữ liệu để kết luận. |
| Mẫu số bằng 0 hoặc trống | KPI dạng tỷ lệ để trống, không hiển thị 0% hoặc vô cực. |
| Dòng tổng của KPI không cộng dồn | Tính lại từ dữ liệu gốc trong phạm vi tổng. Không cộng và không lấy trung bình các dòng con. |
| Đơn vị tiền | Theo đơn vị của nguồn, không kèm ký hiệu tiền tệ (D6). |
| Làm tròn | Chỉ làm tròn khi hiển thị: tiền 2 chữ số lẻ, phần trăm 1–2 chữ số lẻ. Không làm tròn ở bước trung gian. |
| Cỡ mẫu nhỏ | Khi Sales Lines dưới 30, hoặc kỳ so sánh của KPI tăng trưởng có dưới 30 dòng, hiển thị cảnh báo khi diễn giải. Đây không phải tiêu chuẩn kiểm định thống kê, và dữ liệu vẫn được giữ trong mọi phép tính (B3). |

## 3. KPI bắt buộc

### 3.1 Doanh số và lợi nhuận gộp (M1–M4)

| | M1 Total Sales | M2 Total Units | M3 Gross Profit | M4 Gross Profit Margin % |
| --- | --- | --- | --- | --- |
| **Ý nghĩa** | Tổng giá trị bán hàng | Tổng số đơn vị bán ra | Phần còn lại của doanh số sau chi phí sản xuất | Tỷ lệ doanh số giữ lại được sau chi phí sản xuất |
| **Công thức** | `SUM(Sales)` | `SUM(Units)` | `SUM(Gross Profit)` | `SUM(Gross Profit) / SUM(Sales)` |
| **Nguồn** | `Candy_Sales.Sales` | `Candy_Sales.Units` | `Candy_Sales.Gross Profit` | `Candy_Sales.Gross Profit`, `Candy_Sales.Sales` |
| **Cấp tổng hợp** | Mọi cấp: thời gian, địa lý, Division, sản phẩm, nhà máy | Như M1 | Như M1 | Mọi cấp, nhưng luôn tính lại từ hai tổng |
| **Thiếu hoặc mẫu số 0** | Bằng 0 khi không phát sinh giao dịch (mục 3.6) | Như M1 | Như M1 | Để trống khi Total Sales bằng 0 hoặc trống |
| **Giả định và hạn chế** | Không có thông tin thuế, chiết khấu, hoàn trả (L5) | Cộng đơn vị của các sản phẩm khác nhau, nên chỉ phản ánh sản lượng chung | Chỉ trừ chi phí sản xuất. `Gross Profit = Sales − Cost` đúng trên cả 10.194 dòng | Biên của từng sản phẩm là hằng số vì giá và chi phí không đổi. Biên tổng chỉ thay đổi do cơ cấu sản phẩm |

**Biên lợi nhuận ở cấp tổng hợp.** Biên phải lấy tổng lợi nhuận gộp chia tổng doanh số. Cách này tự động cho sản phẩm bán nhiều có trọng số lớn hơn. Kết quả kiểm tra trên toàn bộ dữ liệu:

| Cách tính | Kết quả |
| --- | ---: |
| **`SUM(Gross Profit) / SUM(Sales)` (đúng)** | **65,91%** |
| Trung bình biên của 10.194 dòng (sai) | 66,51% |
| Trung bình biên của 3 Division (sai) | 60,17% |
| Trung bình biên của 15 sản phẩm (sai) | 57,39% |

### 3.2 Tăng trưởng so với năm trước (M5–M7)

| | M5 YoY Sales Growth % | M6 YoY Units Growth % | M7 YoY Gross Profit Growth % |
| --- | --- | --- | --- |
| **Ý nghĩa** | Doanh số thay đổi bao nhiêu so với cùng kỳ năm trước | Sản lượng thay đổi bao nhiêu | Lợi nhuận gộp thay đổi bao nhiêu |
| **Công thức** | `(Total Sales kỳ này − cùng kỳ năm trước) / cùng kỳ năm trước` | Tương tự với Total Units | Tương tự với Gross Profit |
| **Nguồn** | M1, `Order Date` | M2, `Order Date` | M3, `Order Date` |

- **Cấp tổng hợp:** năm, quý hoặc tháng. Theo Region ưu tiên năm hoặc quý, vì 47/192 ô Region–tháng có dưới 30 dòng.
- **Ngữ cảnh bộ lọc:** kỳ trước giữ nguyên các bộ lọc Country, Region và Division, chỉ lùi thời gian một năm. KPI chỉ hiển thị khi đúng một năm được chọn.
- **Thiếu hoặc mẫu số 0:** để trống khi kỳ trước bằng 0 hoặc nằm ngoài phạm vi dữ liệu. Vì vậy năm 2021 luôn để trống. Nếu kỳ trước có doanh số nhưng kỳ này không phát sinh, kết quả là −100%, kèm cảnh báo cỡ mẫu nhỏ nếu kỳ trước có dưới 30 dòng.
- **Hạn chế:** giá không đổi, nên tăng trưởng doanh số và sản lượng của cùng một sản phẩm luôn bằng nhau. Hai chỉ số chỉ khác nhau khi gộp nhiều sản phẩm.

### 3.3 Tỷ trọng và mức độ tập trung (M8–M10)

| | M8 Sales Share % | M9 Gross Profit Share % | M10 Cumulative Sales Share % |
| --- | --- | --- | --- |
| **Ý nghĩa** | Phần đóng góp của một nhóm vào tổng doanh số | Phần đóng góp vào tổng lợi nhuận gộp | Bao nhiêu phần trăm doanh số đến từ các sản phẩm bán chạy nhất |
| **Công thức** | `Total Sales của nhóm / Total Sales của phạm vi chuẩn` | `Gross Profit của nhóm / Gross Profit của phạm vi chuẩn` | Tổng Sales Share % của sản phẩm đang xét và mọi sản phẩm xếp trên |
| **Nguồn** | M1 | M3 | M8 |
| **Cấp tổng hợp** | Region, Division, sản phẩm, nhà máy | Division, sản phẩm | Chỉ sản phẩm |

**Phạm vi chuẩn (B13)** là mọi giao dịch thỏa các bộ lọc nghiệp vụ người dùng đang chọn: Year, Country, Region và Division. Phạm vi này dùng làm mẫu số của M8, M9 và M10, và làm biên chung của Q6.

| Ngữ cảnh | Có thay đổi phạm vi chuẩn? |
| --- | --- |
| Bộ lọc Year, Country, Region, Division do người dùng chọn | **Có** |
| Quý hoặc tháng, nếu biểu đồ đang chia theo thời gian | **Có**, mỗi kỳ có mẫu số riêng |
| Sản phẩm, Division, Region hoặc nhà máy đang nằm trên một dòng hay cột của biểu đồ | Không |
| Bộ lọc Top N của biểu đồ | Không |
| Danh sách sản phẩm có biên thấp của Q6 | Không |
| Bấm vào một sản phẩm hoặc nhà máy ở biểu đồ khác (cross-filter) | Không |
| Bấm vào một Year, Country, Region hoặc Division ở biểu đồ khác | **Có**, giống như dùng bộ lọc, để tử số và mẫu số cùng phạm vi |

- **Ví dụ:** khi người dùng lọc Division bằng Chocolate, tỷ trọng năm sản phẩm Chocolate cộng lại bằng 100%. Khi chỉ hiển thị Top 5 của năm 2024, năm tỷ trọng cộng lại bằng 92,36%, không phải 100%.
- **Thứ tự của M10:** xếp hạng trên **toàn bộ sản phẩm** trong phạm vi chuẩn theo Total Sales giảm dần. Khi bằng nhau, xếp theo `Product ID` để kết quả luôn ổn định. Top N chỉ quyết định số dòng được hiển thị.
- **Top 5 Sales Share %** là M10 tại hạng 5 của phạm vi chuẩn. Top 5 được xếp hạng lại khi Year, Country, Region hoặc Division thay đổi. Phạm vi có từ năm sản phẩm có doanh số trở xuống cho kết quả 100%. Để trống khi phạm vi không có doanh số.
- **Thiếu hoặc mẫu số 0:** để trống khi tổng của phạm vi chuẩn bằng 0 hoặc trống. Sản phẩm không phát sinh doanh số có tỷ trọng 0% và không được xếp hạng ở M10.
- **Hiển thị:** tiêu đề hoặc chú thích của biểu đồ nêu rõ mẫu số.

Kiểm tra trên năm 2024 cho thấy mức sai lệch nếu mẫu số bị Top N thay đổi:

| Sản phẩm | Sales Share % (đúng) | Cumulative Sales Share % | Nếu mẫu số chỉ gồm Top 5 (sai) |
| --- | ---: | ---: | ---: |
| Wonka Bar - Triple Dazzle Caramel | 20,30% | 20,30% | 21,97% |
| Wonka Bar -Scrumdiddlyumptious | 19,81% | 40,11% | 21,45% |
| Wonka Bar - Milk Chocolate | 18,63% | 58,74% | 20,18% |
| Wonka Bar - Fudge Mallows | 17,05% | 75,80% | 18,46% |
| Wonka Bar - Nutty Crunch Surprise | 16,56% | 92,36% | 17,93% |

**Lưu ý cho Day 4–5:** trong DAX, `ALLSELECTED` có thể vẫn giữ bộ lọc Top N của biểu đồ và lựa chọn sản phẩm từ biểu đồ khác, nên không dựa vào riêng hàm này. Cần gỡ ngữ cảnh sản phẩm một cách tường minh và kiểm tra lại bằng bảng này.

### 3.4 Chỉ tiêu năm 2024 (M11–M14)

| | M11 Actual Sales 2024 | M12 Sales Target 2024 | M13 Target Variance | M14 Target Achievement % |
| --- | --- | --- | --- | --- |
| **Ý nghĩa** | Doanh số thực tế dùng để so với chỉ tiêu | Chỉ tiêu doanh số cả năm | Vượt (dương) hoặc hụt (âm) bao nhiêu so với chỉ tiêu | Đạt bao nhiêu phần trăm chỉ tiêu |
| **Công thức** | `SUM(Sales)` với `Order Date` từ 2024-01-01 đến 2024-12-31 | `SUM(Target)` | `Actual Sales 2024 − Sales Target 2024` | `Actual Sales 2024 / Sales Target 2024` |
| **Nguồn** | `Candy_Sales.Sales`, `Candy_Products.Division` | `Candy_Targets.Target` | M11, M12 | M11, M12 |
| **Cấp tổng hợp** | Công ty, Division, sản phẩm | **Chỉ Division hoặc toàn công ty** | **Chỉ Division hoặc toàn công ty** | **Chỉ Division hoặc toàn công ty** |
| **Thiếu hoặc mẫu số 0** | Bằng 0 nếu Division có chỉ tiêu nhưng không có giao dịch | Để trống nếu Division không có chỉ tiêu | Để trống nếu không có chỉ tiêu | Để trống nếu chỉ tiêu trống hoặc bằng 0 |

- **Ngữ cảnh bộ lọc:** luôn là cả năm 2024, gồm Hoa Kỳ và Canada. Thẻ KPI toàn công ty và biểu đồ so sánh ba Division không phản ứng với việc chọn Division hoặc bấm vào biểu đồ khác (B11). Chỉ M11 ở phần chi tiết sản phẩm thay đổi theo Division được chọn. Ma trận tương tác nằm trong [business_requirements.md](business_requirements.md), mục 5.1. M12–M14 để trống nếu bị đặt vào ngữ cảnh sản phẩm, tháng, quý, quốc gia, khu vực hoặc nhà máy. Không phân bổ chỉ tiêu xuống các cấp này (D7).
- **Dòng tổng của M14:** tổng thực tế chia tổng chỉ tiêu, bằng 104,37%. Lấy trung bình ba Division cho 92,38%, là kết quả sai.
- **Share of Division %** ở phần chi tiết sản phẩm là M11 của sản phẩm chia M11 của chính Division đó. Mẫu số này khác với M8. Để trống ở dòng tổng khi có nhiều Division.
- **Trạng thái:** Achieved khi M14 từ 100% trở lên, Not Achieved khi dưới 100% (B5). So sánh trên giá trị chưa làm tròn.
- **Quy tắc hiển thị:** không trình bày mức hoàn thành của toàn công ty tách rời khỏi ba Division. Phần vượt của Division này có thể che phần hụt của Division khác.
- **Giả định:** năm dương lịch (A1), gồm cả Canada (A2), cùng đơn vị tiền (A3) và cùng cách phân loại Division (A4).
- **Hạn chế:** cơ cấu chỉ tiêu khác xa cơ cấu bán hàng, rõ nhất ở Sugar (L11). Kết quả cần được trình bày kèm điểm này.

### 3.5 Chỉ số hỗ trợ (S1)

**Sales Lines** là số dòng của `Candy_Sales` trong phạm vi lọc, đếm theo `Row ID`. Chỉ số này dùng để kích hoạt cảnh báo cỡ mẫu nhỏ và không phải số đơn hàng. Khi bằng 0, hiển thị trạng thái “No sales in period” thay cho cảnh báo cỡ mẫu nhỏ.

### 3.6 Sản phẩm không phát sinh doanh số (B14)

Danh mục luôn có đủ 15 sản phẩm, kể cả khi một sản phẩm không có giao dịch trong phạm vi đang xét. Danh sách sản phẩm lấy từ `Candy_Products`, không lấy từ các dòng bán hàng. Nếu người dùng lọc Division, danh sách gồm mọi sản phẩm của Division đó.

| | Không phát sinh doanh số | Thiếu dữ liệu |
| --- | --- | --- |
| **Nhận biết** | Kỳ nằm trong 2021–2024, sản phẩm có trong danh mục và không có dòng bán hàng nào | Dòng bán hàng có ô trống, `Product ID` không khớp danh mục, hoặc kỳ nằm ngoài 2021–2024 |
| **Hiện trạng** | Có, xem bảng bên dưới | Không có trường hợp nào trong dữ liệu nguồn |
| **Total Sales, Total Units, Gross Profit, Sales Lines, Estimated Orders** | 0 | Để trống, ghi nhận ở bước kiểm tra dữ liệu |
| **Sales Share %, Gross Profit Share %** | 0% | Để trống |
| **Gross Profit Margin %, Estimated AOV** | Để trống, hiển thị “–” | Để trống |
| **Nhãn trạng thái** | No sales in period | Data unavailable |

- **Không tính biên thực tế khi không có doanh số.** Không hiển thị 0% và không thay bằng biên suy ra từ giá và chi phí danh mục. Sản phẩm này không nằm trong danh sách Q6 của kỳ đó.
- **Không suy đoán nguyên nhân.** Nguồn không có ngày ra mắt hoặc ngày ngừng bán, nên chỉ kết luận là không ghi nhận giao dịch.

| Năm | Sản phẩm không phát sinh doanh số |
| --- | --- |
| 2021 | Fun Dip, Everlasting Gobstopper, Hair Toffee |
| 2022 | Fun Dip, Everlasting Gobstopper, Hair Toffee, Nerds |
| 2023 | Nerds |
| 2024 | Fun Dip |

**Ví dụ Fun Dip năm 2024:** Total Sales bằng 0, Sales Share % bằng 0%, Gross Profit Margin % hiển thị “–”. YoY Sales Growth % là −100% kèm cảnh báo cỡ mẫu nhỏ, vì năm 2023 sản phẩm chỉ có 3 dòng bán hàng.

## 4. KPI tùy chọn

### 4.1 Đơn hàng ước tính (O1–O3)

| | O1 Estimated Orders | O2 Estimated AOV | O3 YoY của O1 và O2 |
| --- | --- | --- | --- |
| **Ý nghĩa** | Số đơn hàng ước tính | Doanh số trung bình mỗi đơn ước tính | Đơn hàng và giá trị đơn thay đổi thế nào so với cùng kỳ |
| **Công thức** | Đếm phân biệt Inferred Order Key | `Total Sales / Estimated Orders` | Như M5, áp dụng cho O1 và O2 |
| **Nguồn** | `Order ID` bỏ phần `-<Product ID>` ở cuối (D3) | M1, O1 | O1, O2, `Order Date` |
| **Cấp tổng hợp** | Mọi cấp, nhưng luôn đếm lại ở từng cấp | Mọi cấp, tính lại từ hai tổng | Năm hoặc quý |
| **Thiếu hoặc mẫu số 0** | Bằng 0 khi không phát sinh giao dịch | Để trống khi O1 bằng 0 hoặc trống | Như M5. Riêng YoY của O2 để trống khi kỳ này không có đơn, vì O2 không xác định |

**Tính không cộng dồn.** Một đơn chứa nhiều sản phẩm được đếm ở từng sản phẩm và từng Division có mặt trong đơn.

| Cách tính Estimated Orders | Toàn bộ | Năm 2024 |
| --- | ---: | ---: |
| **Đếm phân biệt trên toàn phạm vi (đúng)** | **5.111** | **1.723** |
| Cộng ba Division (sai) | 5.346 | 1.805 |
| Cộng 15 sản phẩm (sai) | 8.549 | 2.844 |

- **Theo thời gian, quốc gia và Region:** cộng được trong dữ liệu hiện tại, vì mỗi khóa chỉ có một `Order Date`, một quốc gia và một Region. Cộng bốn năm cho đúng 5.111. Theo thành phố thì không, vì hai đơn có cả Calgary và Edmonton.
- **Khi lọc theo Division hoặc sản phẩm:** O1 là số đơn *có chứa* nhóm đó. O2 là doanh số của nhóm đó trên mỗi đơn có chứa nó, không phải giá trị toàn bộ đơn.
- **Liên hệ với doanh số:** `(1 + YoY Sales) = (1 + YoY Orders) × (1 + YoY AOV)`. Đây là cách trả lời Q4.
- **Giả định và hạn chế:** khóa đơn hàng là khóa suy luận (A6, L3). Số đơn gồm cả các đơn Canada có dấu hiệu lặp mẫu (L9).

### 4.2 Ảnh hưởng của cơ cấu sản phẩm đến biên (O4)

- **Ý nghĩa:** mỗi sản phẩm làm biên chung tăng hoặc giảm bao nhiêu điểm phần trăm so với năm trước.
- **Công thức cho từng sản phẩm:** `(Sales Share năm nay − Sales Share năm trước) × (biên của sản phẩm − biên chung năm trước)`.
- **Nguồn:** M4, M8 và `Order Date`. **Cấp tổng hợp:** sản phẩm, theo năm. Tổng các sản phẩm bằng thay đổi của biên chung, nên dòng tổng chỉ hiển thị khi có đủ sản phẩm của phạm vi đang chọn. Khi bật Top 5 hoặc bấm vào nhà máy, dòng tổng để trống.
- **Kiểm tra:** từ 2023 sang 2024, biên chung thay đổi −0,1390 điểm phần trăm và tổng ảnh hưởng của 15 sản phẩm cũng bằng −0,1390.
- **Ngữ cảnh bộ lọc:** theo Year, Country, Region và Division. Tỷ trọng và biên chung dùng phạm vi chuẩn ở mục 3.3. Chỉ hiển thị khi đúng một năm được chọn.
- **Thiếu hoặc mẫu số 0:** sản phẩm không bán trong một năm có tỷ trọng 0 ở năm đó, và biên của sản phẩm lấy từ năm có bán. Sản phẩm không bán ở cả hai năm có ảnh hưởng bằng 0. Để trống khi không có năm trước.
- **Giả định:** công thức chỉ đúng khi biên từng sản phẩm không đổi, như trong dữ liệu hiện tại.

### 4.3 Doanh số lũy kế 2024 (O5)

- **Ý nghĩa:** doanh số cộng dồn từ đầu năm 2024 đến hết tháng đang xét, dùng để tìm tháng chạm mốc chỉ tiêu năm.
- **Công thức:** `SUM(Sales)` với `Order Date` từ 2024-01-01 đến cuối tháng đang xét.
- **Nguồn:** `Candy_Sales.Sales`, `Order Date`. **Cấp tổng hợp:** Division hoặc toàn công ty, theo tháng.
- **Ngữ cảnh bộ lọc:** như M11. Chỉ so với **một mốc Sales Target 2024 của cả năm** (B8). Không vẽ chỉ tiêu theo tháng và không tính phần trăm hoàn thành theo tháng.
- **Thiếu:** tháng không có giao dịch giữ nguyên giá trị lũy kế của tháng trước. Trường hợp này xảy ra với Sugar.

## 5. Đối chiếu câu hỏi với KPI và dữ liệu

| Câu hỏi | Ưu tiên | KPI | Trường cần dùng | Trả lời được? |
| --- | --- | --- | --- | --- |
| Q1 Thay đổi 2024 so với 2023 | Must | M1–M3, M5–M7 | `Order Date`, `Sales`, `Units`, `Gross Profit` | Có |
| Q2 Xu hướng tháng và mùa vụ | Must | M1 | `Order Date`, `Sales` | Có, ở mức mô tả. Xem quy tắc bên dưới |
| Q3 Khu vực | Must | M1, M5, M8 | `Region`, `Order Date`, `Sales` | Có, theo năm hoặc quý |
| Q4 Số đơn hay giá trị đơn | Should | O1–O3 | `Order ID`, `Product ID`, `Order Date`, `Sales` | Có, với khóa suy luận |
| Q5 Đóng góp và tập trung | Must | M1, M3, M8–M10 | `Product ID`, `Sales`, `Gross Profit` | Có |
| Q6 Biên thấp hơn biên chung | Must | M1, M4, M8, S1 | `Product ID`, `Sales`, `Gross Profit` | Có, xem quy tắc bên dưới |
| Q7 Cơ cấu và biên | Should | M4, O4 | `Product ID`, `Order Date`, `Sales`, `Gross Profit` | Có |
| Q8 Nhà máy | Should | M1 | `Product ID`, `Factory`, `Sales` | Có, theo danh mục sản phẩm |
| Q9 Hoàn thành chỉ tiêu | Must | M11–M14 | `Order Date`, `Product ID`, `Division`, `Sales`, `Target` | Có, ở cấp Division và toàn công ty |
| Q10 Sản phẩm tạo nên kết quả Division | Must | M11 | `Product ID`, `Division`, `Sales` | Có, chỉ thực tế. Sugar có 13 dòng trong năm 2024 nên cần cảnh báo |
| Q11 Lũy kế chạm mốc năm | Should | O5, M12 | `Order Date`, `Division`, `Sales`, `Target` | Có |

**Quy tắc cho Q2 (B12).** Biểu đồ so sánh Total Sales theo 12 tháng dương lịch, mỗi năm từ 2021 đến 2024 là một đường.

- Biểu đồ không phụ thuộc vào bộ lọc Year, nên vẫn đủ bốn năm khi trang mặc định ở năm 2024. Các bộ lọc Country, Region và Division vẫn áp dụng.
- Doanh số chung thay đổi giữa các năm, nên so sánh **hình dạng trong từng năm**: tháng nào cao hoặc thấp, và điều đó lặp lại ở mấy trên bốn năm.
- Mỗi tháng chỉ có bốn quan sát. Chỉ diễn giải ở mức mô tả, ví dụ “tháng X cao hơn trung bình tháng của năm ở 4/4 năm”. Không tính chỉ số mùa vụ, không kiểm định, không dự báo và không suy ra nguyên nhân.

**Quy tắc cho Q6 (B10, B13).** Danh sách gồm các sản phẩm có Gross Profit Margin % thấp hơn biên chung, với cả hai giá trị tính trong **cùng kỳ và cùng phạm vi lọc**. Biên chung là M4 tính trên phạm vi chuẩn ở mục 3.3, gồm **mọi sản phẩm**, không phải chỉ các sản phẩm trong danh sách. Danh sách xếp theo Total Sales giảm dần và hiển thị kèm Sales Share %.

- Có mặt trong danh sách chỉ có nghĩa là biên thấp hơn biên chung. Không mặc định sản phẩm đó bán chạy. Mức độ quan trọng phải đọc từ Total Sales và Sales Share %.
- Mọi sản phẩm đều được xét. Sản phẩm có dưới 30 dòng được gắn cảnh báo, không bị loại (B3).
- Biên chung phụ thuộc vào cơ cấu sản phẩm, nên danh sách có thể thay đổi khi đổi kỳ hoặc bộ lọc, dù biên của từng sản phẩm không đổi. Ví dụ khi lọc Division bằng Chocolate, biên chung là biên của Chocolate.
- Kiểm tra trên năm 2024: biên chung đúng là 65,90% và có 9 sản phẩm thấp hơn mức này. Nếu biên chung chỉ tính trên 9 sản phẩm đó, đường chuẩn tụt xuống 62,12% và ba sản phẩm (Triple Dazzle Caramel, Milk Chocolate, Laffy Taffy) bị loại nhầm.

## 6. Giá trị đối chiếu

Các giá trị dưới đây được tính từ CSV gốc bằng [kpi_reference_values.py](../scripts/profiling/kpi_reference_values.py), giữ cả 313 dòng nghi trùng. Cột Sales Lines lấy từ [question_feasibility.py](../scripts/profiling/question_feasibility.py). Các giá trị này dùng để kiểm tra SQL và Power BI, chưa phải nhận định kinh doanh.

| Phạm vi | Total Sales | Total Units | Gross Profit | Gross Profit Margin % | Estimated Orders | Estimated AOV |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 2021 | 28.953,55 | 7.813 | 18.942,37 | 65,42% | 995 | 29,10 |
| 2022 | 29.002,65 | 8.086 | 19.209,06 | 66,23% | 1.053 | 27,54 |
| 2023 | 36.859,32 | 10.018 | 24.340,58 | 66,04% | 1.340 | 27,51 |
| 2024 | 46.968,11 | 12.737 | 30.950,79 | 65,90% | 1.723 | 27,26 |
| **Toàn bộ** | **141.783,63** | **38.654** | **93.442,80** | **65,91%** | **5.111** | **27,74** |

| Tăng trưởng 2024 so với 2023 | Sales | Units | Gross Profit | Estimated Orders | Estimated AOV |
| --- | ---: | ---: | ---: | ---: | ---: |
| YoY | 27,43% | 27,14% | 27,16% | 28,58% | −0,90% |

| Division | Actual Sales 2024 | Sales Target 2024 | Target Variance | Target Achievement % | Sales Lines 2024 |
| --- | ---: | ---: | ---: | ---: | ---: |
| Chocolate | 43.379,96 | 27.000 | 16.379,96 | 160,67% | 3.257 |
| Sugar | 117,40 | 15.000 | −14.882,60 | 0,78% | 13 |
| Other | 3.470,75 | 3.000 | 470,75 | 115,69% | 109 |
| **Toàn công ty** | **46.968,11** | **45.000** | **1.968,11** | **104,37%** | **3.379** |
