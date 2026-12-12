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
      SET @ThongBao = ERROR_MESSAGE();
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
      SET @ThongBao = ERROR_MESSAGE();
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
      SET @ThongBao = ERROR_MESSAGE();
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
      SET @ThongBao = ERROR_MESSAGE();
   END CATCH
END
GO
