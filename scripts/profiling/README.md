# Script khảo sát dữ liệu

Các script này tái lập kết quả khảo sát khóa đơn hàng trong [docs/data_profiling.md](../../docs/data_profiling.md) và kiểm tra dữ liệu có đủ cho các câu hỏi nghiệp vụ hay không. Chúng chỉ đọc `data/raw/`, tính toán trong bộ nhớ và in kết quả ra màn hình. Chúng phục vụ giai đoạn tìm hiểu dữ liệu và **không thuộc pipeline phân tích chính**, vốn dùng SQL Server và Power BI.

| Script | Nội dung | Mục trong tài liệu |
| --- | --- | --- |
| `order_id_profile.py` | Cấu trúc `Order ID`, dòng lặp, tiền tố, `Customer ID` | 5 (dòng có nội dung lặp), 6.1–6.4 |
| `order_key_candidates.py` | So sánh 8 khóa ứng viên, hai tiền tố bất thường, đơn Canada, tác động KPI, tính không cộng dồn của Estimated Orders | 6.4–6.7, 6.9 |
| `question_feasibility.py` | Số dòng và số tháng có dữ liệu theo từng nhóm phân tích | [business_requirements.md](../../docs/business_requirements.md), mục 6 |
| `kpi_reference_values.py` | Tính thử KPI, kiểm tra biên lợi nhuận ở cấp tổng hợp, mẫu số của tỷ trọng, sản phẩm không phát sinh doanh số và giá trị đối chiếu | [kpi_definitions.md](../../docs/kpi_definitions.md), mục 3–6 |
| `superstore_reference_check.py` | Đối chiếu với Sample Superstore (tùy chọn, cần tệp ngoài) | 6.8 |
| `common.py` | Đọc dữ liệu, định nghĩa khóa ứng viên, kiểm tra mã băm | |

Các bảng còn lại trong tài liệu (cấu trúc cột, từ điển, bảng ZIP, chỉ tiêu) đến từ lần khảo sát đầu tiên và chưa có script lưu lại.

## Cách chạy

Cần Python 3.10 trở lên (đã chạy thử với 3.13 và 3.14). Bốn script đầu chỉ dùng thư viện chuẩn. Có thể chạy từ thư mục bất kỳ vì đường dẫn dữ liệu được suy ra từ vị trí script. Ví dụ từ thư mục gốc của repository:

```
python scripts/profiling/order_id_profile.py
python scripts/profiling/order_key_candidates.py
python scripts/profiling/question_feasibility.py
python scripts/profiling/kpi_reference_values.py
```

Mỗi script tính SHA-256 của các CSV trong `data/raw/` trước và sau khi chạy. Script dừng với thông báo lỗi nếu năm CSV được Git theo dõi khác phiên bản đã khảo sát hoặc nếu có tệp thay đổi trong khi chạy. `uszips.csv` không bắt buộc.

## Đối chiếu Sample Superstore (tùy chọn)

Bước này cần một bản Sample Superstore 10.194 dòng ở định dạng `.xls`. Tệp chỉ dùng để kiểm chứng khóa đơn hàng và không thuộc pipeline phân tích. Repository không kèm tệp này vì chưa xác minh quyền phân phối lại. Không commit tệp này.

- Bản đã dùng: [Superstore.xls trong repository cabboud28/Data-Analysis-Project-Superstore](https://github.com/cabboud28/Data-Analysis-Project-Superstore/blob/530ecb3a84d9a6187f30f67e2dcd74b3466f6ddb/data/Superstore.xls), do bên thứ ba đăng lại.
- SHA-256: `8e691d38bc0b874a168d1f8a45da9caa35a36385bc5456d07696b66c68fcbb47`
- Lưu tệp vào `data/processed/`. Git bỏ qua thư mục này.

```
pip install xlrd
python scripts/profiling/superstore_reference_check.py data/processed/Superstore.xls
```
