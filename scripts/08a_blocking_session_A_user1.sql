/* =============================================================================
   PROJECT 14 - WAREHOUSE INVENTORY SYSTEM
   Script 08a : Blocking demo - SESSION A (the BLOCKER)            Part (i)
   -----------------------------------------------------------------------------
   Run as     : USER1, in its own window / SQL Developer worksheet
                sqlplus user1/User1_123@localhost:1521/FREEPDB1
   Order      : 08a STEP 1  ->  08b STEP 2  ->  08c STEP 3  ->  08a STEP 4
   Run the steps one at a time (in SQL Developer: select the statement and
   press Ctrl+Enter). Do not run the whole file at once.
   ========================================================================== */
SET TAB OFF
SET LINESIZE 200
SET PAGESIZE 100

-- Note this session's SID: Session C will show it as the blocker.
SELECT SYS_CONTEXT('USERENV', 'SID') AS my_sid, USER AS my_user FROM dual;

-- STEP 1: update shipment 1 and do NOT commit. The row stays locked.
UPDATE shipments
SET    Quantity  = 45,
       TotalCost = 45 * (SELECT UnitCost FROM items WHERE ItemID = 1)
WHERE  ShipmentID = 1;

-- ... now go to Session B (08b) and run STEP 2, then Session C (08c) STEP 3 ...

-- STEP 4: release the lock. Session B's waiting UPDATE completes at once.
COMMIT;
