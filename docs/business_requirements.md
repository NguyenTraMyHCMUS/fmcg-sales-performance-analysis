# Yêu cầu nghiệp vụ — FMCG Sales Performance Analysis

**Trạng thái:** đã được người dùng xác nhận ngày 2026-12-31.

Tài liệu xác định báo cáo phục vụ ai, trả lời câu hỏi nào và dừng ở đâu. Các quyết định D1–D10, giả định A1–A6 và hạn chế L1–L11 được dẫn từ [data_profiling.md](data_profiling.md), mục 10. Công thức KPI nằm trong [kpi_definitions.md](kpi_definitions.md), mô tả từng trường nằm trong [data_dictionary.md](data_dictionary.md).

## 1. Bối cảnh

US Candy Distributor là nhà phân phối bánh kẹo trong bộ dữ liệu mẫu của Maven Analytics. Dữ liệu gồm giao dịch từ 2021-01-03 đến 2024-12-30 tại Hoa Kỳ và Canada, 15 sản phẩm thuộc ba Division (Chocolate, Sugar, Other) và chỉ tiêu doanh số năm 2024 cho từng Division.

**Vấn đề đặt ra:** người quản lý có dữ liệu giao dịch nhưng chưa có một nơi để xem doanh số thay đổi ra sao, sản phẩm nào tạo ra lợi nhuận gộp và Division nào đạt chỉ tiêu.

Bối cảnh quản lý và người đọc dưới đây là **tình huống giả định cho portfolio**, vì nguồn không mô tả doanh nghiệp hay người dùng báo cáo. Dữ liệu gốc cũng là dữ liệu mẫu (L10), nên nhận định trong dự án minh họa phương pháp phân tích.

## 2. Mục tiêu

1. Theo dõi doanh số, sản lượng và lợi nhuận gộp theo thời gian và khu vực.
2. So sánh đóng góp doanh số và khả năng sinh lời giữa các sản phẩm.
3. Đánh giá mức hoàn thành chỉ tiêu 2024 của từng Division.

## 3. Người đọc và quyết định cần hỗ trợ

| Người đọc | Quyết định cần hỗ trợ | Trang chính |
| --- | --- | --- |
| **Sales Manager** (người đọc chính) | Khu vực và giai đoạn nào cần được xem xét kỹ hơn | Sales Overview |
| Product Manager | Sản phẩm nào nên ưu tiên, sản phẩm nào cần xem lại giá hoặc chi phí | Product Performance |
| Division Manager | Division nào đạt hoặc hụt chỉ tiêu, sản phẩm nào tạo nên kết quả đó | Target Performance |

## 4. Câu hỏi nghiệp vụ

**Must** là bắt buộc để dự án đạt mục tiêu. **Should** chỉ làm khi phần Must đã xong và được kiểm chứng.

| Mã | Câu hỏi | Trang | Ưu tiên |
| --- | --- | --- | --- |
| Q1 | Doanh số, sản lượng và lợi nhuận gộp năm 2024 thay đổi thế nào so với năm 2023? | Sales Overview | Must |
| Q2 | Doanh số biến động ra sao theo tháng, và có mẫu mùa vụ lặp lại giữa các năm không? | Sales Overview | Must |
| Q3 | Khu vực nào đóng góp nhiều nhất và khu vực nào tăng hoặc giảm so với năm trước? | Sales Overview | Must |
| Q4 | Thay đổi doanh số đến từ số đơn ước tính hay từ giá trị mỗi đơn? | Sales Overview | Should |
| Q5 | Sản phẩm nào đóng góp nhiều doanh số và lợi nhuận gộp nhất, và mức độ tập trung ra sao? | Product Performance | Must |
| Q6 | Sản phẩm nào có biên lợi nhuận gộp thấp hơn biên chung, và doanh số của chúng là bao nhiêu? | Product Performance | Must |
| Q7 | Biên lợi nhuận gộp chung thay đổi do cơ cấu sản phẩm như thế nào? | Product Performance | Should |
| Q8 | Doanh số gắn với từng nhà máy theo danh mục sản phẩm là bao nhiêu? | Product Performance | Should |
| Q9 | Mỗi Division hoàn thành bao nhiêu phần trăm chỉ tiêu 2024, chênh lệch bao nhiêu? | Target Performance | Must |
| Q10 | Sản phẩm nào tạo nên doanh số 2024 của mỗi Division? | Target Performance | Must |
| Q11 | Doanh số lũy kế 2024 của mỗi Division chạm mốc chỉ tiêu năm vào tháng nào? | Target Performance | Should |

Q11 so sánh doanh số lũy kế với **một mốc chỉ tiêu năm duy nhất**, không chia chỉ tiêu xuống tháng, nên phù hợp với D7 và B8.

## 5. Phạm vi từng trang báo cáo

Phần này chỉ xác định nội dung. Bố cục và loại biểu đồ sẽ được chọn ở Day 4 và Day 5.

| | Sales Overview | Product Performance | Target Performance |
| --- | --- | --- | --- |
| **Câu hỏi** | Q1–Q4 | Q5–Q8 | Q9–Q11 |
| **KPI bắt buộc** | Total Sales, Total Units, Gross Profit, Gross Profit Margin %, YoY Sales Growth %, YoY Units Growth %, YoY Gross Profit Growth %, Sales Share % | Total Sales, Gross Profit, Gross Profit Margin %, Sales Share %, Gross Profit Share %, Cumulative Sales Share % | Actual Sales 2024, Sales Target 2024, Target Variance, Target Achievement % |
| **KPI tùy chọn** | Estimated Orders, Estimated AOV và tăng trưởng của hai chỉ số này | Margin Mix Effect (pp) | Cumulative Sales 2024 |
| **Chiều phân tích** | Năm, quý, tháng, Region, Country | Division, Product, Factory | Division, Product (chỉ cho thực tế) |
| **Bộ lọc người dùng** | Year, Country, Region, Division | Year, Country, Region, Division | Division |
| **Phạm vi cố định** | Không có | Không có | Năm 2024, gồm Hoa Kỳ và Canada |

**Quy tắc bắt buộc**

- **Trang Target Performance không có bộ lọc Year, Country, Region hoặc Factory.** Chỉ tiêu chỉ có ở cấp Division cho cả năm 2024, nên các bộ lọc này sẽ so doanh số một phần với chỉ tiêu toàn phần. Bộ lọc của hai trang kia không được đồng bộ sang trang này.
- Ở cấp sản phẩm, trang này chỉ hiển thị doanh số thực tế, không hiển thị chỉ tiêu hoặc phần trăm hoàn thành (D7).
- Mức hoàn thành của toàn công ty luôn hiển thị cùng ba Division, vì phần vượt của Division này có thể che phần hụt của Division khác.
- Trạng thái chỉ tiêu chỉ có hai mức: Achieved (từ 100% trở lên) và Not Achieved (dưới 100%). Nguồn không có ngưỡng cảnh báo, nên không tự đặt thêm mức trung gian (B5).
- Dòng tổng của Estimated Orders phải đếm lại số khóa phân biệt, không cộng các dòng con (D3).
- Mọi giá trị tiền hiển thị không kèm ký hiệu tiền tệ (D6).

## 6. Khả năng đáp ứng của dữ liệu

Số liệu dưới đây lấy từ [question_feasibility.py](../scripts/profiling/question_feasibility.py). Chúng giới hạn cách đặt câu hỏi và cách đọc kết quả.

| Quan sát | Hệ quả đối với yêu cầu |
| --- | --- |
| Giá và chi phí đơn vị của cả 15 sản phẩm không đổi trong bốn năm. | Biên lợi nhuận gộp của từng sản phẩm là hằng số. Không phân tích xu hướng biên theo sản phẩm hoặc tác động của giá. Biên chung chỉ thay đổi do cơ cấu sản phẩm (Q7). |
| Bảy sản phẩm có 3–10 dòng trong bốn năm: toàn bộ sáu sản phẩm Sugar và Fizzy Lifting Drinks. | Vẫn hiển thị và tính vào mọi KPI. Gắn cảnh báo cỡ mẫu nhỏ, nhất là khi đọc xu hướng hoặc tăng trưởng. |
| Sugar có 34 dòng, phát sinh ở 21/48 tháng. Năm 2024 có 13 dòng. | Báo cáo mức hoàn thành chỉ tiêu của Sugar kèm số dòng và cảnh báo cỡ mẫu nhỏ. |
| Theo Region và tháng, 47/192 ô có dưới 30 dòng, thấp nhất là 3. Theo Region và quý, không ô nào dưới 43 dòng. | Ưu tiên so sánh khu vực theo quý hoặc năm, và xem xu hướng tháng ở cấp toàn công ty. |
| Canada có 200 dòng, phát sinh ở 37/48 tháng và có dấu hiệu lặp mẫu đơn (L9). | Tính Canada vào tổng, nhưng không nhận định riêng về xu hướng Canada. |

**Quy ước cỡ mẫu nhỏ (B3):** nhóm có dưới 30 dòng bán hàng trong phạm vi đang xét được gắn cảnh báo khi diễn giải kết quả. Ngưỡng này không phải tiêu chuẩn kiểm định thống kê và không phải điều kiện loại bỏ dữ liệu. Mọi dòng vẫn được tính vào KPI.

## 7. Ngoài phạm vi

| Nội dung | Lý do |
| --- | --- |
| Thời gian giao hàng, giao đúng hạn, tối ưu tuyến | `Ship Date` không dùng được (D1, L1) |
| Khách hàng duy nhất, khách quay lại, tỷ lệ giữ chân | `Customer ID` hoạt động như số đơn hàng (D8, L4) |
| Chỉ tiêu theo tháng, quý, khu vực hoặc sản phẩm | Nguồn chỉ có chỉ tiêu năm theo Division (D7) |
| Lợi nhuận ròng, chiết khấu, hoàn trả, chi phí vận chuyển, quy đổi tiền tệ | Không có dữ liệu (L5) |
| Năng suất nhà máy | Nhà máy chỉ được gán theo danh mục sản phẩm (A5) |
| Dự báo và Machine Learning | Ngoài phạm vi dự án |

## 8. Tiêu chí nghiệm thu

1. Báo cáo có đúng ba trang và trả lời được mọi câu hỏi Must.
2. Total Sales, Total Units và Gross Profit trong Power BI khớp SQL trong cùng điều kiện lọc. Trên toàn bộ dữ liệu, các giá trị kỳ vọng là 141.783,63, 38.654 và 93.442,80.
3. Nếu triển khai Q4, Estimated Orders bằng 5.111 trên toàn bộ dữ liệu và 1.723 trong năm 2024.
4. Doanh số thực tế 2024 trên trang Target Performance bằng 46.968,11 và tổng chỉ tiêu bằng 45.000.
5. Mỗi nhận định nêu rõ chỉ số, phạm vi, thời gian và giới hạn, và dẫn được về một truy vấn SQL.
6. Giao diện báo cáo dùng tiếng Anh. Các giả định ảnh hưởng đến cách đọc số liệu được ghi ngay trên trang liên quan.

Các giá trị ở tiêu chí 2–4 giữ cả 313 dòng nghi trùng (D2).

## 9. Quyết định nghiệp vụ

Người dùng xác nhận B1–B10 ngày 2026-12-31.

| Mã | Quyết định |
| --- | --- |
| B1 | Người đọc chính là Sales Manager. Product Manager và Division Manager là người đọc phụ. |
| B2 | Kỳ hiển thị mặc định của Sales Overview và Product Performance là năm 2024, so với năm 2023. Người đọc có thể chọn năm khác. |
| B3 | Nhóm có dưới 30 dòng bán hàng được gắn cảnh báo khi diễn giải. Đây là quy ước của dự án, không phải tiêu chuẩn kiểm định thống kê và không phải điều kiện loại bỏ dữ liệu. |
| B4 | Các câu hỏi Should (Q4, Q7, Q8, Q11) được giữ lại và chỉ làm khi phần Must đã xong. |
| B5 | Trạng thái chỉ tiêu có hai mức: Achieved (từ 100% trở lên) và Not Achieved (dưới 100%). |
| B6 | Target Achievement % và Target Variance chỉ tính ở cấp Division hoặc toàn công ty, cho cả năm 2024, gồm Hoa Kỳ và Canada. |
| B7 | Không phân bổ chỉ tiêu xuống sản phẩm, tháng, quý, quốc gia hoặc khu vực. |
| B8 | Doanh số lũy kế chỉ được so với chỉ tiêu cả năm. |
| B9 | Estimated Orders và Estimated AOV là KPI tùy chọn, dùng khóa đơn hàng suy luận theo D3. |
| B10 | Q6 liệt kê các sản phẩm có biên thấp hơn biên chung trong cùng kỳ và phạm vi phân tích, xếp theo doanh số giảm dần. Không mặc định mọi sản phẩm trong danh sách đều bán chạy. |
