-- HQTCSDL - Do an Sieu thi ABC - Nhom 09
-- Pham Hoang Khoi Nguyen - BC4, giai doan 1: Tao bang
-- Chay sau khi da tao database SieuThiABC.
-- Khi tong hop: tao cac bang truoc, sau do ghep cac lenh ALTER TABLE.
-- Khong INSERT du lieu, khong tao stored procedure trong file nay.

USE SieuThiABC;
GO

SET XACT_ABORT ON;
BEGIN TRANSACTION;

-- 1. Hang thanh vien
CREATE TABLE dbo.HANGTHANHVIEN (
    MaHang TINYINT NOT NULL,
    TenHang NVARCHAR(20) NOT NULL,
    DoanhSoToiThieu DECIMAL(12,0) NOT NULL,
    TyLeGiamSinhNhat TINYINT NOT NULL,

    CONSTRAINT PK_HANGTHANHVIEN PRIMARY KEY (MaHang),
    CONSTRAINT UQ_HANGTHANHVIEN_TenHang UNIQUE (TenHang),
    CONSTRAINT UQ_HANGTHANHVIEN_DoanhSoToiThieu UNIQUE (DoanhSoToiThieu),
    CONSTRAINT CK_HANGTHANHVIEN_MaHang CHECK (MaHang IN (1, 2, 3, 4)),
    CONSTRAINT CK_HANGTHANHVIEN_TenHang CHECK (TenHang IN (N'Đồng', N'Bạc', N'Vàng', N'Bạch kim')),
    CONSTRAINT CK_HANGTHANHVIEN_DoanhSoToiThieu CHECK (DoanhSoToiThieu >= 0),
    CONSTRAINT CK_HANGTHANHVIEN_TyLeGiamSinhNhat CHECK (TyLeGiamSinhNhat BETWEEN 0 AND 100)
);

-- 2. Khach hang thanh vien
CREATE TABLE dbo.KHACHHANG (
    MaKH INT IDENTITY(1,1) NOT NULL,
    SoDienThoai VARCHAR(10) NOT NULL,
    HoTen NVARCHAR(100) NOT NULL,
    NgaySinh DATE NOT NULL,
    NgayDangKy DATE NOT NULL,
    MaHang TINYINT NOT NULL,
    DiemHienCo INT NOT NULL,

    CONSTRAINT PK_KHACHHANG PRIMARY KEY (MaKH),
    CONSTRAINT UQ_KHACHHANG_SoDienThoai UNIQUE (SoDienThoai),
    CONSTRAINT CK_KHACHHANG_MaKH CHECK (MaKH > 0),
    CONSTRAINT CK_KHACHHANG_SoDienThoai CHECK (SoDienThoai LIKE '0[0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]'),
    CONSTRAINT CK_KHACHHANG_HoTen CHECK (LEN(LTRIM(RTRIM(HoTen))) > 0),
    CONSTRAINT CK_KHACHHANG_DiemHienCo CHECK (DiemHienCo >= 0)
);

-- 3. Phieu giam gia sinh nhat
CREATE TABLE dbo.PHIEUGIAMGIA (
    MaPhieu INT IDENTITY(1,1) NOT NULL,
    MaKH INT NOT NULL,
    TyLeGiam TINYINT NOT NULL,
    NgayCap DATE NOT NULL,
    TrangThai NVARCHAR(20) NOT NULL,

    CONSTRAINT PK_PHIEUGIAMGIA PRIMARY KEY (MaPhieu),
    CONSTRAINT CK_PHIEUGIAMGIA_MaPhieu CHECK (MaPhieu > 0),
    CONSTRAINT CK_PHIEUGIAMGIA_TyLeGiam CHECK (TyLeGiam BETWEEN 1 AND 100),
    CONSTRAINT CK_PHIEUGIAMGIA_TrangThai CHECK (TrangThai IN (N'Chưa sử dụng', N'Đã sử dụng'))
);

-- Khoa ngoai cua ba bang thuoc phan Nguyen.
-- FK tu DONHANG va KHUYENMAI do Ngan khai bao trong file cua Ngan.
ALTER TABLE dbo.KHACHHANG ADD
    CONSTRAINT FK_KHACHHANG_HANGTHANHVIEN
    FOREIGN KEY (MaHang) REFERENCES dbo.HANGTHANHVIEN (MaHang);

ALTER TABLE dbo.PHIEUGIAMGIA ADD
    CONSTRAINT FK_PHIEUGIAMGIA_KHACHHANG
    FOREIGN KEY (MaKH) REFERENCES dbo.KHACHHANG (MaKH);

-- Ho tro truy van phieu theo khach hang va khoang ngay cap
-- trong TangPhieuSinhNhat; khong phai rang buoc UNIQUE.
CREATE INDEX IX_PHIEUGIAMGIA_MaKH_NgayCap
    ON dbo.PHIEUGIAMGIA (MaKH, NgayCap);

-- Quy tac thuoc stored procedure (khong tao trigger hay them cot):
-- - Nguong doanh so tang dan; hang Dong giu nguong va ty le bang 0.
-- - Ty le sinh nhat cua cac hang con lai lon hon 0.
-- - Moi thanh vien du dieu kien chi co toi da mot phieu trong nam.
-- - Phieu chi dung dung chu, con han va chua su dung.
-- - Diem hien co thay doi khi don hang hoan tat.
-- - Ngay sinh truoc ngay dang ky; ngay dang ky khong duoc thay doi.
-- Cac gia tri khoi tao se duoc ghi tuong minh khi INSERT (khong DEFAULT).

COMMIT TRANSACTION;
GO
