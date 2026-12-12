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
        SELECT @MaLoi = CASE ERROR_NUMBER() WHEN 1205 THEN 2 WHEN 1222 THEN 3 ELSE 1 END,
               @ThongBao = LEFT(ERROR_MESSAGE(), 200);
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
        SELECT @MaLoi = CASE ERROR_NUMBER() WHEN 1205 THEN 2 WHEN 1222 THEN 3 ELSE 1 END,
               @ThongBao = LEFT(ERROR_MESSAGE(), 200);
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
        SELECT @MaLoi = CASE ERROR_NUMBER() WHEN 1205 THEN 2 WHEN 1222 THEN 3 ELSE 1 END,
               @ThongBao = LEFT(ERROR_MESSAGE(), 200);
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
        SELECT @MaLoi = CASE ERROR_NUMBER() WHEN 1205 THEN 2 WHEN 1222 THEN 3 ELSE 1 END,
               @ThongBao = LEFT(ERROR_MESSAGE(), 200);
    END CATCH;
END;
GO
