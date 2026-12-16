/* =============================================================================
   PROJECT 14 - WAREHOUSE INVENTORY SYSTEM
   Script 04 : USER2 (data entry) inserts the first 5 shipments and shows the
               privileges it received.                      Part (a), step 5
   -----------------------------------------------------------------------------
   Run as    : USER2
               sqlplus user2/User2_123@localhost:1521/FREEPDB1
   Notes     : USER2 owns nothing, so every table is written as USER1.<table>.
               TotalCost = Quantity x UnitCost is computed from USER1.ITEMS
               (USER2 has SELECT on it). ShipmentID comes from the column
               DEFAULT (USER1.SHIPMENTS_SEQ). Direct inserts do not change
               StockQuantity; only the stored procedure does.
   ========================================================================== */
SET ECHO ON
SET FEEDBACK ON
SET TAB OFF
SET LINESIZE 200
SET PAGESIZE 100
SET SERVEROUTPUT ON

/* ---------------------------------------------------------------------------
   1) Five valid shipments (each points to an existing item and supplier)
   --------------------------------------------------------------------------- */
-- Laptop Stand from Delta Electronics Supply
INSERT INTO user1.shipments (ItemID, SupplierID, ShipDate, Quantity, TotalCost)
SELECT ItemID, 1, TO_DATE('2026-11-02 09:30', 'YYYY-MM-DD HH24:MI'), 40, 40 * UnitCost
FROM   user1.items WHERE ItemID = 1;

-- Office Chair from Nile Office Furniture
INSERT INTO user1.shipments (ItemID, SupplierID, ShipDate, Quantity, TotalCost)
SELECT ItemID, 2, TO_DATE('2026-11-05 11:00', 'YYYY-MM-DD HH24:MI'), 10, 10 * UnitCost
FROM   user1.items WHERE ItemID = 3;

-- Cardboard Box Large from Cairo Packaging Co.
INSERT INTO user1.shipments (ItemID, SupplierID, ShipDate, Quantity, TotalCost)
SELECT ItemID, 3, TO_DATE('2026-11-09 14:15', 'YYYY-MM-DD HH24:MI'), 500, 500 * UnitCost
FROM   user1.items WHERE ItemID = 5;

-- Cordless Drill from Pyramid Tools Trading
INSERT INTO user1.shipments (ItemID, SupplierID, ShipDate, Quantity, TotalCost)
SELECT ItemID, 4, TO_DATE('2026-11-12 10:45', 'YYYY-MM-DD HH24:MI'), 15, 15 * UnitCost
FROM   user1.items WHERE ItemID = 7;

-- USB-C Cable 1m from Delta Electronics Supply
INSERT INTO user1.shipments (ItemID, SupplierID, ShipDate, Quantity, TotalCost)
SELECT ItemID, 1, TO_DATE('2026-11-16 16:20', 'YYYY-MM-DD HH24:MI'), 100, 100 * UnitCost
FROM   user1.items WHERE ItemID = 2;

COMMIT;

COLUMN shipdate FORMAT A17
ALTER SESSION SET NLS_DATE_FORMAT = 'YYYY-MM-DD HH24:MI';
PROMPT === Shipments inserted by USER2 ===
SELECT * FROM user1.shipments ORDER BY ShipmentID;

/* ---------------------------------------------------------------------------
   2) EXECUTE privilege: USER2 registers a shipment through USER1's procedure.
      The procedure runs with USER1's rights, so it also raises the stock.
   --------------------------------------------------------------------------- */
BEGIN
    user1.register_shipment(p_item_id => 6, p_supplier_id => 3, p_quantity => 20);
    COMMIT;
END;
/

/* ---------------------------------------------------------------------------
   3) GRANT OPTION in action: USER1 granted SELECT on ITEMS to USER2
      WITH GRANT OPTION, so USER2 can pass it on to MANAGER_USER ...
   --------------------------------------------------------------------------- */
GRANT SELECT ON user1.items TO manager_user;

-- ... but SELECT on SUPPLIERS was granted without it, so this fails
-- with ORA-01031: insufficient privileges.
GRANT SELECT ON user1.suppliers TO manager_user;

/* ---------------------------------------------------------------------------
   4) Verify in the data dictionary
   --------------------------------------------------------------------------- */
COLUMN username     FORMAT A10
COLUMN privilege    FORMAT A20
COLUMN admin_option FORMAT A12
COLUMN owner        FORMAT A8
COLUMN table_name   FORMAT A20
COLUMN grantor      FORMAT A10
COLUMN grantee      FORMAT A14
COLUMN grantable    FORMAT A9

PROMPT === USER2 system privileges (USER_SYS_PRIVS) - CREATE SESSION came from USER1 ===
SELECT username, privilege, admin_option
FROM   user_sys_privs;

PROMPT === Object privileges USER2 received (USER_TAB_PRIVS_RECD) ===
SELECT owner, table_name, grantor, privilege, grantable
FROM   user_tab_privs_recd
ORDER  BY table_name, privilege;

PROMPT === Object privileges USER2 passed on as grantor (ALL_TAB_PRIVS_MADE) ===
-- owner <> USER skips the automatic INHERIT PRIVILEGES row on USER2 itself.
SELECT grantee, owner, table_name, grantor, privilege
FROM   all_tab_privs_made
WHERE  grantor = USER
AND    owner  <> USER;
