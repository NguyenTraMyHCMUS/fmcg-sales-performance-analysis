# Day 1 — Khảo sát dữ liệu US Candy Distributor

## 1. Phạm vi và cách kiểm tra

Đọc trực tiếp toàn bộ 6 CSV trong `data/raw/` theo quy ước của [AGENTS.md](../AGENTS.md), [ROADMAP.md](../ROADMAP.md) và [tài liệu nguồn](../data/README.md). Bốn bảng nghiệp vụ và từ điển nguồn có trong repository. `uszips.csv` là bảng tra cứu bổ sung lưu cục bộ. Các kết luận về doanh số, sản phẩm và chỉ tiêu bên dưới có thể kiểm chứng bằng các CSV được theo dõi. [Trang bộ dữ liệu Maven Analytics](https://mavenanalytics.io/data-playground/us-candy-distributor)

**Cập nhật ngày 2026-12-22.** Sau khi người dùng review, tài liệu bổ sung mục 6 về khảo sát `Order ID` và mục 10 tổng hợp quyết định, giả định nghiệp vụ và hạn chế dữ liệu. Mã SHA-256 của cả 6 CSV không đổi trước và sau lần khảo sát bổ sung.

**Cập nhật ngày 2026-12-31.** Bổ sung so sánh khóa đơn hàng suy luận, đối chiếu với bộ dữ liệu Sample Superstore (mục 6.4–6.9) và các quyết định mới (mục 10). Script tái lập mục 6 và hướng dẫn chạy nằm trong [scripts/profiling/](../scripts/profiling/README.md). Mã SHA-256 của cả 6 CSV vẫn không đổi trước và sau khi khảo sát. Các câu mô tả ở mục 3–5 và 7–10 được chỉnh theo quyết định D1–D10 và B1–B14, số liệu khảo sát giữ nguyên.

Dùng bộ đọc CSV có xử lý dấu nháy và trường JSON, phân tích ngày theo `YYYY-MM-DD` và dùng số thập phân chính xác để đối chiếu tiền. Số dòng dưới đây tính sau header. Ô thiếu là ô trống hoặc chỉ có khoảng trắng. Phép kiểm tra cũng dò các token như `NULL`, `N/A` và `NaN`. Trùng toàn dòng được kiểm tra trên mọi cột của bản ghi có nội dung. Dòng rỗng trong từ điển được đếm riêng khi mô tả cấu trúc. Mọi phép so sánh và thử nghiệm đều thực hiện trong bộ nhớ.

| Tệp | Dòng CSV sau header | Dòng có nội dung | Cột | Dòng rỗng | Dòng trùng toàn bộ, tính phần dư | Dung lượng (byte) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `Candy_Sales.csv` | 10.194 | 10.194 | 18 | 0 | 0 | 1.980.044 |
| `Candy_Products.csv` | 15 | 15 | 6 | 0 | 0 | 1.014 |
| `Candy_Factories.csv` | 5 | 5 | 3 | 0 | 0 | 210 |
| `Candy_Targets.csv` | 3 | 3 | 2 | 0 | 0 | 59 |
| `candy_distributor_data_dictionary.csv` | 999 | 45 | 3 | 954 | 0 | 6.299 |
| `uszips.csv` | 33.787 | 33.787 | 18 | 0 | 0 | 6.339.233 |

Mọi dòng có đúng số trường theo header. Bốn bảng nghiệp vụ và 45 dòng định nghĩa có nội dung đều đủ ô. Trong `uszips.csv`, có 33.787 ô trống ở `parent_zcta` và cùng 17 dòng thiếu cả `population` lẫn `density`. Các cột ZIP còn lại đều đủ ô. Không phát hiện token đại diện NULL hoặc khoảng trắng ở hai đầu giá trị có nội dung trong sáu tệp.

## 2. Cấu trúc và phạm vi giá trị theo cột

Kiểu dưới đây được suy ra từ chuỗi trong CSV, gồm cả ý nghĩa của mã định danh. Độ dài tính theo số ký tự. Số lượng giá trị phân biệt loại trừ ô trống. Trong tài liệu này, dấu chấm phân cách hàng nghìn và dấu phẩy phân cách phần thập phân.

### Candy_Sales

| Cột | Kiểu quan sát | Phân biệt | Phạm vi hoặc tập giá trị |
| --- | --- | ---: | --- |
| `Row ID` | Số nguyên | 10.194 | 1 đến 10.194, đủ toàn bộ dãy |
| `Order ID` | Mã văn bản | 8.549 | 28 ký tự, chứa mã quốc gia, năm, mã khách và mã sản phẩm |
| `Order Date` | Ngày | 1.242 | 2021-01-03 đến 2024-12-30 |
| `Ship Date` | Ngày | 1.338 | 2026-06-30 đến 2030-06-28 |
| `Ship Mode` | Danh mục | 4 | `Standard Class`, `Second Class`, `First Class`, `Same Day` |
| `Customer ID` | Mã văn bản gồm chữ số | 5.044 | 6 ký tự |
| `Country/Region` | Danh mục | 2 | `United States`, `Canada` |
| `City` | Văn bản | 542 | 4–17 ký tự, đếm theo giá trị tên |
| `State/Province` | Văn bản | 59 | 4–25 ký tự |
| `Postal Code` | Mã văn bản | 654 | 5 chữ số ở Hoa Kỳ, 3 ký tự chữ–số–chữ ở Canada |
| `Division` | Danh mục | 3 | `Chocolate`, `Sugar`, `Other` |
| `Region` | Danh mục | 4 | `Pacific`, `Atlantic`, `Interior`, `Gulf` |
| `Product ID` | Mã văn bản | 15 | 13 ký tự, ví dụ `CHO-FUD-51000` |
| `Product Name` | Văn bản | 15 | 5–33 ký tự |
| `Sales` | Số thập phân | 88 | 1,25 đến 260, tối đa 2 chữ số lẻ |
| `Units` | Số nguyên | 14 | 1 đến 14 |
| `Gross Profit` | Số thập phân | 121 | 0,25 đến 130, tối đa 2 chữ số lẻ |
| `Cost` | Số thập phân | 95 | 0,60 đến 130, tối đa 2 chữ số lẻ |

### Candy_Products, Candy_Factories, Candy_Targets và từ điển gốc

| Bảng | Cột | Kiểu quan sát | Phân biệt | Phạm vi hoặc tập giá trị |
| --- | --- | --- | ---: | --- |
| Candy_Products | `Division` | Danh mục | 3 | 5 mã sản phẩm Chocolate, 6 Sugar, 4 Other |
| Candy_Products | `Product Name` | Văn bản | 15 | 5–33 ký tự |
| Candy_Products | `Factory` | Văn bản | 5 | 11–17 ký tự, mỗi nhà máy có 2–5 mã sản phẩm |
| Candy_Products | `Product ID` | Mã văn bản | 15 | 13 ký tự, cùng tập mã với Candy_Sales |
| Candy_Products | `Unit Price` | Số thập phân | 10 | 1,25 đến 20, tối đa 2 chữ số lẻ |
| Candy_Products | `Unit Cost` | Số thập phân | 13 | 0,60 đến 10, tối đa 2 chữ số lẻ |
| Candy_Factories | `Factory` | Văn bản | 5 | 11–17 ký tự, danh sách ở mục 7 |
| Candy_Factories | `Latitude` | Số thập phân | 5 | 32,076176 đến 48,119140 |
| Candy_Factories | `Longitude` | Số thập phân | 5 | −111,768036 đến −81,088371 |
| Candy_Targets | `Division` | Danh mục | 3 | Chocolate, Sugar, Other |
| Candy_Targets | `Target` | Số nguyên trong CSV | 3 | 3.000, 15.000, 27.000 |
| Từ điển | `Table` | Danh mục | 5 | `Sales`, `Products`, `Factories`, `Targets`, `US Zips` |
| Từ điển | `Field` | Văn bản | 40 | 3–14 ký tự, một số tên cột xuất hiện ở nhiều bảng |
| Từ điển | `Description` | Văn bản | 43 | 12–162 ký tự |

### US Zips

| Cột | Kiểu quan sát | Phân biệt | Phạm vi hoặc tập giá trị |
| --- | --- | ---: | --- |
| `zip` | Mã văn bản | 33.787 | 5 chữ số, `00601` đến `99929`, 2.582 mã bắt đầu bằng `0` |
| `lat` | Số thập phân | 33.412 | −14,21984 đến 71,27434 |
| `lng` | Số thập phân | 33.657 | −176,62962 đến 145,75349 |
| `city` | Văn bản | 17.747 | 3–27 ký tự |
| `state_id` | Mã văn bản | 56 | 2 ký tự |
| `state_name` | Văn bản | 56 | 4–24 ký tự |
| `zcta` | Boolean | 1 | `TRUE` ở 33.787 dòng |
| `parent_zcta` | Mã văn bản theo từ điển | 0 | 33.787 ô trống trong mẫu |
| `population` | Số nguyên | 15.571 | 0–134.008, có 586 giá trị 0 và 17 ô trống |
| `density` | Số thập phân | 9.444 | 0–60.879,2 người/km², có 687 giá trị 0 và 17 ô trống |
| `county_fips` | Mã văn bản | 3.212 | 5 chữ số |
| `county_name` | Văn bản | 1.913 | 3–30 ký tự |
| `county_weights` | Đối tượng JSON | 13.401 | 1–6 mã county, tổng trọng số mỗi dòng trong khoảng 99,99–100,01 |
| `county_names_all` | Danh sách văn bản | 9.979 | 1–6 tên, phân cách bằng dấu gạch đứng |
| `county_fips_all` | Danh sách mã văn bản | 11.229 | 1–6 mã, phân cách bằng dấu gạch đứng |
| `imprecise` | Boolean | 1 | `FALSE` ở 33.787 dòng |
| `military` | Boolean | 1 | `FALSE` ở 33.787 dòng |
| `timezone` | Văn bản | 36 | 12–30 ký tự, dạng như `America/Puerto_Rico` |

## 3. Đối chiếu từ điển gốc

| Nhóm trong từ điển | Cột có định nghĩa | Cột trong CSV | Kết quả |
| --- | ---: | ---: | --- |
| Sales | 18 | 18 | Tên cột khớp. `Sales`, `Units` và `Gross Profit` được mô tả theo order, trong khi đối soát cho thấy các giá trị tính được ở từng dòng chứa một sản phẩm. |
| Products | 6 | 6 | Tên cột khớp. Các trường giá và chi phí đơn vị tái lập được số tiền từng dòng Sales. |
| Factories | 3 | 3 | Tên cột khớp. Cả 5 cặp tọa độ phân biệt và nằm trong giới hạn vĩ độ, kinh độ. |
| Targets | 2 | 2 | Tên cột khớp. Mô tả `Target` ghi **“Sales Target 2024”**. |
| US Zips | 16 | 18 | Hai cột có trong CSV và thiếu mô tả trong từ điển Maven là `county_names_all` và `county_fips_all`. |

- Từ điển mô tả `Order ID` là mã đơn hàng duy nhất, nhưng mã này lặp trên nhiều dòng và chứa cả mã sản phẩm. Dự án không dùng nó làm khóa đơn hàng mà dùng khóa suy luận theo D3 (mục 6.9).
- `Ship Date` được mô tả là ngày gửi hàng. Các chênh lệch đã đo cho thấy trường này không dùng được cho phân tích vận chuyển. Dự án giữ trường nhưng không dùng (D1).
- Với bảng ZIP, toàn bộ `zcta = TRUE` phù hợp với việc `parent_zcta` vắng mặt. Từ điển mô tả dân số và mật độ gắn với ZCTA, song cùng 17 ZCTA thiếu cả hai ước tính. Giá trị 0 là giá trị có ghi nhận, khác với ô trống.
- Với hai cột ZIP thiếu mô tả, 33.787/33.787 tập mã trong `county_fips_all` khớp các khóa của `county_weights`. Số phần tử tên và mã bằng nhau trên mọi dòng. Có 124 tổng trọng số khác 100 đúng tuyệt đối, tất cả lệch tối đa 0,01 điểm phần trăm. Mẫu phù hợp với làm tròn trọng số. Tài liệu SimpleMaps xác nhận các mã là những county giao với ZIP. [Mô tả quan hệ ZIP và county của SimpleMaps](https://faqs.simplemaps.com/article/51-how-are-county-relationships-determined-in-the-us-zip-codes-database)

## 4. Grain, khóa ứng viên và quan hệ quan sát được

| Bảng | Grain quan sát | Khóa ứng viên và bằng chứng |
| --- | --- | --- |
| Candy_Sales | Một dòng giao dịch có một mã sản phẩm và số lượng | `Row ID` có 10.194/10.194 giá trị duy nhất, đủ dãy 1–10.194. `Order ID` và `Order ID` kết hợp `Product ID` đều chỉ có 8.549 giá trị duy nhất. Thêm `Order Date` vẫn cho 8.549. |
| Candy_Products | Một dòng cho mỗi mã sản phẩm | `Product ID` duy nhất 15/15. `Product Name` cũng duy nhất trong mẫu. Mã sản phẩm là khóa nghiệp vụ được từ điển mô tả. |
| Candy_Factories | Một dòng cho mỗi nhà máy | `Factory` duy nhất 5/5. Tệp dùng tên nhà máy làm định danh. |
| Candy_Targets | Một chỉ tiêu doanh số năm 2024 cho mỗi division | `Division` duy nhất 3/3 trong tệp. Nếu bổ sung nhiều năm, phạm vi của khóa cần bao gồm kỳ chỉ tiêu. |
| Từ điển | Một mô tả cho mỗi cột của từng bảng | `Table` và `Field` duy nhất 45/45 dòng có nội dung. |
| US Zips | Một dòng mỗi mã ZIP | `zip` duy nhất 33.787/33.787. Giữ dạng văn bản để bảo toàn số 0 đầu mã. |

| Quan hệ kiểm tra | Kết quả trên dữ liệu nguồn | Hệ quả phân tích |
| --- | --- | --- |
| Sales → Products qua `Product ID` | Nhiều–một. 10.194/10.194 dòng Sales khớp đúng một mã. Cả 15 mã có giao dịch. Tên sản phẩm khớp đủ 10.194 dòng, division lệch 6 dòng. | Dùng mã sản phẩm để đối soát giá, chi phí và nhà máy, và để lấy Division chuẩn từ Products (D4). |
| Products → Factories qua `Factory` | Nhiều–một. 15/15 sản phẩm khớp một nhà máy, cả 5 nhà máy có sản phẩm. | Doanh số theo nhà máy chỉ phản ánh phân bổ theo nhà máy được gán trong danh mục. Sales không có trường nhà máy thực tế của lô hàng. |
| Sales và Products → Targets qua `Division` | Mỗi division trong 10.194 dòng Sales và 15 mã Products đều có một dòng mục tiêu. Ba division đều xuất hiện năm 2024. | Tổng hợp actuals về cấp division trong đúng kỳ trước khi so với chỉ tiêu. Nếu chép chỉ tiêu sang từng dòng Sales năm 2024 rồi cộng, tổng thành 88.485.000 theo division trong Sales, trong khi tổng ba dòng chỉ tiêu là 45.000. |
| Sales Hoa Kỳ → US Zips qua `Postal Code = zip` | Nhiều–một. 9.994/9.994 dòng khớp chính xác, bao phủ 631 mã ZIP. 200 dòng Canada nằm ngoài phạm vi tra cứu. | Bảng ZIP chỉ dùng để kiểm chứng địa lý Hoa Kỳ (D9), không vào pipeline chính. |

Trên cả 10.194 dòng, `Order ID` chứa mã US hoặc CA phù hợp với quốc gia, năm khớp `Order Date`, cùng `Customer ID` và `Product ID` của dòng. Có 1.373 mã `Order ID` xuất hiện trên nhiều dòng, tối đa 5. Trong từng nhóm mã, ngày đặt, ngày gửi, sản phẩm, khách, phương thức và các trường địa lý kiểm tra đều nhất quán. `Customer ID` có 5.044 giá trị và 28 mã xuất hiện ở cả hai quốc gia. Grain dòng sản phẩm và việc đếm mã phân biệt đã được kiểm tra. Mục 6 khảo sát chi tiết khả năng dùng `Order ID` làm khóa đơn hàng, ứng viên khóa đơn hàng thay thế và dấu hiệu về `Customer ID`.

## 5. Kiểm tra chất lượng và đối soát số liệu

| Phép kiểm tra trên từng dòng Sales | Số dòng khớp chính xác | Số dòng lệch |
| --- | ---: | ---: |
| `Gross Profit = Sales − Cost` | 10.194 | 0 |
| `Sales = Units × Unit Price` từ Products | 10.194 | 0 |
| `Cost = Units × Unit Cost` từ Products | 10.194 | 0 |
| `Gross Profit = Units × (Unit Price − Unit Cost)` từ Products | 10.194 | 0 |

Tổng trên bản gốc để đối soát là **141.783,63 Sales**, **48.340,83 Cost**, **93.442,80 Gross Profit** và **38.654 Units**. Không có dòng nào có doanh số, chi phí, lãi gộp hoặc số lượng bằng 0 hay âm. Cả 15 sản phẩm có `Unit Price > Unit Cost`. Dòng có doanh số lớn nhất là `Row ID = 366`, gồm 13 đơn vị `OTH-LIC-15000` với giá danh mục 20 mỗi đơn vị, khớp doanh số 260. Các tệp không cung cấp mã tiền tệ, tỷ giá, cờ hoàn trả, thuế hay chi phí vận chuyển. Vì vậy dự án không gắn đơn vị tiền tệ (D6), và khả năng sinh lời chỉ dừng ở lợi nhuận gộp (L5).

| Vấn đề | Bằng chứng chắc chắn | Diễn giải và cách xử lý đã chốt |
| --- | --- | --- |
| **Cao — Ngày gửi hàng** | Cả 10.194 dòng có `Ship Date` muộn hơn `Order Date` từ 2.000 đến 2.011 ngày, trung vị 2.004. Cả 547 dòng `Same Day` vẫn lệch 2.000–2.001 ngày. Ví dụ `Row ID = 430` có ngày đặt 2021-05-04 và ngày gửi 2026-10-25. | Đối chiếu ở mục 6.8 cho thấy `Ship Date` bằng đúng ngày gửi trong Sample Superstore cộng 2.000 ngày trên cả 10.194 dòng. Maven không ghi nhận việc dịch ngày này. Theo quyết định D1 ở mục 10, giữ nguyên trường này nhưng không dùng để tính KPI thời gian giao hàng. |
| **Cao — Dòng có nội dung lặp** | Bỏ riêng `Row ID` khỏi tiêu chí so sánh cho thấy 307 nhóm trùng và 313 dòng dư, tất cả thuộc Chocolate. Ví dụ `Row ID` 40 và 42 giống nhau trên 17 cột còn lại. Về độ nhạy, 313 dòng dư mang 3.499,51 Sales, khoảng 2,47% tổng gốc. Riêng 2024 có 103 dòng dư với 1.136,90 Sales. Mục 6.2 cho thấy số cặp dòng trùng `Units` trong cùng `Order ID` (319) gần bằng mức kỳ vọng nếu trùng ngẫu nhiên (318,6). | Bằng chứng hiện có không ủng hộ giả thuyết lặp kỹ thuật. Ở mục 6.8, 305/307 nhóm ứng với các sản phẩm gốc khác nhau. Hai nhóm còn lại (`Row ID` 391–392 và 1699–1700) cũng lặp trong dữ liệu tham chiếu. Theo quyết định D2, giữ cả 313 dòng trong số liệu chính và thực hiện Sensitivity Analysis ở Day 2. |
| **Cao — Division lệch danh mục** | Sáu dòng của `OTH-FIZ-56000` (Fizzy Lifting Drinks) được gán `Sugar` trong Sales và `Other` trong Products. Hai dòng năm 2024 có tổng Sales 26,25. Tổng doanh số toàn bảng không đổi khi chỉ thay đổi cách phân nhóm. | Nguồn không cho biết bên nào đúng. Theo quyết định D4, dùng Division từ Products làm phân loại chuẩn của project và giữ Division gốc của Sales để đối soát. |
| **Trung bình — Địa lý và kiểu mã** | 449 dòng Hoa Kỳ có ZIP bắt đầu bằng 0, thuộc 52 mã. Sau tra ZIP, tên bang khớp cả 9.994 dòng và tên thành phố lệch ở 1.215 dòng thuộc 38 ZIP. Ví dụ `New York City` trong Sales và `New York` trong bảng tra. | Tên ZIP tham chiếu và địa danh trong giao dịch có thể là các cách gọi hợp lệ. Báo cáo phân tích theo Region và Country, không theo thành phố, nên không cần chuẩn hóa tên. Bảo toàn mã bưu chính dưới dạng văn bản. |
| **Trung bình — Độ phủ và ô trống ZIP** | 200 dòng Canada có mã 3 ký tự theo mẫu chữ–số–chữ, phù hợp định dạng FSA. Không có mã Canada 6 ký tự và bảng ZIP Hoa Kỳ không bao phủ Canada. 17 ZIP thiếu dân số và mật độ đều nằm ngoài 631 ZIP Hoa Kỳ có trong Sales. [Quy cách mã bưu chính của Canada Post](https://www.canadapost-postescanada.ca/cpc/en/support/articles/addressing-guidelines/postal-codes.page) | Không ảnh hưởng đến báo cáo, vì bảng ZIP chỉ dùng để kiểm chứng địa lý Hoa Kỳ (D9). Dự án không bổ sung tọa độ Canada và không dùng chỉ số dân số. |

## 6. Khảo sát bổ sung về Order ID và khóa đơn hàng

Mục này trả lời hai câu hỏi: `Order ID` có đủ điều kiện đại diện cho một đơn hàng hay không, và nếu không thì khóa suy luận nào phù hợp. Mọi số liệu tính trên 10.194 dòng gốc của `Candy_Sales.csv`. Không loại bỏ hay sửa dòng nào.

### 6.1 Cấu trúc mã

Cả 10.194 `Order ID` đều đúng mẫu `<US|CA>-<năm>-<Customer ID>-<Product ID>`, ví dụ `US-2021-128055-CHO-TRI-54000`. Trên 10.194/10.194 dòng:

- Mã quốc gia khớp `Country/Region`.
- Năm khớp năm của `Order Date`.
- Phần số khớp `Customer ID`.
- Phần cuối khớp `Product ID`.

Vì mã sản phẩm là một phần của `Order ID`, mỗi `Order ID` chỉ gắn với đúng một sản phẩm. Hai dòng thuộc cùng một giỏ hàng nhưng khác sản phẩm sẽ luôn có `Order ID` khác nhau.

### 6.2 Các dòng có cùng Order ID

| Số dòng mỗi `Order ID` | Số mã | Số dòng |
| ---: | ---: | ---: |
| 1 | 7.176 | 7.176 |
| 2 | 1.152 | 2.304 |
| 3 | 178 | 534 |
| 4 | 35 | 140 |
| 5 | 8 | 40 |
| **Tổng** | **8.549** | **10.194** |

Có 1.373 mã xuất hiện trên nhiều dòng, gồm 3.018 dòng với tổng Sales 41.057,05. Số dòng vượt số mã phân biệt là 10.194 − 8.549 = 1.645.

| Trường kiểm tra trong 1.373 nhóm nhiều dòng | Số nhóm không nhất quán |
| --- | ---: |
| `Order Date`, `Ship Date`, `Ship Mode` | 0 |
| `Customer ID` | 0 |
| `Country/Region`, `State/Province`, `City`, `Postal Code`, `Region` | 0 |
| `Division`, `Product ID`, `Product Name` | 0 |
| `Units`, `Sales`, `Cost`, `Gross Profit` | 1.177 nhóm có giá trị khác nhau |

- **Mức nhất quán.** Trong cùng một `Order ID`, mọi thuộc tính về ngày, phương thức giao, khách hàng, địa lý và sản phẩm đều giống nhau. Chỉ các trường số lượng và tiền thay đổi, ở 1.177 nhóm. 196 nhóm còn lại giống nhau trên cả 17 cột ngoài `Row ID`.
- **Phân bố.** Theo Division của Products, 1.367 nhóm thuộc Chocolate và 6 nhóm thuộc Other. Theo quốc gia, 1.341 nhóm thuộc Hoa Kỳ và 32 nhóm thuộc Canada. Theo năm 2021–2024, số nhóm lần lượt là 283, 300, 345 và 445. Năm sản phẩm Chocolate chiếm 9.844/10.194 dòng, nên tần suất lặp mã cao ở Chocolate phù hợp với cỡ mẫu của nhóm này.
- **Vị trí trong tệp.** Khoảng cách `Row ID` giữa dòng đầu và dòng cuối của một nhóm nằm trong khoảng 1–31, trung vị 4. Các dòng cùng mã nằm gần nhau trong tệp. Ví dụ `US-2022-110863-CHO-FUD-51000` gồm `Row ID` 3701, 3704 và 3708 với 5, 3 và 4 đơn vị.
- **Liên hệ với 313 dòng dư ở mục 5.** Hai dòng giống hệt nhau ngoài `Row ID` thì cũng có cùng `Order ID`, nên cả 307 nhóm trùng nội dung đều thuộc 1.373 nhóm này.
- **Kiểm tra khả năng trùng ngẫu nhiên.** Vì Sales, Cost và Gross Profit đều được tính từ `Units` theo giá danh mục, hai dòng cùng `Order ID` sẽ giống hệt nhau khi có cùng `Units`.
  - Trong 1.976 cặp dòng cùng `Order ID`, có 319 cặp trùng `Units`.
  - Giả sử `Units` của mỗi dòng độc lập và tuân theo phân phối `Units` của chính sản phẩm đó trên toàn bảng. Khi đó số cặp trùng kỳ vọng là 318,6.
  - Trung bình `Units` ở các mã nhiều dòng là 3,828, so với 3,777 ở các mã một dòng.
  - Kết quả phù hợp với giả thuyết các dòng giống hệt là những dòng hợp lệ tình cờ có cùng số lượng. Đây là bằng chứng thống kê. Nó không xác nhận được từng dòng cụ thể là hợp lệ. Mục 6.8 kiểm tra từng nhóm bằng dữ liệu tham chiếu.

### 6.3 Ứng viên khóa đơn hàng: tiền tố của Order ID

Bỏ phần `Product ID` khỏi `Order ID` thu được tiền tố `<quốc gia>-<năm>-<Customer ID>`, ví dụ `US-2021-128055`. Tiền tố có 5.111 giá trị phân biệt, đúng bằng số tổ hợp phân biệt của `Country/Region`, `Customer ID` và `Order Date`. Như vậy mỗi tiền tố ứng với đúng một ngày đặt hàng.

| Số sản phẩm phân biệt mỗi tiền tố | 1 | 2 | 3 | 4 | 5 | 6 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Số tiền tố | 2.867 | 1.369 | 606 | 222 | 44 | 3 |

| Trường kiểm tra trong 2.518 tiền tố nhiều dòng (7.601 dòng) | Số tiền tố không nhất quán |
| --- | ---: |
| `Order Date`, `Ship Date`, `Ship Mode` | 0 |
| `Customer ID`, `Country/Region`, `State/Province`, `Region` | 0 |
| `City`, `Postal Code` | 2 |
| `Product ID`, `Product Name` | 2.244, đúng với việc một đơn có nhiều sản phẩm |
| `Division` | 235, đúng với việc một đơn có nhiều ngành hàng |

- **Mức nhất quán.** Một tiền tố có 1–14 dòng và 1–6 sản phẩm. Ngày, phương thức giao, khách hàng, quốc gia, bang và vùng đồng nhất trong mọi tiền tố. Cấu trúc này giống phần đầu của một đơn hàng gồm nhiều dòng sản phẩm. Có 1.138 tiền tố chứa ít nhất một `Order ID` lặp.
- **Ngoại lệ địa lý.** Hai tiền tố `CA-2021-131807` và `CA-2024-131807` có dòng ở Calgary (`T1Y`) và dòng ở Edmonton (`T5A`) trong cùng tiền tố, cùng tỉnh Alberta.
- **Năm 2024.** Có 3.379 dòng, 2.844 `Order ID` phân biệt và 1.723 tiền tố phân biệt.
- **Giới hạn.** Tiền tố là khóa suy ra từ cấu trúc mã. Từ điển nguồn không mô tả khóa này. Mục 6.5–6.9 so sánh tiền tố với các khóa khác và đánh giá mức độ tin cậy.

### 6.4 Dấu hiệu về Customer ID

| Chỉ số | Giá trị |
| --- | ---: |
| `Customer ID` phân biệt | 5.044 |
| Tiền tố đơn hàng phân biệt | 5.111 |
| `Customer ID` có hơn một `Order Date` | 29 |
| `Customer ID` có hơn một tiền tố | 34 |
| Trong 34 mã trên: xuất hiện ở cả Hoa Kỳ và Canada | 28 |
| Trong 34 mã trên: mọi `Order Date` có cùng tháng và ngày, chỉ khác năm | 31 |

- **Gần như mỗi mã chỉ mua một lần.** Số `Customer ID` gần bằng số tiền tố đơn hàng, và chỉ 29/5.044 mã có hơn một ngày đặt hàng trong bốn năm.
- **Lặp theo tháng–ngày.** Các mã có nhiều đơn thường lặp lại cùng tháng–ngày qua các năm. Ví dụ `153738` có đơn ở Toronto vào 2021-09-20, 2022-09-20, 2023-09-20, 2024-09-20 và ở Lawrence, Massachusetts vào 2022-09-20.
- **Lặp cả danh sách sản phẩm.** `CA-2021-131807` (`Row ID` 1294–1299) và `CA-2024-131807` (`Row ID` 9007–9012) có cùng sáu dòng sản phẩm theo cùng thứ tự, cùng ngày 5 tháng 10 và cùng hai thành phố. Chỉ số lượng là khác nhau.
- **Hoa Kỳ và Canada khác nhau.** Riêng 9.994 dòng Hoa Kỳ có 5.009 `Customer ID` và đúng 5.009 tiền tố, tức mỗi mã chỉ có một đơn. Canada có 63 `Customer ID` cho 102 tiền tố, nên toàn bộ việc lặp mã đều liên quan đến các đơn Canada.
- **Bản chất của trường.** `Customer ID` hoạt động như số đơn hàng. Đối chiếu ở mục 6.8 cho kết quả tương tự: trường này trùng phần số trong `Order ID` của Sample Superstore trên cả 10.194 dòng.
- **Hệ quả.** Không dùng `Customer ID` cho số khách duy nhất, khách quay lại hoặc tỷ lệ giữ chân khách hàng (D8).

**Đơn Canada có dấu hiệu được tạo từ mẫu đơn có sẵn.** Đây là phát hiện mới, ảnh hưởng đến cách diễn giải doanh số Canada.

| Kiểm tra trên 102 tiền tố Canada | Kết quả |
| --- | ---: |
| Số `Customer ID` xuất hiện ở nhiều năm | 29, gồm 68 tiền tố |
| Trong 29 mã trên: cùng tháng–ngày và cùng chuỗi sản phẩm ở mọi năm | 29 |
| Tiền tố có chung `Customer ID` với một đơn Hoa Kỳ | 61 |
| Trong 61 tiền tố trên: cùng chuỗi sản phẩm với đơn Hoa Kỳ | 61 |
| Trong 61 tiền tố trên: cùng chuỗi sản phẩm và cùng `Units` từng dòng | 36 |
| Trong 61 tiền tố trên: cùng `Order Date` với đơn Hoa Kỳ | 25 |

61 tiền tố này có tổng Sales 2.089,83 trên 2.953,29 của Canada. Riêng năm 2024 là 756,93 trên 1.008,76. Mức trùng này khó xảy ra ngẫu nhiên, nhưng chưa có tài liệu nguồn giải thích. Dữ liệu được giữ nguyên và ghi thành hạn chế L9.

### 6.5 So sánh các khóa đơn hàng ứng viên

Ngoài ba phương án chính, khảo sát thêm năm khóa kết hợp để kiểm tra từng thành phần có cần thiết hay không.

| Mã | Khóa | 2021 | 2022 | 2023 | 2024 | Toàn bộ |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| K1 | `Order ID` gốc | 1.718 | 1.764 | 2.223 | 2.844 | 8.549 |
| K2 | Tiền tố `Order ID` | 995 | 1.053 | 1.340 | 1.723 | 5.111 |
| K3 | Country + `Customer ID` + `Order Date` | 995 | 1.053 | 1.340 | 1.723 | 5.111 |
| K4 | K3 + `Ship Date` + `Ship Mode` | 995 | 1.053 | 1.340 | 1.723 | 5.111 |
| K5 | K3 + `City` + `Postal Code` | 996 | 1.053 | 1.340 | 1.724 | 5.113 |
| K6 | `Customer ID` + `Order Date` | 991 | 1.046 | 1.335 | 1.714 | 5.086 |
| K7 | `Customer ID` | 991 | 1.045 | 1.334 | 1.713 | 5.044 |
| K8 | Ngày đặt, ngày gửi, `Ship Mode` và địa chỉ, không dùng `Customer ID` | 990 | 1.052 | 1.334 | 1.717 | 5.093 |

Với K7, tổng các năm (5.083) lớn hơn số toàn bộ (5.044) vì 29 mã xuất hiện ở nhiều năm. K2, K3 và K4 chia 10.194 dòng thành **các nhóm giống hệt nhau**, đã kiểm tra bằng tập `Row ID` của từng nhóm.

| Mã | Dòng mỗi khóa: trung bình / trung vị / tối đa | Sản phẩm phân biệt mỗi khóa: trung bình / trung vị / tối đa |
| --- | ---: | ---: |
| K1 | 1,192 / 1 / 5 | 1,000 / 1 / 1 |
| K2, K3, K4 | 1,995 / 1 / 14 | 1,673 / 1 / 6 |
| K5 | 1,994 / 1 / 14 | 1,672 / 1 / 6 |
| K6 | 2,004 / 1 / 14 | 1,672 / 1 / 6 |
| K7 | 2,021 / 1 / 25 | 1,672 / 1 / 6 |
| K8 | 2,002 / 1 / 14 | 1,676 / 1 / 6 |

Bảng sau đếm số khóa chứa nhiều hơn một giá trị của từng thuộc tính.

| Mã | Khóa nhiều dòng | Ngày đặt | `Customer ID` | Ngày gửi hoặc `Ship Mode` | Quốc gia | Bang/tỉnh | Thành phố hoặc mã bưu chính |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| K1 | 1.373 | 0 | 0 | 0 | 0 | 0 | 0 |
| K2, K3, K4 | 2.518 | 0 | 0 | 0 | 0 | 0 | 2 |
| K5 | 2.520 | 0 | 0 | 0 | 0 | 0 | 0 |
| K6 | 2.515 | 0 | 0 | 0 | 25 | 25 | 26 |
| K7 | 2.497 | 29 | 0 | 29 | 28 | 28 | 28 |
| K8 | 2.521 | 0 | 20 | 0 | 0 | 0 | 0 |

**Rủi ro gộp hoặc tách đơn**

| Mã | Gộp nhiều đơn thành một | Tách một đơn thành nhiều |
| --- | --- | --- |
| K1 | Thấp | **Rất cao.** Mã chứa `Product ID` nên mọi đơn có từ hai sản phẩm đều bị tách. |
| K2 | Thấp. Tiền tố chỉ chứa năm, nên về lý thuyết sẽ gộp hai đơn cùng mã trong một năm. Dữ liệu hiện có không có trường hợp nào. | Thấp |
| K3, K4 | Thấp. Không phân biệt được hai đơn cùng mã trong cùng một ngày. | Thấp |
| K5 | Thấp | Có. Tách hai đơn có hai thành phố (mục 6.6). |
| K6 | **Có.** Gộp đơn Hoa Kỳ với đơn Canada ở 25 khóa. | Thấp |
| K7 | **Có.** Gộp đơn khác năm và khác quốc gia ở 34 khóa. | Thấp |
| K8 | **Có.** Gộp các mã khác nhau có cùng ngày, phương thức và địa chỉ ở 20 khóa. | Có. Tách hai đơn có hai thành phố. |

**Kiểm tra độc lập với cách đặt mã.** Ngày gửi, `Ship Mode` và địa chỉ không nằm trong tiền tố, nên có thể dùng để thử xem các dòng cùng tiền tố có thực sự đi với nhau. Xét các cặp dòng đặt trong cùng một ngày:

- Cùng tiền tố: 10.127/10.143 cặp (99,84%) trùng cả ngày gửi, `Ship Mode` và địa chỉ. 16 cặp còn lại thuộc hai tiền tố ở mục 6.6.
- Khác tiền tố: 69/51.643 cặp (0,13%) trùng cả ba.

### 6.6 Hai tiền tố có cả Calgary và Edmonton

Cả hai tiền tố có `Customer ID` 131807. Một đơn Hoa Kỳ cũng dùng mã này và được liệt kê để so sánh. Trong từng đơn, `Order Date`, `Ship Date` và `Ship Mode` (`Standard Class`) giống nhau trên mọi dòng.

| `Product ID` theo thứ tự `Row ID` | `CA-2021-131807` (2021-10-05), `Row ID` 1294–1299 | `CA-2024-131807` (2024-10-05), `Row ID` 9007–9012 | `US-2024-131807` (2024-10-05), `Row ID` 8992–9004 |
| --- | --- | --- | --- |
| `CHO-MIL-31000` | Calgary T1Y, 4 đơn vị | Calgary T1Y, 2 đơn vị | Chico 95928, 4 đơn vị |
| `CHO-FUD-51000` | Edmonton T5A, 5 đơn vị | Edmonton T5A, 5 đơn vị | Chico 95928, 5 đơn vị |
| `CHO-SCR-58000` | Edmonton T5A, 3 đơn vị | Edmonton T5A, 2 đơn vị | Chico 95928, 3 đơn vị |
| `CHO-TRI-54000` | Edmonton T5A, 4 đơn vị | Edmonton T5A, 2 đơn vị | Chico 95928, 4 đơn vị |
| `OTH-LIC-15000` | Calgary T1Y, 5 đơn vị | Calgary T1Y, 4 đơn vị | Chico 95928, 5 đơn vị |
| `CHO-SCR-58000` | Edmonton T5A, 1 đơn vị | Edmonton T5A, 4 đơn vị | Chico 95928, 1 đơn vị |

**Chắc chắn từ dữ liệu**

- Cặp thành phố và mã bưu chính luôn đi cùng nhau: Calgary với `T1Y`, Edmonton với `T5A`. Hai thành phố cùng tỉnh Alberta và cùng `Region`.
- Hai đơn cách nhau ba năm có cùng cách gán thành phố cho từng dòng.
- Đơn Hoa Kỳ cùng mã có cùng sáu sản phẩm theo cùng thứ tự, `Units` trùng hoàn toàn với đơn Canada năm 2021 và chỉ có một thành phố.

**Đánh giá**

- Bằng chứng nghiêng về **một đơn hàng có địa lý không đồng nhất theo dòng**, không phải hai đơn riêng biệt. Trong Sample Superstore, mỗi nhóm sáu dòng cũng có chung một `Order ID` và một mã khách hàng.
- Hai thành phố đã có sẵn trong bản tham chiếu, nên không phát sinh từ bước chuyển đổi của Maven. **Chưa đủ căn cứ** để kết luận đây là lỗi nhập liệu hay đơn giao đến hai nơi, hoặc thành phố nào đúng. Dữ liệu được giữ nguyên.
- **Không nên thêm địa lý vào khóa.** Việc này chỉ thay đổi đúng hai đơn, mỗi đơn bị tách làm hai, và trái với các bằng chứng trên.
- Khi đếm đơn theo thành phố, mỗi đơn này được tính ở cả Calgary và Edmonton. Tổng theo thành phố vì vậy có thể lớn hơn tổng chung hai đơn.

### 6.7 Tác động đến KPI

Công thức tính thử: số đơn bằng số khóa phân biệt, AOV bằng tổng `Sales` chia số đơn, số sản phẩm bằng trung bình số `Product ID` phân biệt trên mỗi khóa. Số liệu giữ cả 313 dòng nghi trùng, gồm Hoa Kỳ và Canada, và không gắn đơn vị tiền tệ.

| Mã | Số đơn, toàn bộ | AOV, toàn bộ | Sản phẩm/đơn, toàn bộ | Số đơn, 2024 | AOV, 2024 | Sản phẩm/đơn, 2024 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| K1 | 8.549 | 16,58 | 1,000 | 2.844 | 16,51 | 1,000 |
| **K2, K3, K4** | **5.111** | **27,74** | **1,673** | **1.723** | **27,26** | **1,651** |
| K5 | 5.113 | 27,73 | 1,672 | 1.724 | 27,24 | 1,650 |
| K6 | 5.086 | 27,88 | 1,672 | 1.714 | 27,40 | 1,649 |
| K7 | 5.044 | 28,11 | 1,672 | 1.713 | 27,42 | 1,650 |
| K8 | 5.093 | 27,84 | 1,676 | 1.717 | 27,35 | 1,654 |

- Dùng `Order ID` gốc làm số đơn tăng 67% và AOV giảm 40% so với K2 trên toàn bộ dữ liệu.
- Trong nhóm K2–K8, số đơn chênh không quá 1,3% và AOV không quá 1,4%. Kết luận về KPI ít phụ thuộc vào cách chọn giữa các khóa này.

### 6.8 Đối chiếu với Sample Superstore

Cấu trúc dữ liệu giống bộ dữ liệu mẫu hư cấu Sample Superstore của Tableau, nên khảo sát đã so sánh với một bản công khai có cùng 10.194 `Row ID`. Bản này do bên thứ ba đăng lại trên GitHub. Nguồn, mã băm và cách chạy lại nằm trong [hướng dẫn script](../scripts/profiling/README.md). Tệp không được đưa vào repository vì chưa xác minh quyền phân phối lại.

| Phép đối chiếu theo `Row ID` | Dòng khớp |
| --- | ---: |
| Tiền tố K2 = `Order ID` của Superstore | 10.194/10.194 |
| `Customer ID` = phần số trong `Order ID` của Superstore | 10.194/10.194 |
| `Order Date`, `Ship Mode`, quốc gia, bang, thành phố, mã bưu chính | 10.194/10.194 ở từng trường |
| `Units` = `Quantity` của Superstore | 10.194/10.194 |
| `Ship Date` = `Ship Date` của Superstore + 2.000 ngày | 10.194/10.194 |

Lấy `Order ID` của Superstore làm chuẩn, có thể đếm trực tiếp số lỗi gộp và tách của từng khóa.

| Mã | Khóa gộp nhiều đơn | Đơn bị tách |
| --- | ---: | ---: |
| K1 | 0 | 2.244 |
| K2, K3, K4 | 0 | 0 |
| K5 | 0 | 2 |
| K6 | 25 | 0 |
| K7 | 34 | 0 |
| K8 | 20 | 2 |

- **Dòng nghi trùng.** Trong 307 nhóm có nội dung giống hệt nhau, 305 nhóm ứng với các sản phẩm Superstore khác nhau. Chúng trở nên giống nhau sau khi nhiều sản phẩm gốc cùng ánh xạ vào một sản phẩm kẹo. Hai nhóm còn lại lặp cùng sản phẩm và cùng doanh số ngay trong bản tham chiếu: `Row ID` 391–392 và 1699–1700.
- **Khách hàng.** Bản tham chiếu có trường khách hàng riêng với 804 mã. Trường này không có trong dữ liệu Maven, và dự án không ghép nó vào.

**Hạn chế của nguồn tham chiếu**

- Tệp do bên thứ ba đăng lại trên GitHub, không tải trực tiếp từ Tableau. Dự án chưa xác minh được tệp có giữ nguyên bản phát hành gốc hay không.
- Trang nguồn và từ điển của Maven mà dự án đang dùng không ghi nhận quan hệ với Superstore. Mức khớp cho thấy `Candy_Sales` gần như chắc chắn được chuyển thể từ bộ này, nhưng đây vẫn là suy luận.
- Superstore là dữ liệu hư cấu. Phép đối chiếu cho biết các dòng được nhóm thành đơn như thế nào trong bộ mẫu, không chứng minh có đơn hàng thật.
- Chưa xác minh quyền phân phối lại, nên tệp không được commit.

**Phạm vi sử dụng.** Superstore chỉ dùng một lần để kiểm chứng khóa trong giai đoạn khảo sát. SQL, mô hình dữ liệu, KPI và báo cáo Power BI không đọc hoặc ghép dữ liệu này.

### 6.9 Kết luận và phương pháp xác định khóa đơn hàng

| Ứng viên | Kết luận | Lý do |
| --- | --- | --- |
| K1 `Order ID` | **Loại** | Là mã đơn–sản phẩm, tách 2.244 đơn. |
| K2 tiền tố `Order ID` | **Chọn** | Không có đơn nào bị gộp hoặc tách khi đối chiếu tham chiếu, và chỉ cần một cột. |
| K3 Country + `Customer ID` + `Order Date` | **Dùng để đối soát K2** | Cho nhóm giống hệt K2 từ các cột riêng biệt, không phụ thuộc vào việc cắt chuỗi. |
| K4 | Không cần | Thêm hai trường nhưng không đổi kết quả. |
| K5, K8 | Loại | Tách hai đơn ở mục 6.6. K8 còn gộp 20 khóa. |
| K6, K7 | Loại | Gộp đơn khác quốc gia hoặc khác năm. |

Người dùng đã xác nhận ngày 2026-12-31: dùng K2 làm khóa đơn hàng suy luận (Inferred Order Key) cho hai KPI **Estimated Orders** và **Estimated AOV** (D3).

**Phương pháp**

1. Lấy `Order ID` và bỏ phần cuối `-<Product ID>` của chính dòng đó. Ví dụ `US-2021-128055-CHO-TRI-54000` cho khóa `US-2021-128055`.
2. Các dòng có cùng khóa được coi là một đơn hàng.
3. Đối soát bằng K3 (`Country/Region`, `Customer ID`, `Order Date`). Hai khóa phải cho cùng số đơn và cùng nhóm dòng.
4. Estimated Orders bằng số khóa phân biệt. Estimated AOV bằng tổng `Sales` chia Estimated Orders.

**Căn cứ**

- *Từ dữ liệu Maven:* mọi `Order ID` đúng một mẫu, K2 trùng nhóm với K3, và các dòng cùng khóa nhất quán về ngày, giao hàng, khách hàng và bang (mục 6.1, 6.3 và 6.5). Các căn cứ này đủ để chọn K2 mà không cần Superstore.
- *Từ nguồn ngoài:* K2 trùng `Order ID` của bản Superstore tham chiếu trên 10.194/10.194 dòng (mục 6.8). Đây là bằng chứng bổ trợ, có các hạn chế đã nêu.

**Lý do giữ chữ “Estimated”:** từ điển Maven không định nghĩa khóa này. Giả định đi kèm là mỗi tổ hợp quốc gia, năm và `Customer ID` là một đơn hàng (A6).

**Estimated Orders không cộng dồn được giữa các sản phẩm và Division.** Một đơn có thể chứa nhiều sản phẩm, nên đơn đó được đếm một lần ở mỗi nhóm có mặt. Bảng dưới dùng Division từ Products.

| Cách tính Estimated Orders | Toàn bộ | Năm 2024 |
| --- | ---: | ---: |
| **Đếm phân biệt trên toàn phạm vi (đúng)** | **5.111** | **1.723** |
| Chocolate | 5.015 | 1.690 |
| Sugar | 34 | 13 |
| Other | 297 | 102 |
| Cộng ba Division (sai) | 5.346 | 1.805 |
| Cộng 15 sản phẩm (sai) | 8.549 | 2.844 |

Dòng tổng của mọi bảng phải đếm lại số khóa phân biệt, không cộng các dòng con. Estimated AOV cũng phải tính lại từ tổng `Sales` và số đơn trong phạm vi lọc, không cộng hoặc lấy trung bình các AOV con.

**Giới hạn áp dụng**

- Quy tắc không cộng dồn cũng áp dụng cho nhà máy, và cho thành phố ở hai đơn tại mục 6.6.
- Khi lọc theo sản phẩm hoặc Division, Estimated Orders là số đơn có chứa sản phẩm hoặc Division đó, còn Estimated AOV là doanh số của phần được lọc trên các đơn này.
- Trung vị là 1 sản phẩm mỗi đơn, nên cần đọc giá trị trung bình 1,673 cùng phân phối ở mục 6.3.
- Số đơn gồm cả các đơn Canada có dấu hiệu lặp mẫu (L9).
- Nếu nạp thêm dữ liệu, cần kiểm tra lại rằng mỗi tiền tố chỉ có một `Order Date`.

## 7. Phạm vi thời gian, địa lý, sản phẩm và nhà máy

### Thời gian trong giao dịch

| Năm theo `Order Date` | Ngày sớm nhất | Ngày muộn nhất | Số tháng có dữ liệu | Số dòng | `Order ID` phân biệt | Tổng `Sales` gốc |
| --- | --- | --- | ---: | ---: | ---: | ---: |
| 2021 | 2021-01-03 | 2021-12-31 | 12 | 2.051 | 1.718 | 28.953,55 |
| 2022 | 2022-01-02 | 2022-12-31 | 12 | 2.130 | 1.764 | 29.002,65 |
| 2023 | 2023-01-02 | 2023-12-31 | 12 | 2.634 | 2.223 | 36.859,32 |
| 2024 | 2024-01-01 | 2024-12-30 | 12 | 3.379 | 2.844 | 46.968,11 |

Có dữ liệu ở cả 48 tháng. `Ship Date` nằm ở 2026–2030, gồm 711 dòng năm 2026, 2.089 năm 2027, 2.367 năm 2028, 2.899 năm 2029 và 2.128 năm 2030. Phương thức giao ghi trên dòng gồm 6.120 Standard Class, 1.979 Second Class, 1.548 First Class và 547 Same Day. Các nhãn này chỉ mô tả phương thức ghi nhận. Thời gian vận chuyển nằm ngoài phạm vi dự án (D1).

### Địa lý và sản phẩm

| Quốc gia | Dòng Sales | Bang/tỉnh phân biệt | Tên thành phố phân biệt | Mã bưu chính phân biệt |
| --- | ---: | ---: | ---: | ---: |
| United States | 9.994 | 49 | 531 | 631 |
| Canada | 200 | 10 | 12 | 23 |

Hoa Kỳ có 49 giá trị bang/khu vực trong trường này, gồm District of Columbia. Hai nước có chung ít nhất một tên thành phố, nên số tên thành phố phân biệt toàn bảng là 542. Bốn vùng trong Sales gồm Pacific (3.253 dòng), Atlantic (2.986), Interior (2.335) và Gulf (1.620). Canada có dữ liệu trong Pacific, Atlantic và Interior. Có thể dùng vùng theo đúng nhãn đã ghi, còn quy tắc gán vùng chưa có trong từ điển.

Cả 15 sản phẩm trong danh mục đều có giao dịch trong bốn năm, nhưng mỗi năm có 1–4 sản phẩm không phát sinh doanh số. Năm 2024 là Fun Dip (B14). Theo cột `Division` của Sales, số dòng Chocolate, Sugar và Other lần lượt là 9.844, 40 và 310. Theo Division chuẩn từ Products (D4), số dòng lần lượt là 9.844, 34 và 316. Sugar chỉ có 34 dòng trong bốn năm, nên các nhóm dưới 30 dòng được gắn cảnh báo khi diễn giải (B3). Các tên sản phẩm là nhãn nguồn, gồm cả dạng `Wonka Bar -Scrumdiddlyumptious` giống nhau ở hai bảng.

| Nhà máy trong danh mục | Vĩ độ | Kinh độ | Mã sản phẩm | Dòng Sales gắn qua sản phẩm |
| --- | ---: | ---: | ---: | ---: |
| Lot's O' Nuts | 32,881893 | −111,768036 | 3 | 5.692 |
| Wicked Choccy's | 32,076176 | −81,088371 | 2 | 4.152 |
| Sugar Shack | 48,119140 | −96,181150 | 5 | 33 |
| Secret Factory | 41,446333 | −90,565487 | 3 | 217 |
| The Other Factory | 35,117500 | −89,971107 | 2 | 100 |

## 8. Ý nghĩa và kỳ áp dụng của Candy Targets

**Xác minh được từ nguồn.** Dòng `Targets / Target` trong [từ điển gốc](../data/raw/candy_distributor_data_dictionary.csv) ghi **“Sales Target 2024”**. Tệp đích có đúng hai cột `Division` và `Target`, một dòng cho mỗi division, và tổng ba chỉ tiêu là **45.000**. Đây là chỉ tiêu doanh số năm 2024 ở cấp division, không có chỉ tiêu riêng theo SKU, nhà máy, quốc gia, vùng, tháng hoặc quý trong CSV. Từ điển cũng không nêu mã tiền tệ, lịch tài chính, cách ghi nhận doanh số theo ngày, phạm vi quốc gia hoặc quy tắc chia chỉ tiêu xuống các kỳ nhỏ hơn.

Bảng sau so sánh hai cách phân loại division. Cả hai cột doanh số dùng `Order Date` từ 2024-01-01 đến trước 2025-01-01 trên bản gốc và giữ tất cả bản ghi. Cột cuối, theo danh mục Products, là cách phân loại chính thức của dự án (D4). Cột theo Sales chỉ để đối soát.

| Division | Target 2024 | Dòng 2024 theo Sales | Sales 2024 theo division trong Sales | Sales 2024 theo division trong Products |
| --- | ---: | ---: | ---: | ---: |
| Chocolate | 27.000 | 3.257 | 43.379,96 | 43.379,96 |
| Sugar | 15.000 | 15 | 143,65 | 117,40 |
| Other | 3.000 | 107 | 3.444,50 | 3.470,75 |
| **Tổng** | **45.000** | **3.379** | **46.968,11** | **46.968,11** |

Trong 3.379 dòng năm 2024 có 67 dòng Canada với Sales 1.008,76. Phạm vi Hoa Kỳ có 3.312 dòng với Sales 45.959,35.

Người dùng đã chốt quy tắc đối chiếu chỉ tiêu ở mục 10:

- Dùng năm dương lịch 2024 theo `Order Date` (D1, D5).
- Phạm vi mặc định gồm Hoa Kỳ và Canada (D5).
- Dùng Division từ Products (D4).
- Không gán đơn vị tiền tệ (D6).
- Không phân bổ chỉ tiêu xuống kỳ hoặc cấp chi tiết hơn (D7).

Lịch tài chính và phạm vi quốc gia vẫn là giả định nghiệp vụ, vì nguồn không xác nhận. Công thức, cách xử lý mẫu số và quy tắc hiển thị của KPI chỉ tiêu nằm trong [kpi_definitions.md](kpi_definitions.md), mục 3.4.

## 9. Câu hỏi nghiệp vụ có thể đáp ứng

Bảng này đánh giá khả năng của dữ liệu theo nhóm chủ đề. Danh sách chính thức gồm 11 câu hỏi Q1–Q11 nằm trong [business_requirements.md](business_requirements.md), mục 4.

| Câu hỏi | Mức đáp ứng | Điều kiện hoặc giới hạn |
| --- | --- | --- |
| Doanh số, số lượng và lãi gộp biến động ra sao theo thời gian và vùng? | Có thể phân tích mô tả bằng các giá trị ghi nhận | Dùng `Order Date` và trường địa lý nguồn. Số liệu chính giữ cả 313 dòng nghi trùng, kèm kết quả Sensitivity Analysis ở Day 2. Không gắn ký hiệu tiền tệ. |
| Sản phẩm nào có doanh số hoặc lãi gộp cao? | Có dữ liệu ở cấp dòng sản phẩm | Giá, chi phí và lãi gộp khớp chính xác. Phân nhóm theo Division của Products, có ghi chú sáu dòng khác biệt. Bảng chỉ có chi phí sản xuất quan sát được, nên phân tích dừng ở lãi gộp. |
| Nhà máy nào gắn với nhiều doanh số hơn? | Có thể phân bổ theo danh mục | Một sản phẩm có một nhà máy trong bản danh mục hiện tại. Không kết luận về cơ sở gửi từng lô hoặc năng suất nhà máy (D10, A5). |
| Mỗi division đã đạt chỉ tiêu 2024 đến đâu? | Có actuals và benchmark ở cùng cấp division | Đối chiếu theo năm dương lịch 2024, gồm Hoa Kỳ và Canada, theo Division của Products. Lịch tài chính và phạm vi quốc gia là giả định. Cấp tháng, quý, sản phẩm, nhà máy và vùng không có chỉ tiêu và không được phân bổ. |
| Có bao nhiêu đơn hàng, khách hàng và giá trị trung bình mỗi đơn? | Ước tính được số đơn và giá trị mỗi đơn. Không đếm được khách hàng | `Order ID` không đại diện cho một đơn hàng. Dùng Estimated Orders và Estimated AOV theo khóa suy luận K2 (D3, mục 6.9). Estimated Orders không cộng dồn giữa các sản phẩm và Division. Không xây KPI về khách hàng (D8). |
| Giao hàng mất bao lâu, có đạt SLA hoặc tối ưu tuyến không? | Ngoài phạm vi dự án (D1) | Ngày gửi có sai lệch hệ thống, thiếu ngày giao thực tế, tuyến đường, chi phí vận tải và nhà máy gửi thực tế. |

## 10. Quyết định, giả định nghiệp vụ và hạn chế dữ liệu

### 10.1 Quyết định

D1, D2 và D4–D7 được người dùng xác nhận ngày 2026-12-22 và giữ nguyên ngày 2026-12-31. D3 và D8–D10 được xác nhận ngày 2026-12-31.

| Mã | Quyết định | Căn cứ | Tác động |
| --- | --- | --- | --- |
| D1 | Dùng `Order Date` làm trục thời gian cho phân tích bán hàng. Giữ nguyên `Ship Date` trong dữ liệu nhưng không dùng để tính KPI thời gian giao hàng. | `Ship Date` muộn hơn `Order Date` 2.000–2.011 ngày trên cả 10.194 dòng, kể cả đơn `Same Day` (mục 5). | Không có KPI lead time, SLA hoặc giao hàng đúng hạn. |
| D2 | Giữ cả 313 dòng dư nghi trùng trong số liệu phân tích chính. Thực hiện Sensitivity Analysis ở Day 2 để đánh giá tác động nếu loại bỏ các dòng này. | Chưa đủ bằng chứng xác định đây là lặp kỹ thuật. Số cặp trùng quan sát được gần bằng số cặp kỳ vọng nếu trùng ngẫu nhiên (319 so với 318,6, mục 6.2), và 305/307 nhóm ứng với sản phẩm gốc khác nhau (mục 6.8). | Tổng gốc giữ nguyên 141.783,63 Sales. Phạm vi kiểm tra độ nhạy đã biết: 3.499,51 Sales trên toàn kỳ và 1.136,90 Sales trong năm 2024. |
| D3 | Dùng tiền tố `Order ID` (K2) làm khóa đơn hàng suy luận cho hai KPI Estimated Orders và Estimated AOV. | K2 cho cùng nhóm với K3, nhất quán về ngày, giao hàng và khách, và khớp `Order ID` của Superstore trên mọi dòng (mục 6.5–6.9). | Ước tính 5.111 đơn với AOV 27,74 trên toàn bộ dữ liệu, và 1.723 đơn với AOV 27,26 trong năm 2024. Estimated Orders không cộng dồn giữa các sản phẩm và Division. |
| D4 | Dùng Division từ `Candy_Products` làm phân loại sản phẩm chuẩn. Giữ Division gốc của `Candy_Sales` để đối soát. Đây là quy tắc chuẩn hóa của project. | Products là danh mục có một dòng cho mỗi sản phẩm, trong khi Sales lệch danh mục ở 6 dòng của `OTH-FIZ-56000` (mục 5). | Sáu dòng chuyển từ Sugar sang Other. Năm 2024 có 2 dòng với 26,25 Sales: Sugar còn 117,40 thay vì 143,65 và Other thành 3.470,75 thay vì 3.444,50. Tổng doanh số không đổi. |
| D5 | Đối chiếu Sales Target theo năm dương lịch 2024 (`Order Date` từ 2024-01-01 đến 2024-12-31). Phạm vi mặc định gồm Hoa Kỳ và Canada. | Từ điển ghi “Sales Target 2024” nhưng không nêu lịch tài chính hay phạm vi quốc gia (mục 8). | Actuals 2024 gồm 3.379 dòng với 46.968,11 Sales, trong đó Canada có 67 dòng với 1.008,76 Sales. Đây là giả định nghiệp vụ A1 và A2. |
| D6 | Không mặc định đơn vị tiền tệ là USD. | Nguồn không cung cấp mã tiền tệ hoặc tỷ giá. Dữ liệu gồm cả giao dịch Canada. | Giá trị tiền được trình bày không kèm ký hiệu tiền tệ và ghi chú là đơn vị theo nguồn. |
| D7 | Không tự phân bổ chỉ tiêu năm xuống tháng, quý, khu vực hoặc từng sản phẩm. | Chỉ tiêu chỉ có ở cấp division và năm. Nguồn không có quy tắc phân bổ. | So sánh với chỉ tiêu chỉ thực hiện ở cấp division cho cả năm 2024. |
| D8 | Không xây KPI về khách hàng duy nhất, khách hàng quay lại và tỷ lệ giữ chân khách hàng. | `Customer ID` hoạt động như số đơn hàng (mục 6.4 và 6.8). | Báo cáo không có chỉ số về khách hàng. |
| D9 | Chỉ dùng bảng US Zips để kiểm chứng địa lý Hoa Kỳ khi cần thiết. | Bảng không bao phủ Canada và chưa xác minh quyền phân phối lại. | `uszips.csv` nằm ngoài Git và ngoài mô hình phân tích chính. |
| D10 | Dùng thông tin nhà máy từ `Candy_Products`. | Sales không có trường nhà máy (mục 4). | Doanh số theo nhà máy là phân bổ theo danh mục (A5). |

### 10.2 Giả định nghiệp vụ

| Mã | Giả định | Lý do cần ghi rõ |
| --- | --- | --- |
| A1 | Chỉ tiêu 2024 áp dụng cho năm dương lịch, với doanh số ghi nhận theo `Order Date`. | Nguồn không nêu lịch tài chính hay ngày ghi nhận doanh thu. |
| A2 | Chỉ tiêu bao phủ cả Hoa Kỳ và Canada. | Nguồn không nêu phạm vi quốc gia. Nếu chỉ tính Hoa Kỳ, actuals 2024 là 45.959,35 thay vì 46.968,11. |
| A3 | Giá trị Sales trong `Candy_Sales` và giá trị Target dùng cùng một đơn vị tiền. | Nguồn không nêu đơn vị của cả hai bảng. |
| A4 | Division trong Products là phân loại dùng cho báo cáo và cho chỉ tiêu. | Nguồn không cho biết chỉ tiêu được lập theo phân loại nào. |
| A5 | Nhà máy trong báo cáo là nhà máy được gán theo danh mục sản phẩm. | Sales không có trường nhà máy thực tế của từng lô hàng (mục 4). |
| A6 | Mỗi tiền tố `Order ID` là một đơn hàng. | Từ điển Maven không định nghĩa khóa đơn hàng ở cấp này (mục 6.9). |

### 10.3 Hạn chế dữ liệu

| Mã | Hạn chế | Bằng chứng | Phạm vi ảnh hưởng |
| --- | --- | --- | --- |
| L1 | `Ship Date` không dùng được cho phân tích giao hàng. | Muộn hơn `Order Date` 2.000–2.011 ngày (mục 5), do bị cộng đúng 2.000 ngày so với bản tham chiếu (mục 6.8). | Không có KPI vận chuyển. |
| L2 | Hai nhóm (`Row ID` 391–392 và 1699–1700) có thể là lặp thật. 305 nhóm còn lại nhiều khả năng là các dòng khác nhau. Nguồn Maven không xác nhận. | Mục 5, 6.2 và 6.8. | Ảnh hưởng tối đa 2,47% tổng Sales gốc. Kết quả Sensitivity Analysis nằm trong [data_validation.md](data_validation.md), phần Day 2 – Data Cleaning. |
| L3 | Khóa đơn hàng là khóa suy luận, không được từ điển Maven xác nhận. | Mục 6.5–6.9. | KPI theo đơn hàng phải mang tên Estimated và kèm giả định A6. |
| L4 | `Customer ID` không đáng tin cậy làm định danh khách hàng. | 5.044 mã so với 5.111 tiền tố đơn hàng (mục 6.4), và trùng số đơn hàng của bản tham chiếu trên mọi dòng (mục 6.8). | Không phân tích số khách duy nhất, khách quay lại hoặc vòng đời khách hàng. |
| L5 | Không có đơn vị tiền tệ, thuế, chiết khấu, hoàn trả hay chi phí vận chuyển. | Mục 5. | Khả năng sinh lời chỉ dừng ở lãi gộp. Không quy đổi tiền tệ. |
| L6 | Chỉ tiêu chỉ có cho năm 2024 ở cấp division. | Mục 8. | Không có so sánh với chỉ tiêu cho 2021–2023 hay ở cấp chi tiết hơn. |
| L7 | Sugar có cỡ mẫu rất nhỏ. | 34 dòng trong bốn năm theo Division của Products (mục 7). | Kết quả của Sugar được gắn cảnh báo cỡ mẫu nhỏ khi phạm vi đang xét có dưới 30 dòng (B3). Dữ liệu không bị loại. |
| L8 | Bảng ZIP chỉ bao phủ Hoa Kỳ. Tên thành phố trong Sales khác tên trong bảng tra ở 1.215 dòng. | Mục 5. | Không có tọa độ cho 200 dòng Canada. Báo cáo không phân tích theo thành phố nên không bị ảnh hưởng. |
| L9 | Các đơn Canada có dấu hiệu được tạo bằng cách lặp mẫu đơn. | 61/102 tiền tố có cùng chuỗi sản phẩm với một đơn Hoa Kỳ cùng mã. 29 mã lặp lại cùng ngày và sản phẩm qua các năm (mục 6.4). | Canada chiếm 2.953,29 Sales toàn kỳ và 1.008,76 năm 2024. Không diễn giải xu hướng Canada như hành vi mua thực tế. |
| L10 | Dữ liệu gần như chắc chắn được chuyển thể từ bộ mẫu hư cấu Sample Superstore. | Khớp 10.194/10.194 dòng trên các trường đã đối chiếu (mục 6.8). | Nhận định kinh doanh minh họa phương pháp phân tích, không phản ánh một doanh nghiệp thật. |
| L11 | Cơ cấu chỉ tiêu 2024 khác xa cơ cấu bán hàng. | Sugar được giao 15.000, bằng một phần ba tổng chỉ tiêu, trong khi doanh số Sugar cả bốn năm là 348,73 và riêng năm 2024 là 117,40. | Mức hoàn thành theo Division chênh lệch rất lớn. Nguồn không giải thích, nên không kết luận Sugar kém hiệu quả chỉ từ con số này. |

### 10.4 Việc chuyển sang các bước sau

- **Data Understanding** đã hoàn thành ngày 2026-12-31. Kết quả được dùng trong [business_requirements.md](business_requirements.md), [kpi_definitions.md](kpi_definitions.md) và [data_dictionary.md](data_dictionary.md).
- **Day 2.** Thực hiện Sensitivity Analysis cho 313 dòng nghi trùng (D2), nên thêm kịch bản chỉ loại hai dòng dư của hai nhóm ở L2, và triển khai quy tắc Division chuẩn bằng SQL (D4), trong đó giữ một cột Division gốc để đối soát.
