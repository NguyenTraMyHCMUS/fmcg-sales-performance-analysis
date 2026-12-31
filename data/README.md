# Dữ liệu nguồn

## US Candy Distributor

Maven Analytics công bố bộ dữ liệu mẫu **US Candy Distributor** với nhãn **Public Domain**. Dự án dựa vào công bố này để phân phối lại năm CSV nguồn bên dưới và ghi nguồn Maven Analytics. Phạm vi này chỉ gồm dữ liệu nghiệp vụ và từ điển dữ liệu trong bảng. Dữ liệu nguồn không thuộc giấy phép MIT và CC BY 4.0 của dự án, kể cả bản sao nằm trong tệp PBIX và workbook Excel. [Trang bộ dữ liệu và giấy phép](https://mavenanalytics.io/data-playground/us-candy-distributor)

Có thể tải gói gốc từ trang bộ dữ liệu hoặc tải trực tiếp từ kho tệp của Maven. Khi cần khôi phục dữ liệu, giải nén năm CSV dưới đây vào `data/raw/` và giữ nguyên tên tệp cùng nội dung. [Tải gói ZIP gốc](https://maven-datasets.s3.amazonaws.com/US%20Candy%20Distributor/US%20Candy%20Distributor.zip)

| Tệp trong `data/raw/` | Nội dung | Dung lượng (byte) |
| --- | --- | ---: |
| `Candy_Factories.csv` | Nhà máy và tọa độ | 210 |
| `Candy_Products.csv` | Danh mục, giá và chi phí đơn vị của sản phẩm | 1.014 |
| `Candy_Sales.csv` | Giao dịch bán hàng và thông tin giao hàng | 1.980.044 |
| `Candy_Targets.csv` | Chỉ tiêu theo nhóm ngành hàng | 59 |
| `candy_distributor_data_dictionary.csv` | Từ điển dữ liệu đi kèm gói nguồn | 6.299 |
| | **Tổng** | **1.987.626** |

## Tệp lưu cục bộ

- `uszips.csv` là bảng tra cứu bổ sung của SimpleMaps. Dự án giữ tệp này ngoài Git vì quyền phân phối lại của phiên bản đi kèm gói Maven chưa được xác minh. Nếu cần đối chiếu địa lý cục bộ, xem điều khoản của phiên bản sử dụng. [Nguồn dữ liệu ZIP](https://simplemaps.com/data/us-zips) · [Điều khoản SimpleMaps](https://simplemaps.com/data/license)
- Gói ZIP, ảnh thương hiệu, `__MACOSX/`, `.DS_Store` và tệp tạm được giữ ngoài repository. Dữ liệu trung gian được lưu trong `data/processed/` và loại trừ khỏi Git.
