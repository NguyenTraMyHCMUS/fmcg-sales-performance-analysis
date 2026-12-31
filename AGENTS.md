# FMCG Sales Performance Analysis

## Mục tiêu dự án

Xây dựng dự án portfolio ứng tuyển Data Analyst Intern với bộ dữ liệu US Candy Distributor của Maven Analytics. Phân tích hiệu quả bán hàng, khả năng sinh lời của sản phẩm và mức độ hoàn thành chỉ tiêu. Sản phẩm gồm báo cáo Power BI ba trang, script SQL có thể chạy lại, tài liệu nghiệp vụ và các nhận định dựa trên số liệu đã kiểm chứng, được tổ chức trong một repository GitHub.

## Công cụ và cấu trúc repository

- Dùng SQL Server và T-SQL để nạp, kiểm tra, làm sạch, mô hình hóa và phân tích dữ liệu. Đặt các script trong `sql/` theo thứ tự chạy.
- Dùng Power BI và DAX để xây dựng báo cáo và các measure. Lưu tệp báo cáo trong `dashboard/` và hình ảnh trình bày trong `images/`.
- Dùng Excel để đối chiếu độc lập một số bản ghi hoặc số liệu tổng hợp. Lưu workbook đối chiếu trong `excel/` và dữ liệu trung gian trong `data/processed/`.
- Lưu yêu cầu nghiệp vụ, định nghĩa trường dữ liệu và KPI, kết quả kiểm chứng và nhận định kinh doanh trong `docs/`. Theo dõi kế hoạch bảy ngày trong `ROADMAP.md`.

## Quy ước ngôn ngữ

- Dùng tiếng Anh cho `README.md` ở thư mục gốc và `docs/business_insights.md`, vì người đọc chính là nhà tuyển dụng.
- Giữ bản nhận định tiếng Việt ở `docs/business_insights_vi.md` để chuẩn bị phỏng vấn. Khi sửa một bản, cập nhật bản còn lại để hai bản cùng số liệu, giả định, giới hạn và mã truy vấn.
- Dùng tiếng Anh cho giao diện Power BI, tên KPI, measure DAX, bảng, cột, biến và tệp, mã SQL và Python cùng comment, và thông điệp commit Git.
- Dùng tiếng Việt cho các tài liệu còn lại, gồm tài liệu kỹ thuật, nghiệp vụ, kiểm chứng, README trong các thư mục con, `ROADMAP.md` và `AGENTS.md`. Chỉ dịch thêm khi người dùng yêu cầu.
- Trao đổi với người dùng bằng tiếng Việt và nêu lý do của các quyết định kỹ thuật để người dùng có thể trình bày khi phỏng vấn.

## Quy tắc làm việc

- Chỉ đọc dữ liệu trong `data/raw/` và giữ nguyên từng byte của các tệp nguồn. Git chỉ theo dõi các CSV nguồn có quyền phân phối lại đã xác minh và được liệt kê trong [data/README.md](data/README.md). Kiểm tra nguồn và giấy phép trước khi bổ sung tệp vào danh sách.
- Lưu dữ liệu trung gian trong `data/processed/`. Loại trừ dữ liệu trung gian, gói ZIP và tệp phụ trợ cục bộ khỏi Git.
- Không tự tạo bản ghi nguồn, số liệu KPI hoặc kết luận phân tích. Ghi lại các điểm chưa chắc chắn và giới hạn của dữ liệu khi phát hiện.
- Chỉ triển khai từng giai đoạn khi người dùng yêu cầu. Chỉ commit hoặc push sau khi người dùng xác nhận rõ ràng.
- Giữ kiến trúc đơn giản. Không tích hợp AI, Machine Learning hoặc hạ tầng Data Engineering ngoài phạm vi phân tích.
- Loại trừ thông tin xác thực và cấu hình riêng của máy khỏi các tệp được Git theo dõi. Kiểm tra dữ liệu nhúng trong tệp và điều khoản phân phối lại dữ liệu nguồn trước khi đưa tệp vào portfolio công khai.

## Tiêu chuẩn chất lượng

- Trước khi thiết kế quan hệ hoặc xây dựng KPI, xác minh ý nghĩa các trường, mỗi dòng đại diện cho điều gì, khóa nghiệp vụ và phạm vi thời gian của các bảng liên quan. Dựa vào từ điển nguồn và kết quả kiểm tra dữ liệu để đưa ra quyết định.
- Ghi rõ ý nghĩa nghiệp vụ, công thức, mức tổng hợp, bộ lọc và cách xử lý giá trị thiếu hoặc mẫu số bằng 0 của từng KPI trước khi triển khai. Xác minh mức chi tiết và kỳ áp dụng của chỉ tiêu trước khi so sánh với kết quả thực tế.
- Đối chiếu số dòng trước và sau khi nạp, kiểm tra tính duy nhất của khóa, giá trị null, các bản ghi không khớp khi nối bảng và nguy cơ quan hệ làm nhân số dòng hoặc số liệu. Ghi lại ngoại lệ và các quyết định làm sạch.
- Đối chiếu số liệu Power BI quan trọng với SQL trong cùng điều kiện lọc và dùng Excel để kiểm tra mẫu một số bản ghi hoặc số liệu tổng hợp. Ghi kết quả kỳ vọng và thực tế vào tài liệu kiểm chứng.
- Gắn mỗi nhận định kinh doanh với kết quả đã kiểm chứng và phạm vi áp dụng. Ghi đủ các bước thiết lập và chạy để người khác có thể tái lập phân tích.
