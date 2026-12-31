# Kết quả kiểm chứng dữ liệu

Tài liệu ghi kết quả kỳ vọng và thực tế của các lần kiểm chứng. Mã D, A và L được dẫn từ [data_profiling.md](data_profiling.md), mục 10. Mã B được dẫn từ [business_requirements.md](business_requirements.md), mục 9.

## Day 2 – Data Quality Assessment

**Ngày chạy:** 2026-12-31. **Phạm vi:** bốn bảng trong `FMCG_Sales.stg`, nạp bằng [01_create_tables.sql](../sql/01_create_tables.sql). **Script:** [02_data_quality.sql](../sql/02_data_quality.sql), chỉ đọc dữ liệu staging.

### Kết luận

Dữ liệu đủ điều kiện để chuyển sang bước làm sạch. Trong 103 phép kiểm tra, không có lỗi dữ liệu và không có số liệu nào khác Day 1.

| Kết luận | Số phép | Ý nghĩa |
| --- | ---: | --- |
| PASS | 89 | Đạt quy tắc bắt buộc (39 phép) hoặc khớp số liệu Day 1 (50 phép) |
| WARNING | 4 | Bất thường đã biết, cần xử lý hoặc theo dõi ở bước sau |
| ACCEPTED | 10 | Hạn chế đã chấp nhận ở Day 1, chỉ giới hạn cách dùng dữ liệu |
| ERROR | 0 | Vi phạm quy tắc bắt buộc |
| INVESTIGATE | 0 | Khác số liệu đã ghi ở Day 1, phải điều tra |

### Cảnh báo cần xử lý ở bước sau

| Cảnh báo | Bằng chứng | Hướng xử lý |
| --- | --- | --- |
| 313 dòng nghi trùng, thuộc 307 nhóm (3.2, 3.3) | Tất cả thuộc năm sản phẩm Chocolate. Tỷ lệ dòng dư của từng sản phẩm gần nhau, từ 2,59% đến 3,52% | **Chưa kết luận là lỗi.** Giữ trong số liệu chính (D2) và đánh giá tác động bằng Sensitivity Analysis |
| Hai dòng dư có thể là lặp thật (3.6) | `Row ID` 392 lặp 391, `Row ID` 1700 lặp 1699 | Giữ lại, thêm một kịch bản riêng trong Sensitivity Analysis (L2) |
| Sáu dòng lệch Division (5.2) | Đều là `OTH-FIZ-56000`: Sales ghi Sugar, Products ghi Other. `Row ID` 192, 228, 2717, 6737, 6913, 7380 | Dùng Division của Products và giữ Division gốc để đối soát (D4) |

### Hạn chế đã chấp nhận

| Hạn chế | Mã kiểm tra | Hệ quả |
| --- | --- | --- |
| `Ship Date` muộn hơn `Order Date` 2.000–2.011 ngày trên mọi dòng, kể cả `Same Day` | 7.5–7.7 | Không tính KPI giao hàng (D1, L1) |
| `Order ID` không duy nhất và chứa mã sản phẩm | 8.2, 8.3 | Không dùng để đếm đơn. Dùng khóa suy luận (D3, L3) |
| Hai đơn có cả Calgary và Edmonton | 8.9 | Giữ nguyên, không thêm địa lý vào khóa |
| 34 `Customer ID` gắn với hơn một đơn | 8.10 | Không tính KPI khách hàng (D8, L4) |
| Mã bưu chính Canada chỉ có 3 ký tự | 7.11 | Giữ nguyên. Báo cáo không phân tích theo mã bưu chính |
| Fun Dip không có giao dịch năm 2024 | 4.7 | Giữ trong danh mục với doanh số 0 (B14) |
| Targets không có cột năm | 9.8 | Năm 2024 lấy từ từ điển gốc (A1, L6) |

### Kết quả chi tiết

#### 1. Số dòng và cấu trúc

| Mã | Phép kiểm tra | Kỳ vọng | Thực tế | Kết luận |
| --- | --- | ---: | ---: | --- |
| 1.1 | Số dòng `Candy_Sales` | 10.194 | 10.194 | PASS |
| 1.2 | Số dòng `Candy_Products` | 15 | 15 | PASS |
| 1.3 | Số dòng `Candy_Factories` | 5 | 5 | PASS |
| 1.4 | Số dòng `Candy_Targets` | 3 | 3 | PASS |
| 1.5 | Cột thiếu, thừa hoặc sai kiểu so với thiết kế | 0 | 0 | PASS |

#### 2. NULL, chuỗi rỗng và khóa

| Mã | Phép kiểm tra | Kỳ vọng | Thực tế | Kết luận |
| --- | --- | ---: | ---: | --- |
| 2.1 | Số cột được kiểm tra | 29 | 29 | PASS |
| 2.2 | Giá trị NULL ở mọi cột | 0 | 0 | PASS |
| 2.3 | Chuỗi rỗng hoặc chỉ có khoảng trắng | 0 | 0 | PASS |
| 2.4 | Chữ thay cho NULL, như `N/A`, `NaN` | 0 | 0 | PASS |
| 2.5 | Giá trị có khoảng trắng thừa ở đầu hoặc cuối | 0 | 0 | PASS |
| 2.6 | Giá trị chỉ khác nhau cách viết hoa | 0 | 0 | PASS |
| 2.7 | Dòng dư do trùng `Row ID` | 0 | 0 | PASS |
| 2.8 | Phạm vi `Row ID`, đủ dãy | 1–10.194 | 1–10.194 | PASS |
| 2.9 | Dòng dư do trùng `Product ID` trong Products | 0 | 0 | PASS |
| 2.10 | Dòng dư do trùng `Product Name` trong Products | 0 | 0 | PASS |
| 2.11 | Dòng dư do trùng `Factory` trong Factories | 0 | 0 | PASS |
| 2.12 | Dòng có `Ship Mode`, quốc gia hoặc khu vực lạ | 0 | 0 | PASS |

Tính duy nhất của Division trong Targets nằm ở mã 9.1.

#### 3. Dòng trùng

| Mã | Phép kiểm tra | Kỳ vọng | Thực tế | Kết luận |
| --- | --- | ---: | ---: | --- |
| 3.1 | Dòng trùng toàn bộ, cả bốn bảng | 0 | 0 | PASS |
| 3.2 | Nhóm trùng nội dung khi bỏ `Row ID` | 307 | 307 | WARNING |
| 3.3 | Dòng dư trong các nhóm đó | 313 | 313 | WARNING |
| 3.4 | Dòng dư thuộc năm 2024 | 103 | 103 | PASS |
| 3.5 | Dòng dư ngoài Chocolate | 0 | 0 | PASS |
| 3.6 | Dòng dư có thể là lặp thật (`Row ID` 392 và 1700) | 2 | 2 | WARNING |

#### 4. Toàn vẹn tham chiếu

| Mã | Phép kiểm tra | Kỳ vọng | Thực tế | Kết luận |
| --- | --- | ---: | ---: | --- |
| 4.1 | Dòng Sales không có sản phẩm tương ứng | 0 | 0 | PASS |
| 4.2 | Sản phẩm không có nhà máy tương ứng | 0 | 0 | PASS |
| 4.3 | Sản phẩm không có chỉ tiêu Division | 0 | 0 | PASS |
| 4.4 | Dòng Sales có Division không có chỉ tiêu | 0 | 0 | PASS |
| 4.5 | Nhà máy không có sản phẩm nào | 0 | 0 | PASS |
| 4.6 | Sản phẩm không có giao dịch trong bốn năm | 0 | 0 | PASS |
| 4.7 | Sản phẩm không có giao dịch năm 2024 (Fun Dip) | 1 | 1 | ACCEPTED |
| 4.8 | Số dòng sau khi nối cả bốn bảng | 10.194 | 10.194 | PASS |

#### 5. Division và Product Name giữa Sales và Products

| Mã | Phép kiểm tra | Kỳ vọng | Thực tế | Kết luận |
| --- | --- | ---: | ---: | --- |
| 5.1 | Dòng có `Product Name` khác danh mục | 0 | 0 | PASS |
| 5.2 | Dòng có `Division` khác danh mục | 6 | 6 | WARNING |
| 5.3 | Số sản phẩm bị ảnh hưởng | 1 | 1 | PASS |
| 5.4 | Dòng bị ảnh hưởng năm 2024 | 2 | 2 | PASS |
| 5.5 | Doanh số bị ảnh hưởng năm 2024 | 26,25 | 26,25 | PASS |

#### 6. Số tiền và số lượng

| Mã | Phép kiểm tra | Kỳ vọng | Thực tế | Kết luận |
| --- | --- | ---: | ---: | --- |
| 6.1 | Dòng có Sales, Cost hoặc Gross Profit ≤ 0 | 0 | 0 | PASS |
| 6.2 | Dòng có Units < 1 | 0 | 0 | PASS |
| 6.3 | Dòng có Gross Profit ≠ Sales − Cost | 0 | 0 | PASS |
| 6.4 | Dòng có Sales ≠ Units × Unit Price | 0 | 0 | PASS |
| 6.5 | Dòng có Cost ≠ Units × Unit Cost | 0 | 0 | PASS |
| 6.6 | Phạm vi Units | 1–14 | 1–14 | PASS |
| 6.7 | Sản phẩm có Unit Cost ≤ 0 hoặc Unit Price ≤ Unit Cost | 0 | 0 | PASS |

#### 7. Ngày và mã bưu chính

| Mã | Phép kiểm tra | Kỳ vọng | Thực tế | Kết luận |
| --- | --- | ---: | ---: | --- |
| 7.1 | `Order Date` sớm nhất | 2021-01-03 | 2021-01-03 | PASS |
| 7.2 | `Order Date` muộn nhất | 2024-12-30 | 2024-12-30 | PASS |
| 7.3 | Số tháng có đơn | 48 | 48 | PASS |
| 7.4 | Dòng gửi trước ngày đặt | 0 | 0 | PASS |
| 7.5 | Dòng gửi sau ngày đặt từ 2.000 ngày | 10.194 | 10.194 | ACCEPTED |
| 7.6 | Phạm vi số ngày từ đặt đến gửi | 2.000–2.011 | 2.000–2.011 | ACCEPTED |
| 7.7 | Dòng `Same Day` không gửi trong ngày đặt | 547 | 547 | ACCEPTED |
| 7.8 | Mã Hoa Kỳ không đủ 5 chữ số | 0 | 0 | PASS |
| 7.9 | Mã Hoa Kỳ giữ được số 0 đầu | 449 | 449 | PASS |
| 7.10 | Mã Canada sai dạng chữ–số–chữ | 0 | 0 | PASS |
| 7.11 | Mã Canada chỉ có 3 ký tự | 200 | 200 | ACCEPTED |

#### 8. Order ID và khóa đơn hàng suy luận

| Mã | Phép kiểm tra | Kỳ vọng | Thực tế | Kết luận |
| --- | --- | ---: | ---: | --- |
| 8.1 | `Order ID` sai mẫu bốn phần | 0 | 0 | PASS |
| 8.2 | Số `Order ID` phân biệt, ít hơn số dòng | 8.549 | 8.549 | ACCEPTED |
| 8.3 | `Order ID` xuất hiện trên nhiều dòng | 1.373 | 1.373 | ACCEPTED |
| 8.4 | Dòng không tạo được khóa suy luận | 0 | 0 | PASS |
| 8.5 | Số khóa suy luận phân biệt | 5.111 | 5.111 | PASS |
| 8.6 | Số khóa Country + `Customer ID` + `Order Date` phân biệt | 5.111 | 5.111 | PASS |
| 8.7 | Số cặp hai khóa phân biệt | 5.111 | 5.111 | PASS |
| 8.8 | Đơn lẫn ngày, giao hàng, mã khách, quốc gia, bang hoặc khu vực | 0 | 0 | PASS |
| 8.9 | Đơn có hơn một thành phố (Calgary và Edmonton) | 2 | 2 | ACCEPTED |
| 8.10 | `Customer ID` gắn với hơn một đơn | 34 | 34 | ACCEPTED |

Hai khóa và số cặp của chúng cùng bằng 5.111, nên mỗi khóa suy luận ứng với đúng một tổ hợp Country, `Customer ID` và `Order Date`. Khóa chỉ được tính trong bảng tạm để kiểm tra, chưa được tạo trong mô hình.

#### 9. Chỉ tiêu

| Mã | Phép kiểm tra | Kỳ vọng | Thực tế | Kết luận |
| --- | --- | ---: | ---: | --- |
| 9.1 | Dòng dư do trùng Division | 0 | 0 | PASS |
| 9.2 | Chỉ tiêu ≤ 0 | 0 | 0 | PASS |
| 9.3 | Division chỉ có ở một trong hai bảng Targets và Products | 0 | 0 | PASS |
| 9.4 | Tổng chỉ tiêu | 45.000,00 | 45.000,00 | PASS |
| 9.5 | Chỉ tiêu Chocolate | 27.000,00 | 27.000,00 | PASS |
| 9.6 | Chỉ tiêu Sugar | 15.000,00 | 15.000,00 | PASS |
| 9.7 | Chỉ tiêu Other | 3.000,00 | 3.000,00 | PASS |
| 9.8 | Cột năm hoặc kỳ trong Targets | 0 | 0 | ACCEPTED |

Mỗi dòng là chỉ tiêu cả năm của một Division. Nối thẳng chỉ tiêu vào các dòng bán hàng năm 2024 theo Division gốc rồi cộng sẽ ra 88.485.000 thay vì 45.000. Nếu nối theo Division chuẩn của `mart`, tổng sai là 88.461.000 ([data_model.md](data_model.md), mục 3). Phải tổng hợp Sales về cấp Division trước khi so sánh.

#### 10. Đối chiếu số tổng với Day 1

Day 1 tính từ CSV bằng Python. Bảng này tính từ SQL Server. Giá trị kỳ vọng nằm trong [kpi_definitions.md](kpi_definitions.md), mục 6, và mọi ô đều trùng khớp.

| Kỳ | Mã | Số dòng | Sales | Units | Gross Profit | Estimated Orders | Kết luận |
| --- | --- | ---: | ---: | ---: | ---: | ---: | --- |
| Toàn bộ | 10.1–10.5 | 10.194 | 141.783,63 | 38.654 | 93.442,80 | 5.111 | PASS |
| 2021 | 10.6–10.10 | 2.051 | 28.953,55 | 7.813 | 18.942,37 | 995 | PASS |
| 2022 | 10.11–10.15 | 2.130 | 29.002,65 | 8.086 | 19.209,06 | 1.053 | PASS |
| 2023 | 10.16–10.20 | 2.634 | 36.859,32 | 10.018 | 24.340,58 | 1.340 | PASS |
| 2024 | 10.21–10.25 | 3.379 | 46.968,11 | 12.737 | 30.950,79 | 1.723 | PASS |

Division trong bảng dưới lấy từ Products (D4).

| Mã | Phép kiểm tra | Kỳ vọng | Thực tế | Kết luận |
| --- | --- | ---: | ---: | --- |
| 10.26 | Sales 2024, Chocolate | 43.379,96 | 43.379,96 | PASS |
| 10.27 | Sales 2024, Sugar | 117,40 | 117,40 | PASS |
| 10.28 | Sales 2024, Other | 3.470,75 | 3.470,75 | PASS |
| 10.29 | Số dòng 2024, Sugar | 13 | 13 | PASS |
| 10.30 | Tổng Cost | 48.340,83 | 48.340,83 | PASS |
| 10.31 | Estimated AOV toàn kỳ | 27,74 | 27,74 | PASS |

### Kiểm thử script bằng lỗi giả lập

Dữ liệu hiện tại không có lỗi, nên cần chứng minh script báo được lỗi khi có. Mỗi tình huống dùng một bản sao riêng của bốn bảng, đặt trong `tempdb` và xóa sau khi thử. Dữ liệu trong `FMCG_Sales.stg` không bị thay đổi.

**Kỳ vọng:** các phép kiểm tra ở cột “Phép phải báo” cho kết quả ERROR hoặc INVESTIGATE, và script dừng với mã lỗi 50011. **Kết quả:** 19/19 tình huống đạt. Bản sao không cài lỗi đạt cả 103 phép và không báo nhầm.

Số trong ngoặc là giá trị thực tế mà phép kiểm tra trả về.

| # | Lỗi được cài | Phép phải báo | Kết quả thực tế | Phép khác cũng báo | Script dừng |
| ---: | --- | --- | --- | --- | --- |
| 1 | Xóa một dòng Sales (`Row ID` 77) | 1.1, 4.8 | 1.1 ERROR (10.193), 4.8 ERROR (10.193) | 7.5, 10 phép ở nhóm 10 | Có |
| 2 | Đổi một City thành NULL và một Region thành chuỗi rỗng | 2.2, 2.3, 2.12 | 2.2 ERROR (1), 2.3 ERROR (1), 2.12 ERROR (1) | 8.8 | Có |
| 3 | Một City thành `N/A`, một City thêm khoảng trắng cuối, một City viết hoa toàn bộ | 2.4, 2.5, 2.6 | 2.4 ERROR (1), 2.5 ERROR (1), 2.6 ERROR (1) | – | Có |
| 4 | Đổi `Row ID` 11 thành 10, gây trùng khóa | 2.7 | 2.7 ERROR (1) | – | Có |
| 5 | Chèn thêm một bản sao y hệt của `Row ID` 9000 | 1.1, 2.7, 3.1 | 1.1 ERROR (10.195), 2.7 ERROR (1), 3.1 ERROR (1) | 3.2, 3.3, 3.4, 3.5, 4.8, 7.5, 8.3, 11 phép ở nhóm 10 | Có |
| 6 | Đổi một `Product ID` thành mã không có trong danh mục | 4.1, 4.8 | 4.1 ERROR (1), 4.8 ERROR (10.193) | 8.1, 8.4, 8.7 | Có |
| 7 | Chèn trùng một sản phẩm trong Products | 1.2, 2.9, 4.8 | 1.2 ERROR (16), 2.9 ERROR (1), 4.8 ERROR (12.331) | 2.10, 3.1, 1 phép ở nhóm 10 | Có |
| 8 | Cộng 0,01 vào Sales của một dòng | 6.3, 6.4 | 6.3 ERROR (1), 6.4 ERROR (1) | 2 phép ở nhóm 10 | Có |
| 9 | Cộng 0,01 vào Cost của một dòng và đặt Units của một dòng khác bằng 0 | 6.2, 6.3, 6.5 | 6.2 ERROR (1), 6.3 ERROR (1), 6.5 ERROR (2) | 6.4, 6.6, 3 phép ở nhóm 10 | Có |
| 10 | Đổi Division của một dòng Chocolate thành Other | 5.2 | 5.2 INVESTIGATE (7) | 5.3 | Có |
| 11 | Viết thường toàn bộ `Product Name` của một dòng | 5.1 | 5.1 ERROR (1) | 2.6 | Có |
| 12 | Chuyển mã bưu chính Hoa Kỳ qua kiểu số, làm mất số 0 đầu | 7.8, 7.9 | 7.8 ERROR (449), 7.9 INVESTIGATE (0) | – | Có |
| 13 | Dời `Order Date` của một dòng thêm một năm | 8.1 | 8.1 ERROR (1) | 7.5, 7.6, 8.6, 8.7, 8.8, 9 phép ở nhóm 10 | Có |
| 14 | Dời `Order Date` của một dòng trong đơn nhiều dòng thêm một ngày | 8.8 | 8.8 ERROR (1) | 8.6, 8.7 | Có |
| 15 | Đổi một `Order ID` thành `BAD` | 8.1, 8.4 | 8.1 ERROR (1), 8.4 ERROR (1) | 8.7 | Có |
| 16 | Thêm dòng chỉ tiêu thứ hai cho Sugar | 1.4, 9.1 | 1.4 ERROR (4), 9.1 ERROR (1) | 4.8, 9.4, 9.6 | Có |
| 17 | Xóa chỉ tiêu của Sugar | 1.4, 4.3, 9.3 | 1.4 ERROR (2), 4.3 ERROR (6), 9.3 ERROR (1) | 4.4, 4.8, 9.4, 9.6 | Có |
| 18 | Đổi kiểu cột `Postal Code` từ `VARCHAR(10)` sang `VARCHAR(20)` | 1.5 | 1.5 ERROR (1) | – | Có |
| 19 | Xóa nhà máy Sugar Shack | 1.3, 4.2 | 1.3 ERROR (4), 4.2 ERROR (5) | 4.8 | Có |

Một lỗi thường kéo theo nhiều phép khác cùng báo, vì nó làm lệch cả số tổng hoặc phép nối. Các tình huống này đại diện cho những loại lỗi thường gặp, không bao phủ riêng từng phép trong 103 phép. Đoạn mã kiểm thử là công cụ tạm và không nằm trong repository.

### Giới hạn

- Các phép kiểm tra xác nhận dữ liệu nhất quán trong nội bộ và khớp với nguồn. Chúng không chứng minh dữ liệu phản ánh giao dịch thật (L10).
- Bước này chưa làm sạch dữ liệu, chưa thực hiện Sensitivity Analysis và chưa thiết kế mô hình.

### Cách chạy lại

Trong SSMS, mở [02_data_quality.sql](../sql/02_data_quality.sql) và nhấn Execute, không cần bật SQLCMD Mode. Hoặc chạy bằng PowerShell tại thư mục gốc của repository:

```powershell
sqlcmd -S "<server>\<instance>" -E -b -W -s "|" -i sql\02_data_quality.sql
```

## Day 2 – Data Cleaning

**Ngày chạy:** 2026-12-31. **Script:** [03_data_cleaning.sql](../sql/03_data_cleaning.sql). **Nguồn:** `FMCG_Sales.stg`. **Kết quả:** bốn bảng trong `FMCG_Sales.clean`.

### Kết luận

- Bộ dữ liệu chính giữ đủ 10.194 dòng Sales, 15 sản phẩm, 5 nhà máy và 3 chỉ tiêu. Không giá trị nguồn nào bị sửa.
- Cả 29 phép kiểm tra trước và sau khi làm sạch đều đạt.
- 313 dòng nghi trùng được giữ vì chưa đủ bằng chứng xác định đây là lỗi kỹ thuật (D2).
- Nếu loại cả 313 dòng, doanh số toàn kỳ giảm 2,47%, và phần doanh số vượt chỉ tiêu năm 2024 của toàn công ty giảm 57,77%. Trạng thái chỉ tiêu không đổi trong ba kịch bản đã kiểm tra.

### Quy tắc làm sạch

| Quy tắc | Cách thực hiện | Lý do nghiệp vụ | Kết quả |
| --- | --- | --- | --- |
| Chuẩn hóa Division | Thêm `Standard Division`, tra từ Products qua `Product ID`. Giữ giá trị gốc ở `Source Division`. Cờ `Is Division Mismatch` đánh dấu dòng lệch | Một sản phẩm phải thuộc một Division thống nhất khi so với chỉ tiêu (D4) | 6 dòng Fizzy Lifting Drinks chuyển từ Sugar sang Other |
| Khóa đơn hàng suy luận | `Inferred Order Key` bằng `Order ID` bỏ phần `-<Product ID>` ở cuối | `Order ID` gốc tách một đơn thành nhiều mã theo sản phẩm (D3) | 5.111 đơn toàn kỳ, 1.723 đơn năm 2024 |
| Đánh dấu dòng nghi trùng | Ba cờ, mô tả ở bảng dưới. Không xóa dòng nào | Chưa đủ bằng chứng xác định lỗi kỹ thuật (D2) | 620, 313 và 2 dòng |
| Năm chỉ tiêu | Thêm `Target Year` = 2024 | Từ điển gốc ghi “Sales Target 2024”, còn tệp không có cột năm (D5, A1) | 3 chỉ tiêu, khóa là Division và năm |
| Khóa và ràng buộc | Mọi cột `NOT NULL`, bốn khóa chính, hai khóa ngoại (Sales → Products, Products → Factories) | Chặn dữ liệu thiếu, trùng khóa hoặc không có trong danh mục ở những lần nạp sau | Không dòng nào vi phạm |

**Ý nghĩa ba cờ trùng.** Mỗi cờ là tập con của cờ đứng trước. “Giống nhau” nghĩa là trùng cả 17 cột ngoài `Row ID`.

| Cờ | Bật khi | Số dòng | Cách hiểu |
| --- | --- | ---: | --- |
| `Is In Repeated Group` | Dòng có ít nhất một dòng khác giống hệt | 620 | Cho biết dòng thuộc nhóm trùng, gồm cả dòng đầu tiên. Dùng để xem trọn nhóm |
| `Is Surplus Repeat` | Dòng thứ hai trở đi trong nhóm, xếp theo `Row ID` | 313 | Dòng sẽ bị loại **nếu** coi trùng nội dung là lỗi. Không phải kết luận rằng dòng đó sai |
| `Is Likely Technical Repeat` | Dòng dư có bằng chứng riêng: `Row ID` 392 và 1700 | 2 | Có khả năng lặp kỹ thuật. Hai mã này lấy từ khảo sát Day 1 (L2), không suy ra được từ dữ liệu Maven, và nguồn chưa xác nhận |

**Những gì cố ý không sửa**

| Trường | Tình trạng | Lý do giữ nguyên |
| --- | --- | --- |
| `Ship Date` | Muộn hơn `Order Date` 2.000–2.011 ngày | Nguồn Maven không ghi nhận việc dịch ngày. Trường không dùng cho KPI (D1) |
| `Customer ID` | 34 mã gắn với hơn một đơn | Không có căn cứ để tách hoặc gộp khách. Không có KPI khách hàng (D8) |
| Địa lý | Hai đơn có cả Calgary và Edmonton | Không xác định được thành phố nào đúng |
| `Postal Code` | Mã Canada chỉ có 3 ký tự | Không có nguồn để bổ sung phần còn lại |
| `Product Name` | `Wonka Bar -Scrumdiddlyumptious` thiếu một khoảng trắng | Giữ tên gốc để đối chiếu với nguồn. Tên dùng trên báo cáo sẽ là cột riêng `Product Display Name` trong DimProduct, tạo ở bước 2.4 |

### Kiểm tra trước và sau

| Chỉ số | Trước (`stg`) | Sau (`clean`) | Kết luận |
| --- | ---: | ---: | --- |
| Số dòng Sales | 10.194 | 10.194 | PASS |
| Tổng Sales | 141.783,63 | 141.783,63 | PASS |
| Tổng Cost | 48.340,83 | 48.340,83 | PASS |
| Tổng Units | 38.654 | 38.654 | PASS |
| Tổng Gross Profit | 93.442,80 | 93.442,80 | PASS |
| Số dòng Products | 15 | 15 | PASS |
| Số dòng Factories | 5 | 5 | PASS |
| Số dòng Targets | 3 | 3 | PASS |
| Tổng Target | 45.000,00 | 45.000,00 | PASS |

| Phép kiểm tra | Kỳ vọng | Thực tế | Kết luận |
| --- | ---: | ---: | --- |
| Dòng Sales có giá trị nguồn bị đổi | 0 | 0 | PASS |
| Dòng Products có giá trị nguồn bị đổi | 0 | 0 | PASS |
| Dòng Factories có giá trị nguồn bị đổi | 0 | 0 | PASS |
| Dòng Targets có giá trị nguồn bị đổi | 0 | 0 | PASS |
| Khóa chính trong `clean` | 4 | 4 | PASS |
| Khóa ngoại được tin cậy (`is_not_trusted = 0`) | 2 | 2 | PASS |
| Sản phẩm không có chỉ tiêu 2024 | 0 | 0 | PASS |
| Số dòng sau khi nối cả bốn bảng | 10.194 | 10.194 | PASS |
| Dòng có `Standard Division` khác Products | 0 | 0 | PASS |
| `Is Division Mismatch` = 1 | 6 | 6 | PASS |
| Trong đó là `OTH-FIZ-56000`, Sugar thành Other | 6 | 6 | PASS |
| Estimated Orders toàn kỳ | 5.111 | 5.111 | PASS |
| Estimated Orders năm 2024 | 1.723 | 1.723 | PASS |
| `Is In Repeated Group` = 1, gồm 307 dòng đầu và 313 dòng dư | 620 | 620 | PASS |
| Số nhóm trùng nội dung | 307 | 307 | PASS |
| `Is Surplus Repeat` = 1 | 313 | 313 | PASS |
| `Is Likely Technical Repeat` = 1 | 2 | 2 | PASS |
| Dòng có ba cờ trùng mâu thuẫn nhau | 0 | 0 | PASS |
| Số tổ hợp Country + `Customer ID` + `Order Date` phân biệt | 5.111 | 5.111 | PASS |
| Số cặp khóa suy luận và tổ hợp trên | 5.111 | 5.111 | PASS |

Số khóa suy luận, số tổ hợp và số cặp cùng bằng 5.111, nên hai cách xác định đơn hàng ứng một–một theo cả hai chiều.

**Chạy lại và xử lý lỗi**

- Chạy lại nhiều lần cho kết quả giống hệt, số dòng không tăng. Bốn bảng `clean` được dựng lại từ `stg` trong một transaction.
- Đã thử tám lỗi trên bản sao tạm trong `tempdb`: `Product ID` không có trong danh mục, City là NULL, trùng `Row ID`, `Order ID` sai mẫu, thêm một dòng lệch Division, `Row ID` 392 không còn là dòng dư, trùng chỉ tiêu và nhà máy không tồn tại. Cả tám lần script đều dừng và giữ nguyên dữ liệu `clean` của lần chạy trước.

### Sensitivity Analysis cho các dòng nghi trùng

**Câu hỏi:** nếu các dòng nghi trùng là lỗi, các KPI thay đổi bao nhiêu? Phân tích này đo mức ảnh hưởng. Nó không dùng để quyết định giữ hay xóa dòng.

| Kịch bản | Cách tính |
| --- | --- |
| **A** (số liệu chính) | Giữ toàn bộ 10.194 dòng |
| B | Loại hai dòng có `Is Likely Technical Repeat` = 1 (`Row ID` 392 và 1700, đều thuộc năm 2021) |
| C | Loại 313 dòng có `Is Surplus Repeat` = 1 |

Các kịch bản chỉ được tính trong bảng tạm. `clean.Candy_Sales` không thay đổi. KPI và mức hoàn thành chỉ tiêu của cả ba kịch bản đã được tính lại độc lập từ CSV và khớp hoàn toàn.

**KPI theo kịch bản**

| Kỳ | KB | Số dòng | Sales | Units | Gross Profit | Biên | Estimated Orders | Estimated AOV |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Toàn kỳ | A | 10.194 | 141.783,63 | 38.654 | 93.442,80 | 65,91% | 5.111 | 27,74 |
| Toàn kỳ | B | 10.192 | 141.747,63 | 38.644 | 93.418,00 | 65,90% | 5.111 | 27,73 |
| Toàn kỳ | C | 9.881 | 138.284,12 | 37.667 | 91.076,41 | 65,86% | 5.111 | 27,06 |
| 2024 | A | 3.379 | 46.968,11 | 12.737 | 30.950,79 | 65,90% | 1.723 | 27,26 |
| 2024 | B | 3.379 | 46.968,11 | 12.737 | 30.950,79 | 65,90% | 1.723 | 27,26 |
| 2024 | C | 3.276 | 45.831,21 | 12.416 | 30.180,89 | 65,85% | 1.723 | 26,60 |

**Chênh lệch so với kịch bản A.** Hai dòng bị loại trong kịch bản B có `Order Date` 2021-04-23 và 2021-11-24, đều thuộc năm 2021. Vì vậy kịch bản B không ảnh hưởng đến các năm 2022–2024.

| Kỳ | KB | Sales | Sales % | Units % | Gross Profit % | Biên (điểm %) | Estimated Orders | Estimated AOV % |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Toàn kỳ | B | −36,00 | −0,03% | −0,03% | −0,03% | −0,001 | 0 | −0,03% |
| Toàn kỳ | C | −3.499,51 | −2,47% | −2,55% | −2,53% | −0,043 | 0 | −2,47% |
| 2021 | B | −36,00 | −0,12% | −0,13% | −0,13% | −0,004 | 0 | −0,12% |
| 2021 | C | −586,67 | −2,03% | −2,12% | −2,10% | −0,047 | 0 | −2,03% |
| 2022 | C | −792,63 | −2,73% | −2,75% | −2,79% | −0,042 | 0 | −2,73% |
| 2023 | C | −983,31 | −2,67% | −2,78% | −2,72% | −0,037 | 0 | −2,67% |
| 2024 | C | −1.136,90 | −2,42% | −2,52% | −2,49% | −0,045 | 0 | −2,42% |

**Hoàn thành chỉ tiêu năm 2024.** Kịch bản B cho kết quả giống hệt A vì không loại dòng nào của năm 2024.

| Phạm vi | KB | Doanh số thực tế | Chỉ tiêu | Chênh lệch | Mức hoàn thành | Trạng thái |
| --- | --- | ---: | ---: | ---: | ---: | --- |
| Toàn công ty | A | 46.968,11 | 45.000,00 | 1.968,11 | 104,37% | Achieved |
| Toàn công ty | C | 45.831,21 | 45.000,00 | 831,21 | 101,85% | Achieved |
| Chocolate | A | 43.379,96 | 27.000,00 | 16.379,96 | 160,67% | Achieved |
| Chocolate | C | 42.243,06 | 27.000,00 | 15.243,06 | 156,46% | Achieved |
| Other | A | 3.470,75 | 3.000,00 | 470,75 | 115,69% | Achieved |
| Other | C | 3.470,75 | 3.000,00 | 470,75 | 115,69% | Achieved |
| Sugar | A | 117,40 | 15.000,00 | −14.882,60 | 0,78% | Not Achieved |
| Sugar | C | 117,40 | 15.000,00 | −14.882,60 | 0,78% | Not Achieved |

**Cách đọc kết quả**

- **Kịch bản B gần như không ảnh hưởng.** Doanh số toàn kỳ giảm 36,00, tương đương 0,03%. Toàn bộ mức giảm nằm ở năm 2021.
- **Kịch bản C làm giảm doanh số từng năm 2,03–2,73%.** Biên gần như giữ nguyên, vì doanh số và lợi nhuận gộp giảm với tỷ lệ gần bằng nhau.
- **Estimated Orders không đổi ở mọi kịch bản.** Dòng đầu tiên của mỗi nhóm luôn được giữ, nên không đơn nào biến mất. Estimated AOV vì vậy giảm cùng tỷ lệ với doanh số.
- **Phần vượt chỉ tiêu của toàn công ty nhạy với các dòng này.** Trong kịch bản C, doanh số 2024 chỉ giảm 2,42%, nhưng phần vượt chỉ tiêu giảm 57,77%, từ 1.968,11 còn 831,21. Lý do là phần vượt nhỏ so với tổng doanh số. Mức hoàn thành giảm từ 104,37% xuống 101,85%, vẫn là Achieved. Khi trình bày kết quả này, cần nêu cả hai con số.
- **Lý do giữ các dòng nghi trùng.** Số liệu chính dùng kịch bản A vì chưa đủ bằng chứng xác định các dòng này là lỗi kỹ thuật (D2). Việc trạng thái chỉ tiêu không đổi không phải là lý do. Nếu sau này có bằng chứng một dòng bị lặp, dòng đó cần được xử lý dù ảnh hưởng lớn hay nhỏ.

### Giới hạn

- `Inferred Order Key` là khóa suy luận (A6). KPI liên quan giữ chữ “Estimated”.
- Sensitivity Analysis cho biết kết quả thay đổi bao nhiêu, không cho biết dòng nào thật sự bị lặp.
- Kết luận chỉ áp dụng cho ba kịch bản A, B và C. Phân tích chưa thử loại từng phần trong 313 dòng, chưa xét khả năng thiếu dòng, và không kiểm tra các giả định khác như phạm vi quốc gia của chỉ tiêu (A2).
- Bước này chưa thiết kế mô hình dữ liệu. Các cột năm, quý và tháng thuộc bước 2.4.

### Cách chạy lại

Chạy [01](../sql/01_create_tables.sql), [02](../sql/02_data_quality.sql) rồi [03](../sql/03_data_cleaning.sql). Script 03 không cần SQLCMD Mode:

```powershell
sqlcmd -S "<server>\<instance>" -E -b -W -s "|" -i sql\03_data_cleaning.sql
```

## Day 2 – Data Modeling

**Ngày chạy:** 2026-12-31. **Script:** [04_data_modeling.sql](../sql/04_data_modeling.sql). **Nguồn:** `FMCG_Sales.clean`. **Kết quả:** sáu bảng trong `FMCG_Sales.mart`. Thiết kế và lý do nằm trong [data_model.md](data_model.md).

### Kết luận

- Cả 42 phép kiểm tra đều đạt. FactSales giữ đủ 10.194 dòng, và các số tổng không đổi sau khi nối mọi bảng Dim.
- Mỗi cặp bảng chỉ có một đường lọc. Hai bảng Fact không nối với nhau, và chỉ tiêu không nối với DimDate.
- B11–B14 **mới được kiểm chứng ở tầng dữ liệu**: mô hình có đủ dữ liệu và quan hệ để tính đúng. Hành vi của slicer, cross-filter và Top N chưa được kiểm tra, và cần nghiệm thu lại trong Power BI ở Day 4 và Day 5.

### Kết quả chi tiết

Giá trị kỳ vọng lấy từ schema `clean`, từ thiết kế trong [data_model.md](data_model.md) và từ các tài liệu Day 1. Nhóm B11–B14 ứng với các quy định cùng mã trong [business_requirements.md](business_requirements.md).

| Nhóm | Phép kiểm tra | Kỳ vọng | Thực tế | Kết luận |
| --- | --- | ---: | ---: | --- |
| Số dòng | Số dòng FactSales, so với `clean` | 10.194 | 10.194 | PASS |
| Số dòng | Số dòng FactTarget, so với `clean` | 3 | 3 | PASS |
| Số dòng | Số dòng DimProduct, so với `clean` | 15 | 15 | PASS |
| Số dòng | Số dòng DimDivision | 3 | 3 | PASS |
| Số dòng | Số dòng DimGeography | 655 | 655 | PASS |
| Số dòng | Số dòng DimDate | 1.461 | 1.461 | PASS |
| Số dòng | Số nhà máy trong DimProduct | 5 | 5 | PASS |
| Số dòng | Dòng nghi trùng được giữ trong FactSales | 313 | 313 | PASS |
| Số tổng | Tổng Sales sau khi nối mọi bảng Dim | 141.783,63 | 141.783,63 | PASS |
| Số tổng | Tổng Units sau khi nối mọi bảng Dim | 38.654 | 38.654 | PASS |
| Số tổng | Tổng Cost sau khi nối mọi bảng Dim | 48.340,83 | 48.340,83 | PASS |
| Số tổng | Tổng Gross Profit sau khi nối mọi bảng Dim | 93.442,80 | 93.442,80 | PASS |
| Số tổng | Tổng Target | 45.000,00 | 45.000,00 | PASS |
| Số tổng | Estimated Orders toàn kỳ | 5.111 | 5.111 | PASS |
| Số tổng | Estimated Orders năm 2024 | 1.723 | 1.723 | PASS |
| Nội dung | Dòng Sales khác `clean` khi dựng lại từ mô hình | 0 | 0 | PASS |
| Nội dung | Sản phẩm có cột nguồn khác `clean` | 0 | 0 | PASS |
| Nội dung | Chỉ tiêu khác `clean` | 0 | 0 | PASS |
| Nội dung | Tên hiển thị khác tên gốc | 1 | 1 | PASS |
| Nội dung | Ngày bị thiếu trong DimDate | 0 | 0 | PASS |
| Nội dung | Ngày đầu và ngày cuối của DimDate | 2021-01-01 đến 2024-12-31 | 2021-01-01 đến 2024-12-31 | PASS |
| Hình dạng mô hình | Cặp bảng có hơn một đường lọc | 0 | 0 | PASS |
| Hình dạng mô hình | Số bảng lọc được FactSales | 4 | 4 | PASS |
| Hình dạng mô hình | Số bảng lọc được FactTarget (chỉ DimDivision) | 1 | 1 | PASS |
| Hình dạng mô hình | Quan hệ xuất phát từ bảng Fact | 0 | 0 | PASS |
| Khóa | Khóa chính trong `mart` | 6 | 6 | PASS |
| Khóa | Khóa ngoại được tin cậy trong `mart` | 5 | 5 | PASS |
| B11 | Doanh số toàn công ty 2024 | 46.968,11 | 46.968,11 | PASS |
| B11 | Chỉ tiêu toàn công ty 2024 | 45.000,00 | 45.000,00 | PASS |
| B11 | Mức hoàn thành toàn công ty, % | 104,37 | 104,37 | PASS |
| B11 | Số Division có chỉ tiêu | 3 | 3 | PASS |
| B11 | Sugar: số sản phẩm trong danh mục, gồm Fun Dip | 6 | 6 | PASS |
| B11 | Sugar: doanh số 2024 | 117,40 | 117,40 | PASS |
| B11 | Sugar: chỉ tiêu 2024 | 15.000,00 | 15.000,00 | PASS |
| B12 | Số tháng dương lịch có doanh số ở cả bốn năm | 12 | 12 | PASS |
| YoY | Tăng trưởng doanh số 2024 so với 2023, % | 27,43 | 27,43 | PASS |
| B13 | Tỷ trọng Top 5 năm 2024 trên toàn bộ sản phẩm, % | 92,36 | 92,36 | PASS |
| B13 | Biên chung năm 2024 trên toàn bộ sản phẩm, % | 65,90 | 65,90 | PASS |
| B13 | Sản phẩm có biên thấp hơn biên chung năm 2024 | 9 | 9 | PASS |
| B14 | Số sản phẩm được liệt kê cho năm 2024 | 15 | 15 | PASS |
| B14 | Sản phẩm có doanh số 0 và biên để trống | Fun Dip | Fun Dip | PASS |
| B14 | Số sản phẩm không có giao dịch năm 2024 | 1 | 1 | PASS |

**Đường lọc** được kiểm tra bằng khóa ngoại thật trong database. Truy vấn đệ quy đi từ mỗi bảng phía “một” xuống các bảng phía “nhiều”, rồi đếm số đường đến cùng một bảng.

### Đối chiếu độc lập và kiểm thử

- **Tính lại từ CSV.** Năm bảng DimDate, DimProduct, DimGeography, FactSales và FactTarget được dựng lại bằng Python từ CSV gốc và khớp với `mart` ở mọi dòng và mọi cột. Riêng `Geography Key` được so qua địa điểm mà khóa trỏ tới.
- **Chạy lại theo thứ tự.** Bốn script 01–04 được chạy hai vòng liên tiếp và cho kết quả giống hệt nhau. Mã băm của các CSV gốc không đổi.
- **Lỗi giả lập.** Tám lỗi được cài vào bản sao tạm trong `tempdb`. Lần nào script cũng dừng và giữ nguyên mô hình của lần chạy trước.

| # | Lỗi được cài | Nơi phát hiện |
| ---: | --- | --- |
| 1 | Một `Order Date` nằm ngoài DimDate | Khóa ngoại FactSales → DimDate |
| 2 | Chỉ tiêu cho một Division không tồn tại | Khóa ngoại FactTarget → DimDivision |
| 3 | Thiếu Fun Dip trong danh mục | Khóa ngoại FactSales → DimProduct |
| 4 | Sửa doanh số của một dòng năm 2024 | Phép kiểm tra B11 |
| 5 | Loại 313 dòng nghi trùng khỏi FactSales | Số dòng, số tổng và các phép khác, tổng cộng 12 phép |
| 6 | Thiếu một ngày trong DimDate | Số dòng DimDate và ngày bị thiếu |
| 7 | Thêm quan hệ DimDivision → FactSales | Cặp bảng có hơn một đường lọc |
| 8 | Nối FactTarget với DimDate | Số bảng lọc được FactTarget |

### Cách chạy lại toàn bộ Day 2

Chạy bằng PowerShell tại thư mục gốc của repository, theo đúng thứ tự. Mỗi script dựng lại phần của mình nên không nhân đôi dữ liệu.

```powershell
$env:DataPath = (Resolve-Path data\raw).Path
$server = "<server>\<instance>"
$scripts = "01_create_tables.sql", "02_data_quality.sql", "03_data_cleaning.sql", "04_data_modeling.sql"

foreach ($script in $scripts) {
    sqlcmd -S $server -E -b -W -s "|" -i "sql\$script"
    if ($LASTEXITCODE -ne 0) {
        Write-Host "$script failed (exit code $LASTEXITCODE). The remaining scripts were not run."
        break
    }
}
```

Tham số `-b` làm `sqlcmd` trả về mã khác 0 khi script lỗi, và PowerShell lưu mã đó ở `$LASTEXITCODE`. PowerShell không tự dừng khi một chương trình bên ngoài báo lỗi, nên cần kiểm tra sau mỗi lệnh. Nếu bỏ qua, script 04 có thể dựng mô hình từ dữ liệu cũ của lần chạy trước mà không báo gì.

## Day 3 – SQL Analysis

**Ngày chạy:** 2026-12-31. **Script:** [05_data_analysis.sql](../sql/05_data_analysis.sql). **Nguồn:** `FMCG_Sales.mart`. Kết quả từng câu hỏi và điều kiện lọc nằm trong [analysis_results.md](analysis_results.md).

### Kết luận

- Script trả lời đủ bảy câu Must và bốn câu Should. Cả 73 phép kiểm tra trong script đều đạt.
- Mọi con số hiển thị đã được tính lại độc lập từ CSV gốc và khớp hoàn toàn.
- Script chỉ đọc. Mã kiểm tra nội dung của các bảng Sales và mô hình giống hệt nhau trước và sau khi chạy.
- Đây là kết quả ở tầng SQL. Số liệu trên Power BI chưa có và sẽ được đối chiếu ở Day 4–5.

### Các lớp kiểm chứng

| Lớp | Cách làm | Kết quả |
| --- | --- | --- |
| So với Day 1 | Script so 48 giá trị với [kpi_definitions.md](kpi_definitions.md), vốn được tính từ CSV bằng Python | 48/48 đạt |
| Nhất quán nội bộ | 25 phép, ví dụ: tổng khu vực, sản phẩm và Division bằng tổng công ty, tỷ trọng cộng lại bằng 100%, đủ 15 sản phẩm và 48 tháng, Q11 không mâu thuẫn với Q9 | 25/25 đạt |
| Tính lại từ CSV | Python tính lại mọi bảng kết quả từ CSV gốc, không dùng SQL, rồi so từng ô | 1.326 giá trị, không ô nào lệch |
| Chạy lại | Chạy script hai lần liên tiếp | Kết quả giống hệt |
| Lỗi giả lập | Cài tám lỗi vào bản sao của `mart` trong `tempdb`, và một trường hợp chưa có `mart` | 9/9 bị chặn. Bản sao không cài lỗi đạt cả 73 phép |

Script dừng với mã lỗi 50040 khi chưa có `mart` và 50041 khi có phép kiểm tra không đạt.

| # | Lỗi được cài | Số phép không đạt | Ví dụ phép phát hiện |
| ---: | --- | ---: | --- |
| 1 | Mất một dòng bán hàng năm 2024 | 24 | Q1 Total Sales 2024 |
| 2 | Chỉ tiêu của Sugar bị nhập hai lần | 4 | Q9 Sales Target 2024 |
| 3 | Fizzy Lifting Drinks bị xếp vào Sugar | 5 | Q9 Actual Sales 2024 của Other và Sugar |
| 4 | Thiếu Fun Dip trong danh mục | 6 | Q5 Số sản phẩm năm 2024 |
| 5 | Kazookles bị trùng trong danh mục | 17 | Q5 Tổng doanh số sản phẩm |
| 6 | DimDate thiếu tháng 6 năm 2024 | 32 | Q1 Total Sales 2024 |
| 7 | Lợi nhuận gộp của Kazookles năm 2022 bị sửa | 4 | Q6 Biên sản phẩm thay đổi giữa các năm |
| 8 | Một dòng bán hàng không có địa lý | 6 | Q3 Tổng khu vực |

Đoạn mã Python và mã kiểm thử là công cụ tạm, không nằm trong repository.

### Cách chạy lại

Chạy sau script 04. Có thể mở tệp trong SSMS và nhấn Execute, hoặc dùng PowerShell tại thư mục gốc của repository:

```powershell
sqlcmd -S "<server>\<instance>" -E -b -W -s "|" -i sql\05_data_analysis.sql
if ($LASTEXITCODE -ne 0) { Write-Host "05_data_analysis.sql failed (exit code $LASTEXITCODE)." }
```

## Day 4 – Power BI Data Model

**Ngày chạy:** 2026-12-31. **Phạm vi:** mô hình trong [dashboard/](../dashboard/README.md) sau khi nạp dữ liệu từ `FMCG_Sales.mart`. Bước này chỉ kiểm tra dữ liệu và quan hệ, trước khi viết measure.

### Kết luận

- Cả 38 cột của sáu bảng khớp SQL Server về tên và kiểu dữ liệu. Năm quan hệ đúng thiết kế: một–nhiều, lọc một chiều, không có bảng ngày tự tạo.
- Cả 11 phép so sánh dữ liệu giữa Power BI và SQL đều khớp.
- B11–B14 vẫn chưa được nghiệm thu, vì chưa có measure và biểu đồ.

### Đối chiếu dữ liệu

Mỗi phép chạy một truy vấn DAX trên mô hình đang mở và một truy vấn SQL trên `mart` trong cùng điều kiện, rồi so từng ô. Sáu phép đầu so Sales, Units, Cost, Gross Profit, số dòng và số đơn ước tính.

| Phép so sánh | Số dòng được so | Kết quả |
| --- | ---: | --- |
| Tổng toàn bộ dữ liệu | 1 | Khớp |
| Lọc qua DimDate: năm và tháng | 48 | Khớp |
| Lọc qua DimGeography: năm, quốc gia và khu vực | 26 | Khớp |
| Lọc qua DimProduct: năm, sản phẩm và nhà máy | 51 | Khớp |
| Lọc qua DimDivision: năm và Division | 12 | Khớp |
| Lọc kết hợp: 2024, Pacific, Chocolate | 1 | Khớp |
| Chọn một Division: số sản phẩm, doanh số 2024 và chỉ tiêu | 3 | Khớp |
| Lọc năm, khu vực hoặc sản phẩm: chỉ tiêu vẫn là 45.000 | 1 | Khớp |
| Nội dung DimProduct | 15 | Khớp |
| Mã bưu chính có số 0 đầu | 1 | Khớp |
| Dòng bán hàng không khớp với bảng Dim nào | 1 | Khớp, không có dòng nào |

| Bảng | Số dòng trong Power BI | Số dòng trong SQL |
| --- | ---: | ---: |
| FactSales | 10.194 | 10.194 |
| FactTarget | 3 | 3 |
| DimDate | 1.461 | 1.461 |
| DimProduct | 15 | 15 |
| DimDivision | 3 | 3 |
| DimGeography | 655 | 655 |

Chỉ tiêu giữ nguyên 45.000 khi lọc theo năm hoặc sản phẩm là hành vi đúng của mô hình, vì FactTarget chỉ nối với DimDivision. Measure chỉ tiêu ở Day 5 phải để trống trong các ngữ cảnh đó.

## Day 4 – DAX Measures

**Ngày chạy:** 2026-12-31. **Phạm vi:** 17 measure trong bảng `_Measures`, gồm M1–M8, S1, O1–O3, hai ghi chú cỡ mẫu và hai measure phụ. Giải thích nằm trong [dax_measures.md](dax_measures.md).

### Kết luận

- Cả 1.181 giá trị được so đều khớp với [analysis_results.md](analysis_results.md), với SQL chạy trực tiếp hoặc với quy tắc trong [kpi_definitions.md](kpi_definitions.md).
- Lần chạy đầu phát hiện một lỗi: Estimated AOV bị làm tròn ở bốn chữ số lẻ, làm lệch tỷ lệ tăng trưởng AOV ở phần rất nhỏ. Measure đã được sửa và toàn bộ phép kiểm tra được chạy lại.
- Sau khi mở lại dự án và nạp lại toàn bộ dữ liệu, mô hình vẫn có đúng năm quan hệ, và thiết lập tự dò quan hệ vẫn tắt trong tệp dự án.
- Đây là kiểm chứng ở tầng measure. Slicer, cross-filter và Edit interactions trên trang thật cần được nghiệm thu ở bước 4.3 và Day 5.

### Kết quả theo nhóm

Các truy vấn DAX chạy trên mô hình đang mở trong Power BI Desktop và mô phỏng bộ lọc của slicer.

| Nhóm kiểm tra | Phạm vi | Số giá trị | Kết quả |
| --- | --- | ---: | --- |
| M1–M7, S1, O1, O2 và ghi chú cỡ mẫu | Bốn năm × 11 bộ lọc: không lọc, Country, Region, Division và Pacific + Chocolate | 484 | Khớp |
| O3 | Toàn công ty và từng Country, Region, Division, bốn năm | 80 | Khớp |
| Sales Share % trên thẻ KPI | Tử số và mẫu số cùng phạm vi, luôn bằng 100% | 44 | Khớp |
| Bảng Q2a, Q2b, Q3a, Q3b | Tháng, quý, khu vực và khu vực theo quý | 189 | Khớp |
| Bảng Q5a, Q6, Q8, Q10 | Sản phẩm, nhà máy và sản phẩm trong Division | 108 | Khớp |
| Mẫu số theo B13 | Top 5 cộng lại 92,36%, bấm vào sản phẩm hoặc nhà máy, bảng Division – sản phẩm | 25 | Khớp |
| Sales Share % khi kết hợp bộ lọc | Sáu tổ hợp slicer, năm cách chia dòng, so với SQL | 143 | Khớp |
| YoY khi kết hợp bộ lọc | Bốn tổ hợp Country, Region, Division qua bốn năm, so với SQL | 32 | Khớp |
| YoY phải để trống | Năm 2021, hai năm liền nhau, hai năm cách nhau, không chọn năm, chỉ chọn tháng | 30 | Khớp |
| YoY cho một phần của năm | Một tháng, ba tháng liền nhau, hai tháng cách nhau | 3 | Khớp |
| Không phát sinh giao dịch | Fun Dip 2024, Nerds 2023 và Nerds 2024 | 22 | Khớp |
| Kỳ ngoài 2021–2024 | Mọi measure để trống | 15 | Khớp |
| Estimated Orders không cộng dồn | 5.111 và 1.723 so với tổng theo Division và sản phẩm | 6 | Khớp |

### Điểm cần kiểm tra ở bước sau

Ba điểm dưới đây được ghi khi chưa có trang báo cáo. Kết quả kiểm tra trên trang nằm ở phần Sales Overview.

- **B12:** khi không có bộ lọc Year, truy vấn của biểu đồ mùa vụ trả về đủ 48 điểm. Cần đặt tương tác từ slicer Year là None rồi kiểm tra lại trên trang.
- **B13:** cần thử Top N và bấm chéo giữa các biểu đồ trên trang thật.
- **B14:** cần kiểm tra ký hiệu “–” cho biên và AOV trống.

## Day 4 – Trang Sales Overview

**Ngày chạy:** 2026-12-31. **Phạm vi:** trang Sales Overview mở trong Power BI Desktop. Bài thử bấm slicer và biểu đồ trên trang, đọc số đang hiển thị rồi so với SQL chạy trên schema `mart` trong cùng điều kiện lọc.

### Kết luận

- Cả 621 phép kiểm tra trên trang đều khớp với SQL, sau khi sửa ba lỗi bên dưới.
- B12 và tiêu chí nghiệm thu số 9 đạt: biểu đồ tháng luôn đủ bốn đường và 48 điểm, dù chọn năm nào.
- Ký hiệu “–” của B14 hiển thị đúng trên thẻ KPI. Phần B14 theo từng sản phẩm thuộc trang Product Performance ở Day 5.
- B13 đạt với slicer và khi bấm vào một khu vực. Top N và bấm vào sản phẩm thuộc Day 5.
- Measure mới Sample Warning khớp SQL ở 300 giá trị: 60 tổ hợp Division, Region và Country, mỗi tổ hợp gồm bốn năm và cả bốn năm gộp lại. Sau khi thêm measure này, 1.181 phép so sánh của phần DAX Measures vẫn khớp.

### Các tình huống đã thử

Ở mỗi tình huống, bài thử so các thẻ KPI, thẻ cảnh báo, từng dòng của bảng khu vực và chiều cao của 48 điểm trên biểu đồ.

| Tình huống | Kỳ vọng | Kết quả |
| --- | --- | --- |
| Mặc định | Năm 2024, Total Sales 46.968,11, tăng 27,43% | Khớp |
| Chọn 2021 | Mọi mức tăng là “–”, biểu đồ không đổi | Khớp |
| Chọn 2022, chọn 2023 | Số của năm đó, biểu đồ không đổi | Khớp |
| Bỏ chọn năm | Bốn năm gộp lại 141.783,63 và 5.111 đơn, mức tăng là “–” | Khớp |
| Chọn 2023 và 2024 | Tổng hai năm, mức tăng là “–” | Khớp |
| Canada, 2024 | Chỉ hiện khu vực có ở Canada, kèm cảnh báo cỡ mẫu | Khớp |
| Pacific và Chocolate, 2024 | 14.937,69, tăng 42,90% | Khớp |
| Sugar, 2024 và 2021 | “Small sample” ở thẻ và từng khu vực | Khớp |
| Gulf và Sugar, 2021 | “Small sample” | Khớp |
| Pacific và Sugar, 2021 | Doanh số 0, biên và AOV là “–”, “No sales in period” | Khớp |
| Bấm vào Pacific trong bảng khu vực | Thẻ và biểu đồ lọc theo Pacific, tỷ trọng trong bảng giữ nguyên | Khớp |
| Bấm vào một điểm trên biểu đồ | Thẻ và bảng không đổi | Khớp |

### Lỗi phát hiện khi thử và cách xử lý

| Lỗi | Ảnh hưởng | Xử lý |
| --- | --- | --- |
| Bấm một năm khác thì năm đó được cộng thêm vào năm đang chọn | Người xem dễ đọc nhầm số gộp hai năm | Bấm sẽ thay thế, giữ Ctrl để chọn nhiều |
| Dấu “–” giữ lại màu xanh hoặc đỏ của lần chọn trước | “–” màu đỏ dễ bị hiểu là giảm | Thêm quy tắc màu xám cho giá trị trống |
| Ghi chú cuối trang bị tràn | Không đọc được dòng cuối | Rút gọn, chuyển định nghĩa cỡ mẫu nhỏ sang thẻ cảnh báo |

### Giới hạn

- Biểu đồ được so qua chiều cao của các điểm, sai lệch tối đa 0,05 pixel. Giá trị chính xác của 48 điểm đã được đối chiếu ở phần DAX Measures.
- Bài thử chạy trên Power BI Desktop, chưa thử trên Power BI Service.

## Day 5 – DAX Measures

**Ngày chạy:** 2026-12-31. **Phạm vi:** 28 measure mới cho trang Product Performance và Target Performance, và bảng phụ `Product View`. Giải thích nằm trong [dax_measures.md](dax_measures.md), mục 5.

### Kết luận

- Cả 11.789 phép so sánh đều khớp với [analysis_results.md](analysis_results.md), với kết quả tính lại từ các dòng bán hàng trong SQL, hoặc với quy tắc trong [kpi_definitions.md](kpi_definitions.md).
- Phần Must được làm và đối chiếu xong trước, sau đó mới thêm Q7 và Q11. Q8 dùng lại measure có sẵn.
- 1.181 phép so sánh của Day 4 được chạy lại trên mô hình mới và vẫn khớp.
- Đây là kiểm chứng ở tầng measure. Nút Top 5, bấm chéo và slicer Division trên trang thật được nghiệm thu ở bước 5.2 và 5.3.

### Kết quả theo nhóm

| Nhóm kiểm tra | Phạm vi | Số phép so sánh | Kết quả |
| --- | --- | ---: | --- |
| Đối chiếu với analysis_results.md | Q5–Q11, gồm Q11 khi có bộ lọc từ bên ngoài | 429 | Khớp |
| Q5, Q6 tính lại từ SQL | 18 tổ hợp Country, Region, Division × 6 lựa chọn năm: từng năm, 2023 và 2024, không chọn năm | 8.520 | Khớp |
| Q7 tính lại từ SQL | 18 tổ hợp × 7 lựa chọn năm. Để trống ở năm 2021, khi chọn nhiều năm hoặc không chọn năm | 753 | Khớp |
| Q8 tính lại từ SQL | 18 tổ hợp × 2024, 2023 và không chọn năm | 486 | Khớp |
| B13 | Bật Top 5, bấm vào từng nhà máy, bấm vào sản phẩm: mẫu số, thứ hạng và biên chung không đổi | 844 | Khớp |
| B11 | Year, Country, Region, tháng, Division hoặc sản phẩm được chọn từ nơi khác | 678 | Khớp |
| Cấp không được phép | Chỉ tiêu để trống ở cả 23 cột của DimDate, DimGeography và DimProduct | 77 | Khớp |
| Share of Division % theo nhà máy | Để trống khi nhà máy có sản phẩm của nhiều Division | 2 | Khớp |

### Bài thử có bắt được lỗi không?

Mười bản sai được đưa tạm vào truy vấn, không sửa tệp mô hình. Bài thử phát hiện cả mười.

| Lỗi giả lập | Phát hiện ở |
| --- | --- |
| Mẫu số giữ sản phẩm đang được bấm hoặc Top 5 | B13 |
| Thứ hạng không có quy tắc phụ khi bằng nhau | Q5 |
| Gỡ bộ lọc trên cả bảng DimProduct, làm mất Division đang chọn | Q5, Q6 |
| Lấy trung bình mức hoàn thành của ba Division | Q9 |
| Không kiểm tra cấp của chỉ tiêu | Q10, xuất hiện sản phẩm không thuộc Division |
| Share of Division % chia cho doanh số toàn công ty | Q10 |
| Thẻ toàn công ty đổi theo slicer Division | B11 |
| Doanh số một sản phẩm bị so với chỉ tiêu cả Division | B11 |
| Margin Mix Effect không kiểm tra kỳ so sánh | Q7 |
| Doanh số từng tháng thay cho lũy kế | Q11 |

Lần thử đầu, bốn lỗi nằm ở measure phụ không bị phát hiện. Nguyên nhân là `DEFINE MEASURE` chỉ thay measure được gọi trực tiếp trong truy vấn, còn các measure khác của mô hình vẫn dùng bản gốc. Sau khi định nghĩa tạm cả những measure phụ thuộc, cả bốn lỗi đều bị phát hiện.

## Day 5 – Trang Product Performance

**Ngày chạy:** 2026-12-31. **Phạm vi:** trang Product Performance mở trong Power BI Desktop, và chạy lại toàn bộ bài thử của Sales Overview vì hai trang dùng chung slicer. Bài thử bấm slicer, nút, bảng và biểu đồ, đọc số đang hiển thị rồi so với SQL trên schema `mart` trong cùng điều kiện lọc.

### Kết luận

- Cả 2.398 phép kiểm tra trên trang Product Performance và 705 phép kiểm tra trên Sales Overview đều khớp ở lần chạy cuối (chạy lại ở bước 5.3, xem ghi chú ở phần Giới hạn).
- B13 đạt: Top 5, bấm vào nhà máy hoặc bấm vào sản phẩm không làm đổi mẫu số tỷ trọng, thứ hạng và biên chung. Tiêu chí nghiệm thu số 8 đạt: năm sản phẩm cộng lại 92,36%, biên chung vẫn là 65,90%.
- B14 đạt: Fun Dip năm 2024 hiện doanh số 0,00, biên “–” và “No sales in period”.
- Bốn slicer đồng bộ theo cả hai chiều giữa hai trang.

### Kiểm tra measure trước khi dựng trang

Bản đã commit ở bước 5.1 được chạy lại và khớp cả 11.789 phép so sánh, cùng 1.181 phép so sánh của Day 4. Tuy vậy, ba trường hợp nằm ngoài bài thử cũ cho kết quả dễ gây hiểu nhầm và đã được sửa.

| Trường hợp | Trước khi sửa | Sau khi sửa |
| --- | --- | --- |
| Dòng tổng khi bảng chỉ còn một sản phẩm (Lickable Wallpaper) | Product Rank là 6, Cumulative Sales Share % là 98,58% | Để trống |
| Dòng tổng của Margin Mix Effect khi chọn Secret Factory | −0,16, trong khi biên chung giảm 0,14 | Để trống, trừ khi có đủ sản phẩm của phạm vi đang chọn |
| YoY Estimated AOV Growth % khi kỳ này không có đơn hàng | −100% | Để trống, vì AOV không xác định |

Sau khi sửa, các bài thử được bổ sung ba trường hợp này và chạy lại trên mô hình mới: 12.149 phép so sánh của Day 5, 1.181 của Day 4 và 300 của Sample Warning đều khớp.

### Các tình huống đã thử

| Tình huống | Kỳ vọng | Kết quả |
| --- | --- | --- |
| Mặc định, năm 2024 | 15 sản phẩm, tổng 46.968,11, Mix Effect −0,14 | Khớp |
| Top 5 | Năm sản phẩm, tổng 43.379,96 và 92,36%, thẻ không đổi, tổng Mix Effect trống | Khớp |
| Top 5 với Pacific, với Sugar | Xếp hạng lại trong phạm vi đang chọn | Khớp |
| Sugar | Fun Dip vẫn có trong bảng | Khớp |
| Sugar và Secret Factory | Còn một sản phẩm, thứ hạng và lũy kế ở dòng tổng để trống | Khớp |
| Bấm tên từng nhà máy trong năm nhà máy | Chỉ hai bảng sản phẩm được lọc | Khớp |
| Top 5 và Lot's O' Nuts | Sản phẩm vừa thuộc Top 5 vừa thuộc nhà máy | Khớp |
| Bấm vào một sản phẩm | Không có gì thay đổi | Khớp |
| 2023, 2021, không chọn năm | Tính lại theo năm. Không có mức tăng và Mix Effect khi không có năm so sánh | Khớp |
| Đổi slicer ở trang này rồi mở Sales Overview, và ngược lại | Hai trang có cùng lựa chọn | Khớp |

### Lỗi phát hiện khi thử và cách xử lý

| Lỗi | Ảnh hưởng | Xử lý |
| --- | --- | --- |
| Cột của Sugar Shack rộng chưa tới 1 pixel | Bấm vào cột không lọc được | Ghi chú trên trang hướng dẫn bấm vào tên nhà máy. Cả năm tên đều đã thử |
| Mix Effect rất nhỏ hiện là “-0.00” | Người xem tưởng có ảnh hưởng âm | Định dạng động, hiện “0.00” |
| “No sales in period” bị cắt trong bảng | Không đọc được cảnh báo | Chia lại độ rộng cột |

### Giới hạn

- Khi máy thiếu bộ nhớ, bảng cần tới khoảng 4 giây để lọc xong. Một lần thử đã báo sai vì đọc số quá sớm. Bài thử được sửa để chờ trang ổn định rồi chạy lại từ đầu.
- Ở bước 5.2, bài thử trên trang không đọc được dòng tổng của bảng và bỏ qua mà không báo. Khi đó dòng tổng mới được đối chiếu ở tầng measure. Ở bước 5.3, bài thử được sửa để bắt buộc có dòng tổng, thêm dòng tổng của bảng khu vực, và chạy lại trên cả hai trang: không có sai lệch.
- Bài thử chạy trên Power BI Desktop, chưa thử trên Power BI Service.

## Day 5 – Trang Target Performance

**Ngày chạy:** 2026-12-31. **Phạm vi:** trang Target Performance mở trong Power BI Desktop, và chạy lại bài thử của hai trang trước. Bài thử bấm slicer, bảng và biểu đồ, đọc số đang hiển thị rồi so với SQL trên schema `mart`.

### Kết luận

- Cả 2.667 phép kiểm tra trên trang đều khớp với SQL.
- B11 và tiêu chí nghiệm thu số 7 đạt: chọn Sugar bằng slicer hoặc bằng biểu đồ, bốn thẻ vẫn là 46.968,11, 45.000,00, +1.968,11 và 104,37%, các biểu đồ vẫn đủ ba Division. Phần chi tiết hiện sáu sản phẩm với tổng 117,40, trong đó Fun Dip bằng 0.
- Khi chưa chọn Division, phần chi tiết có đủ 15 sản phẩm.
- Chỉ tiêu chỉ xuất hiện ở cấp Division và toàn công ty.
- Hai trang trước không bị ảnh hưởng: 2.398 và 705 phép kiểm tra đều khớp.
- Ở tầng measure, 365 phép so sánh mới, 12.149 phép của Day 5, 1.181 phép của Day 4 và 300 phép của Sample Warning đều khớp.

### Các tình huống đã thử

Ở mỗi tình huống, bài thử kiểm tra lại toàn bộ phần cố định: bốn thẻ, sáu thanh, bảng trạng thái và 36 điểm lũy kế.

| Tình huống | Phần chi tiết sản phẩm | Kết quả |
| --- | --- | --- |
| Mặc định | 15 sản phẩm, tổng 46.968,11 | Khớp |
| Slicer Sugar, Chocolate, Other | Sản phẩm của Division đó, tổng tỷ trọng 100% | Khớp |
| Slicer Chocolate và Sugar | Hai Division, không có tổng tỷ trọng vì khác mẫu số | Khớp |
| Bấm biểu đồ: thanh thực tế, thanh chỉ tiêu, tên Division | Giống slicer | Khớp |
| Slicer Chocolate, biểu đồ Sugar | Không có sản phẩm, dòng trạng thái báo “No match” | Khớp |
| Bỏ một trong hai lựa chọn | Theo lựa chọn còn lại | Khớp |
| Slicer Sugar và biểu đồ Sugar | Sáu sản phẩm | Khớp |
| Bấm vào sản phẩm, dòng của bảng trạng thái, điểm trên biểu đồ lũy kế | Không có gì thay đổi | Khớp |
| Sales Overview chọn 2021, Canada, Pacific, Sugar | Trang Target không đổi | Khớp |
| Slicer Other ở trang Target | Slicer của Sales Overview giữ nguyên | Khớp |

### Bài thử có bắt được lỗi không?

Trên một bản sao của báo cáo, toàn bộ thiết lập chặn tương tác được gỡ bỏ. Khi chọn Sugar, biểu đồ Actual vs target chỉ còn hai thanh, bảng trạng thái chỉ còn Sugar, hai biểu đồ lũy kế của Chocolate và Other bị trống, và bài thử báo lỗi. Bốn thẻ vẫn đúng nhờ measure Company, cho thấy lớp bảo vệ thứ hai của B11 hoạt động.

### Lỗi phát hiện khi thử và cách xử lý

| Lỗi | Ảnh hưởng | Xử lý |
| --- | --- | --- |
| Khi bảng sản phẩm đang được chọn, thanh công cụ của nó che slicer Division | Bấm slicer lại trúng biểu tượng lọc | Đặt slicer lên lớp trên cùng, bảng phủ hết khung |
| Dòng Sugar của Target status nằm ngoài khung nhìn | Không thấy Division duy nhất hụt chỉ tiêu | Chia lại chiều cao và độ rộng cột |
| Biểu đồ lũy kế chỉ hiện tám tháng đầu | Không thấy tháng chạm mốc | Dùng trục ngày liên tục |

### Giới hạn

- Sugar chỉ có 13 dòng bán hàng trong năm 2024. Trang nêu mức hụt và cảnh báo cỡ mẫu, không nêu nguyên nhân.
- Chỉ tiêu theo năm dương lịch và gồm cả Canada là giả định (A1, A2), được ghi trên trang.
- Các điểm lũy kế trên trang được so qua chiều cao, sai lệch tối đa 0,1 pixel. Giá trị chính xác được đối chiếu ở tầng measure.
- Bài thử chạy trên Power BI Desktop, chưa thử trên Power BI Service.

## Day 6 – Đối chiếu Excel, SQL và Power BI

**Ngày chạy:** 2026-12-31. **Phạm vi:** số liệu của Q1–Q11, 24 bản ghi mẫu và ba trang báo cáo. **Workbook:** [sales_validation.xlsx](../excel/sales_validation.xlsx), cách đọc và tạo lại ở [excel/README.md](../excel/README.md).

### Kết luận

- 576 phép so sánh, **0 phép kiểm tra FAIL**. Kết quả này nghĩa là mọi chênh lệch nằm trong ngưỡng chấp nhận, không phải mọi số giống hệt nhau. So với SQL vẫn có chênh lệch do làm tròn, tối đa 0,0030 với số tiền và 0,0050 điểm phần trăm với tỷ lệ.
- Trong 576 phép, 524 phép so được với cả SQL và Power BI, 42 phép chỉ với SQL và 10 phép chỉ với Power BI.
- 24 bản ghi mẫu có 960 phép so sánh từng trường, gồm 552 với `clean` và 408 với `mart`: 0 phép kiểm tra FAIL.
- Ba trang báo cáo được mở lại từ bản đã lưu và thử lại. Trong 5.770 phép kiểm tra trên trang và 13.995 phép ở tầng measure có 0 phép kiểm tra FAIL.
- Cả chín tiêu chí nghiệm thu đạt. Tiêu chí số 5 được kiểm tra ở Day 6.2.
- Ngoài chênh lệch do làm tròn, không phát hiện khác biệt nào chưa được ghi nhận. Các khác biệt giữa nguồn và mô hình đều là quyết định đã ghi từ trước.

### Excel tính độc lập như thế nào?

- Bốn sheet `src_*` chép từ CSV. Cả 183.632 ô, kể cả dòng tiêu đề, đã được so lại với CSV: 0 phép kiểm tra FAIL. Cách đếm này khác Day 2, xem phần Số ô dữ liệu ở Day 2 và Day 6.
- Mọi KPI là công thức Excel trên `src_*`. Division chuẩn, nhà máy, khóa đơn hàng suy luận và cờ dòng lặp cũng được Excel tự tính cho từng dòng.
- Không sheet tính toán nào đọc kết quả của SQL hoặc Power BI. Hai nguồn này chỉ được dùng ở cột so sánh.
- Số của SQL lấy từ lần chạy mới của [05_data_analysis.sql](../sql/05_data_analysis.sql). Riêng các tổ hợp bộ lọc dùng truy vấn trực tiếp trên `mart`. Số của Power BI lấy bằng DAX từ các measure của báo cáo, trong cùng điều kiện lọc.
- Giới hạn: ba công cụ dùng chung CSV và chung định nghĩa KPI. Kết quả khớp cho thấy ba công cụ tính giống nhau, không chứng minh dữ liệu nguồn hoặc định nghĩa KPI đúng.

### Số ô dữ liệu ở Day 2 và Day 6

Khi nạp staging ở Day 2, phép so từng ô với CSV báo 183.603 ô. Day 6 báo 183.632 ô. Hai con số chênh 29 vì cách đếm khác nhau, không phải vì dữ liệu thay đổi.

- Day 2 so các bảng trong SQL Server với CSV. Tên cột thuộc cấu trúc bảng, không phải dữ liệu, nên không được đếm.
- Day 6 so các sheet `src_*` với CSV. Dòng tiêu đề cũng là ô trong sheet, nên được đếm.

| Tệp | Số dòng | Số cột | Ô dữ liệu (Day 2) | Ô tiêu đề | Tổng (Day 6) |
| --- | ---: | ---: | ---: | ---: | ---: |
| Candy_Sales | 10.194 | 18 | 183.492 | 18 | 183.510 |
| Candy_Products | 15 | 6 | 90 | 6 | 96 |
| Candy_Factories | 5 | 3 | 15 | 3 | 18 |
| Candy_Targets | 3 | 2 | 6 | 2 | 8 |
| **Tổng** | | **29** | **183.603** | **29** | **183.632** |

### Kết quả theo câu hỏi

| Câu hỏi | Nội dung | Số phép | FAIL | Không có số đối chiếu |
| --- | --- | ---: | ---: | --- |
| Q1 | Toàn công ty theo năm | 25 | 0 | |
| Q2 | 48 tháng, tỷ trọng quý, số năm trên trung bình tháng | 76 | 0 | 28 số không có trong Power BI |
| Q3 | Bốn khu vực theo năm và theo quý | 60 | 0 | |
| Q4 | Đơn hàng và AOV ước tính | 14 | 0 | |
| Q5 | Xếp hạng, tỷ trọng, mức tập trung | 111 | 0 | 4 số Top 1 không có trong Power BI |
| Q6 | Sản phẩm dưới biên chung | 43 | 0 | 10 số không có trong SQL, vì SQL chỉ liệt kê sản phẩm dưới biên chung |
| Q7 | Ảnh hưởng của cơ cấu sản phẩm | 17 | 0 | |
| Q8 | Nhà máy | 25 | 0 | 10 số đếm sản phẩm không có trong Power BI |
| Q9 | Thực tế và chỉ tiêu | 20 | 0 | |
| Q10 | Sản phẩm trong Division | 30 | 0 | |
| Q11 | Doanh số lũy kế, tháng chạm mốc | 52 | 0 | |
| Bộ lọc | KPI ở 13 tổ hợp Year, Country, Region và Division | 103 | 0 | |
| | **Tổng** | **576** | **0** | **52** |

Ngưỡng chấp nhận: số dòng, số lượng, số đơn, thứ hạng và trạng thái phải khớp tuyệt đối. Số tiền lệch tối đa 0,01 và tỷ lệ lệch tối đa 0,01 điểm phần trăm.

| Chênh lệch tuyệt đối lớn nhất | So với SQL | So với Power BI |
| --- | ---: | ---: |
| Số nguyên | 0 | 0 |
| Số tiền | 0,0030 | Dưới 10⁻¹² |
| Tỷ lệ (điểm phần trăm) | 0,0050 | Dưới 10⁻¹² |
| Biên so với biên chung, Mix Effect (điểm phần trăm) | 0,0049 | Dưới 10⁻¹² |

Phần lệch với SQL đến từ việc script SQL in tỷ lệ và AOV với hai chữ số thập phân. Power BI trả đủ số lẻ, nên so với Excel chỉ còn sai số dấu phẩy động của máy tính.

### Bản ghi mẫu

Mẫu được chọn theo quy tắc cố định, không chọn bằng tay. Excel tìm lại cùng các `Row ID` bằng công thức. Có 25 vị trí mẫu, ứng với 24 bản ghi, vì `Row ID` 1 thỏa hai quy tắc.

| Quy tắc | Row ID |
| --- | --- |
| Lấy đều theo `Row ID`, mỗi 1.019 dòng một bản ghi | 1, 1020, 2039, 3058, 4077, 5096, 6115, 7134, 8153, 9172 |
| Mọi dòng có Division khác danh mục | 192, 228, 2717, 6737, 6913, 7380 |
| Cặp lặp đầu tiên | 40, 42 |
| Dòng nghi lặp kỹ thuật từ Day 1 | 1700 |
| Canada, mã bưu chính bắt đầu bằng 0 | 62, 99 |
| Ngày đặt hàng sớm nhất và muộn nhất | 1, 10187 |
| Doanh số lớn nhất, tên sản phẩm thiếu dấu cách | 366, 4 |

`Row ID` 1700 là giá trị nhập cố định duy nhất, vì kết luận của Day 1 dựa trên tập tham chiếu ngoài.

| Nhóm trường | Cách xử lý | Kết quả |
| --- | --- | --- |
| 17 cột nguồn ngoài `Row ID` | Giữ nguyên giá trị ở `clean`. Cột Division được đổi tên thành Source Division | Khớp |
| Order ID, Ship Date, Ship Mode, Customer ID, Source Division | Chỉ giữ ở `clean`, không đưa vào `mart` | Đúng thiết kế |
| Standard Division | Đổi có chủ đích ở sáu dòng Fizzy Lifting Drinks: Sugar thành Other (D4) | Khớp |
| Product Display Name | Thêm dấu cách trong tên Scrumdiddlyumptious, chỉ để hiển thị. Có ở bốn dòng của mẫu | Khớp |
| Khóa đơn hàng suy luận và các cờ | Cột do dự án thêm vào | Khớp |

### Chênh lệch và cách xử lý

| Chênh lệch | Độ lớn | Quyết định |
| --- | ---: | --- |
| Division trong Candy_Sales khác Candy_Products | 6 dòng, trong đó 26,25 doanh số thuộc năm 2024 | Dùng danh mục sản phẩm (D4). Nếu dùng Candy_Sales, 26,25 sẽ chuyển từ Other sang Sugar, tổng công ty không đổi |
| Tên hiển thị khác tên nguồn | 1 sản phẩm | Chỉ sửa ở cột hiển thị |
| Dòng lặp lại 17 cột ngoài `Row ID` | 313 dòng, 3.499,51 doanh số | Giữ trong mọi tổng (D2) |
| Ship Date cách Order Date 2.000–2.011 ngày | Cả 10.194 dòng | Không dùng cho KPI nào |

### Chín tiêu chí nghiệm thu

| Số | Tiêu chí | Kết quả | Bằng chứng |
| ---: | --- | --- | --- |
| 1 | Ba trang trả lời đủ các câu hỏi Must | Đạt | Q1–Q3 ở Sales Overview, Q5–Q6 ở Product Performance, Q9–Q10 ở Target Performance |
| 2 | Tổng toàn bộ dữ liệu khớp SQL | Đạt | 141.783,63, 38.654 và 93.442,80 ở cả ba công cụ |
| 3 | Estimated Orders | Đạt | 5.111 toàn bộ dữ liệu, 1.723 trong năm 2024 |
| 4 | Thực tế và chỉ tiêu 2024 | Đạt | 46.968,11 và 45.000 |
| 5 | Nhận định nêu đủ chỉ số, phạm vi, thời gian, giới hạn và truy vấn SQL | Đạt | Sáu nhận định trong [business_insights_vi.md](business_insights_vi.md) và [bản tiếng Anh](business_insights.md), kiểm tra ở phần Day 6.2 bên dưới |
| 6 | Giao diện tiếng Anh, giả định ghi trên trang | Đạt | Đã xem lại cả ba trang |
| 7 | Chọn Sugar trên trang Target Performance | Đạt | KPI công ty và ba Division không đổi. Sáu sản phẩm, tổng 117,40, Fun Dip bằng 0. Đã thử bằng slicer và bằng biểu đồ |
| 8 | Bật Top 5 ở năm 2024 | Đạt | 92,36% và biên chung 65,90% |
| 9 | Biểu đồ tháng luôn đủ bốn năm | Đạt | Đã thử với từng năm từ 2021 đến 2024 và khi không chọn năm |

### Thử lại báo cáo

Bản sao của báo cáo đã lưu được mở trong Power BI Desktop. Bài thử bấm slicer, bảng và biểu đồ, rồi so số đang hiển thị với SQL.

| Phần | Số phép | FAIL |
| --- | ---: | ---: |
| Trang Sales Overview | 705 | 0 |
| Trang Product Performance | 2.398 | 0 |
| Trang Target Performance | 2.667 | 0 |
| Measure của Day 4 và Sample Warning | 1.481 | 0 |
| Measure của Day 5 | 12.514 | 0 |

### Workbook có bắt được lỗi không?

`Overall result` trong sheet `summary` chỉ báo PASS khi thỏa cả bốn điều kiện:

- Đủ 576 phép đối chiếu KPI, 552 phép với `clean` và 408 phép với `mart`. Ba con số này được đặt cố định trong script tạo workbook.
- Không có kết quả FAIL.
- Cả 20 phép tự kiểm tra đạt. Trong đó có phép đếm lỗi công thức ở sheet tính toán, `reconciliation`, `record_check` và `summary`.
- Cả 16 dòng kết quả của chín tiêu chí nghiệm thu là PASS. Dòng trống, bị lỗi, FAIL hoặc còn ghi PENDING đều không được tính.

**Lỗ hổng của bản đầu.** Bản đầu lấy số phép của `clean` và `mart` bằng PASS cộng FAIL. Khi một kết quả bị xóa, tổng số phép giảm theo và `Overall result` vẫn báo PASS. Vì vậy, số phép kỳ vọng phải là số cố định, không được đếm từ chính bảng đang kiểm tra.

**Thay đổi ở Day 7.1.** Trước đó, `Overall result` vẫn chấp nhận PENDING, vì tiêu chí số 5 còn chờ Day 6.2. Nay cả chín tiêu chí đã có kết quả, nên ô này chỉ báo PASS khi đủ 16 dòng là PASS.

Mỗi lỗi được tạo trên một bản sao tạm. `Overall result` chuyển sang FAIL ở cả 25 trường hợp, và trở lại PASS khi hoàn tác.

**Thiếu kết quả hoặc lỗi công thức**

| Lỗi cố ý | Nơi báo lỗi |
| --- | --- |
| Xóa một kết quả `clean` của bản ghi mẫu | Số phép với `clean` còn 551/552 |
| Xóa một kết quả `mart` của bản ghi mẫu | Số phép với `mart` còn 407/408 |
| Xóa cả một dòng của `record_check` | Số phép với `clean` và `mart` |
| Kết quả `clean` hoặc `mart` bị lỗi `#N/A`, `#DIV/0!` (hai trường hợp) | Số phép và số lỗi công thức |
| Thay một kết quả bằng chữ "n/a" | Số phép với `clean` |
| Giá trị kỳ vọng của `clean` bị lỗi | Kết quả FAIL ở bản ghi mẫu và số lỗi công thức |
| Xóa một kết quả, hoặc cả một dòng của `reconciliation` (hai trường hợp) | Số phép đối chiếu KPI |
| Kết quả, hoặc số Excel của `reconciliation` bị lỗi (hai trường hợp) | Số phép và số lỗi công thức |
| Xóa một phép tự kiểm tra | Số phép tự kiểm tra |
| Kết quả của một tiêu chí nghiệm thu bị xóa hoặc bị lỗi (hai trường hợp) | Số dòng tiêu chí đạt PASS |
| Kết quả của tiêu chí số 5 là PENDING, một chữ khác hoặc FAIL (ba trường hợp) | Số dòng tiêu chí đạt PASS |
| Ô đếm số PASS bị lỗi | Số phép và số lỗi công thức |

**Sai số liệu**

| Lỗi cố ý | Nơi báo lỗi |
| --- | --- |
| Tăng Sales của một dòng nguồn thêm 0,02 | 17 phép ở `reconciliation`, bản ghi mẫu, tiêu chí 2 và 4 |
| Sửa City của một dòng nguồn | Bản ghi mẫu |
| Đổi Division của Fizzy Lifting Drinks trong danh mục | 54 phép ở `reconciliation`, tiêu chí 7 |
| Sửa một số của SQL | 1 phép ở `reconciliation`. Số của Excel không đổi |
| Xóa một số của Power BI | Phép kiểm tra số lượng so sánh |
| Sửa một giá trị của `clean` | Bản ghi mẫu |
| Sửa một giá trị của `mart` | Bản ghi mẫu |

### Lỗi phát hiện khi thử và cách xử lý

Hai bài thử của trang Product Performance dừng ở lần chạy đầu, vì chúng bắt đầu khi báo cáo đang ở trang Target Performance. Đây là lỗi thứ tự chạy của bài thử, không phải lỗi của báo cáo. Khi bắt đầu ở đúng trang, 2.398 phép có 0 phép kiểm tra FAIL.

### Day 6.2 – Kiểm chứng số trong nhận định kinh doanh

- Nhận định có hai bản cùng nội dung: [tiếng Việt](business_insights_vi.md) và [tiếng Anh](business_insights.md).
- Số gốc trong hai bản lấy từ lần chạy mới của [05_data_analysis.sql](../sql/05_data_analysis.sql). Trong 75 số lẻ của Q1–Q11 được dẫn, 71 số nằm trong 576 phép đối chiếu ở trên. Bốn số còn lại được tính lại từ CSV và khớp với SQL: tăng trưởng tháng 5 (−3,70%) và tháng 7 (−2,44%) năm 2024, tỷ trọng 2023 của Lickable Wallpaper (5,53%), và tỷ trọng lợi nhuận gộp 2024 của Chocolate (94,55%).
- Số suy ra, như phần tăng do số đơn hoặc khoảng cách lợi nhuận, lấy từ [06_business_insights.sql](../sql/06_business_insights.sql). Script tính theo hai kịch bản: giữ và bỏ 313 dòng nghi trùng.
- [verify_insights.py](../scripts/validation/verify_insights.py) kiểm tra lại số gốc và số suy ra. Script tính số từ CSV gốc, không dùng SQL, rồi so với kết quả của `06`.

| Phép kiểm tra | Số phép | FAIL |
| --- | ---: | ---: |
| Số của I1–I6, và số cùng kết quả của bảng S, so với số tính từ CSV | 378 | 0 |
| Số tiền và tỷ lệ trong bản tiếng Việt, so với kết quả của truy vấn được dẫn | 155 | 0 |
| Số tiền và tỷ lệ trong bản tiếng Anh, so với kết quả của truy vấn được dẫn | 155 | 0 |
| Hai bản có cùng số, dấu và mã truy vấn ở từng phần | 12 | 0 |

Trong 155 số của mỗi bản, năm số không được in sẵn và được script tính riêng: tổng 10.194 dòng, mức làm tròn 2,5 lần, 7,64%, 102,13% và 831,21.

**Giới hạn của 155 phép kiểm tra.** Mỗi phép chỉ xác nhận con số có mặt trong kết quả của truy vấn được dẫn. Script **không** kiểm tra:

- Dấu của số. Ghi tăng 0,90% thay vì giảm 0,90% vẫn đạt.
- Con số có gắn đúng chỉ số, nhóm hoặc kỳ hay không. Ghi số của Gulf cho Interior vẫn đạt nếu cả hai số đều nằm trong kết quả.
- Số nguyên nhỏ, như 39 dòng hoặc 4/4 năm.
- Ý nghĩa của câu chữ, mức phù hợp của đề xuất và giới hạn đi kèm.

Phép so hai bản phát hiện được trường hợp dấu chỉ sai ở một bản, nhưng không phát hiện khi cả hai cùng sai. Vì vậy, 0 phép kiểm tra FAIL không chứng minh nhận định đúng. Dấu, nhóm, kỳ và câu chữ đã được đọc lại bằng mắt. Bảng S của script `06` kiểm tra riêng 22 kết luận bằng điều kiện SQL.

Chạy lại từ thư mục gốc của dự án:

```
python scripts/validation/verify_insights.py --server <tên máy chủ>
```

**Độ nhạy.** Bảng S của script `06` xét 22 kết luận khi giữ và khi bỏ 313 dòng nghi trùng. Cả 22 kết luận giữ nguyên. Script `06` dừng và báo lỗi nếu một kết luận không đúng trên đủ 10.194 dòng.

| Nhận định | Mã | Kết luận được xét |
| ---: | --- | --- |
| 1 | S1.1–S1.2 | Hướng của phần số đơn và phần giá trị mỗi đơn, năm 2022 gần như đứng yên |
| 2 | S2.1–S2.4 | Tháng cao và thấp điểm, tỷ lệ cao điểm, tháng 10 |
| 3 | S3.1–S3.6 | Thứ hạng khu vực, khoảng cách của Interior và Gulf, tỷ trọng Gulf, thay đổi trong năm |
| 4 | S4.1–S4.3 | Mức tập trung vào Chocolate, tỷ trọng lớn nhất của một sản phẩm |
| 5 | S5.1–S5.3 | Khoảng cách lợi nhuận giả định, Mix Effect, giá trị của một điểm phần trăm biên |
| 6 | S6.1–S6.4 | Toàn công ty đạt chỉ tiêu, chỉ tiêu Chocolate và Sugar so với doanh số, tháng chạm mốc |

**Lỗi phát hiện khi rà soát.** Bản đầu của bảng S in Mix Effect của Lickable Wallpaper là −0,1100 thay vì −0,1094. SQL Server chỉ giữ 6 chữ số lẻ khi chia hai tổng kiểu `DECIMAL(38, 2)`. Phần này đã được đổi sang `FLOAT` trước khi chia. Các bảng I1–I6 không bị ảnh hưởng.

**Tiêu chí số 5.** Mỗi nhận định có đủ chỉ số, thời gian, phạm vi, giới hạn và mã truy vấn SQL. Ngoài yêu cầu của tiêu chí, mỗi nhận định có thêm ý nghĩa nghiệp vụ, đề xuất hành động và dữ liệu cần bổ sung.

**Điểm khác bản sơ bộ của Day 3**

| Nhận định | Bản sơ bộ | Bản chính thức |
| ---: | --- | --- |
| 3 | Gulf nên được xem xét trước | Xem cả Gulf và Interior. So với nhịp tăng chung, Interior hụt 573,94, nhiều hơn 489,84 của Gulf |
| 5 | Lickable Wallpaper đáng xem xét nhất | Vẫn đứng đầu, nhưng khoảng cách giả định chỉ bằng 1,50% lợi nhuận gộp toàn công ty |
| 6 | Chỉ tiêu của Sugar có thể không phù hợp | Không kết luận chỉ tiêu đúng hay sai. Cần hỏi cơ sở của cả hai chỉ tiêu, vì chỉ tiêu của Chocolate cũng thấp hơn 21,04% so với doanh số năm 2023 |

### Giới hạn

- Workbook chỉ được kiểm thử trên một phiên bản: Microsoft 365 trên Windows, bản 64-bit, phiên bản 16.0 build 20625. Excel 2010 trở lên cho Windows là mức tương thích dự kiến, suy ra từ các hàm đã dùng và chưa được kiểm thử.
- Số tham chiếu trong `ref_*` là giá trị tại ngày chạy. Khi dữ liệu hoặc measure thay đổi, cần tạo lại workbook.
- Phản ứng của trang (tiêu chí 1, 6 và 9, cùng thao tác bấm ở tiêu chí 7 và 8) được thử trên Power BI Desktop, không phải bằng công thức Excel.

## Day 7 – Kiểm tra khả năng tái lập

**Ngày chạy:** 2026-12-31. **Phạm vi:** bản clone mới từ GitHub ở commit `f235210`, làm theo [README.md](../README.md).

| Bước | Kết quả |
| --- | --- |
| Clone và so năm CSV nguồn với bản gốc | Giống từng byte |
| Chạy `01`–`06` trên database đã có | Hoàn tất, không lỗi |
| Chạy `01`–`06` từ khi chưa có database, trên một database tạm | Hoàn tất. Kết quả in ra và số dòng của 14 bảng giống lần chạy trên |
| Chạy `verify_insights.py` | 0 phép kiểm tra FAIL |
| Mở PBIP, lần đầu chưa có dữ liệu, rồi nhấn Refresh | Nạp đủ sáu bảng, FactSales có 10.194 dòng. Các số chính trên ba trang khớp kết quả đã kiểm chứng |
| Mở riêng tệp PBIX | Ba trang hiện đúng số, không tạo kết nối nào tới SQL Server |
| Giải nén PBIX để tìm thông tin riêng tư | Có 307 đường dẫn chứa tên tài khoản Windows do Power BI tự ghi. Đã thay bằng chuỗi trung tính. Không có mật khẩu hoặc email |
| Mở lại PBIX sau khi thay | Ba trang và bộ lọc Division hoạt động đúng. Cả 10.194 dòng bán hàng khớp CSV |
| Xuất PDF | Đủ ba trang, số khớp với báo cáo |

**Lỗi gặp khi thử.** Ở lần Refresh đầu, dữ liệu đã nạp đủ nhưng hộp thoại không đóng. Lúc đó script kiểm tra đang truy vấn mô hình liên tục. Khi thử lại từ một bản clone mới và không truy vấn trong lúc nạp, Refresh hoàn tất bình thường.

**Giới hạn.** Phép thử dùng cùng máy đã phát triển dự án, nơi Power BI đã lưu quyền truy cập SQL Server. Trên máy mới, Power BI sẽ hỏi cách đăng nhập ở lần Refresh đầu.
