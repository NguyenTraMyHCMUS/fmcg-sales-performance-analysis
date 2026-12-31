# Kết quả phân tích SQL — FMCG Sales Performance Analysis

**Ngày chạy:** 2026-12-31. **Script:** [05_data_analysis.sql](../sql/05_data_analysis.sql). **Nguồn:** schema `mart` của `FMCG_Sales`.

Tài liệu trả lời các câu hỏi Q1–Q11 và ghi số liệu để đối chiếu với Power BI ở Day 4 và Day 5. Định nghĩa KPI nằm trong [kpi_definitions.md](kpi_definitions.md), câu hỏi và mã B trong [business_requirements.md](business_requirements.md). Cách kiểm chứng nằm trong [data_validation.md](data_validation.md), phần Day 3. Diễn giải kinh doanh nằm trong [business_insights.md](business_insights.md).

**Điều kiện chung.** Mọi bảng dùng đủ 10.194 dòng, gồm 313 dòng nghi trùng (D2), theo `Order Date` (D1), Division theo danh mục (D4), không kèm ký hiệu tiền tệ (D6). “Small sample” đánh dấu nhóm có dưới 30 dòng bán hàng (B3). YoY là so với năm trước. Mã như Q2a trùng với cột `question` trong kết quả của script.

## 1. Trả lời ngắn

| Câu hỏi | Trả lời |
| --- | --- |
| Q1 | Năm 2024, doanh số tăng 27,43%, sản lượng tăng 27,14% và lợi nhuận gộp tăng 27,16% so với năm 2023 |
| Q2 | Tháng 9, 11 và 12 cao hơn trung bình tháng ở 4/4 năm. Tháng 2 thấp nhất và tháng 1 thấp nhì ở 4/4 năm |
| Q3 | Pacific đóng góp nhiều nhất (34,09%) và tăng mạnh nhất (38,65%). Cả bốn khu vực đều tăng trong năm 2024 |
| Q5 | Năm sản phẩm Chocolate chiếm 92,36% doanh số và 94,55% lợi nhuận gộp năm 2024 |
| Q6 | 9 sản phẩm có biên thấp hơn biên chung 65,90%. Triple Dazzle Caramel, Milk Chocolate và Lickable Wallpaper có doanh số lớn nhất trong nhóm này |
| Q9 | Toàn công ty đạt 104,37%. Chocolate đạt 160,67%, Other đạt 115,69% và Sugar chỉ đạt 0,78% |
| Q10 | Chocolate chia khá đều cho năm sản phẩm. Lickable Wallpaper chiếm 84,13% của Other. Sugar chỉ có 13 dòng bán hàng |
| Q4 | Tăng trưởng năm 2024 đến từ số đơn ước tính (+28,58%). Giá trị mỗi đơn ước tính giảm 0,90% |
| Q7 | Biên chung giảm 0,1390 điểm phần trăm do cơ cấu sản phẩm. Lickable Wallpaper ảnh hưởng nhiều nhất |
| Q8 | Sản phẩm của Lot's O' Nuts và Wicked Choccy's chiếm 92,36% doanh số năm 2024 |
| Q11 | Chocolate chạm mốc chỉ tiêu năm vào tháng 10, Other vào tháng 11, toàn công ty vào tháng 12. Sugar không chạm mốc |

## 2. Trang Sales Overview

### 2.1 KPI theo bộ lọc

Dùng để kiểm tra các thẻ KPI khi chọn một năm và một bộ lọc. Dòng `None` là không chọn Country, Region hoặc Division. Dòng cuối kiểm tra hai bộ lọc cùng lúc. Kết quả cho năm 2021 và 2022 có trong script.

**Year = 2024**

| Bộ lọc | Giá trị | Total Sales | Total Units | Gross Profit | Margin % | YoY Sales | YoY Units | YoY GP | Est. Orders | Est. AOV |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Country | Canada | 1.008,76 | 261 | 657,20 | 65,15% | 59,87% | 44,20% | 55,64% | 36 | 28,02 |
| Country | United States | 45.959,35 | 12.476 | 30.293,59 | 65,91% | 26,86% | 26,83% | 26,65% | 1.687 | 27,24 |
| Division | Chocolate | 43.379,96 | 12.274 | 29.262,84 | 67,46% | 26,87% | 26,81% | 26,73% | 1.690 | 25,67 |
| Division | Other | 3.470,75 | 419 | 1.610,25 | 46,39% | 39,92% | 42,52% | 44,39% | 102 | 34,03 |
| Division | Sugar | 117,40 | 44 | 77,70 | 66,18% | −36,69% | −2,22% | −42,42% | 13 | 9,03 |
| None | All data | 46.968,11 | 12.737 | 30.950,79 | 65,90% | 27,43% | 27,14% | 27,16% | 1.723 | 27,26 |
| Region | Atlantic | 13.477,66 | 3.584 | 8.810,65 | 65,37% | 25,26% | 21,00% | 24,26% | 496 | 27,17 |
| Region | Gulf | 6.892,65 | 1.915 | 4.555,47 | 66,09% | 18,97% | 18,65% | 18,50% | 273 | 25,25 |
| Region | Interior | 10.585,87 | 2.902 | 7.034,83 | 66,45% | 20,87% | 22,09% | 20,60% | 408 | 25,95 |
| Region | Pacific | 16.011,93 | 4.336 | 10.549,84 | 65,89% | 38,65% | 41,47% | 39,32% | 546 | 29,33 |
| Region + Division | Pacific + Chocolate | 14.937,69 | 4.224 | 10.060,15 | 67,35% | 42,90% | 42,80% | 42,85% | 538 | 27,77 |

**Year = 2023**

| Bộ lọc | Giá trị | Total Sales | Total Units | Gross Profit | Margin % | YoY Sales | YoY Units | YoY GP | Est. Orders | Est. AOV |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Country | Canada | 630,97 | 181 | 422,27 | 66,92% | 69,65% | 69,16% | 68,68% | 25 | 25,24 |
| Country | United States | 36.228,35 | 9.837 | 23.918,31 | 66,02% | 26,54% | 23,29% | 26,16% | 1.315 | 27,55 |
| Division | Chocolate | 34.193,38 | 9.679 | 23.090,44 | 67,53% | 23,16% | 23,27% | 23,40% | 1.313 | 26,04 |
| Division | Other | 2.480,50 | 294 | 1.115,20 | 44,96% | 103,49% | 32,43% | 129,32% | 71 | 34,94 |
| Division | Sugar | 185,44 | 45 | 134,94 | 72,77% | 806,80% | 275,00% | 1.115,68% | 12 | 15,45 |
| None | All data | 36.859,32 | 10.018 | 24.340,58 | 66,04% | 27,09% | 23,89% | 26,71% | 1.340 | 27,51 |
| Region | Atlantic | 10.759,40 | 2.962 | 7.090,69 | 65,90% | 20,99% | 20,50% | 21,35% | 391 | 27,52 |
| Region | Gulf | 5.793,58 | 1.614 | 3.844,23 | 66,35% | 22,96% | 20,09% | 22,78% | 214 | 27,07 |
| Region | Interior | 8.757,92 | 2.377 | 5.833,16 | 66,60% | 37,99% | 30,96% | 37,78% | 307 | 28,53 |
| Region | Pacific | 11.548,42 | 3.065 | 7.572,50 | 65,57% | 27,59% | 24,14% | 26,18% | 428 | 26,98 |
| Region + Division | Pacific + Chocolate | 10.453,42 | 2.958 | 7.042,30 | 67,37% | 21,89% | 22,38% | 21,81% | 418 | 25,01 |

Canada năm 2023 có YoY được tính trên 28 dòng của năm 2022, và Sugar chỉ có 4, 5, 12 và 13 dòng lần lượt trong các năm 2021–2024. Các tỷ lệ này không dùng để nhận định xu hướng. Estimated Orders theo Division không cộng lại bằng tổng, vì một đơn có thể chứa sản phẩm của nhiều Division.

### 2.2 Q1 – Thay đổi theo năm

**Bộ lọc:** không có.

| Năm | Total Sales | Total Units | Gross Profit | Margin % | YoY Sales | YoY Units | YoY Gross Profit |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 2021 | 28.953,55 | 7.813 | 18.942,37 | 65,42% | – | – | – |
| 2022 | 29.002,65 | 8.086 | 19.209,06 | 66,23% | 0,17% | 3,49% | 1,41% |
| 2023 | 36.859,32 | 10.018 | 24.340,58 | 66,04% | 27,09% | 23,89% | 26,71% |
| 2024 | 46.968,11 | 12.737 | 30.950,79 | 65,90% | 27,43% | 27,14% | 27,16% |

### 2.3 Q2 – Doanh số theo tháng và quý

**Bộ lọc:** không có. Biểu đồ luôn đủ bốn năm (B12). “Trung bình” là doanh số trung bình một tháng của chính năm đó. Thứ hạng tính trong từng năm, hạng 1 là tháng cao nhất.

**Q2a. Total Sales theo tháng**

| Tháng | 2021 | 2022 | 2023 | 2024 | YoY 2024 | Số năm trên trung bình | Hạng cao nhất | Hạng thấp nhất |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Jan | 1.065,24 | 1.028,66 | 1.319,68 | 2.169,42 | 64,39% | 0 | 11 | 11 |
| Feb | 547,09 | 832,78 | 1.058,31 | 1.495,34 | 41,30% | 0 | 12 | 12 |
| Mar | 2.245,63 | 1.893,27 | 2.144,68 | 3.278,56 | 52,87% | 0 | 6 | 10 |
| Apr | 2.058,97 | 1.929,25 | 2.259,44 | 2.663,00 | 17,86% | 0 | 7 | 10 |
| May | 1.855,21 | 2.096,31 | 3.339,63 | 3.216,05 | −3,70% | 1 | 4 | 9 |
| Jun | 1.838,43 | 1.680,33 | 2.677,83 | 3.537,10 | 32,09% | 0 | 5 | 10 |
| Jul | 1.908,23 | 1.957,15 | 3.066,28 | 2.991,39 | −2,44% | 0 | 5 | 9 |
| Aug | 2.258,46 | 2.219,19 | 2.531,73 | 3.208,37 | 26,73% | 0 | 5 | 8 |
| Sep | 3.927,08 | 3.985,02 | 5.014,08 | 6.443,52 | 28,51% | 4 | 2 | 3 |
| Oct | 2.544,88 | 2.271,10 | 2.804,08 | 4.541,81 | 61,97% | 2 | 4 | 6 |
| Nov | 4.357,18 | 4.560,53 | 4.981,22 | 6.747,64 | 35,46% | 4 | 1 | 3 |
| Dec | 4.347,15 | 4.549,06 | 5.662,36 | 6.675,91 | 17,90% | 4 | 1 | 2 |

**Q2b. Total Sales theo quý, trong ngoặc là tỷ trọng của quý trong năm**

| Quý | 2021 | 2022 | 2023 | 2024 | YoY 2024 |
| --- | ---: | ---: | ---: | ---: | ---: |
| Q1 | 3.857,96 (13,32%) | 3.754,71 (12,95%) | 4.522,67 (12,27%) | 6.943,32 (14,78%) | 53,52% |
| Q2 | 5.752,61 (19,87%) | 5.705,89 (19,67%) | 8.276,90 (22,46%) | 9.416,15 (20,05%) | 13,76% |
| Q3 | 8.093,77 (27,95%) | 8.161,36 (28,14%) | 10.612,09 (28,79%) | 12.643,28 (26,92%) | 19,14% |
| Q4 | 11.249,21 (38,85%) | 11.380,69 (39,24%) | 13.447,66 (36,48%) | 17.965,36 (38,25%) | 33,59% |

Doanh số tăng dần từ Q1 đến Q4 trong cả bốn năm. Năm 2022 có tổng doanh số gần bằng năm 2021 (+0,17%) nhưng vẫn giữ mẫu này.

### 2.4 Q3 – Khu vực

**Q3a. Bộ lọc:** không có. **Mẫu số của Sales Share %:** doanh số toàn công ty của cùng năm.

| Năm | Region | Sales Lines | Total Sales | Sales Share % | Chênh lệch | YoY Sales |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| 2024 | Pacific | 1.112 | 16.011,93 | 34,09% | 4.463,51 | 38,65% |
| 2024 | Atlantic | 965 | 13.477,66 | 28,70% | 2.718,26 | 25,26% |
| 2024 | Interior | 784 | 10.585,87 | 22,54% | 1.827,95 | 20,87% |
| 2024 | Gulf | 518 | 6.892,65 | 14,68% | 1.099,07 | 18,97% |
| 2023 | Pacific | 815 | 11.548,42 | 31,33% | 2.496,88 | 27,59% |
| 2023 | Atlantic | 797 | 10.759,40 | 29,19% | 1.866,76 | 20,99% |
| 2023 | Interior | 609 | 8.757,92 | 23,76% | 2.411,13 | 37,99% |
| 2023 | Gulf | 413 | 5.793,58 | 15,72% | 1.081,90 | 22,96% |
| 2022 | Pacific | 650 | 9.051,54 | 31,21% | −638,10 | −6,59% |
| 2022 | Atlantic | 664 | 8.892,64 | 30,66% | 825,10 | 10,23% |
| 2022 | Interior | 476 | 6.346,79 | 21,88% | −0,23 | 0,00% |
| 2022 | Gulf | 340 | 4.711,68 | 16,25% | −137,67 | −2,84% |
| 2021 | Pacific | 676 | 9.689,64 | 33,47% | – | – |
| 2021 | Atlantic | 560 | 8.067,54 | 27,86% | – | – |
| 2021 | Interior | 466 | 6.347,02 | 21,92% | – | – |
| 2021 | Gulf | 349 | 4.849,35 | 16,75% | – | – |

**Q3b. YoY Sales của từng quý năm 2024 so với cùng quý năm 2023**

| Region | Q1 | Q2 | Q3 | Q4 |
| --- | ---: | ---: | ---: | ---: |
| Pacific | 145,01% | 28,56% | 26,07% | 28,72% |
| Atlantic | 6,63% | −4,84% | 37,40% | 45,66% |
| Interior | 102,98% | 19,93% | 0,47% | 16,13% |
| Gulf | −20,81% | 15,92% | 7,87% | 52,44% |

Mức tăng không đều trong năm. Gulf giảm ở Q1 và Atlantic giảm ở Q2, dù cả năm đều tăng.

### 2.5 Q4 – Số đơn và giá trị đơn (tùy chọn)

**Bộ lọc:** không có. Số đơn dùng khóa suy luận (D3).

| Năm | Estimated Orders | Estimated AOV | YoY Sales | YoY Orders | YoY AOV |
| --- | ---: | ---: | ---: | ---: | ---: |
| 2021 | 995 | 29,10 | – | – | – |
| 2022 | 1.053 | 27,54 | 0,17% | 5,83% | −5,35% |
| 2023 | 1.340 | 27,51 | 27,09% | 27,26% | −0,13% |
| 2024 | 1.723 | 27,26 | 27,43% | 28,58% | −0,90% |

## 3. Trang Product Performance

### 3.1 Q5 – Đóng góp và tập trung

**Bộ lọc:** Year = 2024. **Mẫu số:** toàn bộ sản phẩm năm 2024, doanh số 46.968,11 và lợi nhuận gộp 30.950,79 (B13).

**Q5a. Đủ 15 sản phẩm**

| Hạng | Sản phẩm | Sales Lines | Total Sales | Gross Profit | Sales Share % | Cumulative % | GP Share % | Ghi chú |
| ---: | --- | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| 1 | Wonka Bar - Triple Dazzle Caramel | 677 | 9.532,50 | 6.227,90 | 20,30% | 20,30% | 20,12% | – |
| 2 | Wonka Bar - Scrumdiddlyumptious | 674 | 9.306,00 | 6.462,50 | 19,81% | 40,11% | 20,88% | – |
| 3 | Wonka Bar - Milk Chocolate | 698 | 8.752,25 | 5.682,23 | 18,63% | 58,74% | 18,36% | – |
| 4 | Wonka Bar - Fudge Mallows | 588 | 8.010,00 | 5.340,00 | 17,05% | 75,80% | 17,25% | – |
| 5 | Wonka Bar - Nutty Crunch Surprise | 620 | 7.779,21 | 5.550,21 | 16,56% | 92,36% | 17,93% | – |
| 6 | Lickable Wallpaper | 39 | 2.920,00 | 1.460,00 | 6,22% | 98,58% | 4,72% | – |
| 7 | Kazookles | 24 | 312,00 | 24,00 | 0,66% | 99,24% | 0,08% | Small sample |
| 8 | Wonka Gum | 44 | 212,50 | 110,50 | 0,45% | 99,69% | 0,36% | – |
| 9 | Hair Toffee | 2 | 31,50 | 24,50 | 0,07% | 99,76% | 0,08% | Small sample |
| 10 | Everlasting Gobstopper | 1 | 30,00 | 24,00 | 0,06% | 99,83% | 0,08% | Small sample |
| 11 | SweeTARTS | 4 | 30,00 | 14,00 | 0,06% | 99,89% | 0,05% | Small sample |
| 12 | Fizzy Lifting Drinks | 2 | 26,25 | 15,75 | 0,06% | 99,94% | 0,05% | Small sample |
| 13 | Laffy Taffy | 4 | 19,90 | 12,40 | 0,04% | 99,99% | 0,04% | Small sample |
| 14 | Nerds | 2 | 6,00 | 2,80 | 0,01% | 100,00% | 0,01% | Small sample |
| – | Fun Dip | 0 | 0,00 | 0,00 | 0,00% | – | 0,00% | No sales in period |

**Q5b. Mức độ tập trung từng năm**, Top 5 xếp hạng lại trong mỗi năm

| Năm | Sản phẩm có doanh số | Top 1 | Top 5 | GP Share % của Top 5 | Sản phẩm Chocolate trong Top 5 |
| --- | ---: | ---: | ---: | ---: | ---: |
| 2021 | 12 | 19,72% | 91,03% | 93,76% | 5 |
| 2022 | 11 | 21,93% | 95,73% | 97,41% | 5 |
| 2023 | 14 | 19,39% | 92,77% | 94,86% | 5 |
| 2024 | 14 | 20,30% | 92,36% | 94,55% | 5 |

Danh mục có đúng năm sản phẩm Chocolate, nên Top 5 của cả bốn năm là cùng năm sản phẩm đó.

### 3.2 Q6 – Sản phẩm có biên thấp hơn biên chung

**Bộ lọc:** Year = 2024. **Biên chung:** 65,90%, tính trên toàn bộ sản phẩm. Xếp theo Total Sales giảm dần (B10). Chênh lệch tính từ giá trị chưa làm tròn, nên có thể lệch 0,01 so với phép trừ hai số đã làm tròn.

| Sản phẩm | Sales Lines | Total Sales | Sales Share % | Margin % | So với biên chung (điểm %) | GP Share % | Ghi chú |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| Wonka Bar - Triple Dazzle Caramel | 677 | 9.532,50 | 20,30% | 65,33% | −0,56 | 20,12% | – |
| Wonka Bar - Milk Chocolate | 698 | 8.752,25 | 18,63% | 64,92% | −0,97 | 18,36% | – |
| Lickable Wallpaper | 39 | 2.920,00 | 6,22% | 50,00% | −15,90 | 4,72% | – |
| Kazookles | 24 | 312,00 | 0,66% | 7,69% | −58,21 | 0,08% | Small sample |
| Wonka Gum | 44 | 212,50 | 0,45% | 52,00% | −13,90 | 0,36% | – |
| SweeTARTS | 4 | 30,00 | 0,06% | 46,67% | −19,23 | 0,05% | Small sample |
| Fizzy Lifting Drinks | 2 | 26,25 | 0,06% | 60,00% | −5,90 | 0,05% | Small sample |
| Laffy Taffy | 4 | 19,90 | 0,04% | 62,31% | −3,59 | 0,04% | Small sample |
| Nerds | 2 | 6,00 | 0,01% | 46,67% | −19,23 | 0,01% | Small sample |

### 3.3 Q7 – Ảnh hưởng của cơ cấu sản phẩm đến biên (tùy chọn)

**Q7a. Năm 2024 so với năm 2023**, xếp từ ảnh hưởng giảm nhiều nhất đến tăng nhiều nhất

| Sản phẩm | Margin % | Tỷ trọng 2023 | Tỷ trọng 2024 | Margin Mix Effect (pp) |
| --- | ---: | ---: | ---: | ---: |
| Lickable Wallpaper | 50,00% | 5,53% | 6,22% | −0,1094 |
| Wonka Bar - Nutty Crunch Surprise | 71,35% | 18,10% | 16,56% | −0,0818 |
| Everlasting Gobstopper | 80,00% | 0,27% | 0,06% | −0,0290 |
| Wonka Gum | 52,00% | 0,32% | 0,45% | −0,0192 |
| Hair Toffee | 77,78% | 0,12% | 0,07% | −0,0065 |
| Wonka Bar - Triple Dazzle Caramel | 65,33% | 19,39% | 20,30% | −0,0064 |
| Wonka Bar - Fudge Mallows | 66,67% | 17,87% | 17,05% | −0,0052 |
| SweeTARTS | 46,67% | 0,04% | 0,06% | −0,0037 |
| Wonka Bar - Milk Chocolate | 64,92% | 18,30% | 18,63% | −0,0037 |
| Nerds | 46,67% | 0,00% | 0,01% | −0,0025 |
| Laffy Taffy | 62,31% | 0,03% | 0,04% | −0,0004 |
| Fizzy Lifting Drinks | 60,00% | 0,05% | 0,06% | −0,0003 |
| Fun Dip | 40,00% | 0,03% | 0,00% | 0,0085 |
| Wonka Bar - Scrumdiddlyumptious | 69,44% | 19,09% | 19,81% | 0,0245 |
| Kazookles | 7,69% | 0,83% | 0,66% | 0,0960 |

**Q7b. Thay đổi của biên chung qua các năm.** Tổng ảnh hưởng khớp với thay đổi thực tế ở cả ba cặp năm.

| Năm | Biên năm trước, % | Biên trong năm, % | Thay đổi (pp) | Tổng Mix Effect (pp) |
| --- | ---: | ---: | ---: | ---: |
| 2022 | 65,4233 | 66,2321 | 0,8088 | 0,8088 |
| 2023 | 66,2321 | 66,0364 | −0,1957 | −0,1957 |
| 2024 | 66,0364 | 65,8975 | −0,1390 | −0,1390 |

### 3.4 Q8 – Nhà máy theo danh mục (tùy chọn)

**Bộ lọc:** Year = 2024. **Mẫu số:** toàn bộ doanh số năm 2024. Nhà máy lấy từ danh mục sản phẩm, nên bảng này không phản ánh sản lượng hoặc năng suất của nhà máy (A5).

| Factory | Sản phẩm trong danh mục | Có doanh số | Sales Lines | Total Sales | Sales Share % |
| --- | ---: | ---: | ---: | ---: | ---: |
| Lot's O' Nuts | 3 | 3 | 1.882 | 25.095,21 | 53,43% |
| Wicked Choccy's | 2 | 2 | 1.375 | 18.284,75 | 38,93% |
| Secret Factory | 3 | 3 | 84 | 3.162,50 | 6,73% |
| The Other Factory | 2 | 2 | 26 | 343,50 | 0,73% |
| Sugar Shack | 5 | 4 | 12 | 82,15 | 0,17% |

## 4. Trang Target Performance

**Phạm vi cố định cho cả trang:** năm 2024, gồm Hoa Kỳ và Canada (B6, B11).

### 4.1 Q9 – Hoàn thành chỉ tiêu

| Division | Sales Lines | Actual Sales 2024 | Sales Target 2024 | Target Variance | Target Achievement % | Trạng thái | Ghi chú |
| --- | ---: | ---: | ---: | ---: | ---: | --- | --- |
| Chocolate | 3.257 | 43.379,96 | 27.000,00 | 16.379,96 | 160,67% | Achieved | – |
| Other | 109 | 3.470,75 | 3.000,00 | 470,75 | 115,69% | Achieved | – |
| Sugar | 13 | 117,40 | 15.000,00 | −14.882,60 | 0,78% | Not Achieved | Small sample |
| Toàn công ty | 3.379 | 46.968,11 | 45.000,00 | 1.968,11 | 104,37% | Achieved | – |

### 4.2 Q10 – Sản phẩm tạo nên kết quả của Division

**Mẫu số của tỷ trọng:** doanh số 2024 của chính Division đó, khác với mẫu số ở Q5. Không đặt chỉ tiêu cạnh sản phẩm (D7).

| Division | Sản phẩm | Sales Lines | Actual Sales 2024 | Tỷ trọng trong Division | Ghi chú |
| --- | --- | ---: | ---: | ---: | --- |
| Chocolate | Wonka Bar - Triple Dazzle Caramel | 677 | 9.532,50 | 21,97% | – |
| Chocolate | Wonka Bar - Scrumdiddlyumptious | 674 | 9.306,00 | 21,45% | – |
| Chocolate | Wonka Bar - Milk Chocolate | 698 | 8.752,25 | 20,18% | – |
| Chocolate | Wonka Bar - Fudge Mallows | 588 | 8.010,00 | 18,46% | – |
| Chocolate | Wonka Bar - Nutty Crunch Surprise | 620 | 7.779,21 | 17,93% | – |
| Other | Lickable Wallpaper | 39 | 2.920,00 | 84,13% | – |
| Other | Kazookles | 24 | 312,00 | 8,99% | Small sample |
| Other | Wonka Gum | 44 | 212,50 | 6,12% | – |
| Other | Fizzy Lifting Drinks | 2 | 26,25 | 0,76% | Small sample |
| Sugar | Hair Toffee | 2 | 31,50 | 26,83% | Small sample |
| Sugar | Everlasting Gobstopper | 1 | 30,00 | 25,55% | Small sample |
| Sugar | SweeTARTS | 4 | 30,00 | 25,55% | Small sample |
| Sugar | Laffy Taffy | 4 | 19,90 | 16,95% | Small sample |
| Sugar | Nerds | 2 | 6,00 | 5,11% | Small sample |
| Sugar | Fun Dip | 0 | 0,00 | 0,00% | No sales in period |

### 4.3 Q11 – Doanh số lũy kế và mốc chỉ tiêu năm (tùy chọn)

**Q11a. Doanh số lũy kế**

| Đến hết tháng | Chocolate | Other | Sugar | Toàn công ty |
| --- | ---: | ---: | ---: | ---: |
| 2024-01 | 2.148,68 | 18,75 | 1,99 | 2.169,42 |
| 2024-02 | 3.354,02 | 308,75 | 1,99 | 3.664,76 |
| 2024-03 | 6.428,58 | 511,25 | 3,49 | 6.943,32 |
| 2024-04 | 8.928,08 | 668,75 | 9,49 | 9.606,32 |
| 2024-05 | 12.050,13 | 762,75 | 9,49 | 12.822,37 |
| 2024-06 | 15.255,73 | 1.071,75 | 31,99 | 16.359,47 |
| 2024-07 | 18.191,12 | 1.117,25 | 42,49 | 19.350,86 |
| 2024-08 | 21.304,49 | 1.212,25 | 42,49 | 22.559,23 |
| 2024-09 | 26.969,28 | 1.957,00 | 76,47 | 29.002,75 |
| 2024-10 | 30.894,34 | 2.558,75 | 91,47 | 33.544,56 |
| 2024-11 | 37.083,55 | 3.091,25 | 117,40 | 40.292,20 |
| 2024-12 | 43.379,96 | 3.470,75 | 117,40 | 46.968,11 |

**Q11b. Tháng đầu tiên có lũy kế từ mức chỉ tiêu trở lên**

| Division | Sales Target 2024 | Tháng chạm mốc |
| --- | ---: | --- |
| Chocolate | 27.000,00 | 2024-10 |
| Other | 3.000,00 | 2024-11 |
| Sugar | 15.000,00 | Not reached in 2024 |
| Toàn công ty | 45.000,00 | 2024-12 |

Cuối tháng 9, Chocolate còn thiếu 30,72 so với mốc 27.000. Mốc này là chỉ tiêu cả năm, không phải chỉ tiêu theo tháng (B8).

## 5. Cách dùng để đối chiếu Power BI

1. Đặt đúng bộ lọc ghi phía trên từng bảng, rồi so giá trị chưa làm tròn hoặc làm tròn cùng số chữ số lẻ.
2. Với B11, chọn Sugar rồi kiểm tra bảng 4.1 không đổi và phần chi tiết chỉ còn sáu sản phẩm Sugar ở bảng 4.2.
3. Với B12, chọn Year = 2024 rồi kiểm tra biểu đồ tháng vẫn đủ bốn cột năm của bảng Q2a.
4. Với B13, bật Top 5 rồi kiểm tra tỷ trọng vẫn bằng bảng Q5a và biên chung vẫn là 65,90%.
5. Với B14, kiểm tra Fun Dip vẫn hiển thị với doanh số 0 và biên “–” trong năm 2024.
