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