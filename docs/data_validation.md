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

Mỗi dòng là chỉ tiêu cả năm của một Division. Nối thẳng chỉ tiêu vào các dòng bán hàng năm 2024 rồi cộng sẽ ra 88.485.000 thay vì 45.000. Phải tổng hợp Sales về cấp Division trước khi so sánh.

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
