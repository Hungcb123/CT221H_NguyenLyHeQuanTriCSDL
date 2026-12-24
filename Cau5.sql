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

/*
SET DATEFORMAT mdy;

-- Test 1: Báo lỗi & hiện phòng 3001 (vì phòng 1001 đã có khách ngày 01/01/2006)
INSERT INTO RESERVATION VALUES (2, '1001', '01/01/2006', '01/05/2006');

-- Test 2: Báo lỗi & hiện phòng 3001 (vì phòng 3002 có STATUS = 0)
INSERT INTO RESERVATION VALUES (2, '3002', '01/01/2006', '01/05/2006');

-- Test 3: Thêm thành công (phòng 3001 rỗng ngày 01/01/2006)
INSERT INTO RESERVATION VALUES (2, '3001', '01/01/2006', '01/05/2006');
*/