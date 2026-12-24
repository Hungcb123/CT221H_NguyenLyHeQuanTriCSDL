-- ============================================================================
-- 20_seed_recent_7d_sales.sql
-- Bổ sung lịch sử đơn hàng bán lẻ (NguonDon = 'SALE', TrangThai = 'DELIVERED')
-- trong 7 ngày gần nhất để mô hình AI dự báo nhu cầu (PyTorch MLP ONNX 9 features)
-- tính được Lag_1, Lag_7, Rolling_Mean_7, Rolling_Std_7 thực tế và phân hóa thứ hạng.
-- Script chạy lại được nhiều lần (idempotent).
-- ============================================================================
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
SET NOCOUNT ON;
SET XACT_ABORT ON;

BEGIN TRANSACTION;

-- Xóa dữ liệu seed 7 ngày trước đó (nếu chạy lại)
DELETE FROM dbo.DonHang
WHERE GhiChu = N'Đơn hàng bán lẻ 7 ngày phục vụ dự báo AI';

DECLARE @Today DATE = CAST(GETDATE() AS DATE);

-- Bảng cấu hình sản lượng bán trung bình theo ngày cho các sản phẩm chủ lực nhiều đơn vị tính
DECLARE @Targets TABLE (
    MaSP INT PRIMARY KEY,
    BaseQty INT NOT NULL
);

INSERT INTO @Targets (MaSP, BaseQty)
SELECT v.MaSP, v.BaseQty
FROM (VALUES
    -- Nhóm đơn vị: bó (đầy đủ 9 mặt hàng phân hóa rõ, top bán chạy vượt tồn kho để đề xuất nhập > 0 tự nhiên)
    (3,    112), -- Rau muống nước sạch (tồn 76)
    (14,   105), -- Cải ngọt tươi (tồn 85)
    (16,   92),  -- Mồng tơi xanh (tồn 65)
    (13,   84),  -- Cải thìa VietGAP (tồn 70)
    (5397, 72),  -- Xà lách lô lô xanh (tồn 60)
    (15,   66),  -- Rau dền đỏ (tồn 60)
    (5413, 52),  -- Sả cây tươi 300g (tồn 80)
    (5403, 36),  -- Bạc hà nấu canh chua (tồn 50)
    (5396, 24),  -- Cần tây Đà Lạt (tồn 45)

    -- Nhóm đơn vị: kg
    (2,    58), -- Thịt ba rọi heo VietGAP
    (4,    52), -- Cà chua tươi Đà Lạt
    (19,   45), -- Cà rốt Đà Lạt
    (20,   41), -- Khoai tây vàng
    (11,   37), -- Xoài cát Hòa Lộc
    (17,   33), -- Bí đỏ hồ lô
    (18,   29), -- Bí đao xanh
    (6,    26), -- Tôm sú tươi sống
    (10,   22), -- Thịt bò bắp Úc tươi
    (9,    16), -- Cá hồi phi lê Nauy tươi

    -- Nhóm đơn vị: con
    (1,    44), -- Cá lóc tươi làm sạch
    (32,   24), -- Gà ta nguyên con
    (5133, 16), -- Gà ta nguyên con - 1,2kg
    (5143, 13), -- Gà công nghiệp - 1,5kg
    (5134, 10), -- Gà ta nguyên con - 1,5kg

    -- Nhóm đơn vị: khay
    (27,   48), -- Thịt heo xay 500g
    (5085, 34), -- Thịt ba rọi heo VietGAP - 500g
    (5091, 28), -- Sườn non heo - 500g
    (5088, 23), -- Thịt nạc vai heo - 500g
    (5084, 19), -- Thịt ba rọi heo VietGAP - 300g
    (5090, 15), -- Sườn non heo - 300g

    -- Nhóm đơn vị: hộp & vỉ & gói & túi
    (12,   66), -- Đậu hũ non trứng (hộp)
    (5405, 42), -- Đậu hũ trắng truyền thống (hộp)
    (44,   28), -- Chả cá thác lác 300g (hộp)
    (5,    68), -- Trứng gà ta Ba Huân (vỉ)
    (34,   46), -- Trứng vịt vỉ 10 quả (vỉ)
    (23,   55), -- Nấm kim châm 150g (gói)
    (60,   40), -- Bún gạo khô 400g (gói)
    (57,   32), -- Đường trắng 1kg (gói)
    (58,   24), -- Muối i-ốt 500g (gói)
    (59,   36), -- Gạo thơm ST25 túi 5kg (túi)
    (5146, 26), -- Ngò rí tươi - 50g (túi)
    (5149, 20)  -- Ngò gai tươi - 50g (túi)
) v(MaSP, BaseQty)
JOIN dbo.SanPham s ON s.MaSP = v.MaSP AND s.TrangThaiXoa = 0;

-- Sinh 7 ngày đơn hàng (từ Today - 6 đến Today), có hiệu ứng tăng cuối tuần (T7/CN +35%)
DECLARE @DayOffset INT = 6;
WHILE @DayOffset >= 0
BEGIN
    DECLARE @OrderDate DATE = DATEADD(DAY, -@DayOffset, @Today);
    DECLARE @OrderDateTime DATETIME2 = DATEADD(HOUR, 10, CAST(@OrderDate AS DATETIME2));
    DECLARE @Dow INT = DATEPART(WEEKDAY, @OrderDate); -- phụ thuộc DATEFIRST nhưng vẫn tạo biến động tự nhiên
    DECLARE @IsWeekend BIT = CASE WHEN DATENAME(WEEKDAY, @OrderDate) IN (N'Saturday', N'Sunday') THEN 1 ELSE 0 END;
    DECLARE @KhachHangId INT = ((6 - @DayOffset) % 3) + 1; -- xoay vòng MaKH 1, 2, 3

    DECLARE @MaDH INT;
    INSERT INTO dbo.DonHang (MaKH, NgayTao, TongTien, DiaChiGiaoHang, GhiChu, TrangThai, NguonDon)
    VALUES (
        @KhachHangId,
        @OrderDateTime,
        0,
        N'Quận Ninh Kiều, TP. Cần Thơ',
        N'Đơn hàng bán lẻ 7 ngày phục vụ dự báo AI',
        CASE WHEN @DayOffset = 0 THEN 'PAID' ELSE 'DELIVERED' END,
        'SALE'
    );
    SET @MaDH = SCOPE_IDENTITY();

    INSERT INTO dbo.ChiTietDonHang (MaDH, MaSP, SoLuong, DonGia, GiaGoc, TienGiam, MaKM)
    SELECT
        @MaDH,
        t.MaSP,
        CASE
            WHEN CAST(ROUND(
                t.BaseQty
                * (CASE WHEN @IsWeekend = 1 THEN 1.32 ELSE 1.00 END)
                * (0.90 + (((t.MaSP * 7 + @DayOffset * 13) % 21) / 100.0)),
                0
            ) AS INT) < 1 THEN 1
            ELSE CAST(ROUND(
                t.BaseQty
                * (CASE WHEN @IsWeekend = 1 THEN 1.32 ELSE 1.00 END)
                * (0.90 + (((t.MaSP * 7 + @DayOffset * 13) % 21) / 100.0)),
                0
            ) AS INT)
        END AS SoLuong,
        s.Gia AS DonGia,
        s.Gia AS GiaGoc,
        0 AS TienGiam,
        NULL AS MaKM
    FROM @Targets t
    JOIN dbo.SanPham s ON s.MaSP = t.MaSP;

    UPDATE d
    SET TongTien = ISNULL((SELECT SUM(c.SoLuong * c.DonGia) FROM dbo.ChiTietDonHang c WHERE c.MaDH = d.MaDH), 0)
    FROM dbo.DonHang d
    WHERE d.MaDH = @MaDH;

    SET @DayOffset = @DayOffset - 1;
END

COMMIT TRANSACTION;

SELECT d.MaDH, CAST(d.NgayTao AS DATE) AS Ngay, d.TrangThai, COUNT(c.MaSP) AS SoMatHang, SUM(c.SoLuong) AS TongSL, d.TongTien
FROM dbo.DonHang d
JOIN dbo.ChiTietDonHang c ON c.MaDH = d.MaDH
WHERE d.GhiChu = N'Đơn hàng bán lẻ 7 ngày phục vụ dự báo AI'
GROUP BY d.MaDH, CAST(d.NgayTao AS DATE), d.TrangThai, d.TongTien
ORDER BY Ngay;
GO
