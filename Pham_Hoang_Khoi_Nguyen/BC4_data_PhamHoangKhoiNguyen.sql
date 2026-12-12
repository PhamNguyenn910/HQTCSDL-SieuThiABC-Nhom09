-- HQTCSDL - Do an Sieu thi ABC - Nhom 09
-- Pham Hoang Khoi Nguyen - BC4, giai doan 2: Insert du lieu
-- Nguon: BC4_BoDuLieuThuNghiem_SieuThiABC (1), 3 sheet duoc phan cong.
-- Chay mot lan sau khi tao bang, tren database SieuThiABC chua co du lieu cua 3 bang nay.
-- Khi tong hop: nap HANGTHANHVIEN, KHACHHANG, PHIEUGIAMGIA truoc DONHANG va KHUYENMAI.
-- Giu nguyen ma va ngay goc de khop voi du lieu cua cac thanh vien va BC3.
-- Khong tao bang, khong tao stored procedure, khong thay doi du lieu bang khac.

USE SieuThiABC;
GO

SET XACT_ABORT ON;
BEGIN TRANSACTION;

-- 1. HANGTHANHVIEN: 4 records
INSERT INTO dbo.HANGTHANHVIEN (MaHang, TenHang, DoanhSoToiThieu, TyLeGiamSinhNhat)
VALUES
    (1, N'Đồng', 0, 0),
    (2, N'Bạc', 10000000, 10),
    (3, N'Vàng', 30000000, 15),
    (4, N'Bạch kim', 50000000, 20);

-- 2. KHACHHANG: 30 records
SET IDENTITY_INSERT dbo.KHACHHANG ON;
INSERT INTO dbo.KHACHHANG (MaKH, SoDienThoai, HoTen, NgaySinh, NgayDangKy, MaHang, DiemHienCo)
VALUES
    (1, '0367919253', N'Nguyễn Phương Yến', '1992-06-04', '2024-03-15', 2, 120),
    (2, '0393931023', N'Đỗ Văn Vinh', '1988-12-20', '2023-05-10', 3, 80),
    (3, '0788466007', N'Đỗ Hữu Thắng', '1995-12-05', '2024-08-20', 2, 1194),
    (4, '0777671275', N'Mai Bảo Linh', '1992-12-28', '2025-02-14', 2, 250),
    (5, '0859235142', N'Huỳnh Thu Giang', '2002-12-18', '2022-09-03', 4, 8609),
    (6, '0840140271', N'Bùi Văn Tùng', '2002-12-08', '2025-06-01', 1, 561),
    (7, '0949299106', N'Huỳnh Mỹ Lan', '1980-12-17', '2023-01-12', 3, 966),
    (8, '0880193407', N'Dương Hồng Linh', '1989-04-25', '2023-11-20', 3, 1161),
    (9, '0944124821', N'Mai Phương Nhi', '1999-03-07', '2024-01-08', 2, 1065),
    (10, '0843715127', N'Đặng Đức Khang', '2001-07-13', '2025-09-09', 1, 464),
    (11, '0917196254', N'Mai Diệu Mai', '1987-11-07', '2024-05-05', 2, 222),
    (12, '0359533863', N'Ngô Hoàng Cường', '1994-09-08', '2026-02-20', 1, 272),
    (13, '0812709371', N'Bùi Công Quân', '1974-08-22', '2022-11-25', 3, 2389),
    (14, '0851882522', N'Vũ Thanh Tài', '1986-05-17', '2023-04-18', 4, 1812),
    (15, '0324250851', N'Nguyễn Mỹ Yến', '2002-01-26', '2024-10-30', 2, 322),
    (16, '0766225915', N'Nguyễn Hữu Hòa', '1982-02-11', '2023-08-14', 2, 1486),
    (17, '0911461460', N'Huỳnh Thị Trâm', '1977-10-08', '2024-12-02', 1, 80),
    (18, '0380480912', N'Lý Công Vinh', '1987-09-20', '2022-07-07', 4, 2140),
    (19, '0362993402', N'Lý Minh Tài', '1986-06-21', '2023-06-27', 3, 408),
    (20, '0967123943', N'Trần Thị Linh', '1979-04-13', '2026-04-10', 2, 832),
    (21, '0964111595', N'Ngô Minh Lâm', '1973-01-03', '2025-03-03', 1, 479),
    (22, '0960253315', N'Tô Phương Trang', '2002-05-07', '2025-12-12', 1, 405),
    (23, '0792222435', N'Trương Gia Long', '1980-08-27', '2024-02-26', 2, 550),
    (24, '0380341200', N'Đỗ Gia Quân', '2003-02-17', '2026-07-19', 1, 100),
    (25, '0332422028', N'Trương Bảo Oanh', '1982-10-09', '2024-06-21', 1, 420),
    (26, '0381461370', N'Lý Thị Lan', '1975-07-20', '2023-09-29', 2, 2229),
    (27, '0980893336', N'Mai Thu Giang', '1995-03-27', '2026-09-05', 1, 68),
    (28, '0887677598', N'Lê Thanh Hạnh', '1987-04-15', '2026-10-18', 1, 77),
    (29, '0787044849', N'Mai Công Thắng', '2002-06-25', '2026-11-15', 1, 38),
    (30, '0789975466', N'Mai Diệu Oanh', '1974-12-10', '2026-12-03', 1, 0);
SET IDENTITY_INSERT dbo.KHACHHANG OFF;

-- 3. PHIEUGIAMGIA: 31 records
SET IDENTITY_INSERT dbo.PHIEUGIAMGIA ON;
INSERT INTO dbo.PHIEUGIAMGIA (MaPhieu, MaKH, TyLeGiam, NgayCap, TrangThai)
VALUES
    (1, 15, 10, '2025-01-01', N'Chưa sử dụng'),
    (2, 16, 10, '2025-02-01', N'Chưa sử dụng'),
    (3, 9, 10, '2025-03-01', N'Chưa sử dụng'),
    (4, 8, 15, '2025-04-01', N'Đã sử dụng'),
    (5, 14, 20, '2025-05-01', N'Đã sử dụng'),
    (6, 1, 10, '2025-06-01', N'Đã sử dụng'),
    (7, 19, 15, '2025-06-01', N'Đã sử dụng'),
    (8, 26, 10, '2025-07-01', N'Đã sử dụng'),
    (9, 13, 15, '2025-08-01', N'Chưa sử dụng'),
    (10, 23, 10, '2025-08-01', N'Đã sử dụng'),
    (11, 18, 20, '2025-09-01', N'Chưa sử dụng'),
    (12, 11, 10, '2025-11-01', N'Đã sử dụng'),
    (13, 2, 15, '2025-12-01', N'Đã sử dụng'),
    (14, 3, 10, '2025-12-01', N'Đã sử dụng'),
    (15, 4, 10, '2025-12-01', N'Chưa sử dụng'),
    (16, 5, 20, '2025-12-01', N'Đã sử dụng'),
    (17, 7, 15, '2025-12-01', N'Đã sử dụng'),
    (18, 15, 10, '2026-01-01', N'Đã sử dụng'),
    (19, 16, 10, '2026-02-01', N'Chưa sử dụng'),
    (20, 9, 10, '2026-03-01', N'Đã sử dụng'),
    (21, 8, 15, '2026-04-01', N'Đã sử dụng'),
    (22, 14, 20, '2026-05-01', N'Đã sử dụng'),
    (23, 1, 10, '2026-06-01', N'Đã sử dụng'),
    (24, 19, 15, '2026-06-01', N'Chưa sử dụng'),
    (25, 26, 10, '2026-07-01', N'Đã sử dụng'),
    (26, 13, 15, '2026-08-01', N'Chưa sử dụng'),
    (27, 23, 10, '2026-08-01', N'Chưa sử dụng'),
    (28, 18, 20, '2026-09-01', N'Đã sử dụng'),
    (29, 11, 10, '2026-11-01', N'Chưa sử dụng'),
    (30, 2, 15, '2026-12-01', N'Chưa sử dụng'),
    (31, 4, 10, '2026-12-01', N'Chưa sử dụng');
SET IDENTITY_INSERT dbo.PHIEUGIAMGIA OFF;

COMMIT TRANSACTION;
GO
