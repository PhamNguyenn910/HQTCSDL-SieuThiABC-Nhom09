USE SieuThiABC;
GO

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
               @MaLoi = CASE ERROR_NUMBER() WHEN 1205 THEN 2 WHEN 1222 THEN 3 ELSE 1 END,
               @ThongBao = LEFT(ERROR_MESSAGE(), 200);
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
               @MaLoi = CASE ERROR_NUMBER() WHEN 1205 THEN 2 WHEN 1222 THEN 3 ELSE 1 END,
               @ThongBao = LEFT(ERROR_MESSAGE(), 200);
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
               @MaLoi = CASE ERROR_NUMBER() WHEN 1205 THEN 2 WHEN 1222 THEN 3 ELSE 1 END,
               @ThongBao = LEFT(ERROR_MESSAGE(), 200);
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
               @MaLoi = CASE ERROR_NUMBER() WHEN 1205 THEN 2 WHEN 1222 THEN 3 ELSE 1 END,
               @ThongBao = LEFT(ERROR_MESSAGE(), 200);
    END CATCH
END
GO
