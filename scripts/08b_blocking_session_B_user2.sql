/* =============================================================================
   PROJECT 14 - WAREHOUSE INVENTORY SYSTEM
   Script 08b : Blocking demo - SESSION B (the WAITING session)    Part (i)
   -----------------------------------------------------------------------------
   Run as     : USER2, in its own window / SQL Developer worksheet
                sqlplus user2/User2_123@localhost:1521/FREEPDB1
   Order      : 08a STEP 1  ->  08b STEP 2  ->  08c STEP 3  ->  08a STEP 4
   ========================================================================== */
SET TAB OFF
SET LINESIZE 200
SET PAGESIZE 100

-- Note this session's SID: Session C will show it as the waiting session.
SELECT SYS_CONTEXT('USERENV', 'SID') AS my_sid, USER AS my_user FROM dual;

-- STEP 2: update the SAME row. This statement hangs (no "1 row updated")
-- until Session A commits or rolls back.
UPDATE user1.shipments
SET    Quantity  = 50,
       TotalCost = 50 * (SELECT UnitCost FROM user1.items WHERE ItemID = 1)
WHERE  ShipmentID = 1;

-- After Session A's COMMIT (STEP 4) the line above prints "1 row updated."
-- STEP 5: finish this transaction and check the row.
COMMIT;

SELECT ShipmentID, ItemID, Quantity, TotalCost
FROM   user1.shipments
WHERE  ShipmentID = 1;
