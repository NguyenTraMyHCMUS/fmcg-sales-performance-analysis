# Báo cáo Power BI

Dự án Power BI ở định dạng PBIP. Mô hình và báo cáo được lưu dưới dạng văn bản, nên Git hiện được từng thay đổi. Repository không chứa dữ liệu đã nạp hoặc thông tin đăng nhập.

| Thành phần | Nội dung |
| --- | --- |
| `FMCG_Sales_Performance.pbip` | Tệp để mở dự án |
| `FMCG_Sales_Performance.SemanticModel/` | Tham số kết nối, sáu bảng và năm quan hệ, viết bằng TMDL |
| `FMCG_Sales_Performance.Report/` | Các trang báo cáo |

Thiết kế mô hình và lý do nằm trong [data_model.md](../docs/data_model.md). Kết quả đối chiếu với SQL nằm trong [data_validation.md](../docs/data_validation.md), phần Day 4.

## Cách mở

**Yêu cầu:** Power BI Desktop trên Windows có hỗ trợ PBIP (dự án được tạo với bản 2.161), và database `FMCG_Sales` đã được tạo bằng script 01–04 trong `sql/`.

1. Mở `FMCG_Sales_Performance.pbip`. Lần đầu mở, báo cáo chưa có dữ liệu.
2. Nếu SQL Server không nằm ở `localhost`, chọn **Transform data > Edit parameters** và sửa `ServerName`, ví dụ `<server>\<instance>`. Không commit thay đổi này.
3. Nhấn **Refresh**. Khi được hỏi, chọn tab **Windows**, giữ **Use my current credentials** và nhấn **Connect**.
4. Nếu có cảnh báo về kết nối không mã hóa, chỉ chấp nhận khi SQL Server nằm trên chính máy đang dùng.

Dữ liệu được nạp vào Power BI (Import), nên sau khi chạy lại các script SQL cần nhấn **Refresh**.
