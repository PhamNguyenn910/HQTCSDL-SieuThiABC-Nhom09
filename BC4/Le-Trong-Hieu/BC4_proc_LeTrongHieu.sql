-- Nhóm 09 - BC4 - Lê Trọng Hiếu - 4 Stored Procedure phân hệ kho
-- Theo quy ước nhóm: READ COMMITTED, không NOLOCK, không gọi lồng procedure,
-- đọc để ghi dùng UPDLOCK, khóa MATHANG theo MaMH tăng dần, cập nhật tương đối,
-- lỗi nghiệp vụ trả qua @MaLoi / @ThongBao (không THROW), lỗi hệ thống đổi thành mã 1, 2, 3.
-- Thứ tự file: NhanHangTuNhaSanXuat, DatHangNhaSanXuat, ThongKeTonKhoCuoiNgay, DieuChinhTonKho
-- (đúng thứ tự trong danh sách 16 SP của nhóm).

USE SieuThiABC;
GO

-------------------------------------------------------------------------------
-- NhanHangTuNhaSanXuat
-- Vào : @MaNV, @DanhSach (MaDDH, SoLuongNhan, GiaoBu)
-- Ra  : @MaLG của lần giao, @MaDDHLoi là đơn gây lỗi (nếu có)
-- Lỗi : 311 đến 316; 10, 11, 12; 1, 2, 3
-------------------------------------------------------------------------------
CREATE OR ALTER PROCEDURE dbo.NhanHangTuNhaSanXuat
    @MaNV      INT,
    @DanhSach  dbo.TVP_GiaoHang READONLY,
    @MaLG      INT OUTPUT,
    @MaDDHLoi  INT OUTPUT,
    @MaLoi     INT OUTPUT,
    @ThongBao  NVARCHAR(200) OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET TRANSACTION ISOLATION LEVEL READ COMMITTED;

    DECLARE @Now DATETIME2(0) = CAST(SYSDATETIME() AS DATETIME2(0));
    SELECT @MaLG = NULL, @MaDDHLoi = NULL, @MaLoi = 0, @ThongBao = N'';

    -- Bước 1: kiểm tra đầu vào
    IF @MaNV IS NULL
       OR NOT EXISTS (SELECT 1 FROM @DanhSach)
       OR EXISTS (SELECT 1 FROM @DanhSach WHERE MaDDH IS NULL OR SoLuongNhan IS NULL OR SoLuongNhan <= 0)
       OR EXISTS (SELECT MaDDH FROM @DanhSach GROUP BY MaDDH HAVING COUNT(*) > 1)
    BEGIN
        SELECT @MaLoi = 311, @ThongBao = N'Danh sách nhận hàng không hợp lệ.';
        RETURN;
    END

    DECLARE @Loi INT = 0, @Msg NVARCHAR(200) = N'';
    DECLARE @TrangThaiNV NVARCHAR(20), @MaLoaiNV TINYINT, @TenLoai NVARCHAR(30);
    DECLARE @MaMHKhoa INT, @Tam INT;
    DECLARE @MaMH INT, @MaDDH INT, @Nhan INT, @GiaoBu BIT;
    DECLARE @DatDon INT, @DaNhan INT, @TrangThaiDon NVARCHAR(20);
    DECLARE @MaNSX INT, @NSXMoc INT = NULL, @Ton INT, @ToiDa INT;
    DECLARE @ConThieu INT, @TrangThaiMoi NVARCHAR(20), @ChoGiao INT, @ChoGiaoMoi INT, @TonMoi INT;

    -- Danh sách kèm MaMH của từng đơn (đọc không gợi ý khóa, MaMH của đơn không bị SP nào sửa)
    DECLARE @Dong TABLE (MaMH INT NULL, MaDDH INT NOT NULL, SoLuongNhan INT NOT NULL, GiaoBu BIT NULL);

    BEGIN TRY
        BEGIN TRANSACTION;                                           -- bước 2

        -- Bước 3: tra nhân viên
        SELECT @TrangThaiNV = TrangThai, @MaLoaiNV = MaLoaiNV
        FROM dbo.NHANVIEN WHERE MaNV = @MaNV;
        IF @@ROWCOUNT = 0
        BEGIN
            SELECT @MaLoi = 10, @ThongBao = N'Không tìm thấy nhân viên.';
            ROLLBACK TRANSACTION; RETURN;
        END
        IF @TrangThaiNV <> N'Đang làm'
        BEGIN
            SELECT @MaLoi = 11, @ThongBao = N'Nhân viên không ở trạng thái Đang làm.';
            ROLLBACK TRANSACTION; RETURN;
        END
        -- Bước 3.1: tra loại nhân viên
        SELECT @TenLoai = TenLoai FROM dbo.LOAINHANVIEN WHERE MaLoaiNV = @MaLoaiNV;
        IF @TenLoai IS NULL OR @TenLoai <> N'Quản lý kho hàng'
        BEGIN
            SELECT @MaLoi = 12, @ThongBao = N'Chỉ nhân viên Quản lý kho hàng được nhận hàng.';
            ROLLBACK TRANSACTION; RETURN;
        END

        INSERT INTO @Dong (MaMH, MaDDH, SoLuongNhan, GiaoBu)
        SELECT d.MaMH, s.MaDDH, s.SoLuongNhan, s.GiaoBu
        FROM @DanhSach s
        LEFT JOIN dbo.DONDATHANG d ON d.MaDDH = s.MaDDH;

        -- Khóa trước toàn bộ MATHANG của danh sách, MaMH tăng dần (tránh Cycle Dead-lock)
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

        -- Bước 4: tạo lần giao
        INSERT INTO dbo.LANGIAOHANG (ThoiDiemNhan) VALUES (@Now);
        SET @MaLG = SCOPE_IDENTITY();

        -- Bước 5: duyệt từng dòng theo (MaMH, MaDDH) tăng dần
        DECLARE cur_Dong CURSOR LOCAL FORWARD_ONLY STATIC READ_ONLY FOR
            SELECT MaMH, MaDDH, SoLuongNhan, GiaoBu FROM @Dong ORDER BY MaMH, MaDDH;
        OPEN cur_Dong;
        FETCH NEXT FROM cur_Dong INTO @MaMH, @MaDDH, @Nhan, @GiaoBu;
        WHILE @@FETCH_STATUS = 0
        BEGIN
            -- 5.1: khóa và tra đơn, đọc lại trạng thái sau khi có khóa
            SET @TrangThaiDon = NULL;
            SELECT @DatDon = SoLuongDat, @DaNhan = SoLuongDaNhan, @TrangThaiDon = TrangThai
            FROM dbo.DONDATHANG WITH (UPDLOCK, ROWLOCK) WHERE MaDDH = @MaDDH;
            IF @TrangThaiDon IS NULL OR @TrangThaiDon NOT IN (N'Chờ giao', N'Giao một phần')
            BEGIN
                SELECT @Loi = 312, @Msg = N'Đơn không tồn tại hoặc đã kết thúc.';
                BREAK;
            END

            -- 5.2: mặt hàng (đã khóa ở trên), các đơn trong một lần giao phải cùng nhà sản xuất
            SELECT @MaNSX = MaNSX, @Ton = SoLuongTon, @ToiDa = SoLuongToiDa
            FROM dbo.MATHANG WHERE MaMH = @MaMH;
            IF @@ROWCOUNT = 0
            BEGIN
                SELECT @Loi = 312, @Msg = N'Không tìm thấy mặt hàng của đơn.';
                BREAK;
            END
            IF @NSXMoc IS NULL SET @NSXMoc = @MaNSX;
            IF @MaNSX <> @NSXMoc
            BEGIN
                SELECT @Loi = 313, @Msg = N'Các đơn trong một lần giao phải cùng nhà sản xuất.';
                BREAK;
            END

            -- 5.3: số còn thiếu
            SET @ConThieu = @DatDon - @DaNhan;
            IF @Nhan > @ConThieu
            BEGIN
                SELECT @Loi = 314, @Msg = N'Số nhận vượt số còn thiếu của đơn.';
                BREAK;
            END
            IF @Nhan < @ConThieu AND @GiaoBu IS NULL
            BEGIN
                SELECT @Loi = 315, @Msg = N'Nhận thiếu nhưng chưa xác định có giao bù hay không.';
                BREAK;
            END

            -- 5.4: trạng thái mới
            IF @Nhan = @ConThieu SET @TrangThaiMoi = N'Đã giao đủ';
            ELSE IF @GiaoBu = 1  SET @TrangThaiMoi = N'Giao một phần';
            ELSE                 SET @TrangThaiMoi = N'Đã đóng';

            -- 5.5: lượng chờ giao của mặt hàng
            SELECT @ChoGiao = ISNULL(SUM(SoLuongDat - SoLuongDaNhan), 0)
            FROM dbo.DONDATHANG
            WHERE MaMH = @MaMH AND TrangThai IN (N'Chờ giao', N'Giao một phần');

            -- 5.6: kiểm tra sức chứa sau khi nhận
            SET @TonMoi = @Ton + @Nhan;
            SET @ChoGiaoMoi = @ChoGiao - @Nhan;
            IF @TrangThaiMoi = N'Đã đóng' SET @ChoGiaoMoi = @ChoGiaoMoi - (@ConThieu - @Nhan);
            IF @TonMoi + @ChoGiaoMoi > @ToiDa
            BEGIN
                SELECT @Loi = 316, @Msg = N'Nhận hàng làm vượt sức chứa tối đa.';
                BREAK;
            END

            -- 5.7: chi tiết lần giao
            INSERT INTO dbo.CHITIETGIAOHANG (MaLG, MaDDH, SoLuongNhan) VALUES (@MaLG, @MaDDH, @Nhan);

            -- 5.8: cập nhật đơn (cập nhật tương đối, kiểm tra số dòng)
            UPDATE dbo.DONDATHANG
            SET SoLuongDaNhan = SoLuongDaNhan + @Nhan, TrangThai = @TrangThaiMoi
            WHERE MaDDH = @MaDDH AND SoLuongDaNhan + @Nhan <= SoLuongDat;
            IF @@ROWCOUNT <> 1
            BEGIN
                SELECT @Loi = 314, @Msg = N'Không cập nhật được số lượng đã nhận của đơn.';
                BREAK;
            END

            -- 5.9: cộng tồn (cập nhật tương đối)
            UPDATE dbo.MATHANG SET SoLuongTon = SoLuongTon + @Nhan WHERE MaMH = @MaMH;
            IF @@ROWCOUNT <> 1
            BEGIN
                SELECT @Loi = 316, @Msg = N'Không cập nhật được số tồn của mặt hàng.';
                BREAK;
            END

            FETCH NEXT FROM cur_Dong INTO @MaMH, @MaDDH, @Nhan, @GiaoBu;
        END
        CLOSE cur_Dong; DEALLOCATE cur_Dong;

        IF @Loi <> 0
        BEGIN
            SELECT @MaLoi = @Loi, @ThongBao = @Msg, @MaDDHLoi = @MaDDH, @MaLG = NULL;
            ROLLBACK TRANSACTION; RETURN;
        END

        COMMIT TRANSACTION;                                          -- bước 6
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        SELECT @MaLG = NULL,
               @MaLoi = CASE ERROR_NUMBER() WHEN 1205 THEN 2 WHEN 1222 THEN 3 ELSE 1 END,
               @ThongBao = LEFT(ERROR_MESSAGE(), 200);
    END CATCH
END
GO

-------------------------------------------------------------------------------
-- DatHangNhaSanXuat
-- Vào : @MaNV, @MaMH, @SoLuongDat, @NgayHenGiao
-- Ra  : @MaDDH, @MaNSX
-- Lỗi : 301 đến 304; 10, 11, 12; 1, 2, 3
-------------------------------------------------------------------------------
CREATE OR ALTER PROCEDURE dbo.DatHangNhaSanXuat
    @MaNV        INT,
    @MaMH        INT,
    @SoLuongDat  INT,
    @NgayHenGiao DATE,
    @MaDDH       INT OUTPUT,
    @MaNSX       INT OUTPUT,
    @MaLoi       INT OUTPUT,
    @ThongBao    NVARCHAR(200) OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET TRANSACTION ISOLATION LEVEL READ COMMITTED;

    DECLARE @Now DATETIME2(0) = CAST(SYSDATETIME() AS DATETIME2(0));
    SELECT @MaDDH = NULL, @MaNSX = NULL, @MaLoi = 0, @ThongBao = N'';

    -- Bước 1: kiểm tra đầu vào
    IF @MaNV IS NULL OR @MaMH IS NULL OR @SoLuongDat IS NULL OR @NgayHenGiao IS NULL
       OR @SoLuongDat <= 0 OR @NgayHenGiao < CAST(@Now AS DATE)
    BEGIN
        SELECT @MaLoi = 301, @ThongBao = N'Đầu vào không hợp lệ.';
        RETURN;
    END

    DECLARE @TrangThaiNV NVARCHAR(20), @MaLoaiNV TINYINT, @TenLoai NVARCHAR(30);
    DECLARE @NSX INT, @TrangThai NVARCHAR(20), @Ton INT, @ToiDa INT, @ChoGiao INT;

    BEGIN TRY
        BEGIN TRANSACTION;                                           -- bước 2

        -- Bước 3 và 3.1: nhân viên phải đang làm và là Quản lý kho hàng
        SELECT @TrangThaiNV = TrangThai, @MaLoaiNV = MaLoaiNV
        FROM dbo.NHANVIEN WHERE MaNV = @MaNV;
        IF @@ROWCOUNT = 0
        BEGIN
            SELECT @MaLoi = 10, @ThongBao = N'Không tìm thấy nhân viên.';
            ROLLBACK TRANSACTION; RETURN;
        END
        IF @TrangThaiNV <> N'Đang làm'
        BEGIN
            SELECT @MaLoi = 11, @ThongBao = N'Nhân viên không ở trạng thái Đang làm.';
            ROLLBACK TRANSACTION; RETURN;
        END
        SELECT @TenLoai = TenLoai FROM dbo.LOAINHANVIEN WHERE MaLoaiNV = @MaLoaiNV;
        IF @TenLoai IS NULL OR @TenLoai <> N'Quản lý kho hàng'
        BEGIN
            SELECT @MaLoi = 12, @ThongBao = N'Chỉ nhân viên Quản lý kho hàng được đặt hàng nhà sản xuất.';
            ROLLBACK TRANSACTION; RETURN;
        END

        -- Bước 4: khóa dòng mặt hàng (khóa cha của các đơn đặt hàng của mặt hàng đó)
        SELECT @NSX = MaNSX, @TrangThai = TrangThai, @Ton = SoLuongTon, @ToiDa = SoLuongToiDa
        FROM dbo.MATHANG WITH (UPDLOCK, ROWLOCK) WHERE MaMH = @MaMH;
        IF @@ROWCOUNT = 0 OR @TrangThai <> N'Đang kinh doanh'
        BEGIN
            SELECT @MaLoi = 302, @ThongBao = N'Mặt hàng không tồn tại hoặc đã ngừng kinh doanh.';
            ROLLBACK TRANSACTION; RETURN;
        END

        -- Bước 5: lượng đang chờ giao (đọc sau khi đã có khóa)
        SELECT @ChoGiao = ISNULL(SUM(SoLuongDat - SoLuongDaNhan), 0)
        FROM dbo.DONDATHANG
        WHERE MaMH = @MaMH AND TrangThai IN (N'Chờ giao', N'Giao một phần');

        -- Bước 6
        IF @SoLuongDat * 10 < @ToiDa
        BEGIN
            SELECT @MaLoi = 303, @ThongBao = N'Số lượng đặt dưới 10% sức chứa.';
            ROLLBACK TRANSACTION; RETURN;
        END
        IF @Ton + @ChoGiao + @SoLuongDat > @ToiDa
        BEGIN
            SELECT @MaLoi = 304, @ThongBao = N'Đặt thêm sẽ vượt sức chứa tối đa.';
            ROLLBACK TRANSACTION; RETURN;
        END

        -- Bước 7: lập đơn
        INSERT INTO dbo.DONDATHANG (MaMH, NgayDat, SoLuongDat, SoLuongDaNhan, NgayHenGiao, TrangThai)
        VALUES (@MaMH, @Now, @SoLuongDat, 0, @NgayHenGiao, N'Chờ giao');
        SET @MaDDH = SCOPE_IDENTITY();
        SET @MaNSX = @NSX;

        COMMIT TRANSACTION;                                          -- bước 8
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        SELECT @MaDDH = NULL, @MaNSX = NULL,
               @MaLoi = CASE ERROR_NUMBER() WHEN 1205 THEN 2 WHEN 1222 THEN 3 ELSE 1 END,
               @ThongBao = LEFT(ERROR_MESSAGE(), 200);
    END CATCH
END
GO

-------------------------------------------------------------------------------
-- ThongKeTonKhoCuoiNgay
-- Vào : @MaNV
-- Ra  : @SoDong; tập kết quả MaMH, TenMH, SoLuongTon, SoLuongToiDa, ChoGiao,
--       DuoiNguong, CanDat, DatToiThieu (trả sau COMMIT)
-- Lỗi : 331; 10, 11, 12; 1, 2, 3
-------------------------------------------------------------------------------
CREATE OR ALTER PROCEDURE dbo.ThongKeTonKhoCuoiNgay
    @MaNV     INT,
    @SoDong   INT OUTPUT,
    @MaLoi    INT OUTPUT,
    @ThongBao NVARCHAR(200) OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
    SET DEADLOCK_PRIORITY LOW;                 -- thống kê nhường chỗ cho giao dịch bán hàng

    DECLARE @Now DATETIME2(0) = CAST(SYSDATETIME() AS DATETIME2(0));
    SELECT @SoDong = 0, @MaLoi = 0, @ThongBao = N'';

    -- Bước 1: chỉ chạy sau 23:00
    IF @MaNV IS NULL OR CAST(@Now AS TIME(0)) <= '23:00:00'
    BEGIN
        SELECT @MaLoi = 331, @ThongBao = N'Thiếu mã nhân viên hoặc chưa tới 23:00.';
        RETURN;
    END

    DECLARE @TrangThaiNV NVARCHAR(20), @MaLoaiNV TINYINT, @TenLoai NVARCHAR(30);
    DECLARE @MaMH INT, @TenMH NVARCHAR(150), @Ton INT, @ToiDa INT, @ChoGiao INT;
    DECLARE @Duoi BIT, @CanDat INT, @DatToiThieu BIT;
    DECLARE @KetQua TABLE (
        MaMH INT, TenMH NVARCHAR(150), SoLuongTon INT, SoLuongToiDa INT,
        ChoGiao INT, DuoiNguong BIT, CanDat INT NULL, DatToiThieu BIT NULL);

    BEGIN TRY
        BEGIN TRANSACTION;                                           -- bước 2

        -- Bước 3 và 3.1
        SELECT @TrangThaiNV = TrangThai, @MaLoaiNV = MaLoaiNV
        FROM dbo.NHANVIEN WHERE MaNV = @MaNV;
        IF @@ROWCOUNT = 0
        BEGIN
            SELECT @MaLoi = 10, @ThongBao = N'Không tìm thấy nhân viên.';
            ROLLBACK TRANSACTION; RETURN;
        END
        IF @TrangThaiNV <> N'Đang làm'
        BEGIN
            SELECT @MaLoi = 11, @ThongBao = N'Nhân viên không ở trạng thái Đang làm.';
            ROLLBACK TRANSACTION; RETURN;
        END
        SELECT @TenLoai = TenLoai FROM dbo.LOAINHANVIEN WHERE MaLoaiNV = @MaLoaiNV;
        IF @TenLoai IS NULL OR @TenLoai <> N'Quản lý kho hàng'
        BEGIN
            SELECT @MaLoi = 12, @ThongBao = N'Chỉ nhân viên Quản lý kho hàng được thống kê tồn kho.';
            ROLLBACK TRANSACTION; RETURN;
        END

        -- Bước 4: danh sách mặt hàng đang kinh doanh (đọc không gợi ý)
        DECLARE cur_MatHang CURSOR LOCAL FORWARD_ONLY STATIC READ_ONLY FOR
            SELECT MaMH FROM dbo.MATHANG WHERE TrangThai = N'Đang kinh doanh' ORDER BY MaMH;
        OPEN cur_MatHang;
        FETCH NEXT FROM cur_MatHang INTO @MaMH;
        WHILE @@FETCH_STATUS = 0
        BEGIN
            -- Bước 5: khóa dòng mặt hàng rồi mới đọc tồn và tính chờ giao
            SET @TenMH = NULL;
            SELECT @TenMH = TenMH, @Ton = SoLuongTon, @ToiDa = SoLuongToiDa
            FROM dbo.MATHANG WITH (UPDLOCK, ROWLOCK)
            WHERE MaMH = @MaMH AND TrangThai = N'Đang kinh doanh';

            IF @TenMH IS NOT NULL
            BEGIN
                -- 5.1: chờ giao, tính cả đơn quá hẹn còn mở
                SELECT @ChoGiao = ISNULL(SUM(SoLuongDat - SoLuongDaNhan), 0)
                FROM dbo.DONDATHANG
                WHERE MaMH = @MaMH AND TrangThai IN (N'Chờ giao', N'Giao một phần');

                -- 5.2 đến 5.4
                SET @Duoi = CASE WHEN @Ton * 100 < 70 * @ToiDa THEN 1 ELSE 0 END;
                SET @CanDat = NULL; SET @DatToiThieu = NULL;
                IF @Duoi = 1
                BEGIN
                    SET @CanDat = @ToiDa - @Ton - @ChoGiao;
                    SET @DatToiThieu = CASE WHEN @CanDat * 10 >= @ToiDa THEN 1 ELSE 0 END;
                END

                INSERT INTO @KetQua VALUES (@MaMH, @TenMH, @Ton, @ToiDa, @ChoGiao, @Duoi, @CanDat, @DatToiThieu);
            END

            FETCH NEXT FROM cur_MatHang INTO @MaMH;
        END
        CLOSE cur_MatHang; DEALLOCATE cur_MatHang;

        COMMIT TRANSACTION;                                          -- bước 6
        SELECT @SoDong = COUNT(*) FROM @KetQua;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        SELECT @SoDong = 0,
               @MaLoi = CASE ERROR_NUMBER() WHEN 1205 THEN 2 WHEN 1222 THEN 3 ELSE 1 END,
               @ThongBao = LEFT(ERROR_MESSAGE(), 200);
        RETURN;
    END CATCH

    -- Bước 7: trả danh sách một lần sau COMMIT
    SELECT MaMH, TenMH, SoLuongTon, SoLuongToiDa, ChoGiao, DuoiNguong, CanDat, DatToiThieu
    FROM @KetQua ORDER BY MaMH;
END
GO

-------------------------------------------------------------------------------
-- DieuChinhTonKho
-- Vào : @MaNV, @MaMH, @SoLuongDieuChinh (có dấu), @LyDo
-- Ra  : @MaPDC, @TonMoi
-- Lỗi : 321 đến 324; 10, 11, 12; 1, 2, 3
-------------------------------------------------------------------------------
CREATE OR ALTER PROCEDURE dbo.DieuChinhTonKho
    @MaNV             INT,
    @MaMH             INT,
    @SoLuongDieuChinh INT,
    @LyDo             NVARCHAR(200),
    @MaPDC            INT OUTPUT,
    @TonMoi           INT OUTPUT,
    @MaLoi            INT OUTPUT,
    @ThongBao         NVARCHAR(200) OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET TRANSACTION ISOLATION LEVEL READ COMMITTED;

    DECLARE @Now DATETIME2(0) = CAST(SYSDATETIME() AS DATETIME2(0));
    SELECT @MaPDC = NULL, @TonMoi = NULL, @MaLoi = 0, @ThongBao = N'';

    -- Bước 1
    IF @MaNV IS NULL OR @MaMH IS NULL OR @SoLuongDieuChinh IS NULL OR @SoLuongDieuChinh = 0
       OR @LyDo IS NULL OR LEN(LTRIM(RTRIM(@LyDo))) = 0
    BEGIN
        SELECT @MaLoi = 321, @ThongBao = N'Đầu vào không hợp lệ.';
        RETURN;
    END

    DECLARE @TrangThaiNV NVARCHAR(20), @MaLoaiNV TINYINT, @TenLoai NVARCHAR(30);
    DECLARE @Ton INT, @ToiDa INT, @ChoGiao INT, @TonSau INT;

    BEGIN TRY
        BEGIN TRANSACTION;                                           -- bước 2

        -- Bước 3 và 3.1
        SELECT @TrangThaiNV = TrangThai, @MaLoaiNV = MaLoaiNV
        FROM dbo.NHANVIEN WHERE MaNV = @MaNV;
        IF @@ROWCOUNT = 0
        BEGIN
            SELECT @MaLoi = 10, @ThongBao = N'Không tìm thấy nhân viên.';
            ROLLBACK TRANSACTION; RETURN;
        END
        IF @TrangThaiNV <> N'Đang làm'
        BEGIN
            SELECT @MaLoi = 11, @ThongBao = N'Nhân viên không ở trạng thái Đang làm.';
            ROLLBACK TRANSACTION; RETURN;
        END
        SELECT @TenLoai = TenLoai FROM dbo.LOAINHANVIEN WHERE MaLoaiNV = @MaLoaiNV;
        IF @TenLoai IS NULL OR @TenLoai <> N'Quản lý kho hàng'
        BEGIN
            SELECT @MaLoi = 12, @ThongBao = N'Chỉ nhân viên Quản lý kho hàng được điều chỉnh tồn kho.';
            ROLLBACK TRANSACTION; RETURN;
        END

        -- Bước 4: UPDLOCK thay cho HOLDLOCK, người sau chờ ở đây nên không còn Conversion Dead-lock
        SELECT @Ton = SoLuongTon, @ToiDa = SoLuongToiDa
        FROM dbo.MATHANG WITH (UPDLOCK, ROWLOCK) WHERE MaMH = @MaMH;
        IF @@ROWCOUNT = 0
        BEGIN
            SELECT @MaLoi = 322, @ThongBao = N'Mặt hàng không tồn tại.';
            ROLLBACK TRANSACTION; RETURN;
        END

        -- Bước 5
        SET @TonSau = @Ton + @SoLuongDieuChinh;
        IF @TonSau < 0
        BEGIN
            SELECT @MaLoi = 323, @ThongBao = N'Số tồn sau điều chỉnh bị âm.';
            ROLLBACK TRANSACTION; RETURN;
        END

        -- Bước 6: điều chỉnh tăng thì kiểm tra sức chứa
        IF @SoLuongDieuChinh > 0
        BEGIN
            SELECT @ChoGiao = ISNULL(SUM(SoLuongDat - SoLuongDaNhan), 0)
            FROM dbo.DONDATHANG
            WHERE MaMH = @MaMH AND TrangThai IN (N'Chờ giao', N'Giao một phần');

            IF @TonSau + @ChoGiao > @ToiDa
            BEGIN
                SELECT @MaLoi = 324, @ThongBao = N'Điều chỉnh làm vượt sức chứa tối đa.';
                ROLLBACK TRANSACTION; RETURN;
            END
        END

        -- Bước 7: lập phiếu
        INSERT INTO dbo.PHIEUDIEUCHINHTON (MaMH, SoLuongDieuChinh, LyDo, ThoiDiem)
        VALUES (@MaMH, @SoLuongDieuChinh, @LyDo, @Now);
        SET @MaPDC = SCOPE_IDENTITY();

        -- Bước 8: cập nhật tương đối có điều kiện, không ghi đè bằng giá trị đã đọc
        UPDATE dbo.MATHANG
        SET SoLuongTon = SoLuongTon + @SoLuongDieuChinh
        WHERE MaMH = @MaMH AND SoLuongTon + @SoLuongDieuChinh >= 0;
        IF @@ROWCOUNT <> 1
        BEGIN
            SELECT @MaLoi = 323, @ThongBao = N'Không cập nhật được số tồn.', @MaPDC = NULL;
            ROLLBACK TRANSACTION; RETURN;
        END

        SET @TonMoi = @TonSau;
        COMMIT TRANSACTION;                                          -- bước 9
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        SELECT @MaPDC = NULL, @TonMoi = NULL,
               @MaLoi = CASE ERROR_NUMBER() WHEN 1205 THEN 2 WHEN 1222 THEN 3 ELSE 1 END,
               @ThongBao = LEFT(ERROR_MESSAGE(), 200);
    END CATCH
END
GO
