-- HQTCSDL - Sieu thi ABC - Nhom 09 - BC4 procedures
-- Nguon: bc4/final, commit a37dd16f4ddf36394082c72b187381872ec74b09
-- Tong hop tu source cua 4 thanh vien.

-- Chay sau database va data. Giu nguyen logic va lock cua tung thanh vien.
USE SieuThiABC;
GO

-- PhamHoangKhoiNguyen
-- HQTCSDL - Sieu thi ABC - Nhom 09
-- Pham Hoang Khoi Nguyen - BC4, giai doan 3: Cai dat 4 stored procedure.
-- Chay sau khi da tao day du cac bang va kieu dbo.TVP_GioHang cua Ngan.
-- MaLoi = 0: thanh cong; ma khac 0: xem ThongBao.
-- Goi cac SP doc lap, khong boc trong giao tac ngoai.
-- Quy uoc van hanh: XetHangThanhVien xong moi TangPhieuSinhNhat.
-- Chi sua quy dinh hang sau khi da hoan tat ky hien tai, khong chay lai ky cu.


-- ============================================================
-- 1. XetHangThanhVien
-- BC2: moi thanh vien mot giao tac, tinh doanh so hai nam thanh vien.
-- BC3 Conversion Dead-lock: khoa U tren KHACHHANG truoc khi tinh.
-- BanHangTaiQuay va XuLyDonHangOnline cua Ngan cung khoa KHACHHANG truoc.
-- ============================================================
CREATE OR ALTER PROCEDURE dbo.XetHangThanhVien
    @SoDoiHang INT OUTPUT,
    @SoChuaXet INT OUTPUT,
    @MaLoi INT OUTPUT,
    @ThongBao NVARCHAR(200) OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
    SET CURSOR_CLOSE_ON_COMMIT OFF;

    SET @SoDoiHang = 0;
    SET @SoChuaXet = 0;
    SET @MaLoi = 0;
    SET @ThongBao = N'Thành công.';

    -- Moi thanh vien phai COMMIT/ROLLBACK rieng, khong dung giao tac ngoai.
    IF @@TRANCOUNT > 0
    BEGIN
        SET @MaLoi = 1;
        SET @ThongBao = N'Hãy gọi xét hạng ngoài giao tác đang mở.';
        RETURN;
    END;

    -- BC2 buoc 1-2: co dinh moc xet vao 0h ngay dau thang.
    DECLARE @HomNay DATE = CAST(GETDATE() AS DATE);
    DECLARE @MocXet DATE = DATEFROMPARTS(YEAR(@HomNay), MONTH(@HomNay), 1);
    DECLARE @MaKH INT, @NgayDangKy DATE;
    DECLARE @HangCu TINYINT, @HangMoi TINYINT;
    DECLARE @SoNam INT, @DauNamThanhVien DATE, @DauNamTruoc DATE;
    DECLARE @DoanhSoHienTai DECIMAL(38,0), @DoanhSoNamTruoc DECIMAL(38,0);
    DECLARE @DoanhSoXet DECIMAL(38,0), @DaDoiHang BIT;

    -- Cursor STATIC chi luu danh sach ma; moi luot se doc lai hang hien tai.
    -- Cursor khong bi dong khi mot giao tac thanh vien bi rollback.
    DECLARE cur_ThanhVien CURSOR LOCAL STATIC READ_ONLY FOR
        SELECT MaKH FROM dbo.KHACHHANG
        WHERE NgayDangKy < @MocXet
        ORDER BY MaKH;

    BEGIN TRY
        OPEN cur_ThanhVien;
        FETCH NEXT FROM cur_ThanhVien INTO @MaKH;

        WHILE @@FETCH_STATUS = 0
        BEGIN
            SET @HangCu = NULL;
            SET @HangMoi = NULL;
            SET @DaDoiHang = 0;
            SET @DoanhSoNamTruoc = 0;

            BEGIN TRY
                -- BC2 buoc 3.1-3.2. Giu khoa U den het giao tac.
                BEGIN TRANSACTION;

                SELECT @NgayDangKy = NgayDangKy, @HangCu = MaHang
                FROM dbo.KHACHHANG WITH (UPDLOCK)
                WHERE MaKH = @MaKH;

                IF @HangCu IS NULL
                BEGIN
                    ROLLBACK TRANSACTION;
                    SET @SoChuaXet = @SoChuaXet + 1;
                END
                ELSE
                BEGIN
                    -- Buoc 3.3: tim ky niem dang ky gan nhat khong sau moc xet.
                    -- DATEADD quy ngay 29/02 thanh 28/02 neu nam khong nhuan.
                    SET @SoNam = YEAR(@MocXet) - YEAR(@NgayDangKy);
                    SET @DauNamThanhVien = DATEADD(YEAR, @SoNam, @NgayDangKy);
                    IF @DauNamThanhVien > @MocXet
                    BEGIN
                        SET @SoNam = @SoNam - 1;
                        SET @DauNamThanhVien = DATEADD(YEAR, @SoNam, @NgayDangKy);
                    END;

                    -- Buoc 3.4-3.5: chi tinh don hoan tat truoc moc xet.
                    SELECT @DoanhSoHienTai = ISNULL(SUM(TienThucTra), 0)
                    FROM dbo.DONHANG
                    WHERE MaKH = @MaKH AND TrangThai = N'Hoàn tất'
                      AND ThoiDiemXuLy >= @DauNamThanhVien
                      AND ThoiDiemXuLy < @MocXet;

                    IF @SoNam > 0
                    BEGIN
                        SET @DauNamTruoc = DATEADD(YEAR, @SoNam - 1, @NgayDangKy);
                        SELECT @DoanhSoNamTruoc = ISNULL(SUM(TienThucTra), 0)
                        FROM dbo.DONHANG
                        WHERE MaKH = @MaKH AND TrangThai = N'Hoàn tất'
                          AND ThoiDiemXuLy >= @DauNamTruoc
                          AND ThoiDiemXuLy < @DauNamThanhVien;
                    END;

                    -- Buoc 3.6-3.7: lay doanh so lon hon va nguong phu hop.
                    SET @DoanhSoXet = @DoanhSoHienTai;
                    IF @DoanhSoNamTruoc > @DoanhSoXet
                        SET @DoanhSoXet = @DoanhSoNamTruoc;

                    SELECT TOP (1) @HangMoi = MaHang
                    FROM dbo.HANGTHANHVIEN
                    WHERE DoanhSoToiThieu <= @DoanhSoXet
                    ORDER BY DoanhSoToiThieu DESC;

                    -- Buoc 3.8-3.10: doi hang neu can, dem sau khi commit.
                    IF @HangMoi IS NULL
                    BEGIN
                        ROLLBACK TRANSACTION;
                        SET @SoChuaXet = @SoChuaXet + 1;
                    END
                    ELSE
                    BEGIN
                        IF @HangMoi <> @HangCu
                        BEGIN
                            UPDATE dbo.KHACHHANG SET MaHang = @HangMoi
                            WHERE MaKH = @MaKH;
                            IF @@ROWCOUNT = 1 SET @DaDoiHang = 1;
                        END;

                        IF @HangMoi <> @HangCu AND @DaDoiHang = 0
                        BEGIN
                            ROLLBACK TRANSACTION;
                            SET @SoChuaXet = @SoChuaXet + 1;
                        END
                        ELSE
                        BEGIN
                            COMMIT TRANSACTION;
                            IF @DaDoiHang = 1
                                SET @SoDoiHang = @SoDoiHang + 1;
                        END;
                    END;
                END;
            END TRY
            BEGIN CATCH
                -- Deadlock victim co the da duoc SQL Server rollback.
                IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
                SET @SoChuaXet = @SoChuaXet + 1;
            END CATCH;

            FETCH NEXT FROM cur_ThanhVien INTO @MaKH;
        END;

        CLOSE cur_ThanhVien;
        DEALLOCATE cur_ThanhVien;

        IF @SoChuaXet > 0
        BEGIN
            SET @MaLoi = 121;
            SET @ThongBao = N'Còn thành viên chưa xét được. Chạy lại trước khi cấp phiếu.';
        END;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        SET @MaLoi = ERROR_NUMBER();
        SET @ThongBao = LEFT(N'Lỗi SQL Server: ' + ERROR_MESSAGE(), 200);
    END CATCH;
END;
GO

-- ============================================================
-- 2. TangPhieuSinhNhat
-- BC3 Phantom Read: hai lan cap cung khach phai lay khoa U tren KHACHHANG.
-- BC3 Cycle Dead-lock: khoa KHACHHANG truoc PHIEUGIAMGIA nhu BanHangTaiQuay.
-- ============================================================
CREATE OR ALTER PROCEDURE dbo.TangPhieuSinhNhat
    @SoPhieuDaCap INT OUTPUT,
    @SoChuaXuLy INT OUTPUT,
    @MaLoi INT OUTPUT,
    @ThongBao NVARCHAR(200) OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
    SET CURSOR_CLOSE_ON_COMMIT OFF;

    SET @SoPhieuDaCap = 0;
    SET @SoChuaXuLy = 0;
    SET @MaLoi = 0;
    SET @ThongBao = N'Thành công.';

    IF @@TRANCOUNT > 0
    BEGIN
        SET @MaLoi = 1;
        SET @ThongBao = N'Hãy gọi cấp phiếu ngoài giao tác đang mở.';
        RETURN;
    END;

    -- BC2 buoc 1-2: lay thanh vien co sinh nhat trong thang hien tai.
    DECLARE @HomNay DATE = CAST(GETDATE() AS DATE);
    DECLARE @DauNam DATE = DATEFROMPARTS(YEAR(@HomNay), 1, 1);
    DECLARE @DauNamSau DATE = DATEADD(YEAR, 1, @DauNam);
    DECLARE @MaKH INT, @MaHang TINYINT, @MaPhieu INT;
    DECLARE @HoTen NVARCHAR(100), @SoDienThoai VARCHAR(10);
    DECLARE @TenHang NVARCHAR(20), @TyLeGiam TINYINT;

    DECLARE @DanhSachPhieu TABLE (
        MaKH INT, HoTen NVARCHAR(100), SoDienThoai VARCHAR(10),
        MaPhieu INT, TyLeGiam TINYINT
    );

    DECLARE cur_SinhNhat CURSOR LOCAL STATIC READ_ONLY FOR
        SELECT MaKH FROM dbo.KHACHHANG
        WHERE MONTH(NgaySinh) = MONTH(@HomNay)
        ORDER BY MaKH;

    BEGIN TRY
        OPEN cur_SinhNhat;
        FETCH NEXT FROM cur_SinhNhat INTO @MaKH;

        WHILE @@FETCH_STATUS = 0
        BEGIN
            SET @MaHang = NULL;
            SET @TenHang = NULL;
            SET @TyLeGiam = NULL;
            SET @MaPhieu = NULL;

            BEGIN TRY
                BEGIN TRANSACTION;

                -- Buoc 3.2: hai giao tac cap phieu cung khach khong the cung
                -- giu U-lock. Phien den sau doi, sau do kiem tra phieu lai.
                SELECT @HoTen = HoTen, @SoDienThoai = SoDienThoai, @MaHang = MaHang
                FROM dbo.KHACHHANG WITH (UPDLOCK)
                WHERE MaKH = @MaKH;

                -- Buoc 3.3-3.4: doc hang va bo qua hang Dong.
                SELECT @TenHang = TenHang, @TyLeGiam = TyLeGiamSinhNhat
                FROM dbo.HANGTHANHVIEN WHERE MaHang = @MaHang;

                IF @TenHang IS NULL
                BEGIN
                    ROLLBACK TRANSACTION;
                    SET @SoChuaXuLy = @SoChuaXuLy + 1;
                END
                ELSE IF @TenHang <> N'Đồng' AND @TyLeGiam = 0
                BEGIN
                    -- Quy dinh hang khong hop le: khong tao phieu 0%.
                    ROLLBACK TRANSACTION;
                    SET @SoChuaXuLy = @SoChuaXuLy + 1;
                END
                ELSE
                BEGIN
                    -- Buoc 3.4.1-3.4.2: moi khach mot phieu moi nam.
                    -- Khoa U tren khach da duoc lay TRUOC phep kiem tra nay.
                    IF @TenHang <> N'Đồng' AND NOT EXISTS (
                        SELECT 1 FROM dbo.PHIEUGIAMGIA
                        WHERE MaKH = @MaKH AND NgayCap >= @DauNam
                          AND NgayCap < @DauNamSau
                    )
                    BEGIN
                        INSERT INTO dbo.PHIEUGIAMGIA (MaKH, TyLeGiam, NgayCap, TrangThai)
                        VALUES (@MaKH, @TyLeGiam, @HomNay, N'Chưa sử dụng');
                        SET @MaPhieu = CAST(SCOPE_IDENTITY() AS INT);
                    END;

                    COMMIT TRANSACTION;

                    -- Buoc 3.6: chi tra phieu vua tao sau khi commit.
                    IF @MaPhieu IS NOT NULL
                    BEGIN
                        INSERT INTO @DanhSachPhieu (MaKH, HoTen, SoDienThoai, MaPhieu, TyLeGiam)
                        VALUES (@MaKH, @HoTen, @SoDienThoai, @MaPhieu, @TyLeGiam);
                        SET @SoPhieuDaCap = @SoPhieuDaCap + 1;
                    END;
                END;
            END TRY
            BEGIN CATCH
                IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
                SET @SoChuaXuLy = @SoChuaXuLy + 1;
            END CATCH;

            FETCH NEXT FROM cur_SinhNhat INTO @MaKH;
        END;

        CLOSE cur_SinhNhat;
        DEALLOCATE cur_SinhNhat;

        IF @SoChuaXuLy > 0
        BEGIN
            SET @MaLoi = 121;
            SET @ThongBao = N'Còn thành viên chưa xử lý được. Cần chạy lại cấp phiếu.';
        END;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        SET @MaLoi = ERROR_NUMBER();
        SET @ThongBao = LEFT(N'Lỗi SQL Server: ' + ERROR_MESSAGE(), 200);
    END CATCH;

    -- Output nhieu dong theo BC2, ung dung ben ngoai gui thong bao.
    SELECT MaKH, HoTen, SoDienThoai, MaPhieu, TyLeGiam
    FROM @DanhSachPhieu ORDER BY MaKH;
END;
GO

-- ============================================================
-- 3. CapNhatQuyDinhHangThanhVien
-- BC3 Unrepeatable Read: hai quan ly doc nguong cu, sua hai hang lien ke.
-- Lay khoa U tren cung dong hang Dong truoc, sau do doc bon hang co UPDLOCK.
-- Lan cap nhat den sau phai doi lan truoc commit roi moi kiem tra nguong.
-- ============================================================
CREATE OR ALTER PROCEDURE dbo.CapNhatQuyDinhHangThanhVien
    @MaNV INT,
    @MaHang INT,
    @DoanhSoToiThieu DECIMAL(12,0),
    @TyLeGiamSinhNhat INT,
    @MaLoi INT OUTPUT,
    @ThongBao NVARCHAR(200) OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET TRANSACTION ISOLATION LEVEL READ COMMITTED;

    SET @MaLoi = 0;
    SET @ThongBao = N'Thành công.';

    -- Buoc 1: kiem tra gia tri nhap.
    IF @DoanhSoToiThieu IS NULL OR @DoanhSoToiThieu < 0
       OR @TyLeGiamSinhNhat IS NULL OR @TyLeGiamSinhNhat NOT BETWEEN 0 AND 100
    BEGIN
        SET @MaLoi = 101;
        SET @ThongBao = N'Giá trị nhập không hợp lệ.';
        RETURN;
    END;

    DECLARE @TenHang NVARCHAR(20), @HangDuoi NVARCHAR(20), @HangTren NVARCHAR(20);
    DECLARE @NguongDuoi DECIMAL(12,0), @NguongTren DECIMAL(12,0);
    DECLARE @MaHangDong TINYINT;
    DECLARE @CacHang TABLE (MaHang TINYINT, TenHang NVARCHAR(20), DoanhSoToiThieu DECIMAL(12,0));

    BEGIN TRY
        BEGIN TRANSACTION;

        -- Buoc 3-5: chi nhan vien Quan ly dang lam duoc thay doi quy dinh.
        IF NOT EXISTS (
            SELECT 1 FROM dbo.NHANVIEN nv
            JOIN dbo.LOAINHANVIEN ln ON nv.MaLoaiNV = ln.MaLoaiNV
            WHERE nv.MaNV = @MaNV AND nv.TrangThai = N'Đang làm'
              AND ln.TenLoai = N'Quản lý'
        )
        BEGIN
            SET @MaLoi = 102;
            SET @ThongBao = N'Người thực hiện không hợp lệ.';
            ROLLBACK TRANSACTION;
            RETURN;
        END;

        -- Buoc 6: cung mot dong khoa dau tien cho moi lan sua quy dinh.
        -- MaHang = 1 la hang Dong co dinh trong bo du lieu chung.
        SELECT @MaHangDong = MaHang
        FROM dbo.HANGTHANHVIEN WITH (UPDLOCK)
        WHERE MaHang = 1;

        INSERT INTO @CacHang (MaHang, TenHang, DoanhSoToiThieu)
        SELECT MaHang, TenHang, DoanhSoToiThieu
        FROM dbo.HANGTHANHVIEN WITH (UPDLOCK);

        SELECT @TenHang = TenHang FROM @CacHang WHERE MaHang = @MaHang;
        IF @TenHang IS NULL OR @MaHangDong IS NULL OR (SELECT COUNT(*) FROM @CacHang) <> 4
        BEGIN
            SET @MaLoi = 103;
            SET @ThongBao = N'Hạng thành viên không tồn tại hoặc danh mục hạng không đủ.';
            ROLLBACK TRANSACTION;
            RETURN;
        END;

        -- Buoc 8: hang Dong luon co nguong 0 va ty le 0.
        IF @TenHang = N'Đồng'
        BEGIN
            IF @DoanhSoToiThieu <> 0 OR @TyLeGiamSinhNhat <> 0
            BEGIN
                SET @MaLoi = 104;
                SET @ThongBao = N'Hạng Đồng phải giữ ngưỡng 0 và tỷ lệ 0.';
                ROLLBACK TRANSACTION;
                RETURN;
            END;
        END
        ELSE
        BEGIN
            -- Buoc 9: xac dinh hang lien duoi, lien tren; khong viet cung nguong.
            IF @TyLeGiamSinhNhat = 0
            BEGIN
                SET @MaLoi = 104;
                SET @ThongBao = N'Tỷ lệ giảm của hạng này phải lớn hơn 0.';
                ROLLBACK TRANSACTION;
                RETURN;
            END;

            IF @TenHang = N'Bạc'
            BEGIN
                SET @HangDuoi = N'Đồng';
                SET @HangTren = N'Vàng';
            END
            ELSE IF @TenHang = N'Vàng'
            BEGIN
                SET @HangDuoi = N'Bạc';
                SET @HangTren = N'Bạch kim';
            END
            ELSE IF @TenHang = N'Bạch kim'
            BEGIN
                SET @HangDuoi = N'Vàng';
                SET @HangTren = NULL;
            END;

            SELECT @NguongDuoi = DoanhSoToiThieu FROM @CacHang WHERE TenHang = @HangDuoi;
            SELECT @NguongTren = DoanhSoToiThieu FROM @CacHang WHERE TenHang = @HangTren;

            IF @NguongDuoi IS NULL OR @DoanhSoToiThieu <= @NguongDuoi
               OR (@HangTren IS NOT NULL AND (@NguongTren IS NULL OR @DoanhSoToiThieu >= @NguongTren))
            BEGIN
                SET @MaLoi = 105;
                SET @ThongBao = N'Ngưỡng doanh số phải tăng dần từ Đồng đến Bạch kim.';
                ROLLBACK TRANSACTION;
                RETURN;
            END;
        END;

        -- Buoc 10-13: chi sua quy dinh hang, khong sua khach hay phieu da cap.
        UPDATE dbo.HANGTHANHVIEN
        SET DoanhSoToiThieu = @DoanhSoToiThieu,
            TyLeGiamSinhNhat = @TyLeGiamSinhNhat
        WHERE MaHang = @MaHang;

        IF @@ROWCOUNT <> 1
        BEGIN
            SET @MaLoi = 1;
            SET @ThongBao = N'Không cập nhật được hạng thành viên.';
            ROLLBACK TRANSACTION;
            RETURN;
        END;

        COMMIT TRANSACTION;
        SET @ThongBao = N'Thành công. Quy định mới dùng từ kỳ xét hạng và cấp phiếu sau.';
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        SET @MaLoi = ERROR_NUMBER();
        SET @ThongBao = LEFT(N'Lỗi SQL Server: ' + ERROR_MESSAGE(), 200);
    END CATCH;
END;
GO

-- ============================================================
-- 4. DatHangOnline
-- Chi tao don Cho xu ly va luu gia luc dat. Khong giu hang, khong tru diem,
-- khong kiem tra viec su dung phieu/diem thay cho XuLyDonHangOnline.
-- Dung lai dbo.TVP_GioHang (MaMH, SoLuong) cua Ngan, khong tao lai TYPE.
-- ============================================================
CREATE OR ALTER PROCEDURE dbo.DatHangOnline
    @MaKH INT = NULL,
    @GioHang dbo.TVP_GioHang READONLY,
    @MaPhieu INT = NULL,
    @DiemSuDung INT = 0,
    @MaDH INT OUTPUT,
    @MaLoi INT OUTPUT,
    @ThongBao NVARCHAR(200) OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET TRANSACTION ISOLATION LEVEL READ COMMITTED;

    SET @MaDH = NULL;
    SET @MaLoi = 0;
    SET @ThongBao = N'Thành công.';

    -- Buoc 1: kiem tra gio hang, gom cac mat hang trung ma.
    IF NOT EXISTS (SELECT 1 FROM @GioHang)
       OR EXISTS (SELECT 1 FROM @GioHang WHERE MaMH IS NULL OR SoLuong IS NULL OR SoLuong <= 0)
    BEGIN
        SET @MaLoi = 111;
        SET @ThongBao = N'Giỏ hàng trống hoặc có dòng không hợp lệ.';
        RETURN;
    END;

    DECLARE @GioHangDaGop TABLE (
        MaMH INT PRIMARY KEY, SoLuongDat BIGINT NOT NULL, GiaNiemYet DECIMAL(12,0)
    );
    INSERT INTO @GioHangDaGop (MaMH, SoLuongDat)
    SELECT MaMH, SUM(CAST(SoLuong AS BIGINT)) FROM @GioHang GROUP BY MaMH;

    IF EXISTS (SELECT 1 FROM @GioHangDaGop WHERE SoLuongDat > 2147483647)
    BEGIN
        SET @MaLoi = 111;
        SET @ThongBao = N'Tổng số lượng đặt vượt miền giá trị INT.';
        RETURN;
    END;

    -- Buoc 2: chi kiem tra hinh thuc lua chon, khong kiem tra so du diem.
    IF @DiemSuDung IS NULL OR @DiemSuDung < 0 OR @DiemSuDung % 100 <> 0
    BEGIN
        SET @MaLoi = 113;
        SET @ThongBao = N'Điểm sử dụng phải là bội số không âm của 100.';
        RETURN;
    END;

    IF @MaKH IS NULL AND (@MaPhieu IS NOT NULL OR @DiemSuDung > 0)
    BEGIN
        SET @MaLoi = 112;
        SET @ThongBao = N'Khách vãng lai không được chọn phiếu hoặc điểm.';
        RETURN;
    END;

    DECLARE @MaMH INT, @SoLuongDat INT;
    DECLARE @TrangThai NVARCHAR(20), @GiaNiemYet DECIMAL(12,0);
    DECLARE @MaDonMoi INT, @ThoiDiemDat DATETIME2(0);

    BEGIN TRY
        -- Buoc 3-5: chi kiem tra ma khach, ma phieu ton tai.
        BEGIN TRANSACTION;

        IF @MaKH IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.KHACHHANG WHERE MaKH = @MaKH)
        BEGIN
            SET @MaLoi = 114;
            SET @ThongBao = N'Mã khách hàng không tồn tại.';
            ROLLBACK TRANSACTION;
            RETURN;
        END;

        IF @MaPhieu IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.PHIEUGIAMGIA WHERE MaPhieu = @MaPhieu)
        BEGIN
            SET @MaLoi = 115;
            SET @ThongBao = N'Mã phiếu không tồn tại.';
            ROLLBACK TRANSACTION;
            RETURN;
        END;

        -- Buoc 6: duyet tung mat hang, kiem tra trang thai va ghi nho gia.
        DECLARE cur_MatHang CURSOR LOCAL FAST_FORWARD FOR
            SELECT MaMH FROM @GioHangDaGop ORDER BY MaMH;
        OPEN cur_MatHang;
        FETCH NEXT FROM cur_MatHang INTO @MaMH;

        WHILE @@FETCH_STATUS = 0
        BEGIN
            SET @TrangThai = NULL;
            SELECT @TrangThai = TrangThai, @GiaNiemYet = GiaNiemYet
            FROM dbo.MATHANG WHERE MaMH = @MaMH;

            IF @TrangThai IS NULL OR @TrangThai <> N'Đang kinh doanh'
            BEGIN
                CLOSE cur_MatHang;
                DEALLOCATE cur_MatHang;
                SET @MaLoi = 116;
                SET @ThongBao = N'Mặt hàng không hợp lệ: ' + CAST(@MaMH AS NVARCHAR(20));
                ROLLBACK TRANSACTION;
                RETURN;
            END;

            UPDATE @GioHangDaGop SET GiaNiemYet = @GiaNiemYet WHERE MaMH = @MaMH;
            FETCH NEXT FROM cur_MatHang INTO @MaMH;
        END;
        CLOSE cur_MatHang;
        DEALLOCATE cur_MatHang;

        -- Buoc 7: tao don Online cho xu ly, cac gia tri xu ly ban dau bang 0/NULL.
        SET @ThoiDiemDat = SYSDATETIME();
        INSERT INTO dbo.DONHANG (
            HinhThuc, TrangThai, ThoiDiemDat, ThoiDiemXuLy, MaKH, MaNVXuLy,
            MaPhieu, DiemSuDung, TongTienSauKM, TienGiamPhieu, TienGiamDiem,
            TienThucTra, DiemCong
        )
        VALUES (N'Online', N'Chờ xử lý', @ThoiDiemDat, NULL, @MaKH, NULL,
                @MaPhieu, @DiemSuDung, 0, 0, 0, 0, 0);
        SET @MaDonMoi = CAST(SCOPE_IDENTITY() AS INT);

        -- Buoc 8: moi mat hang mot dong chi tiet, gia da luu o buoc 6.
        DECLARE cur_ChiTiet CURSOR LOCAL FAST_FORWARD FOR
            SELECT MaMH, CAST(SoLuongDat AS INT), GiaNiemYet
            FROM @GioHangDaGop ORDER BY MaMH;
        OPEN cur_ChiTiet;
        FETCH NEXT FROM cur_ChiTiet INTO @MaMH, @SoLuongDat, @GiaNiemYet;

        WHILE @@FETCH_STATUS = 0
        BEGIN
            INSERT INTO dbo.CHITIETDONHANG (
                MaDH, MaMH, SoLuongDat, SoLuongBan, GiaNiemYet, MaKM, SoLuongKM, ThanhTien
            )
            VALUES (@MaDonMoi, @MaMH, @SoLuongDat, 0, @GiaNiemYet, NULL, 0, 0);
            FETCH NEXT FROM cur_ChiTiet INTO @MaMH, @SoLuongDat, @GiaNiemYet;
        END;
        CLOSE cur_ChiTiet;
        DEALLOCATE cur_ChiTiet;

        -- Buoc 9-10: chi tra ma don khi ca don va chi tiet da commit.
        COMMIT TRANSACTION;
        SET @MaDH = @MaDonMoi;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        SET @MaDH = NULL;
        SET @MaLoi = ERROR_NUMBER();
        SET @ThongBao = LEFT(N'Lỗi SQL Server: ' + ERROR_MESSAGE(), 200);
    END CATCH;
END;
GO

-- NguyenHuuNhatMinh
-- BC4 1.1 | Nguyễn Hữu Nhật Minh | SQL Server 2022
-- Chạy trong CSDL đích sau BC4_database_NguyenHuuNhatMinh.sql.
-- Giữ độ chính xác của đồng hồ khi so mốc. Cột lưu thời điểm dùng DATETIME2(0).

-- DangKyCaLam | READ COMMITTED | MIN-PR
-- Khóa NHANVIEN của người đăng ký, rồi khóa kế hoạch ca đích.
CREATE OR ALTER PROCEDURE dbo.DangKyCaLam
    @MaNV INT,
    @Ngay DATE,
    @MaCa INT,
    @MaDK INT OUTPUT,
    @MaLoi INT OUTPUT,
    @ThongBao NVARCHAR(200) OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET TRANSACTION ISOLATION LEVEL READ COMMITTED;

    SELECT @MaDK = NULL, @MaLoi = 0, @ThongBao = N'Thành công.';
    IF @MaNV IS NULL OR @Ngay IS NULL OR @MaCa IS NULL
    BEGIN
        SELECT @MaLoi = 401, @ThongBao = N'Thiếu thông tin đăng ký ca.';
        RETURN;
    END;

    DECLARE @MaLoaiNV TINYINT, @TrangThaiNV NVARCHAR(20), @GioBatDau TIME(0),
            @SoLuongToiDa INT, @BatDau DATETIME2(0), @DauTuan DATE, @MaDKMoi INT,
            @Now DATETIME2(7) = SYSDATETIME();

    BEGIN TRY
        BEGIN TRANSACTION;

        -- Khóa cha dùng chung với DoiCaLam để bảo vệ trùng ca và giới hạn tuần.
        SELECT @MaLoaiNV = MaLoaiNV, @TrangThaiNV = TrangThai
        FROM dbo.NHANVIEN WITH (UPDLOCK)
        WHERE MaNV = @MaNV;

        IF @MaLoaiNV IS NULL
        BEGIN
            SELECT @MaLoi = 10, @ThongBao = N'Không tìm thấy nhân viên.';
            ROLLBACK TRANSACTION;
            RETURN;
        END;
        IF @TrangThaiNV <> N'Đang làm'
        BEGIN
            SELECT @MaLoi = 11, @ThongBao = N'Nhân viên không ở trạng thái Đang làm.';
            ROLLBACK TRANSACTION;
            RETURN;
        END;
        IF NOT EXISTS (SELECT 1 FROM dbo.LOAINHANVIEN WHERE MaLoaiNV = @MaLoaiNV)
        BEGIN
            SELECT @MaLoi = 12, @ThongBao = N'Loại nhân viên không hợp lệ.';
            ROLLBACK TRANSACTION;
            RETURN;
        END;

        SELECT @GioBatDau = GioBatDau FROM dbo.CALAMVIEC WHERE MaCa = @MaCa;
        IF @GioBatDau IS NULL
        BEGIN
            SELECT @MaLoi = 402, @ThongBao = N'Ca làm việc không tồn tại.';
            ROLLBACK TRANSACTION;
            RETURN;
        END;
        SET @BatDau = DATEADD(SECOND, DATEDIFF(SECOND, '00:00:00', @GioBatDau),
                              CAST(@Ngay AS DATETIME2(0)));
        IF @Now >= @BatDau
        BEGIN
            SELECT @MaLoi = 403, @ThongBao = N'Ca làm việc đã bắt đầu.';
            ROLLBACK TRANSACTION;
            RETURN;
        END;

        -- Mọi thao tác thêm đăng ký khóa cùng dòng kế hoạch trước khi đếm chỗ.
        SELECT @SoLuongToiDa = SoLuongToiDa
        FROM dbo.KEHOACHLAMVIEC WITH (UPDLOCK)
        WHERE Ngay = @Ngay AND MaCa = @MaCa AND MaLoaiNV = @MaLoaiNV;

        IF @SoLuongToiDa IS NULL OR @SoLuongToiDa <= 0
        BEGIN
            SELECT @MaLoi = 404, @ThongBao = N'Ca chưa mở cho loại nhân viên này.';
            ROLLBACK TRANSACTION;
            RETURN;
        END;
        IF (SELECT COUNT_BIG(*) FROM dbo.DANGKYCA
            WHERE Ngay = @Ngay AND MaCa = @MaCa AND MaLoaiNV = @MaLoaiNV
              AND TrangThai IN (N'Đã đăng ký', N'Có làm', N'Vắng')) >= @SoLuongToiDa
        BEGIN
            SELECT @MaLoi = 405, @ThongBao = N'Ca làm việc đã hết chỗ.';
            ROLLBACK TRANSACTION;
            RETURN;
        END;
        IF EXISTS (SELECT 1 FROM dbo.DANGKYCA
                   WHERE MaNV = @MaNV AND Ngay = @Ngay AND MaCa = @MaCa
                     AND TrangThai IN (N'Đã đăng ký', N'Có làm', N'Vắng'))
        BEGIN
            SELECT @MaLoi = 406, @ThongBao = N'Nhân viên đã đăng ký ca này.';
            ROLLBACK TRANSACTION;
            RETURN;
        END;

        -- Ngày 01/01/0001 là thứ Hai. Tính tuần độc lập với DATEFIRST.
        SET @DauTuan = DATEADD(DAY, -(DATEDIFF(DAY, DATEFROMPARTS(1, 1, 1), @Ngay) % 7), @Ngay);
        IF (SELECT COUNT_BIG(*) FROM dbo.DANGKYCA
            WHERE MaNV = @MaNV AND Ngay >= @DauTuan AND DATEDIFF(DAY, @DauTuan, Ngay) < 7
              AND TrangThai IN (N'Đã đăng ký', N'Có làm', N'Vắng')) >= 10
        BEGIN
            SELECT @MaLoi = 407, @ThongBao = N'Nhân viên đã đủ 10 ca trong tuần.';
            ROLLBACK TRANSACTION;
            RETURN;
        END;

        -- BC2 bước 9 và 9.1: xác nhận sức chứa, đọc lại đồng hồ ngay trước khi ghi.
        IF (SELECT COUNT_BIG(*) FROM dbo.DANGKYCA
            WHERE Ngay = @Ngay AND MaCa = @MaCa AND MaLoaiNV = @MaLoaiNV
              AND TrangThai IN (N'Đã đăng ký', N'Có làm', N'Vắng')) >= @SoLuongToiDa
        BEGIN
            SELECT @MaLoi = 405, @ThongBao = N'Ca làm việc đã hết chỗ.';
            ROLLBACK TRANSACTION;
            RETURN;
        END;
        SET @Now = SYSDATETIME();
        IF @Now >= @BatDau
        BEGIN
            SELECT @MaLoi = 403, @ThongBao = N'Ca làm việc đã bắt đầu.';
            ROLLBACK TRANSACTION;
            RETURN;
        END;

        INSERT INTO dbo.DANGKYCA (MaNV, Ngay, MaCa, MaLoaiNV, ThoiDiemDangKy, TrangThai, ThoiDiemHuy)
        VALUES (@MaNV, @Ngay, @MaCa, @MaLoaiNV, @Now, N'Đã đăng ký', NULL);
        SET @MaDKMoi = CONVERT(INT, SCOPE_IDENTITY());

        COMMIT TRANSACTION;
        SET @MaDK = @MaDKMoi;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        SELECT @MaLoi = ERROR_NUMBER(),
               @ThongBao = LEFT(N'Lỗi SQL Server: ' + ERROR_MESSAGE(), 200);
    END CATCH;
END;
GO

-- DoiCaLam | READ COMMITTED | MIN-PR, MIN-CYD
-- Khóa NHANVIEN, hai kế hoạch theo khóa chính tăng dần, rồi DANGKYCA cũ.
CREATE OR ALTER PROCEDURE dbo.DoiCaLam
    @MaNV INT,
    @MaDKCu INT,
    @NgayMoi DATE,
    @MaCaMoi INT,
    @MaDKMoi INT OUTPUT,
    @MaLoi INT OUTPUT,
    @ThongBao NVARCHAR(200) OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET TRANSACTION ISOLATION LEVEL READ COMMITTED;

    SELECT @MaDKMoi = NULL, @MaLoi = 0, @ThongBao = N'Thành công.';
    IF @MaNV IS NULL OR @MaDKCu IS NULL OR @NgayMoi IS NULL OR @MaCaMoi IS NULL
    BEGIN
        SELECT @MaLoi = 411, @ThongBao = N'Thiếu thông tin đổi ca.';
        RETURN;
    END;

    DECLARE @ThoiDiemYeuCau DATETIME2(7) = SYSDATETIME(), @Now DATETIME2(7),
            @MaLoaiNV TINYINT, @TrangThaiNV NVARCHAR(20), @TrangThaiCu NVARCHAR(20),
            @NgayCu DATE, @MaCaCu TINYINT, @MaLoaiNVCu TINYINT,
            @GioBatDauCu TIME(0), @GioBatDauMoi TIME(0),
            @BatDauCu DATETIME2(0), @BatDauMoi DATETIME2(0), @DauTuan DATE,
            @SoLuongToiDa INT, @MaDKVuaTao INT;

    BEGIN TRY
        BEGIN TRANSACTION;

        SELECT @MaLoaiNV = MaLoaiNV, @TrangThaiNV = TrangThai
        FROM dbo.NHANVIEN WITH (UPDLOCK)
        WHERE MaNV = @MaNV;

        IF @MaLoaiNV IS NULL
        BEGIN
            SELECT @MaLoi = 10, @ThongBao = N'Không tìm thấy nhân viên.';
            ROLLBACK TRANSACTION;
            RETURN;
        END;
        IF @TrangThaiNV <> N'Đang làm'
        BEGIN
            SELECT @MaLoi = 11, @ThongBao = N'Nhân viên không ở trạng thái Đang làm.';
            ROLLBACK TRANSACTION;
            RETURN;
        END;
        IF NOT EXISTS (SELECT 1 FROM dbo.LOAINHANVIEN WHERE MaLoaiNV = @MaLoaiNV)
        BEGIN
            SELECT @MaLoi = 12, @ThongBao = N'Loại nhân viên không hợp lệ.';
            ROLLBACK TRANSACTION;
            RETURN;
        END;

        -- Bước này chỉ lấy khóa chính của kế hoạch cũ. Trạng thái được đọc sau khi khóa.
        SELECT @NgayCu = Ngay, @MaCaCu = MaCa, @MaLoaiNVCu = MaLoaiNV
        FROM dbo.DANGKYCA
        WHERE MaDK = @MaDKCu AND MaNV = @MaNV;
        IF @NgayCu IS NULL
        BEGIN
            SELECT @MaLoi = 412, @ThongBao = N'Đăng ký cũ không tồn tại hoặc không thuộc nhân viên.';
            ROLLBACK TRANSACTION;
            RETURN;
        END;

        DECLARE @NgayKhoa DATE, @MaCaKhoa TINYINT, @MaLoaiNVKhoa TINYINT, @SucChua INT;
        DECLARE KhoaKeHoach CURSOR LOCAL FAST_FORWARD FOR
            SELECT @NgayCu AS Ngay, @MaCaCu AS MaCa, @MaLoaiNVCu AS MaLoaiNV
            UNION
            SELECT @NgayMoi, TRY_CONVERT(TINYINT, @MaCaMoi), @MaLoaiNV
            WHERE TRY_CONVERT(TINYINT, @MaCaMoi) IS NOT NULL
            ORDER BY Ngay, MaCa, MaLoaiNV;

        -- Mỗi lượt là một lần tìm theo khóa chính, theo cùng thứ tự ở cả hai hướng đổi.
        OPEN KhoaKeHoach;
        FETCH NEXT FROM KhoaKeHoach INTO @NgayKhoa, @MaCaKhoa, @MaLoaiNVKhoa;
        WHILE @@FETCH_STATUS = 0
        BEGIN
            SET @SucChua = NULL;
            SELECT @SucChua = SoLuongToiDa
            FROM dbo.KEHOACHLAMVIEC WITH (UPDLOCK)
            WHERE Ngay = @NgayKhoa AND MaCa = @MaCaKhoa AND MaLoaiNV = @MaLoaiNVKhoa;

            IF @NgayKhoa = @NgayMoi AND @MaCaKhoa = @MaCaMoi AND @MaLoaiNVKhoa = @MaLoaiNV
                SET @SoLuongToiDa = @SucChua;

            FETCH NEXT FROM KhoaKeHoach INTO @NgayKhoa, @MaCaKhoa, @MaLoaiNVKhoa;
        END;
        CLOSE KhoaKeHoach;
        DEALLOCATE KhoaKeHoach;

        SELECT @TrangThaiCu = TrangThai
        FROM dbo.DANGKYCA WITH (UPDLOCK)
        WHERE MaDK = @MaDKCu AND MaNV = @MaNV
          AND Ngay = @NgayCu AND MaCa = @MaCaCu AND MaLoaiNV = @MaLoaiNVCu;

        IF @TrangThaiCu IS NULL OR @TrangThaiCu <> N'Đã đăng ký'
        BEGIN
            SELECT @MaLoi = 412, @ThongBao = N'Đăng ký cũ không còn hợp lệ.';
            ROLLBACK TRANSACTION;
            RETURN;
        END;
        IF @NgayMoi = @NgayCu AND @MaCaMoi = @MaCaCu
        BEGIN
            SELECT @MaLoi = 413, @ThongBao = N'Ca mới trùng ca cũ.';
            ROLLBACK TRANSACTION;
            RETURN;
        END;

        SELECT @GioBatDauCu = GioBatDau FROM dbo.CALAMVIEC WHERE MaCa = @MaCaCu;
        SELECT @GioBatDauMoi = GioBatDau FROM dbo.CALAMVIEC WHERE MaCa = @MaCaMoi;
        IF @GioBatDauCu IS NULL OR @GioBatDauMoi IS NULL
        BEGIN
            SELECT @MaLoi = 415, @ThongBao = N'Ca làm việc không tồn tại.';
            ROLLBACK TRANSACTION;
            RETURN;
        END;
        SELECT @BatDauCu = DATEADD(SECOND, DATEDIFF(SECOND, '00:00:00', @GioBatDauCu),
                                  CAST(@NgayCu AS DATETIME2(0))),
               @BatDauMoi = DATEADD(SECOND, DATEDIFF(SECOND, '00:00:00', @GioBatDauMoi),
                                   CAST(@NgayMoi AS DATETIME2(0)));

        -- So sánh thời điểm yêu cầu với mốc đổi, kể cả khi giao tác phải chờ khóa.
        IF DATEADD(HOUR, 24, @ThoiDiemYeuCau) > @BatDauCu
        BEGIN
            SELECT @MaLoi = 414, @ThongBao = N'Đã quá hạn đổi ca 24 giờ.';
            ROLLBACK TRANSACTION;
            RETURN;
        END;
        SET @Now = SYSDATETIME();
        IF @Now >= @BatDauMoi
        BEGIN
            SELECT @MaLoi = 415, @ThongBao = N'Ca mới đã bắt đầu.';
            ROLLBACK TRANSACTION;
            RETURN;
        END;
        IF @SoLuongToiDa IS NULL OR @SoLuongToiDa <= 0
        BEGIN
            SELECT @MaLoi = 416, @ThongBao = N'Ca mới chưa mở cho loại nhân viên này.';
            ROLLBACK TRANSACTION;
            RETURN;
        END;

        UPDATE dbo.DANGKYCA
        SET TrangThai = N'Đã hủy', ThoiDiemHuy = SYSDATETIME()
        WHERE MaDK = @MaDKCu AND MaNV = @MaNV AND TrangThai = N'Đã đăng ký';
        IF @@ROWCOUNT <> 1
        BEGIN
            SELECT @MaLoi = 412, @ThongBao = N'Đăng ký cũ không còn hợp lệ.';
            ROLLBACK TRANSACTION;
            RETURN;
        END;

        IF (SELECT COUNT_BIG(*) FROM dbo.DANGKYCA
            WHERE Ngay = @NgayMoi AND MaCa = @MaCaMoi AND MaLoaiNV = @MaLoaiNV
              AND TrangThai IN (N'Đã đăng ký', N'Có làm', N'Vắng')) >= @SoLuongToiDa
        BEGIN
            SELECT @MaLoi = 417, @ThongBao = N'Ca mới đã hết chỗ.';
            ROLLBACK TRANSACTION;
            RETURN;
        END;
        IF EXISTS (SELECT 1 FROM dbo.DANGKYCA
                   WHERE MaNV = @MaNV AND Ngay = @NgayMoi AND MaCa = @MaCaMoi
                     AND TrangThai IN (N'Đã đăng ký', N'Có làm', N'Vắng'))
        BEGIN
            SELECT @MaLoi = 418, @ThongBao = N'Nhân viên đã đăng ký ca mới.';
            ROLLBACK TRANSACTION;
            RETURN;
        END;

        SET @DauTuan = DATEADD(DAY, -(DATEDIFF(DAY, DATEFROMPARTS(1, 1, 1), @NgayMoi) % 7), @NgayMoi);
        IF (SELECT COUNT_BIG(*) FROM dbo.DANGKYCA
            WHERE MaNV = @MaNV AND Ngay >= @DauTuan AND DATEDIFF(DAY, @DauTuan, Ngay) < 7
              AND TrangThai IN (N'Đã đăng ký', N'Có làm', N'Vắng')) >= 10
        BEGIN
            SELECT @MaLoi = 419, @ThongBao = N'Đổi ca làm vượt 10 ca trong tuần của ca mới.';
            ROLLBACK TRANSACTION;
            RETURN;
        END;

        -- BC2 bước 11 và 11.1: xác nhận sức chứa, rồi đọc lại đồng hồ trước khi ghi.
        IF (SELECT COUNT_BIG(*) FROM dbo.DANGKYCA
            WHERE Ngay = @NgayMoi AND MaCa = @MaCaMoi AND MaLoaiNV = @MaLoaiNV
              AND TrangThai IN (N'Đã đăng ký', N'Có làm', N'Vắng')) >= @SoLuongToiDa
        BEGIN
            SELECT @MaLoi = 417, @ThongBao = N'Ca mới đã hết chỗ.';
            ROLLBACK TRANSACTION;
            RETURN;
        END;
        SET @Now = SYSDATETIME();
        IF @Now >= @BatDauMoi
        BEGIN
            SELECT @MaLoi = 415, @ThongBao = N'Ca mới đã bắt đầu.';
            ROLLBACK TRANSACTION;
            RETURN;
        END;

        INSERT INTO dbo.DANGKYCA (MaNV, Ngay, MaCa, MaLoaiNV, ThoiDiemDangKy, TrangThai, ThoiDiemHuy)
        VALUES (@MaNV, @NgayMoi, @MaCaMoi, @MaLoaiNV, @Now, N'Đã đăng ký', NULL);
        SET @MaDKVuaTao = CONVERT(INT, SCOPE_IDENTITY());

        COMMIT TRANSACTION;
        SET @MaDKMoi = @MaDKVuaTao;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        SELECT @MaLoi = ERROR_NUMBER(),
               @ThongBao = LEFT(N'Lỗi SQL Server: ' + ERROR_MESSAGE(), 200);
    END CATCH;
END;
GO


-- ChamCongCaLam | READ COMMITTED | MIN-DR, MIN-CVD
-- Khóa khoảng kỳ lương rồi khóa từng đăng ký theo MaDK tăng dần.
CREATE OR ALTER PROCEDURE dbo.ChamCongCaLam
    @MaNVQL INT,
    @Ngay DATE,
    @MaCa INT,
    @DanhSach dbo.TVP_ChamCong READONLY,
    @SoDongDaCham INT OUTPUT,
    @MaDKLoi INT OUTPUT,
    @MaLoi INT OUTPUT,
    @ThongBao NVARCHAR(200) OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET TRANSACTION ISOLATION LEVEL READ COMMITTED;

    SELECT @SoDongDaCham = 0, @MaDKLoi = NULL, @MaLoi = 0, @ThongBao = N'Thành công.';
    IF @MaNVQL IS NULL OR @Ngay IS NULL OR @MaCa IS NULL
       OR NOT EXISTS (SELECT 1 FROM @DanhSach)
    BEGIN
        SELECT @MaLoi = 421, @ThongBao = N'Thiếu thông tin ca hoặc danh sách chấm công.';
        RETURN;
    END;

    SELECT TOP (1) @MaDKLoi = MaDK
    FROM (
        SELECT MaDK FROM @DanhSach
        WHERE KetQua IS NULL
           OR KetQua COLLATE Latin1_General_100_BIN2 NOT IN (N'Có làm', N'Vắng')
           OR DATALENGTH(KetQua) <> DATALENGTH(RTRIM(KetQua))
        UNION ALL
        SELECT MaDK FROM @DanhSach GROUP BY MaDK HAVING COUNT_BIG(*) > 1
    ) AS DongLoi
    WHERE MaDK IS NOT NULL
    ORDER BY MaDK;

    IF @MaDKLoi IS NOT NULL OR EXISTS (SELECT 1 FROM @DanhSach WHERE MaDK IS NULL)
    BEGIN
        SELECT @MaLoi = 421, @ThongBao = N'Mã đăng ký bị thiếu, trùng hoặc kết quả chấm công sai.';
        RETURN;
    END;

    DECLARE @MaLoaiNV TINYINT, @TrangThaiNV NVARCHAR(20), @GioKetThuc TIME(0),
            @KetThuc DATETIME2(0), @Nam SMALLINT = YEAR(@Ngay), @Thang TINYINT = MONTH(@Ngay),
            @MaDK INT, @KetQua NVARCHAR(20), @TrangThaiDK NVARCHAR(20), @SoDong INT = 0,
            @Now DATETIME2(7) = SYSDATETIME();

    DECLARE DanhSachCham CURSOR LOCAL FAST_FORWARD FOR
        SELECT MaDK, KetQua FROM @DanhSach ORDER BY MaDK;

    BEGIN TRY
        BEGIN TRANSACTION;

        SELECT @MaLoaiNV = MaLoaiNV, @TrangThaiNV = TrangThai
        FROM dbo.NHANVIEN
        WHERE MaNV = @MaNVQL;

        IF @MaLoaiNV IS NULL
        BEGIN
            SELECT @MaLoi = 10, @ThongBao = N'Không tìm thấy nhân viên.';
            ROLLBACK TRANSACTION;
            RETURN;
        END;
        IF @TrangThaiNV <> N'Đang làm'
        BEGIN
            SELECT @MaLoi = 11, @ThongBao = N'Nhân viên không ở trạng thái Đang làm.';
            ROLLBACK TRANSACTION;
            RETURN;
        END;
        IF NOT EXISTS (SELECT 1 FROM dbo.LOAINHANVIEN
                       WHERE MaLoaiNV = @MaLoaiNV AND TenLoai = N'Quản lý')
        BEGIN
            SELECT @MaLoi = 12, @ThongBao = N'Chỉ Quản lý được chấm công.';
            ROLLBACK TRANSACTION;
            RETURN;
        END;

        SELECT @GioKetThuc = GioKetThuc FROM dbo.CALAMVIEC WHERE MaCa = @MaCa;
        IF @GioKetThuc IS NULL
        BEGIN
            SELECT @MaLoi = 422, @ThongBao = N'Ca làm việc không tồn tại.';
            ROLLBACK TRANSACTION;
            RETURN;
        END;
        SET @KetThuc = DATEADD(SECOND, DATEDIFF(SECOND, '00:00:00', @GioKetThuc),
                              CAST(@Ngay AS DATETIME2(0)));
        IF @Now < @KetThuc
        BEGIN
            SELECT @MaLoi = 423, @ThongBao = N'Ca làm việc chưa kết thúc.';
            ROLLBACK TRANSACTION;
            RETURN;
        END;

        -- TinhLuongThang dùng cùng chỉ mục và cùng điều kiện khóa, kể cả kỳ chưa có dòng.
        IF EXISTS (SELECT 1 FROM dbo.BANGLUONG
                   WITH (UPDLOCK, HOLDLOCK, INDEX(IX_BANGLUONG_Nam_Thang), FORCESEEK)
                   WHERE Nam = @Nam AND Thang = @Thang)
        BEGIN
            SELECT @MaLoi = 424, @ThongBao = N'Tháng này đã tính lương.';
            ROLLBACK TRANSACTION;
            RETURN;
        END;

        -- Kiểm tra và khóa cả danh sách trước khi cập nhật bất kỳ dòng nào.
        OPEN DanhSachCham;
        FETCH NEXT FROM DanhSachCham INTO @MaDK, @KetQua;
        WHILE @@FETCH_STATUS = 0
        BEGIN
            SET @TrangThaiDK = NULL;
            SELECT @TrangThaiDK = TrangThai
            FROM dbo.DANGKYCA WITH (UPDLOCK)
            WHERE MaDK = @MaDK AND Ngay = @Ngay AND MaCa = @MaCa;

            IF @TrangThaiDK IS NULL OR @TrangThaiDK <> N'Đã đăng ký'
            BEGIN
                CLOSE DanhSachCham;
                DEALLOCATE DanhSachCham;
                SELECT @MaDKLoi = @MaDK, @MaLoi = 425,
                       @ThongBao = N'Đăng ký sai ca, không tồn tại hoặc đã được xử lý.';
                ROLLBACK TRANSACTION;
                RETURN;
            END;

            FETCH NEXT FROM DanhSachCham INTO @MaDK, @KetQua;
        END;
        CLOSE DanhSachCham;

        OPEN DanhSachCham;
        FETCH NEXT FROM DanhSachCham INTO @MaDK, @KetQua;
        WHILE @@FETCH_STATUS = 0
        BEGIN
            UPDATE dbo.DANGKYCA
            SET TrangThai = @KetQua
            WHERE MaDK = @MaDK AND Ngay = @Ngay AND MaCa = @MaCa AND TrangThai = N'Đã đăng ký';

            IF @@ROWCOUNT <> 1
            BEGIN
                CLOSE DanhSachCham;
                DEALLOCATE DanhSachCham;
                SELECT @MaDKLoi = @MaDK, @MaLoi = 425, @ThongBao = N'Đăng ký không còn hợp lệ.';
                ROLLBACK TRANSACTION;
                RETURN;
            END;
            SET @SoDong += 1;

            FETCH NEXT FROM DanhSachCham INTO @MaDK, @KetQua;
        END;
        CLOSE DanhSachCham;
        DEALLOCATE DanhSachCham;

        COMMIT TRANSACTION;
        SET @SoDongDaCham = @SoDong;
        SELECT MaDK, KetQua FROM @DanhSach ORDER BY MaDK;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        SELECT @MaLoi = ERROR_NUMBER(),
               @ThongBao = LEFT(N'Lỗi SQL Server: ' + ERROR_MESSAGE(), 200);
    END CATCH;
END;
GO


-- TinhLuongThang | READ COMMITTED | MIN-DR
-- Dùng cùng khóa khoảng kỳ lương với ChamCongCaLam trước khi đọc các ca.
CREATE OR ALTER PROCEDURE dbo.TinhLuongThang
    @MaNVQL INT,
    @Nam INT,
    @Thang INT,
    @KetQua NVARCHAR(30) OUTPUT,
    @MaLoi INT OUTPUT,
    @ThongBao NVARCHAR(200) OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET TRANSACTION ISOLATION LEVEL READ COMMITTED;

    SELECT @KetQua = NULL, @MaLoi = 0, @ThongBao = N'Thành công.';
    IF @MaNVQL IS NULL OR @Nam IS NULL OR @Nam NOT BETWEEN 2000 AND 2100
       OR @Thang IS NULL OR @Thang NOT BETWEEN 1 AND 12
    BEGIN
        SELECT @MaLoi = 431, @ThongBao = N'Thiếu quản lý hoặc kỳ lương không hợp lệ.';
        RETURN;
    END;

    DECLARE @NamKy SMALLINT = @Nam, @ThangKy TINYINT = @Thang,
            @DauKy DATE = DATEFROMPARTS(@Nam, @Thang, 1), @DauKySau DATE,
            @MaLoaiNV TINYINT, @TrangThaiNV NVARCHAR(20), @KetQuaXuLy NVARCHAR(30),
            @Now DATETIME2(7) = SYSDATETIME();
    SET @DauKySau = DATEADD(MONTH, 1, @DauKy);

    DECLARE @CacCa TABLE (
        MaDK INT PRIMARY KEY,
        MaNV INT NOT NULL,
        MaLoaiNV TINYINT NOT NULL,
        TrangThai NVARCHAR(20) NOT NULL,
        LuongMoiCa DECIMAL(12,0) NULL
    );
    DECLARE @LuongTinh TABLE (
        MaNV INT PRIMARY KEY,
        SoCaThucTe INT NOT NULL,
        TongLuong DECIMAL(38,0) NOT NULL
    );
    DECLARE @DanhSachLuong TABLE (
        MaNV INT PRIMARY KEY,
        HoTen NVARCHAR(100) NOT NULL,
        SoCaThucTe INT NOT NULL,
        TongLuong DECIMAL(12,0) NOT NULL,
        ThoiDiemTinh DATETIME2(0) NOT NULL
    );

    BEGIN TRY
        BEGIN TRANSACTION;

        SELECT @MaLoaiNV = MaLoaiNV, @TrangThaiNV = TrangThai
        FROM dbo.NHANVIEN
        WHERE MaNV = @MaNVQL;

        IF @MaLoaiNV IS NULL
        BEGIN
            SELECT @MaLoi = 10, @ThongBao = N'Không tìm thấy nhân viên.';
            ROLLBACK TRANSACTION;
            RETURN;
        END;
        IF @TrangThaiNV <> N'Đang làm'
        BEGIN
            SELECT @MaLoi = 11, @ThongBao = N'Nhân viên không ở trạng thái Đang làm.';
            ROLLBACK TRANSACTION;
            RETURN;
        END;
        IF NOT EXISTS (SELECT 1 FROM dbo.LOAINHANVIEN
                       WHERE MaLoaiNV = @MaLoaiNV AND TenLoai = N'Quản lý')
        BEGIN
            SELECT @MaLoi = 12, @ThongBao = N'Chỉ Quản lý được tính lương.';
            ROLLBACK TRANSACTION;
            RETURN;
        END;

        IF @Now < CAST(@DauKySau AS DATETIME2(0))
        BEGIN
            SELECT @MaLoi = 432, @ThongBao = N'Tháng tính lương chưa kết thúc.';
            ROLLBACK TRANSACTION;
            RETURN;
        END;

        IF EXISTS (SELECT 1 FROM dbo.BANGLUONG
                   WITH (UPDLOCK, HOLDLOCK, INDEX(IX_BANGLUONG_Nam_Thang), FORCESEEK)
                   WHERE Nam = @NamKy AND Thang = @ThangKy)
        BEGIN
            SET @KetQuaXuLy = N'Đã tính';
        END
        ELSE
        BEGIN
            INSERT INTO @CacCa (MaDK, MaNV, MaLoaiNV, TrangThai)
            SELECT MaDK, MaNV, MaLoaiNV, TrangThai
            FROM dbo.DANGKYCA
            WHERE Ngay >= @DauKy AND Ngay < @DauKySau
              AND TrangThai IN (N'Đã đăng ký', N'Có làm', N'Vắng');

            IF EXISTS (SELECT 1 FROM @CacCa WHERE TrangThai = N'Đã đăng ký')
            BEGIN
                SELECT @MaLoi = 433, @ThongBao = N'Kỳ lương còn ca chưa chấm công.';
                ROLLBACK TRANSACTION;
                SELECT MaDK FROM @CacCa WHERE TrangThai = N'Đã đăng ký' ORDER BY MaDK;
                RETURN;
            END;

            IF NOT EXISTS (SELECT 1 FROM @CacCa)
            BEGIN
                SET @KetQuaXuLy = N'Không có ca hợp lệ';
            END
            ELSE
            BEGIN
                -- Mức lương lấy theo loại được lưu trên ca, kể cả khi nhân viên đã chuyển loại.
                UPDATE ca SET LuongMoiCa = loai.LuongMoiCa
                FROM @CacCa AS ca
                LEFT JOIN dbo.LOAINHANVIEN AS loai ON loai.MaLoaiNV = ca.MaLoaiNV
                WHERE ca.TrangThai = N'Có làm';

                IF EXISTS (SELECT 1 FROM @CacCa
                           WHERE TrangThai = N'Có làm' AND (LuongMoiCa IS NULL OR LuongMoiCa < 0))
                BEGIN
                    SELECT @MaLoi = 434, @ThongBao = N'Thiếu mức lương hợp lệ cho ca có làm.';
                    ROLLBACK TRANSACTION;
                    RETURN;
                END;

                INSERT INTO @LuongTinh (MaNV, SoCaThucTe, TongLuong)
                SELECT MaNV,
                       SUM(CASE WHEN TrangThai = N'Có làm' THEN 1 ELSE 0 END),
                       SUM(COALESCE(LuongMoiCa, 0))
                FROM @CacCa
                GROUP BY MaNV;

                IF EXISTS (SELECT 1 FROM @LuongTinh WHERE TongLuong > 999999999999)
                BEGIN
                    SELECT @MaLoi = 434, @ThongBao = N'Tổng lương vượt miền giá trị của BANGLUONG.';
                    ROLLBACK TRANSACTION;
                    RETURN;
                END;

                SET @Now = SYSDATETIME();
                INSERT INTO dbo.BANGLUONG (MaNV, Nam, Thang, SoCaThucTe, TongLuong, ThoiDiemTinh)
                SELECT MaNV, @NamKy, @ThangKy, SoCaThucTe, TongLuong, @Now
                FROM @LuongTinh;

                SET @KetQuaXuLy = N'Mới tính';
            END;
        END;

        -- Sao lại kết quả của kỳ trong lúc còn khóa, chỉ trả tập kết quả sau COMMIT.
        INSERT INTO @DanhSachLuong (MaNV, HoTen, SoCaThucTe, TongLuong, ThoiDiemTinh)
        SELECT bl.MaNV, nv.HoTen, bl.SoCaThucTe, bl.TongLuong, bl.ThoiDiemTinh
        FROM dbo.BANGLUONG AS bl WITH (INDEX(IX_BANGLUONG_Nam_Thang), FORCESEEK)
        JOIN dbo.NHANVIEN AS nv ON nv.MaNV = bl.MaNV
        WHERE bl.Nam = @NamKy AND bl.Thang = @ThangKy;

        COMMIT TRANSACTION;
        SET @KetQua = @KetQuaXuLy;
        SELECT MaNV, HoTen, SoCaThucTe, TongLuong, ThoiDiemTinh
        FROM @DanhSachLuong
        ORDER BY MaNV;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        SELECT @MaLoi = ERROR_NUMBER(),
               @ThongBao = LEFT(N'Lỗi SQL Server: ' + ERROR_MESSAGE(), 200);
    END CATCH;
END;
GO

-- LeTrongHieu

CREATE OR ALTER PROCEDURE dbo.NhanHangTuNhaSanXuat
    @MaNV INT,
    @DanhSach dbo.TVP_GiaoHang READONLY,
    @MaLG INT OUTPUT,
    @MaDDHLoi INT OUTPUT,
    @MaLoi INT OUTPUT,
    @ThongBao NVARCHAR(200) OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET TRANSACTION ISOLATION LEVEL READ COMMITTED;

    DECLARE @Now DATETIME2(0) = CAST(SYSDATETIME() AS DATETIME2(0));
    SELECT @MaLG = NULL, @MaDDHLoi = NULL, @MaLoi = 0, @ThongBao = N'';

    IF @MaNV IS NULL
       OR NOT EXISTS (SELECT 1 FROM @DanhSach)
       OR EXISTS (SELECT 1 FROM @DanhSach WHERE MaDDH IS NULL OR SoLuongNhan IS NULL OR SoLuongNhan <= 0)
       OR EXISTS (SELECT MaDDH FROM @DanhSach GROUP BY MaDDH HAVING COUNT(*) > 1)
    BEGIN SELECT @MaLoi = 311, @ThongBao = N'Danh sách nhận hàng không hợp lệ.'; RETURN; END

    DECLARE @Loi INT = 0, @Msg NVARCHAR(200) = N'';
    DECLARE @TrangThaiNV NVARCHAR(20), @TenLoai NVARCHAR(30);
    DECLARE @MaMHKhoa INT, @Tam INT;
    DECLARE @MaMH INT, @MaDDH INT, @Nhan INT, @GiaoBu BIT;
    DECLARE @DatDon INT, @DaNhan INT, @TrangThaiDon NVARCHAR(20);
    DECLARE @MaNSX INT, @NSXMoc INT = NULL, @Ton INT, @ToiDa INT;
    DECLARE @ConThieu INT, @TrangThaiMoi NVARCHAR(20), @ChoGiao INT, @ChoGiaoMoi INT, @TonMoi INT;

    DECLARE @Dong TABLE (MaMH INT NULL, MaDDH INT NOT NULL, SoLuongNhan INT NOT NULL, GiaoBu BIT NULL);

    BEGIN TRY
        BEGIN TRANSACTION;

        SELECT @TrangThaiNV = nv.TrangThai, @TenLoai = l.TenLoai
        FROM dbo.NHANVIEN nv JOIN dbo.LOAINHANVIEN l ON l.MaLoaiNV = nv.MaLoaiNV
        WHERE nv.MaNV = @MaNV;
        IF @TrangThaiNV IS NULL BEGIN SELECT @MaLoi = 10, @ThongBao = N'Không tìm thấy nhân viên.'; ROLLBACK TRANSACTION; RETURN; END
        IF @TrangThaiNV <> N'Đang làm' BEGIN SELECT @MaLoi = 11, @ThongBao = N'Nhân viên không ở trạng thái Đang làm.'; ROLLBACK TRANSACTION; RETURN; END
        IF @TenLoai <> N'Quản lý kho hàng' BEGIN SELECT @MaLoi = 12, @ThongBao = N'Chỉ nhân viên Quản lý kho hàng được nhận hàng.'; ROLLBACK TRANSACTION; RETURN; END

        INSERT INTO @Dong (MaMH, MaDDH, SoLuongNhan, GiaoBu)
        SELECT d.MaMH, s.MaDDH, s.SoLuongNhan, s.GiaoBu
        FROM @DanhSach s
        LEFT JOIN dbo.DONDATHANG d ON d.MaDDH = s.MaDDH;

        DECLARE cur_Khoa CURSOR LOCAL FORWARD_ONLY STATIC READ_ONLY FOR
            SELECT DISTINCT MaMH FROM @Dong WHERE MaMH IS NOT NULL ORDER BY MaMH;
        OPEN cur_Khoa;
        FETCH NEXT FROM cur_Khoa INTO @MaMHKhoa;
        WHILE @@FETCH_STATUS = 0
        BEGIN
            SELECT @Tam = MaMH FROM dbo.MATHANG WITH (UPDLOCK, ROWLOCK) WHERE MaMH = @MaMHKhoa;
            FETCH NEXT FROM cur_Khoa INTO @MaMHKhoa;
        END
        CLOSE cur_Khoa; DEALLOCATE cur_Khoa;

        INSERT INTO dbo.LANGIAOHANG (ThoiDiemNhan) VALUES (@Now);
        SET @MaLG = SCOPE_IDENTITY();

        DECLARE cur_Dong CURSOR LOCAL FORWARD_ONLY STATIC READ_ONLY FOR
            SELECT MaMH, MaDDH, SoLuongNhan, GiaoBu FROM @Dong ORDER BY MaMH, MaDDH;
        OPEN cur_Dong;
        FETCH NEXT FROM cur_Dong INTO @MaMH, @MaDDH, @Nhan, @GiaoBu;
        WHILE @@FETCH_STATUS = 0
        BEGIN
            SET @TrangThaiDon = NULL;
            SELECT @DatDon = SoLuongDat, @DaNhan = SoLuongDaNhan, @TrangThaiDon = TrangThai
            FROM dbo.DONDATHANG WITH (UPDLOCK, ROWLOCK) WHERE MaDDH = @MaDDH;
            IF @TrangThaiDon IS NULL OR @TrangThaiDon NOT IN (N'Chờ giao', N'Giao một phần') BEGIN SELECT @Loi = 312, @Msg = N'Đơn không tồn tại hoặc đã kết thúc.'; BREAK; END

            SELECT @MaNSX = MaNSX, @Ton = SoLuongTon, @ToiDa = SoLuongToiDa
            FROM dbo.MATHANG WHERE MaMH = @MaMH;
            IF @@ROWCOUNT = 0 BEGIN SELECT @Loi = 312, @Msg = N'Không tìm thấy mặt hàng của đơn.'; BREAK; END
            IF @NSXMoc IS NULL SET @NSXMoc = @MaNSX;
            IF @MaNSX <> @NSXMoc BEGIN SELECT @Loi = 313, @Msg = N'Các đơn trong một lần giao phải cùng nhà sản xuất.'; BREAK; END

            SET @ConThieu = @DatDon - @DaNhan;
            IF @Nhan > @ConThieu BEGIN SELECT @Loi = 314, @Msg = N'Số nhận vượt số còn thiếu của đơn.'; BREAK; END
            IF @Nhan < @ConThieu AND @GiaoBu IS NULL
            BEGIN SELECT @Loi = 315, @Msg = N'Nhận thiếu nhưng chưa xác định có giao bù hay không.'; BREAK; END

            IF @Nhan = @ConThieu SET @TrangThaiMoi = N'Đã giao đủ';
            ELSE IF @GiaoBu = 1 SET @TrangThaiMoi = N'Giao một phần';
            ELSE SET @TrangThaiMoi = N'Đã đóng';

            SELECT @ChoGiao = ISNULL(SUM(SoLuongDat - SoLuongDaNhan), 0)
            FROM dbo.DONDATHANG
            WHERE MaMH = @MaMH AND TrangThai IN (N'Chờ giao', N'Giao một phần');

            SET @TonMoi = @Ton + @Nhan;
            SET @ChoGiaoMoi = @ChoGiao - @Nhan;
            IF @TrangThaiMoi = N'Đã đóng' SET @ChoGiaoMoi = @ChoGiaoMoi - (@ConThieu - @Nhan);
            IF @TonMoi + @ChoGiaoMoi > @ToiDa BEGIN SELECT @Loi = 316, @Msg = N'Nhận hàng làm vượt sức chứa tối đa.'; BREAK; END

            INSERT INTO dbo.CHITIETGIAOHANG (MaLG, MaDDH, SoLuongNhan) VALUES (@MaLG, @MaDDH, @Nhan);

            UPDATE dbo.DONDATHANG
            SET SoLuongDaNhan = SoLuongDaNhan + @Nhan, TrangThai = @TrangThaiMoi
            WHERE MaDDH = @MaDDH AND SoLuongDaNhan + @Nhan <= SoLuongDat;
            IF @@ROWCOUNT <> 1 BEGIN SELECT @Loi = 314, @Msg = N'Không cập nhật được số lượng đã nhận của đơn.'; BREAK; END

            UPDATE dbo.MATHANG SET SoLuongTon = SoLuongTon + @Nhan WHERE MaMH = @MaMH;
            IF @@ROWCOUNT <> 1 BEGIN SELECT @Loi = 316, @Msg = N'Không cập nhật được số tồn của mặt hàng.'; BREAK; END

            FETCH NEXT FROM cur_Dong INTO @MaMH, @MaDDH, @Nhan, @GiaoBu;
        END
        CLOSE cur_Dong; DEALLOCATE cur_Dong;

        IF @Loi <> 0 BEGIN SELECT @MaLoi = @Loi, @ThongBao = @Msg, @MaDDHLoi = @MaDDH, @MaLG = NULL; ROLLBACK TRANSACTION; RETURN; END

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        SELECT @MaLG = NULL,
               @MaLoi = ERROR_NUMBER(),
               @ThongBao = LEFT(N'Lỗi SQL Server: ' + ERROR_MESSAGE(), 200);
    END CATCH
END
GO

CREATE OR ALTER PROCEDURE dbo.DatHangNhaSanXuat
    @MaNV INT,
    @MaMH INT,
    @SoLuongDat INT,
    @NgayHenGiao DATE,
    @MaDDH INT OUTPUT,
    @MaNSX INT OUTPUT,
    @MaLoi INT OUTPUT,
    @ThongBao NVARCHAR(200) OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET TRANSACTION ISOLATION LEVEL READ COMMITTED;

    DECLARE @Now DATETIME2(0) = CAST(SYSDATETIME() AS DATETIME2(0));
    SELECT @MaDDH = NULL, @MaNSX = NULL, @MaLoi = 0, @ThongBao = N'';

    IF @MaNV IS NULL OR @MaMH IS NULL OR @SoLuongDat IS NULL OR @NgayHenGiao IS NULL
       OR @SoLuongDat <= 0 OR @NgayHenGiao < CAST(@Now AS DATE)
    BEGIN SELECT @MaLoi = 301, @ThongBao = N'Đầu vào không hợp lệ.'; RETURN; END

    DECLARE @TrangThaiNV NVARCHAR(20), @TenLoai NVARCHAR(30);
    DECLARE @NSX INT, @TrangThai NVARCHAR(20), @Ton INT, @ToiDa INT, @ChoGiao INT;

    BEGIN TRY
        BEGIN TRANSACTION;

        SELECT @TrangThaiNV = nv.TrangThai, @TenLoai = l.TenLoai
        FROM dbo.NHANVIEN nv JOIN dbo.LOAINHANVIEN l ON l.MaLoaiNV = nv.MaLoaiNV
        WHERE nv.MaNV = @MaNV;
        IF @TrangThaiNV IS NULL BEGIN SELECT @MaLoi = 10, @ThongBao = N'Không tìm thấy nhân viên.'; ROLLBACK TRANSACTION; RETURN; END
        IF @TrangThaiNV <> N'Đang làm' BEGIN SELECT @MaLoi = 11, @ThongBao = N'Nhân viên không ở trạng thái Đang làm.'; ROLLBACK TRANSACTION; RETURN; END
        IF @TenLoai <> N'Quản lý kho hàng' BEGIN SELECT @MaLoi = 12, @ThongBao = N'Chỉ nhân viên Quản lý kho hàng được đặt hàng nhà sản xuất.'; ROLLBACK TRANSACTION; RETURN; END

        SELECT @NSX = MaNSX, @TrangThai = TrangThai, @Ton = SoLuongTon, @ToiDa = SoLuongToiDa
        FROM dbo.MATHANG WITH (UPDLOCK, ROWLOCK) WHERE MaMH = @MaMH;
        IF @@ROWCOUNT = 0 OR @TrangThai <> N'Đang kinh doanh' BEGIN SELECT @MaLoi = 302, @ThongBao = N'Mặt hàng không tồn tại hoặc đã ngừng kinh doanh.'; ROLLBACK TRANSACTION; RETURN; END

        SELECT @ChoGiao = ISNULL(SUM(SoLuongDat - SoLuongDaNhan), 0)
        FROM dbo.DONDATHANG
        WHERE MaMH = @MaMH AND TrangThai IN (N'Chờ giao', N'Giao một phần');

        IF @SoLuongDat * 10 < @ToiDa BEGIN SELECT @MaLoi = 303, @ThongBao = N'Số lượng đặt dưới 10% sức chứa.'; ROLLBACK TRANSACTION; RETURN; END
        IF @Ton + @ChoGiao + @SoLuongDat > @ToiDa
        BEGIN SELECT @MaLoi = 304, @ThongBao = N'Đặt thêm sẽ vượt sức chứa tối đa.'; ROLLBACK TRANSACTION; RETURN; END

        INSERT INTO dbo.DONDATHANG (MaMH, NgayDat, SoLuongDat, SoLuongDaNhan, NgayHenGiao, TrangThai)
        VALUES (@MaMH, @Now, @SoLuongDat, 0, @NgayHenGiao, N'Chờ giao');
        SET @MaDDH = SCOPE_IDENTITY();
        SET @MaNSX = @NSX;

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        SELECT @MaDDH = NULL, @MaNSX = NULL,
               @MaLoi = ERROR_NUMBER(),
               @ThongBao = LEFT(N'Lỗi SQL Server: ' + ERROR_MESSAGE(), 200);
    END CATCH
END
GO

CREATE OR ALTER PROCEDURE dbo.ThongKeTonKhoCuoiNgay
    @MaNV INT,
    @SoDong INT OUTPUT,
    @MaLoi INT OUTPUT,
    @ThongBao NVARCHAR(200) OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
    SET DEADLOCK_PRIORITY LOW;

    DECLARE @Now DATETIME2(0) = CAST(SYSDATETIME() AS DATETIME2(0));
    SELECT @SoDong = 0, @MaLoi = 0, @ThongBao = N'';

    IF @MaNV IS NULL OR CAST(@Now AS TIME(0)) <= '23:00:00' BEGIN SELECT @MaLoi = 331, @ThongBao = N'Thiếu mã nhân viên hoặc chưa tới 23:00.'; RETURN; END

    DECLARE @TrangThaiNV NVARCHAR(20), @TenLoai NVARCHAR(30);
    DECLARE @MaMH INT, @TenMH NVARCHAR(150), @Ton INT, @ToiDa INT, @ChoGiao INT;
    DECLARE @Duoi BIT, @CanDat INT, @DatToiThieu BIT;
    DECLARE @KetQua TABLE (
        MaMH INT, TenMH NVARCHAR(150), SoLuongTon INT, SoLuongToiDa INT,
        ChoGiao INT, DuoiNguong BIT, CanDat INT NULL, DatToiThieu BIT NULL);

    BEGIN TRY
        BEGIN TRANSACTION;

        SELECT @TrangThaiNV = nv.TrangThai, @TenLoai = l.TenLoai
        FROM dbo.NHANVIEN nv JOIN dbo.LOAINHANVIEN l ON l.MaLoaiNV = nv.MaLoaiNV
        WHERE nv.MaNV = @MaNV;
        IF @TrangThaiNV IS NULL BEGIN SELECT @MaLoi = 10, @ThongBao = N'Không tìm thấy nhân viên.'; ROLLBACK TRANSACTION; RETURN; END
        IF @TrangThaiNV <> N'Đang làm' BEGIN SELECT @MaLoi = 11, @ThongBao = N'Nhân viên không ở trạng thái Đang làm.'; ROLLBACK TRANSACTION; RETURN; END
        IF @TenLoai <> N'Quản lý kho hàng' BEGIN SELECT @MaLoi = 12, @ThongBao = N'Chỉ nhân viên Quản lý kho hàng được thống kê tồn kho.'; ROLLBACK TRANSACTION; RETURN; END

        DECLARE cur_MatHang CURSOR LOCAL FORWARD_ONLY STATIC READ_ONLY FOR
            SELECT MaMH FROM dbo.MATHANG WHERE TrangThai = N'Đang kinh doanh' ORDER BY MaMH;
        OPEN cur_MatHang;
        FETCH NEXT FROM cur_MatHang INTO @MaMH;
        WHILE @@FETCH_STATUS = 0
        BEGIN
            SET @TenMH = NULL;
            SELECT @TenMH = TenMH, @Ton = SoLuongTon, @ToiDa = SoLuongToiDa
            FROM dbo.MATHANG WITH (UPDLOCK, ROWLOCK)
            WHERE MaMH = @MaMH AND TrangThai = N'Đang kinh doanh';

            IF @TenMH IS NOT NULL
            BEGIN
                SELECT @ChoGiao = ISNULL(SUM(SoLuongDat - SoLuongDaNhan), 0)
                FROM dbo.DONDATHANG
                WHERE MaMH = @MaMH AND TrangThai IN (N'Chờ giao', N'Giao một phần');

                SET @Duoi = CASE WHEN @Ton * 100 < 70 * @ToiDa THEN 1 ELSE 0 END;
                SET @CanDat = NULL; SET @DatToiThieu = NULL;
                IF @Duoi = 1 BEGIN SET @CanDat = @ToiDa - @Ton - @ChoGiao; SET @DatToiThieu = CASE WHEN @CanDat * 10 >= @ToiDa THEN 1 ELSE 0 END; END

                INSERT INTO @KetQua VALUES (@MaMH, @TenMH, @Ton, @ToiDa, @ChoGiao, @Duoi, @CanDat, @DatToiThieu);
            END

            FETCH NEXT FROM cur_MatHang INTO @MaMH;
        END
        CLOSE cur_MatHang; DEALLOCATE cur_MatHang;

        COMMIT TRANSACTION;
        SELECT @SoDong = COUNT(*) FROM @KetQua;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        SELECT @SoDong = 0,
               @MaLoi = ERROR_NUMBER(),
               @ThongBao = LEFT(N'Lỗi SQL Server: ' + ERROR_MESSAGE(), 200);
        RETURN;
    END CATCH

    SELECT MaMH, TenMH, SoLuongTon, SoLuongToiDa, ChoGiao, DuoiNguong, CanDat, DatToiThieu
    FROM @KetQua ORDER BY MaMH;
END
GO

CREATE OR ALTER PROCEDURE dbo.DieuChinhTonKho
    @MaNV INT,
    @MaMH INT,
    @SoLuongDieuChinh INT,
    @LyDo NVARCHAR(200),
    @MaPDC INT OUTPUT,
    @TonMoi INT OUTPUT,
    @MaLoi INT OUTPUT,
    @ThongBao NVARCHAR(200) OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET TRANSACTION ISOLATION LEVEL READ COMMITTED;

    DECLARE @Now DATETIME2(0) = CAST(SYSDATETIME() AS DATETIME2(0));
    SELECT @MaPDC = NULL, @TonMoi = NULL, @MaLoi = 0, @ThongBao = N'';

    IF @MaNV IS NULL OR @MaMH IS NULL OR @SoLuongDieuChinh IS NULL OR @SoLuongDieuChinh = 0
       OR @LyDo IS NULL OR LEN(LTRIM(RTRIM(@LyDo))) = 0
    BEGIN SELECT @MaLoi = 321, @ThongBao = N'Đầu vào không hợp lệ.'; RETURN; END

    DECLARE @TrangThaiNV NVARCHAR(20), @TenLoai NVARCHAR(30);
    DECLARE @Ton INT, @ToiDa INT, @ChoGiao INT, @TonSau INT;

    BEGIN TRY
        BEGIN TRANSACTION;

        SELECT @TrangThaiNV = nv.TrangThai, @TenLoai = l.TenLoai
        FROM dbo.NHANVIEN nv JOIN dbo.LOAINHANVIEN l ON l.MaLoaiNV = nv.MaLoaiNV
        WHERE nv.MaNV = @MaNV;
        IF @TrangThaiNV IS NULL BEGIN SELECT @MaLoi = 10, @ThongBao = N'Không tìm thấy nhân viên.'; ROLLBACK TRANSACTION; RETURN; END
        IF @TrangThaiNV <> N'Đang làm' BEGIN SELECT @MaLoi = 11, @ThongBao = N'Nhân viên không ở trạng thái Đang làm.'; ROLLBACK TRANSACTION; RETURN; END
        IF @TenLoai <> N'Quản lý kho hàng' BEGIN SELECT @MaLoi = 12, @ThongBao = N'Chỉ nhân viên Quản lý kho hàng được điều chỉnh tồn kho.'; ROLLBACK TRANSACTION; RETURN; END

        SELECT @Ton = SoLuongTon, @ToiDa = SoLuongToiDa
        FROM dbo.MATHANG WITH (UPDLOCK, ROWLOCK) WHERE MaMH = @MaMH;
        IF @@ROWCOUNT = 0 BEGIN SELECT @MaLoi = 322, @ThongBao = N'Mặt hàng không tồn tại.'; ROLLBACK TRANSACTION; RETURN; END

        SET @TonSau = @Ton + @SoLuongDieuChinh;
        IF @TonSau < 0 BEGIN SELECT @MaLoi = 323, @ThongBao = N'Số tồn sau điều chỉnh bị âm.'; ROLLBACK TRANSACTION; RETURN; END

        IF @SoLuongDieuChinh > 0
        BEGIN
            SELECT @ChoGiao = ISNULL(SUM(SoLuongDat - SoLuongDaNhan), 0)
            FROM dbo.DONDATHANG
            WHERE MaMH = @MaMH AND TrangThai IN (N'Chờ giao', N'Giao một phần');

            IF @TonSau + @ChoGiao > @ToiDa BEGIN SELECT @MaLoi = 324, @ThongBao = N'Điều chỉnh làm vượt sức chứa tối đa.'; ROLLBACK TRANSACTION; RETURN; END
        END

        INSERT INTO dbo.PHIEUDIEUCHINHTON (MaMH, SoLuongDieuChinh, LyDo, ThoiDiem)
        VALUES (@MaMH, @SoLuongDieuChinh, @LyDo, @Now);
        SET @MaPDC = SCOPE_IDENTITY();

        UPDATE dbo.MATHANG
        SET SoLuongTon = SoLuongTon + @SoLuongDieuChinh
        WHERE MaMH = @MaMH AND SoLuongTon + @SoLuongDieuChinh >= 0;
        IF @@ROWCOUNT <> 1 BEGIN SELECT @MaLoi = 323, @ThongBao = N'Không cập nhật được số tồn.', @MaPDC = NULL; ROLLBACK TRANSACTION; RETURN; END

        SET @TonMoi = @TonSau;
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        SELECT @MaPDC = NULL, @TonMoi = NULL,
               @MaLoi = ERROR_NUMBER(),
               @ThongBao = LEFT(N'Lỗi SQL Server: ' + ERROR_MESSAGE(), 200);
    END CATCH
END
GO

-- HuynhTrungNgan
-------------
--- UTILS ---
-------------

------------------
--- HuyDonHang ---
------------------
CREATE OR ALTER PROCEDURE dbo.HuyDonHang
   @MaDH INT,
   @TrangThaiHienTai NVARCHAR (20) OUTPUT,
   @MaLoi INT OUTPUT,
   @ThongBao NVARCHAR (200) OUTPUT
AS
BEGIN
   SET NOCOUNT ON;
   SET XACT_ABORT ON;
   SET TRANSACTION ISOLATION LEVEL READ COMMITTED;

   SET @TrangThaiHienTai = NULL;

   DECLARE @HinhThuc AS NVARCHAR (10);
   DECLARE @TrangThai AS NVARCHAR (20);

   BEGIN TRY
      BEGIN TRANSACTION;

      SELECT @HinhThuc = HinhThuc,
             @TrangThai = TrangThai
      FROM   dbo.DONHANG WITH (UPDLOCK)
      WHERE  MaDH = @MaDH;

      IF @HinhThuc IS NULL OR @HinhThuc <> N'Online' OR @TrangThai <> N'Chờ xử lý'
         BEGIN
            SET @TrangThaiHienTai = @TrangThai;
            SET @MaLoi = 200;
            SET @ThongBao = N'Đơn không hợp lệ.';

            ROLLBACK;
            RETURN;
         END

      UPDATE dbo.DONHANG
      SET    TrangThai = N'Đã hủy'
      WHERE  MaDH = @MaDH
             AND HinhThuc = N'Online'
             AND TrangThai = N'Chờ xử lý';

      IF @@ROWCOUNT <> 1
         BEGIN
            set @MaLoi = 201;
            set @ThongBao = 'Phat sinh loi khi cap nhat trang thai don hang';

            ROLLBACK;
            RETURN;
         END

      COMMIT TRANSACTION;

      SET @TrangThaiHienTai = N'Đã hủy';
      SET @MaLoi = 0;
      SET @ThongBao = N'Thành công.';
   END TRY

   BEGIN CATCH
      IF XACT_STATE() <> 0
         ROLLBACK;

      SET @MaLoi = ERROR_NUMBER();
      SET @ThongBao = LEFT(N'Lỗi SQL Server: ' + ERROR_MESSAGE(), 200);
   END CATCH
END
GO

-------------------
--- MoFlashSale ---
-------------------
CREATE OR ALTER PROCEDURE dbo.MoFlashSale
   @MaNV INT,
   @MaMH INT,
   @TenKM NVARCHAR (100),
   @TyLeGiam INT,
   @ThoiDiemBatDau DATETIME2 (0),
   @ThoiDiemKetThuc DATETIME2 (0),
   @SoLuong INT,
   @MaKM INT OUTPUT,
   @MaLoi INT OUTPUT,
   @ThongBao NVARCHAR (200) OUTPUT
AS
BEGIN
   SET NOCOUNT ON;
   SET XACT_ABORT ON;
   SET TRANSACTION ISOLATION LEVEL READ COMMITTED;

   SET @MaKM = NULL;

   BEGIN TRY
      BEGIN TRANSACTION;

      DECLARE @Now DATETIME2 (0);
      SET @Now = SYSDATETIME();

      DECLARE @TrangThaiNV NVARCHAR (20), @LoaiNV NVARCHAR (30);
      SELECT  @TrangThaiNV = nv.TrangThai,
              @LoaiNV = loai.TenLoai
      FROM    dbo.NHANVIEN AS nv
      JOIN    dbo.LOAINHANVIEN AS loai ON loai.MaLoaiNV = nv.MaLoaiNV
      WHERE   nv.MaNV = @MaNV;

      IF @TrangThaiNV IS NULL OR @TrangThaiNV <> N'Đang làm' OR @LoaiNV <> N'Kinh doanh'
         BEGIN
            SET @MaLoi = 200;
            SET @ThongBao = 'Thong tin nhan vien khong hop le';

            ROLLBACK;
            RETURN;
         END

      IF NULLIF(TRIM(@TenKM), N'') IS NULL
         OR @TyLeGiam IS NULL OR @TyLeGiam NOT BETWEEN 1 AND 99
         OR @ThoiDiemBatDau IS NULL OR @ThoiDiemKetThuc IS NULL
         OR @ThoiDiemKetThuc <= @ThoiDiemBatDau
         OR @ThoiDiemKetThuc <= @Now
         OR @SoLuong IS NULL OR @SoLuong <= 0

         BEGIN
            SET @MaLoi = 200;
            SET @ThongBao = 'Thong tin chuong trinh giam gia khong hop le';

            ROLLBACK;
            RETURN;
         END

      DECLARE @TrangThaiMH NVARCHAR (20), @SoLuongTon INT;
      SELECT @TrangThaiMH = TrangThai,
             @SoLuongTon = SoLuongTon
      FROM   dbo.MATHANG WITH (UPDLOCK)
      WHERE  MaMH = @MaMH;

      IF @TrangThaiMH IS NULL OR @TrangThaiMH <> N'Đang kinh doanh'
         BEGIN
            SET @MaLoi = 200;
            SET @ThongBao = 'Thong tin mat hang khong hop le';

            ROLLBACK;
            RETURN;
         END

      DECLARE @TongConLai BIGINT;
      SELECT @TongConLai = COALESCE(SUM(CAST(SoLuongConLai AS BIGINT)), 0)
      FROM   dbo.KHUYENMAI
      WHERE  MaMH = @MaMH AND ThoiDiemKetThuc > @Now;

      IF @TongConLai + @SoLuong > @SoLuongTon
         BEGIN
            SET @MaLoi = 200;
            SET @ThongBao = N'Tổng số lượng khuyến mãi vượt tồn kho hiện tại.';

            ROLLBACK;
            RETURN;
         END

      DECLARE @MaKMMoi INT;

      INSERT INTO dbo.KHUYENMAI (TenKM, LoaiKM, MaMH, MaHang, TyLeGiam, ThoiDiemBatDau, ThoiDiemKetThuc, SoLuongConLai)
      VALUES (@TenKM, N'Flash Sale', @MaMH, NULL, @TyLeGiam, @ThoiDiemBatDau, @ThoiDiemKetThuc, @SoLuong);

      IF @@ROWCOUNT = 1
         SET @MaKMMoi = CONVERT(INT, SCOPE_IDENTITY());

      IF @MaKMMoi IS NULL
         BEGIN
            SET @MaLoi = 201;
            SET @ThongBao = N'Không thể tạo chương trình Flash Sale.';

            ROLLBACK;
            RETURN;
         END

      COMMIT TRANSACTION;

      SET @MaKM = @MaKMMoi;
      SET @MaLoi = 0;
      SET @ThongBao = N'Mở Flash Sale thành công.';
   END TRY

   BEGIN CATCH
      IF XACT_STATE() <> 0
         ROLLBACK;

      SET @MaLoi = ERROR_NUMBER();
      SET @ThongBao = LEFT(N'Lỗi SQL Server: ' + ERROR_MESSAGE(), 200);
   END CATCH
END
GO

-------------------------
--- XuLyDonHangOnline ---
-------------------------
CREATE OR ALTER PROCEDURE dbo.XuLyDonHangOnline
   @MaDH INT,
   @MaNV INT,
   @TrangThaiMoi NVARCHAR (20) OUTPUT,
   @TienThucTra DECIMAL (12,0) OUTPUT,
   @DiemCong INT OUTPUT,
   @MaLoi INT OUTPUT,
   @ThongBao NVARCHAR (200) OUTPUT
AS
BEGIN
   SET NOCOUNT ON;
   SET XACT_ABORT ON;
   SET TRANSACTION ISOLATION LEVEL READ COMMITTED;

   SET @TrangThaiMoi = NULL;
   SET @TienThucTra = 0;
   SET @DiemCong = 0;

   BEGIN TRY
      BEGIN TRANSACTION;

      IF NOT EXISTS (
         SELECT 1
         FROM dbo.NHANVIEN AS nv
         JOIN dbo.LOAINHANVIEN AS loai ON loai.MaLoaiNV = nv.MaLoaiNV
         WHERE nv.MaNV = @MaNV
           AND nv.TrangThai = N'Đang làm'
           AND loai.TenLoai = N'Xử lý đơn hàng'
      )
      BEGIN
         SET @ThongBao = N'Nhân viên không có quyền xử lý đơn hàng.';
         SET @MaLoi = 200;

         ROLLBACK;
         RETURN;
      END

      DECLARE @MaKH INT, @MaHang TINYINT, @DiemHienCo INT;
      SELECT @MaKH = MaKH
      FROM dbo.DONHANG
      WHERE MaDH = @MaDH;

      IF @MaKH IS NOT NULL
      BEGIN
         SELECT @MaHang = MaHang, @DiemHienCo = DiemHienCo
         FROM dbo.KHACHHANG WITH (UPDLOCK)
         WHERE MaKH = @MaKH;
      END

      IF NOT EXISTS (
         SELECT 1
         FROM dbo.DONHANG WITH (UPDLOCK)
         WHERE MaDH = @MaDH
           AND (MaKH = @MaKH OR (MaKH IS NULL AND @MaKH IS NULL))
           AND HinhThuc = N'Online'
           AND TrangThai = N'Chờ xử lý'
      )
      BEGIN
         SET @ThongBao = N'Đơn hàng không tồn tại hoặc không còn đủ điều kiện xử lý.';
         SET @MaLoi = 200;
         ROLLBACK;
         RETURN;
      END

      DECLARE @MaPhieu INT = NULL, @DiemSuDung INT = 0;
      IF @MaKH IS NOT NULL
      BEGIN
         SELECT @MaPhieu = MaPhieu, @DiemSuDung = DiemSuDung
         FROM dbo.DONHANG
         WHERE MaDH = @MaDH;
      END

      DECLARE @Now DATETIME2 (0) = SYSDATETIME();

      DECLARE @MaMH INT, @SoLuongDat INT, @SoLuongBan INT;
      DECLARE @SoMatHangBan INT = 0;

      DECLARE cur_TinhSoLuongBanTheoTonKho CURSOR LOCAL FAST_FORWARD FOR
         SELECT MaMH, SoLuongDat
         FROM dbo.CHITIETDONHANG
         WHERE MaDH = @MaDH
         ORDER BY MaMH;

      OPEN cur_TinhSoLuongBanTheoTonKho;
      FETCH NEXT FROM cur_TinhSoLuongBanTheoTonKho INTO @MaMH, @SoLuongDat;

      WHILE @@FETCH_STATUS = 0
      BEGIN
         SELECT @SoLuongBan = CASE WHEN TrangThai = N'Đang kinh doanh'
                                   THEN LEAST(SoLuongTon, @SoLuongDat)
                                   ELSE 0 END
         FROM dbo.MATHANG WITH (UPDLOCK)
         WHERE MaMH = @MaMH;

         IF @SoLuongBan > 0
         BEGIN
            UPDATE dbo.CHITIETDONHANG
            SET SoLuongBan = @SoLuongBan
            WHERE MaDH = @MaDH AND MaMH = @MaMH;

            IF @@ROWCOUNT <> 1
            BEGIN
               SET @MaLoi = 201;
               SET @ThongBao = N'Không cập nhật được số lượng bán.';
               ROLLBACK;
               RETURN;
            END

            SET @SoMatHangBan += 1;
         END

         FETCH NEXT FROM cur_TinhSoLuongBanTheoTonKho INTO @MaMH, @SoLuongDat;
      END

      CLOSE cur_TinhSoLuongBanTheoTonKho;
      DEALLOCATE cur_TinhSoLuongBanTheoTonKho;

      IF @SoMatHangBan = 0
      BEGIN
         UPDATE dbo.DONHANG
         SET TrangThai = N'Đã hủy', MaNVXuLy = @MaNV, ThoiDiemXuLy = @Now
         WHERE MaDH = @MaDH AND TrangThai = N'Chờ xử lý';

         IF @@ROWCOUNT <> 1
         BEGIN
            SET @MaLoi = 201;
            SET @ThongBao = N'Không cập nhật được đầy đủ dữ liệu đơn hàng.';
            ROLLBACK;
            RETURN;
         END

         COMMIT TRANSACTION;

         SET @TrangThaiMoi = N'Đã hủy';
         SET @MaLoi = 0;
         SET @ThongBao = N'Đã hủy đơn vì không còn mặt hàng nào có thể bán.';
         RETURN;
      END

      DECLARE @GiaNiemYet DECIMAL (12,0);
      DECLARE @MaKMApDung INT, @SoLuongKM INT, @TyLeGiamKM INT;

      DECLARE cur_ApDungKhuyenMai CURSOR LOCAL FAST_FORWARD FOR
         SELECT MaMH, SoLuongBan, GiaNiemYet
         FROM dbo.CHITIETDONHANG
         WHERE MaDH = @MaDH
         ORDER BY MaMH;

      OPEN cur_ApDungKhuyenMai;
      FETCH NEXT FROM cur_ApDungKhuyenMai INTO @MaMH, @SoLuongBan, @GiaNiemYet;

      WHILE @@FETCH_STATUS = 0
      BEGIN
         SET @MaKMApDung = NULL;
         SET @SoLuongKM = 0;
         SET @TyLeGiamKM = 0;

         IF @SoLuongBan > 0
         BEGIN
            SELECT TOP (1) @MaKMApDung = MaKM,
                           @SoLuongKM = LEAST(3, @SoLuongBan, SoLuongConLai),
                           @TyLeGiamKM = TyLeGiam
            FROM dbo.KHUYENMAI WITH (UPDLOCK)
            WHERE MaMH = @MaMH
              AND SoLuongConLai > 0
              AND ThoiDiemBatDau <= @Now AND @Now < ThoiDiemKetThuc
              AND (LoaiKM = N'Flash Sale' OR (LoaiKM = N'Member Sale' AND MaHang = @MaHang))
            ORDER BY CASE WHEN LoaiKM = N'Flash Sale' THEN 0 ELSE 1 END,
                     LEAST(3, @SoLuongBan, SoLuongConLai) * TyLeGiam DESC,
                     ThoiDiemKetThuc, MaKM;
         END

         UPDATE dbo.CHITIETDONHANG
         SET MaKM = @MaKMApDung,
             SoLuongKM = @SoLuongKM,
             ThanhTien = @GiaNiemYet * @SoLuongBan - @GiaNiemYet * @SoLuongKM * @TyLeGiamKM / 100
         WHERE MaDH = @MaDH AND MaMH = @MaMH;

         IF @@ROWCOUNT <> 1
         BEGIN
            SET @MaLoi = 201;
            SET @ThongBao = N'Không cập nhật được khuyến mãi và thành tiền của mặt hàng.';
            ROLLBACK;
            RETURN;
         END

         FETCH NEXT FROM cur_ApDungKhuyenMai INTO @MaMH, @SoLuongBan, @GiaNiemYet;
      END

      CLOSE cur_ApDungKhuyenMai;
      DEALLOCATE cur_ApDungKhuyenMai;

      DECLARE @TongTienSauKM DECIMAL (18,0), @TienGiamPhieu DECIMAL (18,0) = 0;
      DECLARE @TienGiamDiem DECIMAL (18,0) = 0, @PhaiTra DECIMAL (12,0), @DiemMoi INT = 0;

      DECLARE @SoKhuyenMai INT;
      SELECT @TongTienSauKM = SUM(ThanhTien), @SoKhuyenMai = COUNT(MaKM)
      FROM dbo.CHITIETDONHANG
      WHERE MaDH = @MaDH;

      IF @MaPhieu IS NOT NULL
      BEGIN
         DECLARE @TyLeGiamPhieu TINYINT;

         UPDATE dbo.PHIEUGIAMGIA
         SET @TyLeGiamPhieu = TyLeGiam,
             TrangThai = N'Đã sử dụng'
         WHERE MaPhieu = @MaPhieu AND MaKH = @MaKH
           AND TrangThai = N'Chưa sử dụng'
           AND CAST(@Now AS DATE) BETWEEN NgayCap AND EOMONTH(NgayCap);

         IF @@ROWCOUNT <> 1
         BEGIN
            SET @ThongBao = N'Phiếu giảm giá không hợp lệ. Vui lòng hủy đơn và đặt lại.';
            SET @MaLoi = 200;
            ROLLBACK;
            RETURN;
         END

         SET @TienGiamPhieu = FLOOR(@TongTienSauKM * @TyLeGiamPhieu / 100);
      END

      IF @DiemSuDung <> 0
      BEGIN
         SET @TienGiamDiem = CAST(@DiemSuDung / 100 AS BIGINT) * 20000;

         IF @DiemHienCo IS NULL OR @DiemSuDung > @DiemHienCo
            OR @TienGiamDiem > @TongTienSauKM - @TienGiamPhieu
         BEGIN
            SET @ThongBao = N'Điểm sử dụng không hợp lệ. Vui lòng hủy đơn và đặt lại.';
            SET @MaLoi = 200;
            ROLLBACK;
            RETURN;
         END
      END

      SET @PhaiTra = @TongTienSauKM - @TienGiamPhieu - @TienGiamDiem;
      IF @MaKH IS NOT NULL
         SET @DiemMoi = FLOOR(@PhaiTra / 10000);

      UPDATE mh
      SET SoLuongTon = mh.SoLuongTon - ct.SoLuongBan
      FROM dbo.MATHANG AS mh
      JOIN dbo.CHITIETDONHANG AS ct ON ct.MaMH = mh.MaMH
      WHERE ct.MaDH = @MaDH AND ct.SoLuongBan > 0 AND mh.SoLuongTon >= ct.SoLuongBan;

      IF @@ROWCOUNT <> @SoMatHangBan
      BEGIN
         SET @MaLoi = 201;
         SET @ThongBao = N'Không cập nhật được đầy đủ dữ liệu đơn hàng.';
         ROLLBACK;
         RETURN;
      END

      UPDATE km
      SET SoLuongConLai = km.SoLuongConLai - ct.SoLuongKM
      FROM dbo.KHUYENMAI AS km
      JOIN dbo.CHITIETDONHANG AS ct ON ct.MaKM = km.MaKM
      WHERE ct.MaDH = @MaDH AND km.SoLuongConLai >= ct.SoLuongKM;

      IF @@ROWCOUNT <> @SoKhuyenMai
      BEGIN
         SET @MaLoi = 201;
         SET @ThongBao = N'Không cập nhật được đầy đủ dữ liệu đơn hàng.';
         ROLLBACK;
         RETURN;
      END

      IF @MaKH IS NOT NULL
      BEGIN
         UPDATE dbo.KHACHHANG
         SET DiemHienCo = DiemHienCo - @DiemSuDung + @DiemMoi
         WHERE MaKH = @MaKH AND DiemHienCo >= @DiemSuDung;

         IF @@ROWCOUNT <> 1
         BEGIN
            SET @MaLoi = 201;
            SET @ThongBao = N'Không cập nhật được đầy đủ dữ liệu đơn hàng.';
            ROLLBACK;
            RETURN;
         END
      END

      UPDATE dbo.DONHANG
      SET TrangThai = N'Hoàn tất', MaNVXuLy = @MaNV, ThoiDiemXuLy = @Now,
          TongTienSauKM = @TongTienSauKM, TienGiamPhieu = @TienGiamPhieu,
          TienGiamDiem = @TienGiamDiem, TienThucTra = @PhaiTra, DiemCong = @DiemMoi
      WHERE MaDH = @MaDH AND TrangThai = N'Chờ xử lý';

      IF @@ROWCOUNT <> 1
      BEGIN
         SET @MaLoi = 201;
         SET @ThongBao = N'Không cập nhật được đầy đủ dữ liệu đơn hàng.';
         ROLLBACK;
         RETURN;
      END

      COMMIT TRANSACTION;

      SET @TrangThaiMoi = N'Hoàn tất';
      SET @TienThucTra = @PhaiTra;
      SET @DiemCong = @DiemMoi;
      SET @MaLoi = 0;
      SET @ThongBao = N'Xử lý đơn hàng thành công.';
   END TRY
   BEGIN CATCH
      IF XACT_STATE() <> 0
         ROLLBACK;

      SET @MaLoi = ERROR_NUMBER();
      SET @ThongBao = LEFT(N'Lỗi SQL Server: ' + ERROR_MESSAGE(), 200);
   END CATCH
END
GO

----------------------
--- BanHangTaiQuay ---
----------------------
CREATE OR ALTER PROCEDURE dbo.BanHangTaiQuay
   @GioHang dbo.TVP_GioHang READONLY,
   @MaNV INT,
   @MaKH INT = NULL,
   @MaPhieu INT = NULL,
   @DiemSuDung INT = 0,
   @MaDH INT OUTPUT,
   @TrangThai NVARCHAR (20) OUTPUT,
   @TienThucTra DECIMAL (12,0) OUTPUT,
   @DiemCong INT OUTPUT,
   @MaLoi INT OUTPUT,
   @ThongBao NVARCHAR (200) OUTPUT
AS
BEGIN
   SET NOCOUNT ON;
   SET XACT_ABORT ON;
   SET TRANSACTION ISOLATION LEVEL READ COMMITTED;

   SET @MaDH = NULL;
   SET @TrangThai = NULL;
   SET @TienThucTra = 0;
   SET @DiemCong = 0;
   SET @DiemSuDung = COALESCE(@DiemSuDung, 0);
   SET @MaLoi = 200;

   BEGIN TRY
      BEGIN TRANSACTION;

      IF NOT EXISTS (
         SELECT 1
         FROM dbo.NHANVIEN AS nv
         JOIN dbo.LOAINHANVIEN AS loai ON loai.MaLoaiNV = nv.MaLoaiNV
         WHERE nv.MaNV = @MaNV
           AND nv.TrangThai = N'Đang làm'
           AND loai.TenLoai = N'Xử lý đơn hàng'
      )
      BEGIN
         SET @ThongBao = N'Nhân viên không có quyền bán hàng tại quầy.';
         ROLLBACK;
         RETURN;
      END

      IF NOT EXISTS (SELECT 1 FROM @GioHang)
         OR EXISTS (SELECT 1 FROM @GioHang WHERE MaMH IS NULL OR SoLuong IS NULL OR SoLuong <= 0)
      BEGIN
         SET @ThongBao = N'Giỏ hàng trống hoặc có mặt hàng số lượng không hợp lệ.';
         ROLLBACK;
         RETURN;
      END

      IF @MaKH IS NULL AND (@MaPhieu IS NOT NULL OR @DiemSuDung <> 0)
      BEGIN
         SET @ThongBao = N'Khách vãng lai không được dùng phiếu hoặc điểm.';
         ROLLBACK;
         RETURN;
      END

      DECLARE @MaHang TINYINT, @DiemHienCo INT = 0;
      IF @MaKH IS NOT NULL
      BEGIN
         IF NOT EXISTS (
            SELECT 1
            FROM dbo.KHACHHANG WITH (UPDLOCK)
            WHERE MaKH = @MaKH
         )
         BEGIN
            SET @ThongBao = N'Không tìm thấy khách hàng.';
            ROLLBACK;
            RETURN;
         END

         SELECT @MaHang = MaHang, @DiemHienCo = DiemHienCo
         FROM dbo.KHACHHANG
         WHERE MaKH = @MaKH;
      END

      DECLARE @Now DATETIME2 (0) = SYSDATETIME();
      DECLARE @GioHangDaGop TABLE (
         MaMH INT PRIMARY KEY,
         SoLuongMua INT NOT NULL,
         GiaNiemYet DECIMAL (12,0) NOT NULL,
         MaKM INT,
         SoLuongKM INT,
         ThanhTien DECIMAL (12,0)
      );

      DECLARE @MaMH INT, @TongSoLuongMua BIGINT, @SoLuongTon INT;
      DECLARE @GiaNiemYet DECIMAL (12,0);

      DECLARE cur_KiemTraTonKho CURSOR LOCAL FAST_FORWARD FOR
         SELECT MaMH, SUM(CAST(SoLuong AS BIGINT))
         FROM @GioHang
         GROUP BY MaMH
         ORDER BY MaMH;

      OPEN cur_KiemTraTonKho;
      FETCH NEXT FROM cur_KiemTraTonKho INTO @MaMH, @TongSoLuongMua;

      WHILE @@FETCH_STATUS = 0
      BEGIN
         SET @SoLuongTon = NULL;
         SELECT @SoLuongTon = SoLuongTon, @GiaNiemYet = GiaNiemYet
         FROM dbo.MATHANG WITH (UPDLOCK)
         WHERE MaMH = @MaMH AND TrangThai = N'Đang kinh doanh';

         IF @SoLuongTon IS NULL OR @TongSoLuongMua > @SoLuongTon
         BEGIN
            SET @ThongBao = CASE WHEN @SoLuongTon IS NULL THEN N'Mặt hàng không tồn tại hoặc đã ngừng kinh doanh.'
                                 ELSE N'Số lượng mua vượt tồn kho.' END;
            ROLLBACK;
            RETURN;
         END

         INSERT INTO @GioHangDaGop (MaMH, SoLuongMua, GiaNiemYet)
         VALUES (@MaMH, @TongSoLuongMua, @GiaNiemYet);

         FETCH NEXT FROM cur_KiemTraTonKho INTO @MaMH, @TongSoLuongMua;
      END

      CLOSE cur_KiemTraTonKho;
      DEALLOCATE cur_KiemTraTonKho;

      DECLARE @SoLuongMua INT, @MaKMApDung INT, @SoLuongKM INT, @TyLeGiamKM INT;

      DECLARE cur_ApDungKhuyenMai CURSOR LOCAL FAST_FORWARD FOR
         SELECT MaMH, SoLuongMua, GiaNiemYet
         FROM @GioHangDaGop
         ORDER BY MaMH;

      OPEN cur_ApDungKhuyenMai;
      FETCH NEXT FROM cur_ApDungKhuyenMai INTO @MaMH, @SoLuongMua, @GiaNiemYet;

      WHILE @@FETCH_STATUS = 0
      BEGIN
         SET @MaKMApDung = NULL;
         SET @SoLuongKM = 0;
         SET @TyLeGiamKM = 0;

         SELECT TOP (1) @MaKMApDung = MaKM,
                        @SoLuongKM = LEAST(3, @SoLuongMua, SoLuongConLai),
                        @TyLeGiamKM = TyLeGiam
         FROM dbo.KHUYENMAI WITH (UPDLOCK)
         WHERE MaMH = @MaMH
           AND SoLuongConLai > 0
           AND ThoiDiemBatDau <= @Now AND @Now < ThoiDiemKetThuc
           AND (LoaiKM = N'Flash Sale' OR (LoaiKM = N'Member Sale' AND MaHang = @MaHang))
         ORDER BY CASE WHEN LoaiKM = N'Flash Sale' THEN 0 ELSE 1 END,
                  LEAST(3, @SoLuongMua, SoLuongConLai) * TyLeGiam DESC,
                  ThoiDiemKetThuc, MaKM;

         UPDATE @GioHangDaGop
         SET MaKM = @MaKMApDung,
             SoLuongKM = @SoLuongKM,
             ThanhTien = @GiaNiemYet * @SoLuongMua - @GiaNiemYet * @SoLuongKM * @TyLeGiamKM / 100
         WHERE MaMH = @MaMH;

         FETCH NEXT FROM cur_ApDungKhuyenMai INTO @MaMH, @SoLuongMua, @GiaNiemYet;
      END

      CLOSE cur_ApDungKhuyenMai;
      DEALLOCATE cur_ApDungKhuyenMai;

      DECLARE @TongTienSauKM DECIMAL (18,0), @TienGiamPhieu DECIMAL (18,0) = 0;
      DECLARE @SoMatHang INT, @SoMatHangCoKM INT;
      SELECT @TongTienSauKM = SUM(ThanhTien),
             @SoMatHang = COUNT(*), @SoMatHangCoKM = COUNT(MaKM)
      FROM @GioHangDaGop;

      IF @MaPhieu IS NOT NULL
      BEGIN
         DECLARE @TyLeGiamPhieu TINYINT;
         SELECT @TyLeGiamPhieu = TyLeGiam
         FROM dbo.PHIEUGIAMGIA WITH (UPDLOCK)
         WHERE MaPhieu = @MaPhieu AND MaKH = @MaKH
           AND TrangThai = N'Chưa sử dụng'
           AND CAST(@Now AS DATE) BETWEEN NgayCap AND EOMONTH(NgayCap);

         IF @TyLeGiamPhieu IS NULL
         BEGIN
            SET @ThongBao = N'Phiếu giảm giá không hợp lệ, đã dùng hoặc hết hạn.';
            ROLLBACK;
            RETURN;
         END

         SET @TienGiamPhieu = FLOOR(@TongTienSauKM * @TyLeGiamPhieu / 100);
      END

      DECLARE @TienGiamDiem DECIMAL (18,0) = CAST(@DiemSuDung / 100 AS BIGINT) * 20000;
      IF @DiemSuDung < 0 OR @DiemSuDung % 100 <> 0 OR @DiemSuDung > @DiemHienCo
         OR @TienGiamDiem > @TongTienSauKM - @TienGiamPhieu
      BEGIN
         SET @ThongBao = N'Số điểm sử dụng không hợp lệ hoặc vượt số tiền cần thanh toán.';
         ROLLBACK;
         RETURN;
      END

      DECLARE @PhaiTra DECIMAL (12,0) = @TongTienSauKM - @TienGiamPhieu - @TienGiamDiem;
      DECLARE @DiemMoi INT = 0, @MaDHMoi INT;
      IF @MaKH IS NOT NULL
         SET @DiemMoi = FLOOR(@PhaiTra / 10000);

      SET @MaLoi = 201;

      INSERT INTO dbo.DONHANG (
         HinhThuc, TrangThai, ThoiDiemDat, ThoiDiemXuLy, MaKH, MaNVXuLy, MaPhieu,
         DiemSuDung, TongTienSauKM, TienGiamPhieu, TienGiamDiem, TienThucTra, DiemCong
      )
      VALUES (
         N'Offline', N'Hoàn tất', @Now, @Now, @MaKH, @MaNV, @MaPhieu,
         @DiemSuDung, @TongTienSauKM, @TienGiamPhieu, @TienGiamDiem, @PhaiTra, @DiemMoi
      );

      IF @@ROWCOUNT = 1
         SET @MaDHMoi = CONVERT(INT, SCOPE_IDENTITY());

      IF @MaDHMoi IS NULL
      BEGIN
         SET @ThongBao = N'Không tạo được đơn hàng.';
         ROLLBACK;
         RETURN;
      END

      INSERT INTO dbo.CHITIETDONHANG (
         MaDH, MaMH, SoLuongDat, SoLuongBan, GiaNiemYet, MaKM, SoLuongKM, ThanhTien
      )
      SELECT @MaDHMoi, MaMH, SoLuongMua, SoLuongMua, GiaNiemYet, MaKM, SoLuongKM, ThanhTien
      FROM @GioHangDaGop;

      IF @@ROWCOUNT <> @SoMatHang
      BEGIN
         SET @ThongBao = N'Không ghi đủ chi tiết đơn hàng.';
         ROLLBACK;
         RETURN;
      END

      UPDATE mh
      SET SoLuongTon = mh.SoLuongTon - gh.SoLuongMua
      FROM dbo.MATHANG AS mh
      JOIN @GioHangDaGop AS gh ON gh.MaMH = mh.MaMH
      WHERE mh.SoLuongTon >= gh.SoLuongMua;

      IF @@ROWCOUNT <> @SoMatHang
      BEGIN
         SET @ThongBao = N'Không cập nhật được tồn kho.';
         ROLLBACK;
         RETURN;
      END

      UPDATE km
      SET SoLuongConLai = km.SoLuongConLai - gh.SoLuongKM
      FROM dbo.KHUYENMAI AS km
      JOIN @GioHangDaGop AS gh ON gh.MaKM = km.MaKM
      WHERE km.SoLuongConLai >= gh.SoLuongKM;

      IF @@ROWCOUNT <> @SoMatHangCoKM
      BEGIN
         SET @ThongBao = N'Không cập nhật được số lượng khuyến mãi.';
         ROLLBACK;
         RETURN;
      END

      IF @MaPhieu IS NOT NULL
      BEGIN
         UPDATE dbo.PHIEUGIAMGIA
         SET TrangThai = N'Đã sử dụng'
         WHERE MaPhieu = @MaPhieu AND MaKH = @MaKH AND TrangThai = N'Chưa sử dụng';

         IF @@ROWCOUNT <> 1
         BEGIN
            SET @ThongBao = N'Không cập nhật được phiếu giảm giá.';
            ROLLBACK;
            RETURN;
         END
      END

      IF @MaKH IS NOT NULL
      BEGIN
         UPDATE dbo.KHACHHANG
         SET DiemHienCo = DiemHienCo - @DiemSuDung + @DiemMoi
         WHERE MaKH = @MaKH AND DiemHienCo >= @DiemSuDung;

         IF @@ROWCOUNT <> 1
         BEGIN
            SET @ThongBao = N'Không cập nhật được điểm thành viên.';
            ROLLBACK;
            RETURN;
         END
      END

      COMMIT TRANSACTION;

      SET @MaDH = @MaDHMoi;
      SET @TrangThai = N'Hoàn tất';
      SET @TienThucTra = @PhaiTra;
      SET @DiemCong = @DiemMoi;
      SET @MaLoi = 0;
      SET @ThongBao = N'Bán hàng tại quầy thành công.';
   END TRY
   BEGIN CATCH
      IF XACT_STATE() <> 0
         ROLLBACK;

      SET @MaLoi = ERROR_NUMBER();
      SET @ThongBao = LEFT(N'Lỗi SQL Server: ' + ERROR_MESSAGE(), 200);
   END CATCH
END
GO
