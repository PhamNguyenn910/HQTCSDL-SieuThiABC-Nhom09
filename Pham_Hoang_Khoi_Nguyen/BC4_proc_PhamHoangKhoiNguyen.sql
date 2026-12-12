-- HQTCSDL - Sieu thi ABC - Nhom 09
-- Pham Hoang Khoi Nguyen - BC4, giai doan 3: Cai dat 4 stored procedure.
-- Chay sau khi da tao day du cac bang va kieu dbo.TVP_GioHang cua Ngan.
-- MaLoi = 0: thanh cong; ma khac 0: xem ThongBao.
-- Goi cac SP doc lap, khong boc trong giao tac ngoai.
-- Quy uoc van hanh: XetHangThanhVien xong moi TangPhieuSinhNhat.
-- Chi sua quy dinh hang sau khi da hoan tat ky hien tai, khong chay lai ky cu.

USE SieuThiABC;
GO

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
        SET @ThongBao = ERROR_MESSAGE();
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
        SET @ThongBao = ERROR_MESSAGE();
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
        SET @ThongBao = ERROR_MESSAGE();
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
        SET @ThongBao = ERROR_MESSAGE();
    END CATCH;
END;
GO
