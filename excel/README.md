# Workbook đối chiếu Excel

[sales_validation.xlsx](sales_validation.xlsx) tính lại số liệu của Q1–Q11 bằng công thức Excel, bắt đầu từ CSV gốc, rồi so với SQL Server và Power BI. Kết quả được ghi trong [data_validation.md](../docs/data_validation.md), phần Day 6.

| Phiên bản Excel | |
| --- | --- |
| Đã kiểm thử | Microsoft 365 trên Windows, bản 64-bit, phiên bản 16.0 build 20625 |
| Dự kiến tương thích, **chưa kiểm thử** | Excel 2010 trở lên cho Windows. `AGGREGATE` có từ Excel 2010, các hàm còn lại có từ Excel 2007 hoặc sớm hơn |

Workbook không có macro, truy vấn hoặc liên kết ngoài.

| Sheet | Nội dung |
| --- | --- |
| `guide` | Hướng dẫn đọc, ngưỡng chấp nhận và giới hạn |
| `summary` | Kết quả chung (Overall result), PASS/FAIL theo câu hỏi, 20 phép tự kiểm tra, chín tiêu chí nghiệm thu |
| `reconciliation` | 576 phép so sánh giữa Excel, SQL và Power BI |
| `record_check` | 24 bản ghi mẫu, so từng trường giữa CSV, `clean` và `mart` |
| `differences` | Chênh lệch đã phát hiện, độ lớn và quyết định xử lý |
| `calc_*` | Công thức tính KPI, cột phụ cho từng dòng và quy tắc chọn mẫu |
| `src_*` | Giá trị nguyên gốc của bốn CSV |
| `ref_*` | Kết quả của SQL và Power BI, là giá trị cố định |

`Overall result` ở ô B2 của `summary` chỉ báo PASS khi đủ 576 phép đối chiếu KPI, 552 phép với `clean`, 408 phép với `mart`, không có FAIL, không có lỗi công thức và cả 16 dòng kết quả của chín tiêu chí nghiệm thu đều là PASS. Các số lượng này được đặt cố định trong [build_workbook.py](../scripts/validation/build_workbook.py). Vì vậy, kết quả bị xóa, bị lỗi hoặc còn ghi PENDING cũng làm ô này báo FAIL.

PASS nghĩa là chênh lệch nằm trong ngưỡng chấp nhận, không phải hai số giống hệt. Script SQL in AOV và tỷ lệ với hai chữ số thập phân, nên vẫn có chênh lệch do làm tròn. Độ lệch lớn nhất được ghi ở cuối sheet `differences`.

Các sheet `calc_*` chỉ đọc `src_*`. Chỉ `reconciliation` và `record_check` đọc `ref_*`, nên số của Excel không phụ thuộc vào SQL hoặc Power BI.

## Tạo lại workbook

Cần Windows, Excel, Python 3.10 trở lên với `openpyxl`, `pywin32`, `pyodbc`, cùng ODBC Driver 17 và `sqlcmd`. Trước đó cần chạy các script SQL từ `01` đến `04` và mở báo cáo trong Power BI Desktop.

```
python scripts/validation/export_references.py --server <tên máy chủ> --pbi-port <cổng>
python scripts/validation/build_workbook.py
```

- `<cổng>` là cổng của mô hình đang mở trong Power BI Desktop. DAX Studio hiện cổng này sau khi kết nối.
- Script đầu chạy [05_data_analysis.sql](../sql/05_data_analysis.sql) và các truy vấn DAX, rồi ghi kết quả vào `data/processed/`. Git không theo dõi thư mục này.
- Script sau chép CSV và viết công thức. Excel mở tệp, tính lại và lưu. Cuối cùng, script xóa đường dẫn và tên người dùng mà Excel ghi vào tệp. **Workbook cũ bị ghi đè.**
- [sample_rules.py](../scripts/validation/sample_rules.py) chứa quy tắc chọn bản ghi mẫu. Sheet `calc_sample` tìm lại cùng các bản ghi đó bằng công thức.
