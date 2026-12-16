/* =============================================================================
   PROJECT 14 - WAREHOUSE INVENTORY SYSTEM
   Script 07 : Trigger demonstration                              Part (k)
   -----------------------------------------------------------------------------
   Run as    : USER1
               sqlplus user1/User1_123@localhost:1521/FREEPDB1
   Notes     : TRG_SHIPMENTS_LOG was created in script 03, so every shipment
               written since then (USER2's rows included) is already logged.
               This script adds one new INSERT and one UPDATE and shows both
               in SHIPMENTS_LOG.
   ========================================================================== */
SET ECHO ON
SET FEEDBACK ON
SET TAB OFF
SET LINESIZE 200
SET PAGESIZE 100
ALTER SESSION SET NLS_DATE_FORMAT = 'YYYY-MM-DD HH24:MI';
ALTER SESSION SET NLS_TIMESTAMP_FORMAT = 'YYYY-MM-DD HH24:MI:SS.FF3';

COLUMN actiontime FORMAT A23

PROMPT === Log before the demo ===
SELECT COUNT(*) AS log_rows_before FROM shipments_log;

-- 1) New INSERT: 25 Bubble Wrap Rolls from Cairo Packaging Co.
INSERT INTO shipments (ItemID, SupplierID, ShipDate, Quantity, TotalCost)
SELECT ItemID, 3, SYSDATE, 25, 25 * UnitCost FROM items WHERE ItemID = 6;

-- 2) UPDATE the same shipment: the quantity becomes 30 (TotalCost follows)
UPDATE shipments
SET    Quantity  = 30,
       TotalCost = 30 * (SELECT UnitCost FROM items WHERE ItemID = 6)
WHERE  ShipmentID = (SELECT MAX(ShipmentID) FROM shipments);

COMMIT;

PROMPT === The new shipment ===
SELECT * FROM shipments WHERE ShipmentID = (SELECT MAX(ShipmentID) FROM shipments);

PROMPT === Its log rows: one INSERT and one UPDATE ===
SELECT LogID, ShipmentID, ActionType, ActionTime
FROM   shipments_log
WHERE  ShipmentID = (SELECT MAX(ShipmentID) FROM shipments)
ORDER  BY LogID;

PROMPT === Full log (rows 1-6 were written by USER2's session, through the trigger) ===
SELECT LogID, ShipmentID, ActionType, ActionTime
FROM   shipments_log
ORDER  BY LogID;
