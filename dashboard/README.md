# Báo cáo Power BI

Dự án Power BI ở định dạng PBIP. Mô hình và báo cáo được lưu dưới dạng văn bản, nên Git hiện được từng thay đổi. PBIP không chứa dữ liệu đã nạp. Tệp PBIX đi kèm có chứa dữ liệu mẫu để xem ngay mà không cần SQL Server. Không tệp nào chứa mật khẩu.

| Thành phần | Nội dung |
| --- | --- |
| `FMCG_Sales_Performance.pbip` | Tệp để mở dự án |
| `FMCG_Sales_Performance.SemanticModel/` | Tham số kết nối, sáu bảng dữ liệu, năm quan hệ, bảng phụ `Product View` và các measure, viết bằng TMDL |
| `FMCG_Sales_Performance.Report/` | Các trang báo cáo |
| `FMCG_Sales_Performance.pbix` | Bản để xem và thao tác, đã có dữ liệu |
| `FMCG_Sales_Performance.pdf` | Bản in ba trang ở năm 2024, không thao tác được |

PBIP là bản gốc để chỉnh sửa. PBIX và PDF được xuất từ PBIP, nên cần xuất lại khi báo cáo hoặc dữ liệu thay đổi.

**Trước khi commit một PBIX mới:** Power BI ghi đường dẫn thư mục làm việc, có tên tài khoản Windows, vào phần dữ liệu nén của tệp. Bản trong repository đã được thay tên này bằng `xxxxx`. Tìm kiếm thông thường không thấy vì phần này bị nén, cần giải nén `DataModel` bằng thư viện như `xpress9` để kiểm tra.

Thiết kế mô hình và lý do nằm trong [data_model.md](../docs/data_model.md). Kết quả đối chiếu với SQL nằm trong [data_validation.md](../docs/data_validation.md), phần Day 4 và Day 5.

## Trang Sales Overview

![Sales Overview, năm 2024](../images/sales_overview.png)

| Thành phần | Trả lời | Bộ lọc tác động |
| --- | --- | --- |
| Thẻ Total Sales, Total Units, Gross Profit, Gross Profit Margin % | Q1 | Bốn slicer và khu vực được bấm trong bảng |
| Monthly sales by year | Q2 | Country, Region, Division và khu vực được bấm. Slicer Year không tác động (B12) |
| Sales by region | Q3 | Bốn slicer |
| Thẻ Estimated Orders, Estimated AOV | Q4 | Như các thẻ KPI |
| Sample Warning | Cảnh báo cỡ mẫu (B3) | Như các thẻ KPI |

- Trang mở ở năm 2024. Bấm một năm khác để thay thế, giữ **Ctrl** để chọn nhiều năm.
- Bấm vào biểu đồ tháng không lọc phần còn lại của trang. Nếu có, việc bấm vào một điểm của năm 2022 khi slicer đang ở 2024 sẽ làm các thẻ trống.
- Không đặt bộ lọc Year ở cấp trang hoặc cấp báo cáo, vì biểu đồ tháng sẽ mất các năm còn lại.

## Trang Product Performance

![Product Performance, năm 2024](../images/product_performance.png)

| Thành phần | Trả lời | Bộ lọc tác động |
| --- | --- | --- |
| Thẻ Total Sales, Gross Profit, Gross Profit Margin %, Top 5 Sales Share % | Tổng quan phạm vi đang chọn | Bốn slicer |
| Sales by product | Q5, Q7 (cột Mix Effect) | Bốn slicer, nút All products / Top 5 và nhà máy được bấm |
| Products below the overall margin | Q6 | Bốn slicer và nhà máy được bấm |
| Sales by factory | Q8 | Bốn slicer |

- Slicer Year, Country, Region và Division được đồng bộ với trang Sales Overview. Chọn ở trang này thì trang kia đổi theo.
- Bấm vào **tên nhà máy** trên trục để lọc hai bảng sản phẩm. Cột của nhà máy lớn cũng bấm được, nhưng cột của Sugar Shack quá mảnh để bấm trúng. Các thẻ, mẫu số tỷ trọng, thứ hạng và biên chung giữ nguyên (B13).
- Bấm vào một sản phẩm không lọc phần còn lại của trang.
- Dòng Total cộng các sản phẩm đang hiện trong bảng. Khi bật Top 5, dòng này là tổng của năm sản phẩm, còn thẻ vẫn là toàn phạm vi.
- Ô tổng của Mix Effect chỉ có giá trị khi bảng hiện đủ sản phẩm, vì chỉ khi đó tổng mới bằng biến động của biên chung.

## Trang Target Performance

![Target Performance, năm 2024](../images/target_performance.png)

Phạm vi cố định: cả năm 2024, gồm Hoa Kỳ và Canada. Slicer của hai trang kia không tác động đến trang này.

| Thành phần | Trả lời | Phản ứng khi chọn Division |
| --- | --- | --- |
| Bốn thẻ Company | Q9, toàn công ty | Không đổi |
| Actual vs target, Target status | Q9, từng Division | Không đổi |
| Cumulative sales in 2024 | Q11 | Không đổi |
| Product detail | Q10 | Lọc theo slicer trong khung này hoặc Division được bấm ở Actual vs target |

- Tiêu đề của bảng sản phẩm luôn ghi đang hiện Division nào. Nếu slicer và biểu đồ chọn hai Division khác nhau, dòng này báo “No match” thay vì để bảng trống.
- Thanh thực tế của Sugar rất ngắn, nên hãy bấm vào **tên Division** hoặc thanh Target.
- Mỗi biểu đồ lũy kế có thang đo riêng, không so chiều cao giữa các ô. Đường nét đứt là chỉ tiêu cả năm, không phải chỉ tiêu tháng (B8).
- Trang không hiển thị chỉ tiêu theo sản phẩm hoặc tháng (D7), và không nêu nguyên nhân Sugar hụt chỉ tiêu, vì dữ liệu chỉ có 13 dòng bán hàng và không có thông tin về nguyên nhân.

## Cách mở

**Chỉ xem báo cáo:** mở `FMCG_Sales_Performance.pbix` bằng Power BI Desktop và không nhấn Refresh. Nút này cần SQL Server.

**Mở dự án PBIP:**

**Yêu cầu:** Power BI Desktop trên Windows có hỗ trợ PBIP (dự án được tạo với bản 2.161), và database `FMCG_Sales` đã được tạo bằng script 01–04 trong `sql/`.

1. Mở `FMCG_Sales_Performance.pbip`. Lần đầu mở, báo cáo chưa có dữ liệu.
2. Nếu SQL Server không nằm ở `localhost`, chọn **Transform data > Edit parameters** và sửa `ServerName`, ví dụ `<server>\<instance>`. Không commit thay đổi này.
3. Nhấn **Refresh**. Khi được hỏi, chọn tab **Windows**, giữ **Use my current credentials** và nhấn **Connect**.
4. Nếu có cảnh báo về kết nối không mã hóa, chỉ chấp nhận khi SQL Server nằm trên chính máy đang dùng.

Dữ liệu được nạp vào Power BI (Import), nên sau khi chạy lại các script SQL cần nhấn **Refresh**.
