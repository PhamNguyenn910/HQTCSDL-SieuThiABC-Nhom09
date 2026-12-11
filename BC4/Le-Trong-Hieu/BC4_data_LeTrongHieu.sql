-- Nhóm 09 - BC4 - Lê Trọng Hiếu - dữ liệu 7 bảng kho
-- BẢN TẠM: tên và giá 60 mặt hàng lấy từ Phụ lục A tài liệu nhóm; các cột còn lại (nhà sản xuất,
-- tồn, sức chứa, đơn đặt, lần giao, phiếu điều chỉnh) là dữ liệu giả lập để chạy thử.
-- Khi có BC4_BoDuLieuThuNghiem_SieuThiABC.xlsx, sinh lại file này bằng tools/gen_data_tu_xlsx.py.
-- Mốc dữ liệu: 06:00 ngày 08/12/2026. Chạy sau BC4_database_LeTrongHieu.sql.
USE SieuThiABC;
GO

SET IDENTITY_INSERT dbo.DANHMUC ON;
INSERT INTO dbo.DANHMUC (MaDM, TenDM) VALUES (1, N'Mì ăn liền');
INSERT INTO dbo.DANHMUC (MaDM, TenDM) VALUES (2, N'Sữa tươi');
INSERT INTO dbo.DANHMUC (MaDM, TenDM) VALUES (3, N'Sữa hạt');
INSERT INTO dbo.DANHMUC (MaDM, TenDM) VALUES (4, N'Dầu ăn');
INSERT INTO dbo.DANHMUC (MaDM, TenDM) VALUES (5, N'Nước mắm và gia vị');
INSERT INTO dbo.DANHMUC (MaDM, TenDM) VALUES (6, N'Gạo');
INSERT INTO dbo.DANHMUC (MaDM, TenDM) VALUES (7, N'Bia');
INSERT INTO dbo.DANHMUC (MaDM, TenDM) VALUES (8, N'Nước ngọt');
INSERT INTO dbo.DANHMUC (MaDM, TenDM) VALUES (9, N'Bánh kẹo');
INSERT INTO dbo.DANHMUC (MaDM, TenDM) VALUES (10, N'Đồ hộp');
INSERT INTO dbo.DANHMUC (MaDM, TenDM) VALUES (11, N'Chăm sóc cá nhân');
INSERT INTO dbo.DANHMUC (MaDM, TenDM) VALUES (12, N'Vệ sinh nhà cửa');
SET IDENTITY_INSERT dbo.DANHMUC OFF;
GO

SET IDENTITY_INSERT dbo.NHASANXUAT ON;
INSERT INTO dbo.NHASANXUAT (MaNSX, TenNSX, DiaChi, SoDienThoai, Email) VALUES (1, N'Acecook Việt Nam', N'TP. Hồ Chí Minh', '0283800001', 'lienhe1@nsx.example.vn');
INSERT INTO dbo.NHASANXUAT (MaNSX, TenNSX, DiaChi, SoDienThoai, Email) VALUES (2, N'Masan Consumer', N'TP. Hồ Chí Minh', '0283800002', 'lienhe2@nsx.example.vn');
INSERT INTO dbo.NHASANXUAT (MaNSX, TenNSX, DiaChi, SoDienThoai, Email) VALUES (3, N'Vinamilk', N'TP. Hồ Chí Minh', '0283800003', 'lienhe3@nsx.example.vn');
INSERT INTO dbo.NHASANXUAT (MaNSX, TenNSX, DiaChi, SoDienThoai, Email) VALUES (4, N'Nestlé Việt Nam', N'TP. Hồ Chí Minh', '0283800004', 'lienhe4@nsx.example.vn');
INSERT INTO dbo.NHASANXUAT (MaNSX, TenNSX, DiaChi, SoDienThoai, Email) VALUES (5, N'Tường An', N'TP. Hồ Chí Minh', '0283800005', 'lienhe5@nsx.example.vn');
INSERT INTO dbo.NHASANXUAT (MaNSX, TenNSX, DiaChi, SoDienThoai, Email) VALUES (6, N'Neptune', N'TP. Hồ Chí Minh', '0283800006', 'lienhe6@nsx.example.vn');
INSERT INTO dbo.NHASANXUAT (MaNSX, TenNSX, DiaChi, SoDienThoai, Email) VALUES (7, N'Heineken Việt Nam', N'TP. Hồ Chí Minh', '0283800007', 'lienhe7@nsx.example.vn');
INSERT INTO dbo.NHASANXUAT (MaNSX, TenNSX, DiaChi, SoDienThoai, Email) VALUES (8, N'Sabeco', N'TP. Hồ Chí Minh', '0283800008', 'lienhe8@nsx.example.vn');
INSERT INTO dbo.NHASANXUAT (MaNSX, TenNSX, DiaChi, SoDienThoai, Email) VALUES (9, N'PepsiCo Việt Nam', N'TP. Hồ Chí Minh', '0283800009', 'lienhe9@nsx.example.vn');
INSERT INTO dbo.NHASANXUAT (MaNSX, TenNSX, DiaChi, SoDienThoai, Email) VALUES (10, N'Coca-Cola Việt Nam', N'TP. Hồ Chí Minh', '0283800010', 'lienhe10@nsx.example.vn');
INSERT INTO dbo.NHASANXUAT (MaNSX, TenNSX, DiaChi, SoDienThoai, Email) VALUES (11, N'Kinh Đô', N'TP. Hồ Chí Minh', '0283800011', 'lienhe11@nsx.example.vn');
INSERT INTO dbo.NHASANXUAT (MaNSX, TenNSX, DiaChi, SoDienThoai, Email) VALUES (12, N'Orion Vina', N'TP. Hồ Chí Minh', '0283800012', 'lienhe12@nsx.example.vn');
INSERT INTO dbo.NHASANXUAT (MaNSX, TenNSX, DiaChi, SoDienThoai, Email) VALUES (13, N'Unilever Việt Nam', N'TP. Hồ Chí Minh', '0283800013', 'lienhe13@nsx.example.vn');
INSERT INTO dbo.NHASANXUAT (MaNSX, TenNSX, DiaChi, SoDienThoai, Email) VALUES (14, N'P&G Việt Nam', N'TP. Hồ Chí Minh', '0283800014', 'lienhe14@nsx.example.vn');
INSERT INTO dbo.NHASANXUAT (MaNSX, TenNSX, DiaChi, SoDienThoai, Email) VALUES (15, N'Cholimex', N'TP. Hồ Chí Minh', '0283800015', 'lienhe15@nsx.example.vn');
INSERT INTO dbo.NHASANXUAT (MaNSX, TenNSX, DiaChi, SoDienThoai, Email) VALUES (16, N'Vifon', N'TP. Hồ Chí Minh', '0283800016', 'lienhe16@nsx.example.vn');
SET IDENTITY_INSERT dbo.NHASANXUAT OFF;
GO

SET IDENTITY_INSERT dbo.MATHANG ON;
INSERT INTO dbo.MATHANG (MaMH, TenMH, MoTa, DonViTinh, GiaNiemYet, MaDM, MaNSX, SoLuongTon, SoLuongToiDa, TrangThai) VALUES (1, N'Thùng 30 gói mì Hảo Hảo tôm chua cay 75g', NULL, N'thùng', 125000, 1, 1, 110, 200, N'Đang kinh doanh');
INSERT INTO dbo.MATHANG (MaMH, TenMH, MoTa, DonViTinh, GiaNiemYet, MaDM, MaNSX, SoLuongTon, SoLuongToiDa, TrangThai) VALUES (2, N'Thùng 66 gói mì Hảo Hảo tôm chua cay 75g', NULL, N'thùng', 270000, 1, 2, 209, 500, N'Đang kinh doanh');
INSERT INTO dbo.MATHANG (MaMH, TenMH, MoTa, DonViTinh, GiaNiemYet, MaDM, MaNSX, SoLuongTon, SoLuongToiDa, TrangThai) VALUES (3, N'Thùng 30 gói mì Kokomi 90 tôm chua cay 90g', NULL, N'thùng', 140000, 1, 3, 39, 100, N'Đang kinh doanh');
INSERT INTO dbo.MATHANG (MaMH, TenMH, MoTa, DonViTinh, GiaNiemYet, MaDM, MaNSX, SoLuongTon, SoLuongToiDa, TrangThai) VALUES (4, N'Mì Kokomi tôm chua cay chanh ớt gói 75g', NULL, N'chai', 4500, 1, 4, 159, 200, N'Đang kinh doanh');
INSERT INTO dbo.MATHANG (MaMH, TenMH, MoTa, DonViTinh, GiaNiemYet, MaDM, MaNSX, SoLuongTon, SoLuongToiDa, TrangThai) VALUES (5, N'Thùng 30 gói mì Gấu Đỏ tôm gà 63g', NULL, N'thùng', 100000, 1, 5, 465, 1000, N'Đang kinh doanh');
INSERT INTO dbo.MATHANG (MaMH, TenMH, MoTa, DonViTinh, GiaNiemYet, MaDM, MaNSX, SoLuongTon, SoLuongToiDa, TrangThai) VALUES (6, N'Thùng 30 gói mì chay Vifon lẩu thái 65g', NULL, N'thùng', 135000, 2, 6, 60, 100, N'Đang kinh doanh');
INSERT INTO dbo.MATHANG (MaMH, TenMH, MoTa, DonViTinh, GiaNiemYet, MaDM, MaNSX, SoLuongTon, SoLuongToiDa, TrangThai) VALUES (7, N'Bộ 6 lốc sữa tươi tiệt trùng Vinamilk 180ml', NULL, N'thùng', 219000, 2, 7, 282, 500, N'Đang kinh doanh');
INSERT INTO dbo.MATHANG (MaMH, TenMH, MoTa, DonViTinh, GiaNiemYet, MaDM, MaNSX, SoLuongTon, SoLuongToiDa, TrangThai) VALUES (8, N'Thùng 48 bịch sữa Vinamilk có đường 220ml', NULL, N'thùng', 345000, 2, 8, 455, 1000, N'Đang kinh doanh');
INSERT INTO dbo.MATHANG (MaMH, TenMH, MoTa, DonViTinh, GiaNiemYet, MaDM, MaNSX, SoLuongTon, SoLuongToiDa, TrangThai) VALUES (9, N'Sữa hạt ít đường Vinamilk 9 loại hạt 1 lít', NULL, N'chai', 62500, 2, 9, 199, 500, N'Đang kinh doanh');
INSERT INTO dbo.MATHANG (MaMH, TenMH, MoTa, DonViTinh, GiaNiemYet, MaDM, MaNSX, SoLuongTon, SoLuongToiDa, TrangThai) VALUES (10, N'Lốc 4 hộp sữa Vinamilk 9 loại hạt ít đường 180ml', NULL, N'thùng', 55000, 2, 10, 153, 200, N'Đang kinh doanh');
INSERT INTO dbo.MATHANG (MaMH, TenMH, MoTa, DonViTinh, GiaNiemYet, MaDM, MaNSX, SoLuongTon, SoLuongToiDa, TrangThai) VALUES (11, N'Thùng 48 hộp sữa lúa mạch Milo 180ml', NULL, N'thùng', 355000, 3, 11, 190, 300, N'Đang kinh doanh');
INSERT INTO dbo.MATHANG (MaMH, TenMH, MoTa, DonViTinh, GiaNiemYet, MaDM, MaNSX, SoLuongTon, SoLuongToiDa, TrangThai) VALUES (12, N'Thùng 48 hộp sữa lúa mạch Milo ít đường 180ml', NULL, N'thùng', 355000, 3, 12, 423, 500, N'Đang kinh doanh');
INSERT INTO dbo.MATHANG (MaMH, TenMH, MoTa, DonViTinh, GiaNiemYet, MaDM, MaNSX, SoLuongTon, SoLuongToiDa, TrangThai) VALUES (13, N'Dầu ăn Neptune Light 1 lít', NULL, N'chai', 65000, 3, 13, 374, 500, N'Đang kinh doanh');
INSERT INTO dbo.MATHANG (MaMH, TenMH, MoTa, DonViTinh, GiaNiemYet, MaDM, MaNSX, SoLuongTon, SoLuongToiDa, TrangThai) VALUES (14, N'Dầu đậu nành Meizan 2 lít', NULL, N'chai', 150000, 3, 14, 121, 300, N'Đang kinh doanh');
INSERT INTO dbo.MATHANG (MaMH, TenMH, MoTa, DonViTinh, GiaNiemYet, MaDM, MaNSX, SoLuongTon, SoLuongToiDa, TrangThai) VALUES (15, N'Thùng 6 can dầu đậu nành Meizan 2 lít', NULL, N'thùng', 834000, 3, 15, 56, 100, N'Đang kinh doanh');
INSERT INTO dbo.MATHANG (MaMH, TenMH, MoTa, DonViTinh, GiaNiemYet, MaDM, MaNSX, SoLuongTon, SoLuongToiDa, TrangThai) VALUES (16, N'Nước mắm Nam Ngư nhãn vàng 650ml', NULL, N'chai', 56000, 4, 16, 204, 500, N'Đang kinh doanh');
INSERT INTO dbo.MATHANG (MaMH, TenMH, MoTa, DonViTinh, GiaNiemYet, MaDM, MaNSX, SoLuongTon, SoLuongToiDa, TrangThai) VALUES (17, N'Nước mắm Nam Ngư cá cơm tươi 500ml', NULL, N'chai', 100000, 4, 1, 53, 100, N'Đang kinh doanh');
INSERT INTO dbo.MATHANG (MaMH, TenMH, MoTa, DonViTinh, GiaNiemYet, MaDM, MaNSX, SoLuongTon, SoLuongToiDa, TrangThai) VALUES (18, N'Nước chấm Nam Ngư Siêu Tiết Kiệm 800ml', NULL, N'chai', 20000, 4, 2, 62, 100, N'Đang kinh doanh');
INSERT INTO dbo.MATHANG (MaMH, TenMH, MoTa, DonViTinh, GiaNiemYet, MaDM, MaNSX, SoLuongTon, SoLuongToiDa, TrangThai) VALUES (19, N'Nước mắm cá cơm Knorr 750ml', NULL, N'chai', 53000, 4, 3, 845, 1000, N'Đang kinh doanh');
INSERT INTO dbo.MATHANG (MaMH, TenMH, MoTa, DonViTinh, GiaNiemYet, MaDM, MaNSX, SoLuongTon, SoLuongToiDa, TrangThai) VALUES (20, N'Gạo Neptune ST25+ Extra túi 5kg', NULL, N'chai', 195000, 4, 4, 794, 1000, N'Đang kinh doanh');
INSERT INTO dbo.MATHANG (MaMH, TenMH, MoTa, DonViTinh, GiaNiemYet, MaDM, MaNSX, SoLuongTon, SoLuongToiDa, TrangThai) VALUES (21, N'Thùng 24 lon bia Tiger Bạc 250ml', NULL, N'thùng', 308000, 5, 5, 385, 1000, N'Đang kinh doanh');
INSERT INTO dbo.MATHANG (MaMH, TenMH, MoTa, DonViTinh, GiaNiemYet, MaDM, MaNSX, SoLuongTon, SoLuongToiDa, TrangThai) VALUES (22, N'Thùng 24 lon bia Heineken Silver 250ml', NULL, N'thùng', 382000, 5, 6, 61, 100, N'Đang kinh doanh');
INSERT INTO dbo.MATHANG (MaMH, TenMH, MoTa, DonViTinh, GiaNiemYet, MaDM, MaNSX, SoLuongTon, SoLuongToiDa, TrangThai) VALUES (23, N'Thùng 24 lon bia Sài Gòn Lager 330ml', NULL, N'thùng', 270000, 5, 7, 86, 200, N'Đang kinh doanh');
INSERT INTO dbo.MATHANG (MaMH, TenMH, MoTa, DonViTinh, GiaNiemYet, MaDM, MaNSX, SoLuongTon, SoLuongToiDa, TrangThai) VALUES (24, N'Thùng 24 lon bia Huda 330ml', NULL, N'thùng', 297000, 5, 8, 600, 1000, N'Đang kinh doanh');
INSERT INTO dbo.MATHANG (MaMH, TenMH, MoTa, DonViTinh, GiaNiemYet, MaDM, MaNSX, SoLuongTon, SoLuongToiDa, TrangThai) VALUES (25, N'Thùng 24 lon bia Blanc 1664 330ml', NULL, N'thùng', 410000, 5, 9, 834, 1000, N'Đang kinh doanh');
INSERT INTO dbo.MATHANG (MaMH, TenMH, MoTa, DonViTinh, GiaNiemYet, MaDM, MaNSX, SoLuongTon, SoLuongToiDa, TrangThai) VALUES (26, N'Thùng 24 lon bia Heineken Silver 330ml', NULL, N'thùng', 465000, 6, 10, 196, 300, N'Đang kinh doanh');
INSERT INTO dbo.MATHANG (MaMH, TenMH, MoTa, DonViTinh, GiaNiemYet, MaDM, MaNSX, SoLuongTon, SoLuongToiDa, TrangThai) VALUES (27, N'Thùng 24 chai nước ngọt Coca Cola 390ml', NULL, N'thùng', 180000, 6, 11, 212, 500, N'Đang kinh doanh');
INSERT INTO dbo.MATHANG (MaMH, TenMH, MoTa, DonViTinh, GiaNiemYet, MaDM, MaNSX, SoLuongTon, SoLuongToiDa, TrangThai) VALUES (28, N'Thùng 24 lon nước ngọt Coca Cola Zero 320ml', NULL, N'thùng', 245000, 6, 12, 403, 1000, N'Đang kinh doanh');
INSERT INTO dbo.MATHANG (MaMH, TenMH, MoTa, DonViTinh, GiaNiemYet, MaDM, MaNSX, SoLuongTon, SoLuongToiDa, TrangThai) VALUES (29, N'Lốc 12 lon nước ngọt Coca Cola Zero 320ml', NULL, N'thùng', 126000, 6, 13, 220, 300, N'Đang kinh doanh');
INSERT INTO dbo.MATHANG (MaMH, TenMH, MoTa, DonViTinh, GiaNiemYet, MaDM, MaNSX, SoLuongTon, SoLuongToiDa, TrangThai) VALUES (30, N'Lốc 6 chai nước ngọt Sprite chanh 1,5 lít', NULL, N'thùng', 122000, 6, 14, 313, 500, N'Đang kinh doanh');
INSERT INTO dbo.MATHANG (MaMH, TenMH, MoTa, DonViTinh, GiaNiemYet, MaDM, MaNSX, SoLuongTon, SoLuongToiDa, TrangThai) VALUES (31, N'Thùng 24 lon nước ngọt Pepsi không calo 320ml', NULL, N'thùng', 249000, 7, 15, 103, 200, N'Đang kinh doanh');
INSERT INTO dbo.MATHANG (MaMH, TenMH, MoTa, DonViTinh, GiaNiemYet, MaDM, MaNSX, SoLuongTon, SoLuongToiDa, TrangThai) VALUES (32, N'Lốc 6 lon nước ngọt soda chanh 7 Up 320ml', NULL, N'thùng', 60000, 7, 16, 192, 300, N'Đang kinh doanh');
INSERT INTO dbo.MATHANG (MaMH, TenMH, MoTa, DonViTinh, GiaNiemYet, MaDM, MaNSX, SoLuongTon, SoLuongToiDa, TrangThai) VALUES (33, N'Thùng 24 lon nước tăng lực Sting dâu 235ml', NULL, N'thùng', 216000, 7, 1, 711, 1000, N'Đang kinh doanh');
INSERT INTO dbo.MATHANG (MaMH, TenMH, MoTa, DonViTinh, GiaNiemYet, MaDM, MaNSX, SoLuongTon, SoLuongToiDa, TrangThai) VALUES (34, N'Thùng 24 chai nước ngọt Pepsi Cola 390ml', NULL, N'thùng', 180000, 7, 2, 852, 1000, N'Đang kinh doanh');
INSERT INTO dbo.MATHANG (MaMH, TenMH, MoTa, DonViTinh, GiaNiemYet, MaDM, MaNSX, SoLuongTon, SoLuongToiDa, TrangThai) VALUES (35, N'Nước ngọt Coca Cola lon 320ml', NULL, N'chai', 10600, 7, 3, 470, 1000, N'Đang kinh doanh');
INSERT INTO dbo.MATHANG (MaMH, TenMH, MoTa, DonViTinh, GiaNiemYet, MaDM, MaNSX, SoLuongTon, SoLuongToiDa, TrangThai) VALUES (36, N'Trứng gà tươi hộp 10 quả', NULL, N'chai', 26000, 8, 4, 169, 200, N'Đang kinh doanh');
INSERT INTO dbo.MATHANG (MaMH, TenMH, MoTa, DonViTinh, GiaNiemYet, MaDM, MaNSX, SoLuongTon, SoLuongToiDa, TrangThai) VALUES (37, N'Trứng vịt hộp 10 quả', NULL, N'chai', 36000, 8, 5, 161, 300, N'Đang kinh doanh');
INSERT INTO dbo.MATHANG (MaMH, TenMH, MoTa, DonViTinh, GiaNiemYet, MaDM, MaNSX, SoLuongTon, SoLuongToiDa, TrangThai) VALUES (38, N'Bánh xốp Nestlé KitKat 4F 35g', NULL, N'chai', 18000, 8, 6, 110, 300, N'Đang kinh doanh');
INSERT INTO dbo.MATHANG (MaMH, TenMH, MoTa, DonViTinh, GiaNiemYet, MaDM, MaNSX, SoLuongTon, SoLuongToiDa, TrangThai) VALUES (39, N'Ngũ cốc Nestlé Koko Krunch hộp 330g', NULL, N'chai', 98000, 8, 7, 167, 300, N'Đang kinh doanh');
INSERT INTO dbo.MATHANG (MaMH, TenMH, MoTa, DonViTinh, GiaNiemYet, MaDM, MaNSX, SoLuongTon, SoLuongToiDa, TrangThai) VALUES (40, N'Lốc 4 hộp sữa chua ăn có đường Vinamilk 100g', NULL, N'thùng', 30000, 8, 8, 223, 500, N'Đang kinh doanh');
INSERT INTO dbo.MATHANG (MaMH, TenMH, MoTa, DonViTinh, GiaNiemYet, MaDM, MaNSX, SoLuongTon, SoLuongToiDa, TrangThai) VALUES (41, N'Kem đánh răng P/S baking soda hương thảo 230g', NULL, N'chai', 50000, 9, 9, 206, 500, N'Đang kinh doanh');
INSERT INTO dbo.MATHANG (MaMH, TenMH, MoTa, DonViTinh, GiaNiemYet, MaDM, MaNSX, SoLuongTon, SoLuongToiDa, TrangThai) VALUES (42, N'Kem đánh răng Closeup bạc hà 230g', NULL, N'chai', 54000, 9, 10, 46, 100, N'Đang kinh doanh');
INSERT INTO dbo.MATHANG (MaMH, TenMH, MoTa, DonViTinh, GiaNiemYet, MaDM, MaNSX, SoLuongTon, SoLuongToiDa, TrangThai) VALUES (43, N'Kem đánh răng P/S Sensitive 100g', NULL, N'chai', 55000, 9, 11, 103, 200, N'Đang kinh doanh');
INSERT INTO dbo.MATHANG (MaMH, TenMH, MoTa, DonViTinh, GiaNiemYet, MaDM, MaNSX, SoLuongTon, SoLuongToiDa, TrangThai) VALUES (44, N'Bộ kem và bàn chải Colgate MaxFresh than tre 225g', NULL, N'thùng', 57000, 9, 12, 78, 100, N'Đang kinh doanh');
INSERT INTO dbo.MATHANG (MaMH, TenMH, MoTa, DonViTinh, GiaNiemYet, MaDM, MaNSX, SoLuongTon, SoLuongToiDa, TrangThai) VALUES (45, N'Kem đánh răng Colgate ngừa sâu răng 225g', NULL, N'chai', 45000, 9, 13, 268, 500, N'Đang kinh doanh');
INSERT INTO dbo.MATHANG (MaMH, TenMH, MoTa, DonViTinh, GiaNiemYet, MaDM, MaNSX, SoLuongTon, SoLuongToiDa, TrangThai) VALUES (46, N'Dầu gội Clear bạc hà 630g', NULL, N'chai', 185000, 10, 14, 132, 200, N'Đang kinh doanh');
INSERT INTO dbo.MATHANG (MaMH, TenMH, MoTa, DonViTinh, GiaNiemYet, MaDM, MaNSX, SoLuongTon, SoLuongToiDa, TrangThai) VALUES (47, N'Dầu gội Sunsilk óng mượt rạng ngời 650g', NULL, N'chai', 150000, 10, 15, 85, 200, N'Đang kinh doanh');
INSERT INTO dbo.MATHANG (MaMH, TenMH, MoTa, DonViTinh, GiaNiemYet, MaDM, MaNSX, SoLuongTon, SoLuongToiDa, TrangThai) VALUES (48, N'Xà bông cục Lifebuoy bảo vệ vượt trội 90g', NULL, N'chai', 18000, 10, 16, 595, 1000, N'Đang kinh doanh');
INSERT INTO dbo.MATHANG (MaMH, TenMH, MoTa, DonViTinh, GiaNiemYet, MaDM, MaNSX, SoLuongTon, SoLuongToiDa, TrangThai) VALUES (49, N'Nước giặt OMO Matic cửa trước túi 3,6kg', NULL, N'chai', 230000, 10, 1, 197, 500, N'Đang kinh doanh');
INSERT INTO dbo.MATHANG (MaMH, TenMH, MoTa, DonViTinh, GiaNiemYet, MaDM, MaNSX, SoLuongTon, SoLuongToiDa, TrangThai) VALUES (50, N'Nước xả vải Comfort hương ban mai túi 3,2 lít', NULL, N'chai', 175000, 10, 2, 50, 100, N'Đang kinh doanh');
INSERT INTO dbo.MATHANG (MaMH, TenMH, MoTa, DonViTinh, GiaNiemYet, MaDM, MaNSX, SoLuongTon, SoLuongToiDa, TrangThai) VALUES (51, N'Nước rửa chén Sunlight chanh can 3,6kg', NULL, N'chai', 110000, 11, 1, 20, 100, N'Đang kinh doanh');
INSERT INTO dbo.MATHANG (MaMH, TenMH, MoTa, DonViTinh, GiaNiemYet, MaDM, MaNSX, SoLuongTon, SoLuongToiDa, TrangThai) VALUES (52, N'Thùng 24 lon bia Sài Gòn Chill 330ml', NULL, N'thùng', 345000, 11, 2, 20, 100, N'Đang kinh doanh');
INSERT INTO dbo.MATHANG (MaMH, TenMH, MoTa, DonViTinh, GiaNiemYet, MaDM, MaNSX, SoLuongTon, SoLuongToiDa, TrangThai) VALUES (53, N'Thùng 24 lon nước ngọt Fanta hương cam 320ml', NULL, N'thùng', 220000, 11, 3, 60, 100, N'Đang kinh doanh');
INSERT INTO dbo.MATHANG (MaMH, TenMH, MoTa, DonViTinh, GiaNiemYet, MaDM, MaNSX, SoLuongTon, SoLuongToiDa, TrangThai) VALUES (54, N'Thùng 24 lon nước ngọt Mirinda hương cam 320ml', NULL, N'thùng', 215000, 11, 3, 50, 100, N'Đang kinh doanh');
INSERT INTO dbo.MATHANG (MaMH, TenMH, MoTa, DonViTinh, GiaNiemYet, MaDM, MaNSX, SoLuongTon, SoLuongToiDa, TrangThai) VALUES (55, N'Sữa đặc có đường Vinamilk Tài Lộc lon 380g', NULL, N'chai', 28000, 11, 4, 20, 100, N'Đang kinh doanh');
INSERT INTO dbo.MATHANG (MaMH, TenMH, MoTa, DonViTinh, GiaNiemYet, MaDM, MaNSX, SoLuongTon, SoLuongToiDa, TrangThai) VALUES (56, N'Lốc 10 bịch sữa tiệt trùng Dutch Lady ít đường 180ml', NULL, N'thùng', 85000, 12, 4, 20, 100, N'Đang kinh doanh');
INSERT INTO dbo.MATHANG (MaMH, TenMH, MoTa, DonViTinh, GiaNiemYet, MaDM, MaNSX, SoLuongTon, SoLuongToiDa, TrangThai) VALUES (57, N'Mì Hảo Hảo tôm chua cay gói 75g', NULL, N'chai', 4500, 12, 9, 107, 200, N'Đang kinh doanh');
INSERT INTO dbo.MATHANG (MaMH, TenMH, MoTa, DonViTinh, GiaNiemYet, MaDM, MaNSX, SoLuongTon, SoLuongToiDa, TrangThai) VALUES (58, N'Combo 5 túi gạo Neptune ST25+ Extra 5kg', NULL, N'thùng', 950000, 12, 10, 416, 1000, N'Đang kinh doanh');
INSERT INTO dbo.MATHANG (MaMH, TenMH, MoTa, DonViTinh, GiaNiemYet, MaDM, MaNSX, SoLuongTon, SoLuongToiDa, TrangThai) VALUES (59, N'Nước ngọt Pepsi Cola lon 320ml', NULL, N'chai', 10500, 12, 11, 162, 300, N'Ngừng kinh doanh');
INSERT INTO dbo.MATHANG (MaMH, TenMH, MoTa, DonViTinh, GiaNiemYet, MaDM, MaNSX, SoLuongTon, SoLuongToiDa, TrangThai) VALUES (60, N'Thùng 12 hộp sữa tươi tiệt trùng Vinamilk không đường 1 lít', NULL, N'thùng', 420000, 12, 12, 105, 300, N'Ngừng kinh doanh');
SET IDENTITY_INSERT dbo.MATHANG OFF;
GO

SET IDENTITY_INSERT dbo.DONDATHANG ON;
INSERT INTO dbo.DONDATHANG (MaDDH, MaMH, NgayDat, SoLuongDat, SoLuongDaNhan, NgayHenGiao, TrangThai) VALUES (1, 1, '2026-11-05 08:00', 100, 100, '2026-11-10', N'Đã giao đủ');
INSERT INTO dbo.DONDATHANG (MaDDH, MaMH, NgayDat, SoLuongDat, SoLuongDaNhan, NgayHenGiao, TrangThai) VALUES (2, 2, '2026-11-07 08:00', 60, 40, '2026-11-12', N'Đã đóng');
INSERT INTO dbo.DONDATHANG (MaDDH, MaMH, NgayDat, SoLuongDat, SoLuongDaNhan, NgayHenGiao, TrangThai) VALUES (3, 3, '2026-11-10 08:00', 80, 50, '2026-11-20', N'Giao một phần');
INSERT INTO dbo.DONDATHANG (MaDDH, MaMH, NgayDat, SoLuongDat, SoLuongDaNhan, NgayHenGiao, TrangThai) VALUES (4, 4, '2026-11-15 08:00', 200, 200, '2026-11-22', N'Đã giao đủ');
INSERT INTO dbo.DONDATHANG (MaDDH, MaMH, NgayDat, SoLuongDat, SoLuongDaNhan, NgayHenGiao, TrangThai) VALUES (5, 5, '2026-11-18 08:00', 50, 50, '2026-11-25', N'Đã giao đủ');
INSERT INTO dbo.DONDATHANG (MaDDH, MaMH, NgayDat, SoLuongDat, SoLuongDaNhan, NgayHenGiao, TrangThai) VALUES (6, 7, '2026-11-20 08:00', 120, 120, '2026-11-28', N'Đã giao đủ');
INSERT INTO dbo.DONDATHANG (MaDDH, MaMH, NgayDat, SoLuongDat, SoLuongDaNhan, NgayHenGiao, TrangThai) VALUES (7, 8, '2026-11-22 08:00', 40, 10, '2026-12-05', N'Giao một phần');
INSERT INTO dbo.DONDATHANG (MaDDH, MaMH, NgayDat, SoLuongDat, SoLuongDaNhan, NgayHenGiao, TrangThai) VALUES (8, 9, '2026-11-25 08:00', 30, 30, '2026-12-02', N'Đã giao đủ');
INSERT INTO dbo.DONDATHANG (MaDDH, MaMH, NgayDat, SoLuongDat, SoLuongDaNhan, NgayHenGiao, TrangThai) VALUES (9, 10, '2026-12-01 08:00', 25, 0, '2026-12-12', N'Chờ giao');
INSERT INTO dbo.DONDATHANG (MaDDH, MaMH, NgayDat, SoLuongDat, SoLuongDaNhan, NgayHenGiao, TrangThai) VALUES (10, 11, '2026-12-02 08:00', 30, 0, '2026-12-14', N'Chờ giao');
INSERT INTO dbo.DONDATHANG (MaDDH, MaMH, NgayDat, SoLuongDat, SoLuongDaNhan, NgayHenGiao, TrangThai) VALUES (11, 12, '2026-12-03 08:00', 40, 15, '2026-12-15', N'Giao một phần');
INSERT INTO dbo.DONDATHANG (MaDDH, MaMH, NgayDat, SoLuongDat, SoLuongDaNhan, NgayHenGiao, TrangThai) VALUES (12, 13, '2026-12-04 08:00', 20, 20, '2026-12-07', N'Đã giao đủ');
INSERT INTO dbo.DONDATHANG (MaDDH, MaMH, NgayDat, SoLuongDat, SoLuongDaNhan, NgayHenGiao, TrangThai) VALUES (13, 14, '2026-12-05 08:00', 20, 0, '2026-12-16', N'Chờ giao');
INSERT INTO dbo.DONDATHANG (MaDDH, MaMH, NgayDat, SoLuongDat, SoLuongDaNhan, NgayHenGiao, TrangThai) VALUES (14, 53, '2026-12-06 08:00', 10, 0, '2026-12-15', N'Chờ giao');
INSERT INTO dbo.DONDATHANG (MaDDH, MaMH, NgayDat, SoLuongDat, SoLuongDaNhan, NgayHenGiao, TrangThai) VALUES (15, 54, '2026-12-06 08:00', 10, 8, '2026-12-15', N'Giao một phần');
INSERT INTO dbo.DONDATHANG (MaDDH, MaMH, NgayDat, SoLuongDat, SoLuongDaNhan, NgayHenGiao, TrangThai) VALUES (16, 55, '2026-12-06 08:00', 10, 0, '2026-12-15', N'Chờ giao');
INSERT INTO dbo.DONDATHANG (MaDDH, MaMH, NgayDat, SoLuongDat, SoLuongDaNhan, NgayHenGiao, TrangThai) VALUES (17, 56, '2026-12-06 08:00', 10, 0, '2026-12-15', N'Chờ giao');
SET IDENTITY_INSERT dbo.DONDATHANG OFF;
GO

SET IDENTITY_INSERT dbo.LANGIAOHANG ON;
INSERT INTO dbo.LANGIAOHANG (MaLG, ThoiDiemNhan) VALUES (1, '2026-11-10 09:00');
INSERT INTO dbo.LANGIAOHANG (MaLG, ThoiDiemNhan) VALUES (2, '2026-11-10 14:00');
INSERT INTO dbo.LANGIAOHANG (MaLG, ThoiDiemNhan) VALUES (3, '2026-11-12 09:30');
INSERT INTO dbo.LANGIAOHANG (MaLG, ThoiDiemNhan) VALUES (4, '2026-11-20 10:00');
INSERT INTO dbo.LANGIAOHANG (MaLG, ThoiDiemNhan) VALUES (5, '2026-11-22 08:30');
INSERT INTO dbo.LANGIAOHANG (MaLG, ThoiDiemNhan) VALUES (6, '2026-11-25 09:00');
INSERT INTO dbo.LANGIAOHANG (MaLG, ThoiDiemNhan) VALUES (7, '2026-11-28 10:30');
INSERT INTO dbo.LANGIAOHANG (MaLG, ThoiDiemNhan) VALUES (8, '2026-12-05 11:00');
INSERT INTO dbo.LANGIAOHANG (MaLG, ThoiDiemNhan) VALUES (9, '2026-12-06 08:00');
INSERT INTO dbo.LANGIAOHANG (MaLG, ThoiDiemNhan) VALUES (10, '2026-12-07 09:00');
INSERT INTO dbo.LANGIAOHANG (MaLG, ThoiDiemNhan) VALUES (11, '2026-12-07 15:00');
SET IDENTITY_INSERT dbo.LANGIAOHANG OFF;
GO

INSERT INTO dbo.CHITIETGIAOHANG (MaLG, MaDDH, SoLuongNhan) VALUES (1, 1, 60);
INSERT INTO dbo.CHITIETGIAOHANG (MaLG, MaDDH, SoLuongNhan) VALUES (2, 1, 40);
INSERT INTO dbo.CHITIETGIAOHANG (MaLG, MaDDH, SoLuongNhan) VALUES (3, 2, 40);
INSERT INTO dbo.CHITIETGIAOHANG (MaLG, MaDDH, SoLuongNhan) VALUES (4, 3, 50);
INSERT INTO dbo.CHITIETGIAOHANG (MaLG, MaDDH, SoLuongNhan) VALUES (5, 4, 200);
INSERT INTO dbo.CHITIETGIAOHANG (MaLG, MaDDH, SoLuongNhan) VALUES (6, 5, 50);
INSERT INTO dbo.CHITIETGIAOHANG (MaLG, MaDDH, SoLuongNhan) VALUES (7, 6, 120);
INSERT INTO dbo.CHITIETGIAOHANG (MaLG, MaDDH, SoLuongNhan) VALUES (7, 8, 30);
INSERT INTO dbo.CHITIETGIAOHANG (MaLG, MaDDH, SoLuongNhan) VALUES (8, 7, 10);
INSERT INTO dbo.CHITIETGIAOHANG (MaLG, MaDDH, SoLuongNhan) VALUES (8, 12, 20);
INSERT INTO dbo.CHITIETGIAOHANG (MaLG, MaDDH, SoLuongNhan) VALUES (9, 11, 15);
INSERT INTO dbo.CHITIETGIAOHANG (MaLG, MaDDH, SoLuongNhan) VALUES (10, 15, 8);
GO

SET IDENTITY_INSERT dbo.PHIEUDIEUCHINHTON ON;
INSERT INTO dbo.PHIEUDIEUCHINHTON (MaPDC, MaMH, SoLuongDieuChinh, LyDo, ThoiDiem) VALUES (1, 1, -3, N'Hàng hỏng khi kiểm kê', '2026-12-02 17:00');
INSERT INTO dbo.PHIEUDIEUCHINHTON (MaPDC, MaMH, SoLuongDieuChinh, LyDo, ThoiDiem) VALUES (2, 2, 5, N'Kiểm kê thấy dư', '2026-12-03 17:00');
INSERT INTO dbo.PHIEUDIEUCHINHTON (MaPDC, MaMH, SoLuongDieuChinh, LyDo, ThoiDiem) VALUES (3, 3, -2, N'Hàng hết hạn', '2026-12-04 17:00');
INSERT INTO dbo.PHIEUDIEUCHINHTON (MaPDC, MaMH, SoLuongDieuChinh, LyDo, ThoiDiem) VALUES (4, 4, -1, N'Bao bì rách', '2026-12-05 17:00');
INSERT INTO dbo.PHIEUDIEUCHINHTON (MaPDC, MaMH, SoLuongDieuChinh, LyDo, ThoiDiem) VALUES (5, 5, 4, N'Kiểm kê thấy dư', '2026-12-06 17:00');
INSERT INTO dbo.PHIEUDIEUCHINHTON (MaPDC, MaMH, SoLuongDieuChinh, LyDo, ThoiDiem) VALUES (6, 7, -6, N'Hàng hết hạn', '2026-12-07 17:00');
INSERT INTO dbo.PHIEUDIEUCHINHTON (MaPDC, MaMH, SoLuongDieuChinh, LyDo, ThoiDiem) VALUES (7, 8, -2, N'Thất thoát', '2026-12-01 17:00');
INSERT INTO dbo.PHIEUDIEUCHINHTON (MaPDC, MaMH, SoLuongDieuChinh, LyDo, ThoiDiem) VALUES (8, 9, 3, N'Nhập thiếu ghi sổ', '2026-12-02 17:00');
INSERT INTO dbo.PHIEUDIEUCHINHTON (MaPDC, MaMH, SoLuongDieuChinh, LyDo, ThoiDiem) VALUES (9, 10, -4, N'Hàng hỏng', '2026-12-03 17:00');
INSERT INTO dbo.PHIEUDIEUCHINHTON (MaPDC, MaMH, SoLuongDieuChinh, LyDo, ThoiDiem) VALUES (10, 11, 2, N'Kiểm kê thấy dư', '2026-12-04 17:00');
INSERT INTO dbo.PHIEUDIEUCHINHTON (MaPDC, MaMH, SoLuongDieuChinh, LyDo, ThoiDiem) VALUES (11, 12, -1, N'Móp méo', '2026-12-05 17:00');
SET IDENTITY_INSERT dbo.PHIEUDIEUCHINHTON OFF;
GO

-- Dữ liệu dựng sẵn cho tình huống BC3 của Hiếu (đã đổi mã BC3 sang mã thật):
-- HIE-LU : MaMH 51, tồn 20, sức chứa 100                  (DieuChinhTonKho x2: -3 và -4)
-- HIE-DR : MaMH 53 tồn 60 + đơn 14 (đặt 10, chưa nhận); đơn 15 của MaMH 54 còn thiếu 2, cùng NSX 3
-- HIE-CVD: MaMH 52, tồn 20, sức chứa 100                  (DieuChinhTonKho x2: -2 và -3)
-- HIE-CYD: đơn 16 (MaMH 55) và đơn 17 (MaMH 56), cùng NSX 4, mỗi đơn còn thiếu 10, tồn 20, sức chứa 100
GO
