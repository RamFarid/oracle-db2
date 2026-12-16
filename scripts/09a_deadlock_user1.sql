/* =============================================================================
   PROJECT 14 - WAREHOUSE INVENTORY SYSTEM
   Script 09a : Deadlock demo - USER1                              Part (j)
   -----------------------------------------------------------------------------
   Run as     : USER1, in its own window / SQL Developer worksheet
                sqlplus user1/User1_123@localhost:1521/FREEPDB1
   Rows used  : row A = Shipments, ShipmentID 2 (transaction table)
                row R = Items,     ItemID 6     (reference table)
                Neither row is locked by any other session.
   Order      : 09a STEP 1 -> 09b STEP 2 -> 09a STEP 3 -> 09b STEP 4
                -> 09a STEP 5 -> 09b STEP 6
   Run the steps one at a time.
   ========================================================================== */
SET TAB OFF
SET LINESIZE 200
SET PAGESIZE 100

-- STEP 1: lock row A (no commit)
UPDATE shipments
SET    Quantity  = 12,
       TotalCost = 12 * (SELECT UnitCost FROM items WHERE ItemID = 3)
WHERE  ShipmentID = 2;

-- ... USER2 runs STEP 2 (locks row R) ...

-- STEP 3: ask for row R, which USER2 holds. This statement waits.
UPDATE items
SET    StockQuantity = StockQuantity + 5
WHERE  ItemID = 6;

-- ... USER2 runs STEP 4 and closes the circle. Within a few seconds Oracle
-- breaks it by failing the statement that was ALREADY waiting - this one:
--   ORA-00060: deadlock detected while waiting for resource
-- Only that statement is rolled back; STEP 1's lock on row A is still held,
-- so USER2's STEP 4 keeps waiting.

-- STEP 5: roll back the whole transaction. This releases row A, so USER2's
-- STEP 4 completes ("1 row updated.").
ROLLBACK;
