-- =========================================================================
-- BÀI THI THỰC HÀNH: NGUYÊN LÝ HỆ QUẢN TRỊ CƠ SỞ DỮ LIỆU (CT221H)
-- HỆ QUẢN TRỊ CSDL: SQL SERVER (T-SQL)
-- =========================================================================

-- Câu 1a: Tạo cơ sở dữ liệu NGANSAO (xóa bản cũ nếu đã tồn tại để chạy lại sạch từ đầu)
USE master;
GO

IF DB_ID('NGANSAO') IS NOT NULL
BEGIN
    ALTER DATABASE NGANSAO SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE NGANSAO;
END
GO

CREATE DATABASE NGANSAO;
GO

USE NGANSAO;
GO

-- Câu 1b: Tạo các bảng với khóa chính, khóa ngoại và miền giá trị
CREATE TABLE ROOMTYPES (
    TYPE_ID INT NOT NULL,
    TYPE_NAME VARCHAR(50) NOT NULL,
    PRICE INT NOT NULL,
    CONSTRAINT PK_ROOMTYPES PRIMARY KEY (TYPE_ID)
);

CREATE TABLE ROOMS (
    ROOM_ID VARCHAR(4) NOT NULL,
    STATUS BIT NOT NULL,
    FLOOR INT NOT NULL,
    TYPE_ID INT NOT NULL,
    CONSTRAINT PK_ROOMS PRIMARY KEY (ROOM_ID),
    CONSTRAINT FK_ROOMS_ROOMTYPES FOREIGN KEY (TYPE_ID) REFERENCES ROOMTYPES(TYPE_ID)
);

CREATE TABLE RESIDENTS (
    RESI_ID INT NOT NULL,
    RESI_NAME VARCHAR(30) NOT NULL,
    RESI_ADD VARCHAR(20) NULL,
    CONSTRAINT PK_RESIDENTS PRIMARY KEY (RESI_ID)
);

CREATE TABLE RESERVATION (
    RESI_ID INT NOT NULL,
    ROOM_ID VARCHAR(4) NOT NULL,
    DATE_IN DATETIME NOT NULL,
    DATE_OUT DATETIME NOT NULL,
    CONSTRAINT PK_RESERVATION PRIMARY KEY (RESI_ID, ROOM_ID, DATE_IN),
    CONSTRAINT FK_RESERVATION_RESIDENTS FOREIGN KEY (RESI_ID) REFERENCES RESIDENTS(RESI_ID),
    CONSTRAINT FK_RESERVATION_ROOMS FOREIGN KEY (ROOM_ID) REFERENCES ROOMS(ROOM_ID)
);
GO

-- Câu 1c: Tạo ràng buộc ngày trả phòng (DATE_OUT) >= ngày đến (DATE_IN)
ALTER TABLE RESERVATION
ADD CONSTRAINT CK_RESERVATION_DATE CHECK (DATE_OUT >= DATE_IN);
GO

-- Câu 1d: Nhập dữ liệu cho các bảng
SET DATEFORMAT mdy;
GO

INSERT INTO ROOMTYPES (TYPE_ID, TYPE_NAME, PRICE) VALUES
(1, 'AIR COND,TV,FRIDGE-SINGLE', 50),
(2, 'AIR COND,FRIDGE-SINGLE', 30),
(3, 'FAN,TV,FRIDGE-SINGLE', 25),
(4, 'AIR COND,TV,FRIDGE-DOUBLE', 100),
(5, 'AIR COND,TV-DOUBLE', 80),
(6, 'FAN,TV,FRIDGE-DOUBLE', 50);

INSERT INTO RESIDENTS (RESI_ID, RESI_NAME, RESI_ADD) VALUES
(1, 'RAGHU RAMAKRISHNA', '01 ROSE'),
(2, 'JOHANNES GEHRKE', '101 ROSTOCK'),
(3, 'JACQUES ARSAC', '31 SUN FLOWER'),
(4, 'ROBERT JOHN COURTIN', '33 ORCHID'),
(5, 'ROBERT JOHN', '70 TULIP'),
(6, 'ROBERT JOHN SMITH', '33 SUN FLOWER');

INSERT INTO ROOMS (ROOM_ID, STATUS, FLOOR, TYPE_ID) VALUES
('1001', 1, 1, 1),
('1002', 1, 1, 2),
('1003', 1, 1, 1),
('2001', 1, 2, 4),
('2002', 1, 2, 3),
('2003', 1, 2, 6),
('2004', 0, 2, 5),
('2010', 0, 2, 2),
('3001', 1, 3, 1),
('3002', 0, 1, 1);

INSERT INTO RESERVATION (RESI_ID, ROOM_ID, DATE_IN, DATE_OUT) VALUES
(1, '1001', '12/30/2005', '1/2/2006'),
(1, '1003', '1/1/2006',   '1/20/2006'),
(1, '3001', '3/8/2006',   '4/2/2006'),
(2, '1001', '2/15/2006',  '2/16/2006'),
(3, '2002', '1/1/2006',   '4/2/2006'),
(3, '2010', '3/10/2006',  '3/12/2006'),
(4, '1001', '4/30/2006',  '5/20/2006'),
(4, '2001', '12/30/2005', '12/30/2005'),
(5, '2001', '12/30/2005', '12/30/2005'),
(6, '3002', '4/1/2006',   '5/2/2006');
GO


-- =========================================================================
-- CÂU 2: CÁC CÂU LỆNH TRUY VẤN SQL (4 ĐIỂM)
-- =========================================================================
SET DATEFORMAT mdy;
GO

-- Câu 2a (1 điểm): Hiển thị thông tin cá nhân của các khách đến thuê vào ngày 01/01/2006
SELECT DISTINCT res.RESI_ID, res.RESI_NAME, res.RESI_ADD
FROM RESIDENTS res
INNER JOIN RESERVATION rv ON res.RESI_ID = rv.RESI_ID
WHERE rv.DATE_IN = '01/01/2006';
GO

-- Câu 2b (1 điểm): Hiển thị mã phòng, tầng và tên loại phòng mà họ tên khách
-- có chứa từ 'JOHN' đã từng thuê ('JOHN' có thể là họ, chữ lót hoặc tên)
SELECT DISTINCT r.ROOM_ID, r.FLOOR, rt.TYPE_NAME
FROM ROOMS r
INNER JOIN ROOMTYPES rt ON r.TYPE_ID = rt.TYPE_ID
INNER JOIN RESERVATION rv ON r.ROOM_ID = rv.ROOM_ID
INNER JOIN RESIDENTS res ON rv.RESI_ID = res.RESI_ID
WHERE res.RESI_NAME = 'JOHN'
   OR res.RESI_NAME LIKE 'JOHN %'     -- 'JOHN' là họ
   OR res.RESI_NAME LIKE '% JOHN %'   -- 'JOHN' là chữ lót
   OR res.RESI_NAME LIKE '% JOHN';    -- 'JOHN' là tên
GO

-- Câu 2c (1 điểm): Hiển thị tên loại phòng và số lượng phòng tương ứng theo từng loại
-- trong khách sạn mà chưa từng có khách nào thuê
SELECT rt.TYPE_NAME, COUNT(r.ROOM_ID) AS SO_LUONG_PHONG
FROM ROOMTYPES rt
INNER JOIN ROOMS r ON rt.TYPE_ID = r.TYPE_ID
WHERE r.ROOM_ID NOT IN (
    SELECT DISTINCT ROOM_ID
    FROM RESERVATION
)
GROUP BY rt.TYPE_ID, rt.TYPE_NAME;
GO

-- Câu 2d (1 điểm): Hiển thị mã phòng và tên của những người khách có thuê phòng
-- thuộc loại có 'FAN' trong ngày 01/15/2006
SELECT DISTINCT rv.ROOM_ID, res.RESI_NAME
FROM RESERVATION rv
INNER JOIN RESIDENTS res ON rv.RESI_ID = res.RESI_ID
INNER JOIN ROOMS r ON rv.ROOM_ID = r.ROOM_ID
INNER JOIN ROOMTYPES rt ON r.TYPE_ID = rt.TYPE_ID
WHERE rt.TYPE_NAME LIKE '%FAN%'
  AND '01/15/2006' BETWEEN rv.DATE_IN AND rv.DATE_OUT;
GO


-- =========================================================================
-- CÂU 3 (2,5 ĐIỂM): THỦ TỤC AVAIL_ROOM
-- =========================================================================
IF OBJECT_ID('AVAIL_ROOM', 'P') IS NOT NULL
    DROP PROCEDURE AVAIL_ROOM;
GO

CREATE PROCEDURE AVAIL_ROOM
    @NGAY DATETIME,
    @TYPE_ID INT
AS
BEGIN
    SELECT r.ROOM_ID, r.STATUS, r.FLOOR, r.TYPE_ID
    FROM ROOMS r
    WHERE r.STATUS = 1
      AND r.TYPE_ID = @TYPE_ID
      AND r.ROOM_ID NOT IN (
          SELECT rv.ROOM_ID
          FROM RESERVATION rv
          WHERE @NGAY BETWEEN rv.DATE_IN AND rv.DATE_OUT
      );
END;
GO

--Câu 3
CREATE OR ALTER PROCEDURE AVAIL_ROOM
    @NGAY DATETIME,
    @TYPE_ID INT
AS
BEGIN
    SELECT r.ROOM_ID, r.STATUS, r.FLOOR, r.TYPE_ID, rt.TYPE_NAME, rt.PRICE
    FROM ROOMS r
    INNER JOIN ROOMTYPES rt ON r.TYPE_ID = rt.TYPE_ID
    WHERE r.STATUS = 1
      AND r.TYPE_ID = @TYPE_ID
      AND r.ROOM_ID NOT IN (
          SELECT rv.ROOM_ID
          FROM RESERVATION rv
          WHERE @NGAY BETWEEN rv.DATE_IN AND rv.DATE_OUT
      );
END;
GO

-- Test thử Câu 3:
SET DATEFORMAT mdy;
EXEC AVAIL_ROOM '01/01/2006', 1;
GO


-- =========================================================================
-- CÂU 4 (1 ĐIỂM): VIEW LIST_VIEW
-- =========================================================================
IF OBJECT_ID('LIST_VIEW', 'V') IS NOT NULL
    DROP VIEW LIST_VIEW;
GO

CREATE VIEW LIST_VIEW
AS
SELECT DISTINCT res1.RESI_ID, res1.RESI_NAME, res1.RESI_ADD
FROM RESIDENTS res1
INNER JOIN RESERVATION rv1 ON res1.RESI_ID = rv1.RESI_ID
INNER JOIN RESERVATION rv2 ON rv1.ROOM_ID = rv2.ROOM_ID
                          AND rv1.RESI_ID <> rv2.RESI_ID
INNER JOIN RESIDENTS res2 ON rv2.RESI_ID = res2.RESI_ID
WHERE res2.RESI_NAME = 'ROBERT JOHN'
  AND DATEDIFF(
          DAY,
          CASE WHEN rv1.DATE_IN > rv2.DATE_IN THEN rv1.DATE_IN ELSE rv2.DATE_IN END,
          CASE WHEN rv1.DATE_OUT < rv2.DATE_OUT THEN rv1.DATE_OUT ELSE rv2.DATE_OUT END
      ) + 1 >= 1;
GO

-- Test thử Câu 4 (Kết quả: 4 | ROBERT JOHN COURTIN | 33 ORCHID):
SELECT * FROM LIST_VIEW;
GO


-- =========================================================================
-- CÂU 5 (2,5 ĐIỂM): TRIGGER CHECK_IN_TRIG
-- =========================================================================
IF OBJECT_ID('CHECK_IN_TRIG', 'TR') IS NOT NULL
    DROP TRIGGER CHECK_IN_TRIG;
GO

CREATE TRIGGER CHECK_IN_TRIG
ON RESERVATION
FOR INSERT
AS
BEGIN
    IF EXISTS (
        SELECT 1
        FROM inserted i
        INNER JOIN ROOMS r ON i.ROOM_ID = r.ROOM_ID
        WHERE r.STATUS = 0
           OR EXISTS (
               SELECT 1
               FROM RESERVATION rv
               WHERE rv.ROOM_ID = i.ROOM_ID
                 AND i.DATE_IN BETWEEN rv.DATE_IN AND rv.DATE_OUT
                 AND NOT (rv.RESI_ID = i.RESI_ID AND rv.ROOM_ID = i.ROOM_ID AND rv.DATE_IN = i.DATE_IN)
           )
    )
    BEGIN
        DECLARE @RoomID VARCHAR(4),
                @DateIn DATETIME,
                @TypeID INT;

        SELECT TOP 1
            @RoomID = i.ROOM_ID,
            @DateIn = i.DATE_IN,
            @TypeID = r.TYPE_ID
        FROM inserted i
        INNER JOIN ROOMS r ON i.ROOM_ID = r.ROOM_ID
        WHERE r.STATUS = 0
           OR EXISTS (
               SELECT 1
               FROM RESERVATION rv
               WHERE rv.ROOM_ID = i.ROOM_ID
                 AND i.DATE_IN BETWEEN rv.DATE_IN AND rv.DATE_OUT
                 AND NOT (rv.RESI_ID = i.RESI_ID AND rv.ROOM_ID = i.ROOM_ID AND rv.DATE_IN = i.DATE_IN)
           );

        PRINT N'Phòng ' + @RoomID + N' hiện không rỗng! Danh sách các phòng cùng loại đang rỗng để tham khảo:';

        EXEC AVAIL_ROOM @DateIn, @TypeID;

        ROLLBACK TRANSACTION;
    END
END;
GO

-- =========================================================================
-- LỆNH TEST TRIGGER CÂU 5 (Bôi đen từng dòng để chạy trong SSMS)
-- =========================================================================
/*
SET DATEFORMAT mdy;

-- Test 1: Báo lỗi & hiện phòng 3001 (vì phòng 1001 đã có khách ngày 01/01/2006)
INSERT INTO RESERVATION VALUES (2, '1001', '01/01/2006', '01/05/2006');

-- Test 2: Báo lỗi & hiện phòng 3001 (vì phòng 3002 có STATUS = 0)
INSERT INTO RESERVATION VALUES (2, '3002', '01/01/2006', '01/05/2006');

-- Test 3: Thêm thành công (phòng 3001 rỗng ngày 01/01/2006)
INSERT INTO RESERVATION VALUES (2, '3001', '01/01/2006', '01/05/2006');
*/
