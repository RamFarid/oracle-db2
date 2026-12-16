/* =============================================================================
   PROJECT 14 - WAREHOUSE INVENTORY SYSTEM
   Script 09b : Deadlock demo - USER2                              Part (j)
   -----------------------------------------------------------------------------
   Run as     : USER2, in its own window / SQL Developer worksheet
                sqlplus user2/User2_123@localhost:1521/FREEPDB1
   Rows used  : row A = Shipments, ShipmentID 2 (transaction table)
                row R = Items,     ItemID 6     (reference table)
                This is why USER2 holds UPDATE on both Shipments and Items.
   Order      : 09a STEP 1 -> 09b STEP 2 -> 09a STEP 3 -> 09b STEP 4
                -> 09a STEP 5 -> 09b STEP 6
   ========================================================================== */
SET TAB OFF
SET LINESIZE 200
SET PAGESIZE 100

-- STEP 2: lock row R (no commit)
UPDATE user1.items
SET    StockQuantity = StockQuantity + 10
WHERE  ItemID = 6;

-- ... USER1 runs STEP 3 and waits for row R ...

-- STEP 4: ask for row A, which USER1 holds. The circle is closed:
-- USER1 waits for USER2 and USER2 waits for USER1. Oracle detects it and
-- USER1's waiting statement gets ORA-00060. This statement keeps waiting
-- until USER1 rolls back (STEP 5), then prints "1 row updated."
UPDATE user1.shipments
SET    Quantity  = 14,
       TotalCost = 14 * (SELECT UnitCost FROM user1.items WHERE ItemID = 3)
WHERE  ShipmentID = 2;

-- STEP 6: undo the demo changes in this session too.
ROLLBACK;
