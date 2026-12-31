# Nhận định kinh doanh — FMCG Sales Performance Analysis

**Trạng thái: sơ bộ.** Các nhận định dựa trên kết quả SQL ở Day 3. Bản chính thức sẽ được viết ở Day 6, sau khi Power BI được đối chiếu với SQL.

Mỗi nhận định tách ba phần:

- **Quan sát:** con số lấy trực tiếp từ dữ liệu, kèm mã kết quả trong [analysis_results.md](analysis_results.md).
- **Giả định:** cách hiểu của người phân tích, chưa được dữ liệu chứng minh.
- **Giới hạn:** điều dữ liệu không cho phép kết luận.

## 1. Doanh số năm 2024 tăng nhờ có thêm đơn, không nhờ đơn lớn hơn

- **Quan sát.** Doanh số năm 2024 tăng 27,43%, sản lượng tăng 27,14% và lợi nhuận gộp tăng 27,16% so với năm 2023 (Q1). Số đơn ước tính tăng 28,58%, còn giá trị mỗi đơn ước tính giảm 0,90% (Q4). Giá của cả 15 sản phẩm không đổi trong bốn năm.
- **Giả định.** Muốn tiếp tục tăng doanh số theo cách của năm 2024 thì cần giữ được nhịp tăng số đơn. Giá trị mỗi đơn là hướng chưa đóng góp vào tăng trưởng.
- **Giới hạn.** Số đơn dựa trên khóa suy luận (A6). Dữ liệu không cho biết đơn tăng do có thêm khách hay do khách cũ mua nhiều lần hơn (D8).

## 2. Doanh số dồn vào cuối năm, và mẫu này lặp lại cả bốn năm

- **Quan sát.** Tháng 9, 11 và 12 cao hơn trung bình tháng ở 4/4 năm. Tháng 2 luôn thấp nhất và tháng 1 luôn thấp nhì (Q2a). Q4 chiếm 36,48–39,24% doanh số mỗi năm (Q2b).
- **Giả định.** Kế hoạch hàng hóa và nhân lực nên tính đến giai đoạn cao điểm từ tháng 9. Khi đánh giá một tháng, nên so với cùng tháng năm trước thay vì so với tháng liền trước.
- **Giới hạn.** Mỗi tháng chỉ có bốn quan sát, nên đây là mô tả, không phải dự báo. Nguồn không ghi lý do, nên không kết luận mẫu này do ngày lễ hay khuyến mãi. Tháng 10 chỉ cao hơn trung bình ở 2/4 năm, vì vậy không nên coi cả quý là cao điểm đồng đều.

## 3. Pacific dẫn đầu về quy mô và tốc độ tăng, Gulf giảm dần tỷ trọng

- **Quan sát.** Cả bốn khu vực đều tăng trong năm 2024. Pacific tăng 38,65%, chiếm 34,09% doanh số và đóng góp 4.463,51 trong mức tăng 10.108,79 của toàn công ty, tức 44,15%. Gulf tăng 18,97%, thấp nhất trong bốn khu vực, và tỷ trọng giảm liên tục từ 16,75% năm 2021 xuống 14,68% năm 2024 (Q3a).
- **Giả định.** Gulf là khu vực nên được xem xét trước. Doanh số vẫn tăng, nhưng chậm hơn phần còn lại.
- **Giới hạn.** Mức tăng không đều giữa các quý. Pacific tăng 145,01% ở Q1 nhưng chỉ 26,07–28,72% ở ba quý sau, còn Gulf giảm 20,81% ở Q1 rồi tăng 52,44% ở Q4 (Q3b). Nguồn không có thông tin về nhân viên bán hàng, đối thủ hoặc quy mô thị trường để giải thích khác biệt.

## 4. Kết quả kinh doanh phụ thuộc gần như hoàn toàn vào năm sản phẩm Chocolate

- **Quan sát.** Năm sản phẩm Chocolate chiếm 92,36% doanh số và 94,55% lợi nhuận gộp năm 2024 (Q5a). Cả bốn năm, Top 5 đều là năm sản phẩm này, với tỷ trọng từ 91,03% đến 95,73% (Q5b). Trong nhóm, không sản phẩm nào áp đảo: tỷ trọng từ 16,56% đến 20,30%.
- **Giả định.** Rủi ro nằm ở cấp nhóm hàng hơn là ở một sản phẩm. Một biến động ảnh hưởng đến toàn bộ nhóm Chocolate sẽ tác động mạnh đến công ty.
- **Giới hạn.** Nguồn không cho biết 10 sản phẩm còn lại bán ít do nhu cầu, do phân phối hay do chủ đích kinh doanh. Trong đó 8 sản phẩm có dưới 30 dòng trong năm 2024, nên không nhận định xu hướng của từng sản phẩm này.

## 5. Lickable Wallpaper là sản phẩm biên thấp đáng xem xét nhất

- **Quan sát.** Chín sản phẩm có biên thấp hơn biên chung 65,90%, nhưng mức độ quan trọng rất khác nhau (Q6):
  - Triple Dazzle Caramel và Milk Chocolate chiếm 38,93% doanh số, nhưng biên chỉ thấp hơn biên chung 0,56 và 0,97 điểm phần trăm.
  - Lickable Wallpaper có biên 50,00%, chiếm 6,22% doanh số nhưng chỉ 4,72% lợi nhuận gộp.
  - Kazookles có biên 7,69%, thấp nhất danh mục, nhưng doanh số chỉ 312,00.
- **Quan sát.** Biên chung năm 2024 giảm 0,1390 điểm phần trăm. Tỷ trọng Lickable Wallpaper tăng từ 5,53% lên 6,22% là yếu tố kéo giảm lớn nhất, với −0,1094 điểm (Q7a).
- **Giả định.** Nếu xem lại giá hoặc chi phí, nên bắt đầu với Lickable Wallpaper. Kazookles có biên thấp hơn nhiều, nhưng quy mô nhỏ nên tác động đến lợi nhuận chung hạn chế.
- **Giới hạn.** Lickable Wallpaper chỉ có 39 dòng bán hàng trong năm 2024. Lợi nhuận gộp chỉ trừ chi phí sản xuất (L5). Biên chung thay đổi rất ít, nên đây chưa phải dấu hiệu lợi nhuận suy giảm. Dữ liệu không cho biết doanh số sẽ phản ứng thế nào nếu tăng giá.

## 6. Toàn công ty đạt chỉ tiêu, nhưng Sugar gần như không có doanh số

- **Quan sát.** Toàn công ty đạt 104,37% chỉ tiêu năm 2024. Chocolate vượt 16.379,96 và bù cho phần hụt 14.882,60 của Sugar. Sugar chỉ đạt 0,78%, với 117,40 trên chỉ tiêu 15.000 (Q9).
- **Quan sát.** Doanh số cao nhất một năm của Sugar là 185,44, vào năm 2023. Chỉ tiêu 15.000 gấp khoảng 81 lần mức đó.
- **Quan sát.** Toàn công ty chỉ chạm mốc 45.000 trong tháng 12. Chocolate đã chạm mốc riêng từ tháng 10 và Other từ tháng 11 (Q11b).
- **Giả định.** Chỉ tiêu của Sugar có thể không phù hợp với quy mô bán hàng thực tế. Nên hỏi lại cách đặt chỉ tiêu trước khi đánh giá kết quả bán hàng của Division này.
- **Giới hạn.** Năm áp dụng và phạm vi quốc gia của chỉ tiêu là giả định (A1, A2). Phần vượt của toàn công ty nhạy với các dòng nghi trùng: nếu loại 313 dòng, phần vượt giảm từ 1.968,11 còn 831,21 và mức hoàn thành còn 101,85%. Trạng thái Achieved không đổi trong ba kịch bản đã kiểm tra ([data_validation.md](data_validation.md), Sensitivity Analysis).

## Những điều cố ý không kết luận

| Con số | Lý do |
| --- | --- |
| Canada tăng 59,87% | Chỉ có 67 dòng năm 2024 và có dấu hiệu lặp mẫu đơn (L9) |
| Sugar giảm 36,69% | So sánh giữa 13 dòng và 12 dòng bán hàng |
| Tháng 5 giảm 3,70% và tháng 7 giảm 2,44% trong năm 2024 | Mức giảm nhỏ và thay đổi đáng kể nếu loại các dòng nghi trùng. Không đủ cơ sở để coi là xu hướng |
| Nhà máy nào hiệu quả hơn | Nhà máy chỉ được gán theo danh mục, không có dữ liệu sản xuất (A5) |

## Giới hạn chung

- Đây là dữ liệu mẫu của Maven Analytics (L10). Các nhận định minh họa phương pháp phân tích, không mô tả một doanh nghiệp thật.
- Các con số chính giữ cả 313 dòng nghi trùng (D2). Khi tính thử với 313 dòng bị loại, các mẫu chính ở mục 2–4 không đổi: các tháng cao và thấp điểm, thứ hạng khu vực theo quy mô, khu vực tăng mạnh nhất và chậm nhất, và thứ hạng năm sản phẩm đầu.
- Dữ liệu mô tả điều đã xảy ra, không chứng minh nguyên nhân.
