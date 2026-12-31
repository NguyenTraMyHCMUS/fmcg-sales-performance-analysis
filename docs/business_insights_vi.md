# Nhận định kinh doanh — FMCG Sales Performance Analysis

[Bản tiếng Anh](business_insights.md)

**Dữ liệu:** US Candy Distributor, 10.194 dòng bán hàng tại Hoa Kỳ và Canada, theo ngày đặt hàng từ 2021 đến 2024. Kỳ chính là năm 2024, so với năm 2023. Nguồn không ghi loại tiền, nên số tiền không kèm ký hiệu.

## Tóm tắt

| Số | Nhận định | Quyết định được hỗ trợ | Có thể làm ngay? |
| ---: | --- | --- | --- |
| 1 | Doanh số 2024 tăng cùng số đơn, còn giá trị mỗi đơn giảm nhẹ | Chọn chỉ số để theo dõi tăng trưởng | Có |
| 2 | Trung bình một tháng trong nhóm tháng 9, 11 và 12 bán gấp hơn hai lần trung bình chín tháng còn lại, ở cả bốn năm | Lập kế hoạch hàng hóa và nhân lực theo tháng | Có, ở mức kế hoạch sơ bộ |
| 3 | Pacific chiếm 44,15% mức tăng, còn Interior và Gulf tăng chậm hơn toàn công ty | Chọn khu vực cần xem lại trước | Cần thêm dữ liệu trước khi chuyển ngân sách |
| 4 | Hơn 90% doanh số và lợi nhuận gộp đến từ năm sản phẩm Chocolate | Ưu tiên nguồn cung và kế hoạch dự phòng | Có, bắt đầu bằng việc rà soát |
| 5 | Lickable Wallpaper có khoảng cách lợi nhuận giả định lớn nhất, nhưng chỉ bằng 1,50% lợi nhuận gộp công ty | Chọn nơi rà soát chi phí | Cần chi phí chi tiết trước khi đổi giá |
| 6 | Công ty đạt chỉ tiêu, nhưng chỉ tiêu từng Division cách xa doanh số năm trước | Tìm hiểu cơ sở của chỉ tiêu trước khi dùng để đánh giá | Có, bắt đầu bằng việc hỏi người lập chỉ tiêu |

## Cách đọc

- **Mã truy vấn.** Q1–Q11 là bảng kết quả của [05_data_analysis.sql](../sql/05_data_analysis.sql), I1–I6 và S1–S6 là bảng kết quả của [06_business_insights.sql](../sql/06_business_insights.sql). Mã nằm ở cột đầu của mỗi bảng.
- **Kiểm chứng.** Số của Q1–Q11 đã được đối chiếu giữa SQL và Excel, và với Power BI khi báo cáo có số tương ứng. Số của I1–I6 và S1–S6 được tính lại độc lập từ CSV bằng [verify_insights.py](../scripts/validation/verify_insights.py). Kết quả nằm ở phần Day 6 của [data_validation.md](data_validation.md).
- **Quan hệ giữa các con số.** Dữ liệu cho biết điều gì đã xảy ra, không cho biết nguyên nhân. Đề xuất hành động là gợi ý của người phân tích.
- Các mã A, D và L là giả định, quyết định và hạn chế trong [data_profiling.md](data_profiling.md), mục 10.

## 1. Doanh số 2024 tăng cùng số đơn, còn giá trị mỗi đơn giảm nhẹ

**Thời gian:** 2024 so với 2023, có đối chiếu các năm trước. **Phạm vi:** toàn công ty. **Truy vấn:** Q1, Q4, I1.

**Số liệu**

- Doanh số tăng 27,43%, tương đương 10.108,79. Sản lượng tăng 27,14% và lợi nhuận gộp tăng 27,16%.
- Số đơn ước tính tăng từ 1.340 lên 1.723 (28,58%). Giá trị mỗi đơn ước tính giảm từ 27,51 xuống 27,26 (−0,90%).
- Tách mức tăng doanh số theo số học: phần của số đơn là +10.535,16, phần của giá trị mỗi đơn là −426,37. Năm 2023 cũng vậy, với +7.904,81 và −48,14.
- Năm 2022 thì khác: phần của số đơn là +1.687,74 (số đơn tăng 5,83%) nhưng phần của giá trị mỗi đơn là −1.638,64 (giảm 5,35%). Doanh số chỉ tăng 0,17%.

**Ý nghĩa.** Trong hai năm tăng trưởng gần nhất, giá trị mỗi đơn chưa đóng góp vào mức tăng. Nếu chỉ nhìn số đơn, công ty có thể bỏ sót một năm như 2022, khi số đơn tăng nhưng doanh số gần như đứng yên.

**Đề xuất hành động**

1. Theo dõi số đơn và giá trị mỗi đơn cạnh nhau hằng quý. Khi số đơn tăng nhanh hơn doanh số, xem lại các đơn trong quý đó gồm những sản phẩm nào.
2. Nếu muốn tăng giá trị mỗi đơn, thử trước ở quy mô nhỏ và có nhóm so sánh, ví dụ gợi ý mua kèm.

**Dữ liệu cần bổ sung.** Mã khách hàng đáng tin cậy, mã đơn hàng chính thức, kênh bán và lịch khuyến mãi. Có các dữ liệu này mới biết đơn tăng do khách mới hay khách cũ.

**Giới hạn.** Số đơn dựa trên khóa suy luận từ `Order ID`, không được nguồn xác nhận (A6, L3). `Customer ID` không đủ tin cậy để phân tích khách hàng (L4).

## 2. Tháng 9, 11 và 12 là nhóm tháng cao điểm ở cả bốn năm

**Thời gian:** 48 tháng, từ 2021 đến 2024. **Phạm vi:** toàn công ty. **Truy vấn:** Q2a, I2.

**Số liệu**

Mọi phép so sánh đều nằm trong cùng một năm dương lịch, rồi mới xem mẫu có lặp lại giữa các năm hay không.

| Chỉ số | Cách tính | Kết quả của bốn năm |
| --- | --- | --- |
| Cao hơn trung bình tháng | Doanh số của tháng so với doanh số cả năm chia 12 | Tháng 9, 11 và 12: 4/4 năm. Tháng 10: 2/4 năm |
| Tỷ trọng doanh số | Doanh số ba tháng chia doanh số cả năm | 42,30–45,15% |
| Tỷ trọng sản lượng | Số đơn vị của ba tháng chia số đơn vị cả năm | 41,98–45,05% |
| Tỷ lệ cao điểm | Doanh số trung bình một tháng của ba tháng này chia doanh số trung bình một tháng của chín tháng còn lại | 2,20–2,47 lần |

- Tháng 2 thấp nhất và tháng 1 thấp nhì trong năm, ở cả bốn năm.
- Riêng năm 2024, ba tháng bán 5.347 đơn vị, bằng 41,98% sản lượng cả năm.
- Tỷ lệ cao điểm là trung bình của cả nhóm. Con số này không có nghĩa là mỗi tháng trong nhóm đều gấp hơn hai lần từng tháng còn lại.

**Ý nghĩa.** Nếu mẫu này tiếp tục, kế hoạch chia đều theo 12 tháng sẽ thấp hơn nhu cầu ở ba tháng cao điểm và cao hơn ở tháng 1, tháng 2. So một tháng với tháng liền trước cũng dễ hiểu sai, vì mức chênh có thể chỉ là mùa vụ.

**Đề xuất hành động**

1. Lập kế hoạch hàng hóa và nhân lực theo từng tháng. Dùng khoảng 2,2–2,5 lần mức trung bình của chín tháng còn lại làm điểm bắt đầu cho tháng 9, 11 và 12, rồi điều chỉnh theo tồn kho và năng lực thực tế.
2. Lập kế hoạch riêng cho tháng 10, không gộp chung với hai tháng sau.
3. Đánh giá kết quả hằng tháng bằng cách so với cùng tháng năm trước.

**Dữ liệu cần bổ sung.** Tồn kho, số lần hết hàng, thời gian đặt và nhận hàng, năng lực kho và lịch khuyến mãi.

**Giới hạn.** Tháng 9, 11 và 12 được chọn sau khi xem dữ liệu, vì cao hơn trung bình ở cả bốn năm. Mỗi tháng chỉ có bốn quan sát, nên đây là mô tả quá khứ, không phải dự báo. Nguồn không ghi lý do, nên không kết luận mẫu này do ngày lễ hay khuyến mãi. Thời gian là ngày đặt hàng, vì ngày gửi trong nguồn không dùng được (L1).

## 3. Pacific chiếm 44,15% mức tăng, còn Interior và Gulf tăng chậm hơn toàn công ty

**Thời gian:** 2024 so với 2023, có đối chiếu tỷ trọng từ 2021. **Phạm vi:** bốn khu vực, gồm Hoa Kỳ và Canada. **Truy vấn:** Q1, Q3a, Q3b, I3.

**Số liệu**

| Khu vực | Doanh số 2024 | Tăng so với 2023 | Phần trong mức tăng chung | So với nhịp tăng chung |
| --- | ---: | ---: | ---: | ---: |
| Pacific | 16.011,93 | 38,65% | 44,15% | +1.296,32 |
| Atlantic | 13.477,66 | 25,26% | 26,89% | −232,54 |
| Interior | 10.585,87 | 20,87% | 18,08% | −573,94 |
| Gulf | 6.892,65 | 18,97% | 10,87% | −489,84 |

Cột cuối là doanh số thực tế trừ đi mức khu vực sẽ đạt nếu tăng đúng 27,43% như toàn công ty.

- **Gulf** tăng chậm nhất theo phần trăm, và tỷ trọng giảm liên tục từ 16,75% năm 2021 xuống 14,68% năm 2024.
- **Interior** có khoảng cách lớn nhất tính bằng tiền, nhưng mới xuất hiện trong năm 2024. Năm 2023, khu vực này tăng mạnh nhất với 37,99%.
- Mức tăng trong năm 2024 không đều. Interior tăng 102,98% ở Q1 nhưng chỉ 0,47% ở Q3. Gulf giảm 20,81% ở Q1 rồi tăng 52,44% ở Q4.

**Ý nghĩa.** Interior và Gulf đều chậm hơn nhịp chung, nhưng là hai tình huống khác nhau. Gulf giảm tỷ trọng qua nhiều năm, còn Interior chậm lại trong nửa sau của một năm. Vì vậy, một giải pháp chung cho cả hai khu vực có thể không phù hợp.

**Đề xuất hành động**

1. Với Gulf, xem lại độ phủ và kế hoạch bán hàng trong cả bốn năm.
2. Với Interior, xem lại Q3 và Q4 năm 2024 để tìm hiểu vì sao nhịp tăng không giữ được như đầu năm.
3. Chưa chuyển ngân sách giữa các khu vực chỉ dựa trên tốc độ tăng.

**Dữ liệu cần bổ sung.** Quy mô thị trường, chỉ tiêu và chi phí bán hàng theo khu vực, số nhân viên, kênh bán và số khách hàng đang mua.

**Giới hạn.** Tăng chậm hơn công ty không đồng nghĩa với hoạt động kém, vì không có quy mô thị trường để so. Theo quý, số dòng bán hàng của một khu vực khá ít (Gulf có 54 dòng ở Q1 năm 2024), nên phần trăm theo quý dễ biến động.

## 4. Hơn 90% doanh số và lợi nhuận gộp đến từ năm sản phẩm Chocolate

**Thời gian:** 2024, có đối chiếu mức tập trung từ 2021. **Phạm vi:** 15 sản phẩm trong danh mục. **Truy vấn:** Q5a, Q5b, Q8, I4.

**Số liệu**

- Năm sản phẩm Chocolate chiếm 92,36% doanh số và 94,55% lợi nhuận gộp năm 2024. Trong bốn năm, tỷ trọng doanh số của nhóm luôn từ 91,03% đến 95,73%.
- Nhóm này chiếm 90,88% mức tăng doanh số năm 2024.
- Trong nhóm, không sản phẩm nào áp đảo. Tỷ trọng từng sản phẩm từ 16,56% đến 20,30%.
- Theo danh mục, cả năm sản phẩm thuộc hai nhà máy: Lot's O' Nuts (53,43% doanh số) và Wicked Choccy's (38,93%).
- Phép tính minh họa: nếu doanh số Chocolate giảm 10% và mọi thứ khác giữ nguyên, lợi nhuận gộp giảm 2.926,28, tức 9,45% của toàn công ty.

**Ý nghĩa.** Rủi ro nằm ở cả nhóm hàng và hai nhà máy, không nằm ở một sản phẩm. Mười sản phẩm còn lại chỉ chiếm 7,64% doanh số, nên khó bù nếu nhóm Chocolate giảm mạnh.

**Đề xuất hành động**

1. Ưu tiên theo dõi hàng sẵn có cho năm sản phẩm này, nhất là trước tháng 9.
2. Xác nhận hai nhà máy có phương án thay thế khi gián đoạn hay không.
3. Hỏi rõ vai trò của mười sản phẩm còn lại trước khi quyết định mở rộng hoặc loại bỏ. Doanh số thấp chưa đủ để loại một sản phẩm.

**Dữ liệu cần bổ sung.** Tồn kho và số lần hết hàng, sản lượng và công suất của từng nhà máy, nguồn nguyên liệu, số điểm bán của từng sản phẩm.

**Giới hạn.** Nhà máy lấy từ danh mục sản phẩm, không phải từ dữ liệu sản xuất (A5). Nguồn không cho biết mười sản phẩm còn lại bán ít do nhu cầu, do phân phối hay do chủ đích. Trong đó, tám sản phẩm có dưới 30 dòng bán hàng năm 2024, nên không nhận định xu hướng của từng sản phẩm.

## 5. Lickable Wallpaper có khoảng cách lợi nhuận giả định lớn nhất, nhưng chỉ bằng 1,50% lợi nhuận gộp công ty

**Thời gian:** 2024. Thay đổi của biên so với 2023. **Phạm vi:** chín sản phẩm có biên lợi nhuận gộp thấp hơn biên chung 65,90%. **Truy vấn:** Q5a, Q6, Q7a, Q7b, I5.

**Số liệu**

> **Khoảng cách lợi nhuận là một kịch bản giả định, không phải lợi nhuận thực tế đã mất.** Con số trả lời câu hỏi: nếu sản phẩm có biên bằng biên chung 65,90% và doanh số giữ nguyên, lợi nhuận gộp sẽ cao hơn bao nhiêu? Dữ liệu không cho biết mức biên này có đạt được hay không.

Bốn sản phẩm có khoảng cách lớn nhất:

| Sản phẩm | Doanh số | Biên | Khoảng cách lợi nhuận (giả định) | Giá trị của 1 điểm phần trăm biên (giả định) |
| --- | ---: | ---: | ---: | ---: |
| Lickable Wallpaper | 2.920,00 | 50,00% | 464,21 | 29,20 |
| Kazookles | 312,00 | 7,69% | 181,60 | 3,12 |
| Milk Chocolate | 8.752,25 | 64,92% | 85,28 | 87,52 |
| Triple Dazzle Caramel | 9.532,50 | 65,33% | 53,78 | 95,33 |

- Khoảng cách giả định của Lickable Wallpaper bằng 1,50% lợi nhuận gộp thực tế của toàn công ty, của Kazookles bằng 0,59%.
- Lợi nhuận gộp thực tế của Lickable Wallpaper năm 2024 là 1.460,00.
- Biên chung giảm 0,1390 điểm phần trăm so với năm 2023. Trong phép tách theo cơ cấu sản phẩm, Lickable Wallpaper là phần âm lớn nhất, với −0,1094 điểm, khi tỷ trọng tăng từ 5,53% lên 6,22%.

**Ý nghĩa.** Có hai hướng khác nhau. Lickable Wallpaper có biên cách biên chung xa nhất trong các sản phẩm chiếm từ 1% doanh số trở lên. Với Milk Chocolate và Triple Dazzle Caramel, mỗi điểm phần trăm biên có giá trị gấp khoảng ba lần so với Lickable Wallpaper. Biên thấp cũng không phải lý do để ngừng bán: Lickable Wallpaper vẫn có lợi nhuận gộp dương.

**Đề xuất hành động**

1. Yêu cầu bảng chi phí chi tiết của Lickable Wallpaper trước, để biết giá vốn 10,00 trên giá bán 20,00 gồm những gì. Giá bán và giá vốn lấy từ danh mục sản phẩm.
2. Kiểm tra giá bán 3,25 và giá vốn 3,00 của Kazookles có được nhập đúng không.
3. Xem khả năng giảm chi phí ở Triple Dazzle Caramel và Milk Chocolate, vì mỗi điểm phần trăm biên ở đây có giá trị lớn hơn.
4. Chưa tăng giá khi chưa thử ở quy mô nhỏ.

**Dữ liệu cần bổ sung.** Chi phí sản xuất theo thành phần, lịch sử thay đổi giá, chiết khấu, chi phí vận chuyển và tiếp thị theo sản phẩm.

**Giới hạn.** Lickable Wallpaper chỉ có 39 dòng bán hàng năm 2024 và Kazookles có 24 dòng. Lợi nhuận gộp chỉ trừ chi phí sản xuất (L5). Giá không đổi trong bốn năm, nên dữ liệu không cho biết khách hàng phản ứng thế nào khi đổi giá.

## 6. Công ty đạt chỉ tiêu, nhưng chỉ tiêu từng Division cách xa doanh số năm trước

**Thời gian:** 2024, so chỉ tiêu với doanh số 2023. **Phạm vi:** ba Division, gồm Hoa Kỳ và Canada. **Truy vấn:** Q9, Q11b, I6.

**Số liệu**

| | Doanh số 2023 | Chỉ tiêu 2024 | Chỉ tiêu so với 2023 | Doanh số 2024 | Hoàn thành |
| --- | ---: | ---: | ---: | ---: | ---: |
| Chocolate | 34.193,38 | 27.000,00 | −21,04% | 43.379,96 | 160,67% |
| Other | 2.480,50 | 3.000,00 | +20,94% | 3.470,75 | 115,69% |
| Sugar | 185,44 | 15.000,00 | +7.988,87% | 117,40 | 0,78% |
| Toàn công ty | 36.859,32 | 45.000,00 | +22,09% | 46.968,11 | 104,37% |

- Chỉ tiêu của Sugar bằng một phần ba tổng chỉ tiêu, và gấp 80,89 lần năm bán tốt nhất của Division này.
- Chỉ tiêu của Chocolate thấp hơn doanh số năm 2023. Chocolate chạm mốc cả năm ngay trong tháng 10.
- Chocolate vượt 16.379,96, còn Sugar hụt 14.882,60. Nếu không tính Sugar, hai Division còn lại đạt 156,17%.

**Ý nghĩa.** Con số 104,37% của toàn công ty không cho thấy hai khoảng cách ngược chiều ở cấp Division. Mức 160,67% của Chocolate được tính trên một chỉ tiêu thấp hơn cả doanh số năm trước. Mức 0,78% của Sugar được tính trên một chỉ tiêu cao gấp nhiều lần mức từng bán được. Dữ liệu không ghi cách xây dựng chỉ tiêu, nên **không kết luận được chỉ tiêu đặt đúng hay sai**. Khoảng cách này có thể có lý do kinh doanh, như kế hoạch mở rộng Sugar hoặc đổi trọng tâm khỏi Chocolate. Vì vậy, chỉ nên dùng tỷ lệ hoàn thành theo Division để đánh giá kết quả sau khi hiểu cơ sở của chỉ tiêu.

**Đề xuất hành động**

1. Hỏi người lập chỉ tiêu về cơ sở của mức 15.000 cho Sugar và 27.000 cho Chocolate, gồm kế hoạch kinh doanh, cách phân loại sản phẩm và giả định tăng trưởng.
2. Ở kỳ tiếp theo, ghi giả định cạnh từng chỉ tiêu, kèm doanh số năm trước để dễ so sánh.
3. Khi báo cáo kết quả toàn công ty, luôn trình bày kèm ba Division.

**Dữ liệu cần bổ sung.** Cách lập và ngày duyệt chỉ tiêu, kế hoạch kinh doanh của Sugar, chỉ tiêu theo tháng và khu vực, lịch năm tài chính.

**Giới hạn**

- Doanh số năm trước chỉ là một mốc tham khảo, không phải cách duy nhất để lập chỉ tiêu.
- Nguồn chỉ có một mức chỉ tiêu cả năm cho mỗi Division. Năm dương lịch và phạm vi gồm cả Canada là giả định (A1, A2). Nếu chỉ tính Hoa Kỳ, doanh số là 45.959,35 và mức hoàn thành là 102,13%.
- Phần vượt của toàn công ty nhạy với 313 dòng nghi trùng. Nếu bỏ các dòng này, phần vượt giảm từ 1.968,11 còn 831,21 và mức hoàn thành còn 101,85% (I6, kịch bản Without repeats).
- Sugar chỉ có 13 dòng bán hàng năm 2024.

## Độ nhạy với 313 dòng nghi trùng

Số chính giữ cả 313 dòng nghi trùng (D2). Bảng S của script `06` xét 22 kết luận trong hai kịch bản, giữ và bỏ các dòng này. Cả 22 kết luận đều giữ nguyên (`HOLDS`). Bảng dưới là các kết luận tiêu biểu.

| Nhận định | Kết luận được xét | Con số dùng để xét | Giữ đủ dòng | Bỏ dòng nghi trùng | Mã |
| ---: | --- | --- | ---: | ---: | --- |
| 1 | Giá trị mỗi đơn là phần âm trong mức tăng 2023 và 2024 | Phần của giá trị mỗi đơn, 2024 | −426,37 | −298,91 | S1.1 |
| 1 | Năm 2022, số đơn tăng nhưng doanh số thay đổi dưới 1% | Tăng trưởng doanh số 2022 | 0,17% | −0,55% | S1.2 |
| 2 | Tỷ lệ cao điểm từ 2 lần trở lên ở mọi năm | Tỷ lệ thấp nhất trong bốn năm | 2,20 | 2,20 | S2.3 |
| 3 | Interior hụt nhiều nhất so với nhịp tăng chung | Khoảng cách của Interior | −573,94 | −585,61 | S3.2 |
| 3 | Gulf hụt nhiều thứ hai và tăng chậm nhất | Khoảng cách của Gulf | −489,84 | −543,76 | S3.3 |
| 4 | Chocolate chiếm trên 90% doanh số ở mọi năm | Tỷ trọng thấp nhất trong bốn năm | 91,03% | 90,84% | S4.1 |
| 5 | Lickable Wallpaper có khoảng cách giả định lớn nhất | Khoảng cách lợi nhuận giả định | 464,21 | 462,89 | S5.1 |
| 6 | Toàn công ty đạt chỉ tiêu | Mức hoàn thành | 104,37% | 101,85% | S6.1 |
| 6 | Chỉ tiêu Chocolate thấp hơn doanh số 2023 | Chỉ tiêu so với 2023 | −21,04% | −18,70% | S6.2 |

Hai con số nhạy nhất là tăng trưởng 2022, đổi từ tăng nhẹ sang giảm nhẹ, và phần vượt chỉ tiêu của công ty, giảm hơn một nửa. Bảng này chỉ xét ảnh hưởng của các dòng nghi trùng, không xét các giả định khác như A1, A2 hoặc A6.

## Những điều cố ý không kết luận

| Con số | Lý do |
| --- | --- |
| Canada tăng 59,87% | Chỉ có 67 dòng năm 2024 và có dấu hiệu lặp mẫu đơn (L9) |
| Sugar giảm 36,69% | So sánh giữa 13 dòng và 12 dòng bán hàng |
| Tháng 5 giảm 3,70% và tháng 7 giảm 2,44% trong năm 2024 | Mức giảm nhỏ và chỉ dựa trên một cặp năm, nên chưa đủ cơ sở để coi là xu hướng |
| Chỉ tiêu nào đặt đúng hay sai | Nguồn không ghi phương pháp xây dựng chỉ tiêu |
| Nhà máy nào hiệu quả hơn | Nhà máy chỉ được gán theo danh mục, không có dữ liệu sản xuất (A5) |

## Giới hạn chung

- Đây là dữ liệu mẫu của Maven Analytics (L10). Các nhận định minh họa cách phân tích, không mô tả một doanh nghiệp thật.
- Mỗi tỷ lệ so với năm trước dùng năm trước làm mẫu số. Mỗi tỷ trọng dùng tổng của cùng năm làm mẫu số.
