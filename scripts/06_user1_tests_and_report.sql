/* =============================================================================
   PROJECT 14 - WAREHOUSE INVENTORY SYSTEM
   Script 06 : History load, then the tests and outputs of parts
               (d) functions, (e) procedure, (f) report block,
               (g) extra query and (h) views.
   -----------------------------------------------------------------------------
   Run as    : USER1
               sqlplus user1/User1_123@localhost:1521/FREEPDB1
   ========================================================================== */
SET ECHO ON
SET FEEDBACK ON
SET TAB OFF
SET LINESIZE 200
SET PAGESIZE 100
SET SERVEROUTPUT ON SIZE UNLIMITED
ALTER SESSION SET NLS_DATE_FORMAT = 'YYYY-MM-DD HH24:MI';

/* ---------------------------------------------------------------------------
   1) Historical shipments (September - October 2026), loaded by USER1 so the
      functions, views and report have enough data. Two of them are for the
      Fax Machine, which is discontinued right after (Design notes).
   --------------------------------------------------------------------------- */
INSERT INTO shipments (ItemID, SupplierID, ShipDate, Quantity, TotalCost)
SELECT ItemID, 5, TO_DATE('2026-09-03 10:00', 'YYYY-MM-DD HH24:MI'),    4,    4 * UnitCost FROM items WHERE ItemID = 8;
INSERT INTO shipments (ItemID, SupplierID, ShipDate, Quantity, TotalCost)
SELECT ItemID, 2, TO_DATE('2026-09-10 12:30', 'YYYY-MM-DD HH24:MI'),    6,    6 * UnitCost FROM items WHERE ItemID = 4;
INSERT INTO shipments (ItemID, SupplierID, ShipDate, Quantity, TotalCost)
SELECT ItemID, 3, TO_DATE('2026-09-18 09:15', 'YYYY-MM-DD HH24:MI'), 1000, 1000 * UnitCost FROM items WHERE ItemID = 5;
INSERT INTO shipments (ItemID, SupplierID, ShipDate, Quantity, TotalCost)
SELECT ItemID, 3, TO_DATE('2026-09-25 15:40', 'YYYY-MM-DD HH24:MI'),   30,   30 * UnitCost FROM items WHERE ItemID = 6;
INSERT INTO shipments (ItemID, SupplierID, ShipDate, Quantity, TotalCost)
SELECT ItemID, 1, TO_DATE('2026-10-02 11:20', 'YYYY-MM-DD HH24:MI'),    3,    3 * UnitCost FROM items WHERE ItemID = 8;
INSERT INTO shipments (ItemID, SupplierID, ShipDate, Quantity, TotalCost)
SELECT ItemID, 2, TO_DATE('2026-10-09 13:05', 'YYYY-MM-DD HH24:MI'),    8,    8 * UnitCost FROM items WHERE ItemID = 3;
INSERT INTO shipments (ItemID, SupplierID, ShipDate, Quantity, TotalCost)
SELECT ItemID, 5, TO_DATE('2026-10-20 08:50', 'YYYY-MM-DD HH24:MI'),   25,   25 * UnitCost FROM items WHERE ItemID = 1;
INSERT INTO shipments (ItemID, SupplierID, ShipDate, Quantity, TotalCost)
SELECT ItemID, 4, TO_DATE('2026-10-28 16:10', 'YYYY-MM-DD HH24:MI'),   12,   12 * UnitCost FROM items WHERE ItemID = 7;

-- The Fax Machine can no longer be ordered: marked AFTER its history is loaded.
UPDATE items SET IsDiscontinued = 1 WHERE ItemID = 8;

COMMIT;

COLUMN name         FORMAT A20
COLUMN category     FORMAT A12
COLUMN itemname     FORMAT A20
COLUMN suppliername FORMAT A27
PROMPT === Items after the history load ===
SELECT * FROM items ORDER BY ItemID;

/* ---------------------------------------------------------------------------
   2) Part (d) - functions, each tested with SELECT ... FROM dual
   --------------------------------------------------------------------------- */
PROMPT === d1) Average shipment TotalCost per category ===
SELECT fn_avg_cost_by_category('Electronics') AS avg_electronics,
       fn_avg_cost_by_category('Furniture')   AS avg_furniture,
       fn_avg_cost_by_category('Packaging')   AS avg_packaging,
       fn_avg_cost_by_category('Tools')       AS avg_tools
FROM   dual;

-- A category with no shipments returns 0
SELECT fn_avg_cost_by_category('Toys') AS avg_toys FROM dual;

PROMPT === d2) Total cost of shipments per supplier ===
SELECT fn_total_cost_by_supplier(1) AS supplier_1_delta,
       fn_total_cost_by_supplier(3) AS supplier_3_cairo,
       fn_total_cost_by_supplier(5) AS supplier_5_alex
FROM   dual;

-- Supplier 6 (Sinai Logistics) has no shipments: returns 0
SELECT fn_total_cost_by_supplier(6) AS supplier_6_sinai FROM dual;

PROMPT === d3) Most shipped item by total quantity ===
COLUMN most_shipped_item FORMAT A25
SELECT fn_most_shipped_item AS most_shipped_item FROM dual;

-- Cross-check d3: total quantity per item
SELECT i.ItemID, i.Name, SUM(s.Quantity) AS total_quantity
FROM   shipments s JOIN items i ON i.ItemID = s.ItemID
GROUP  BY i.ItemID, i.Name
ORDER  BY total_quantity DESC, i.ItemID;

/* ---------------------------------------------------------------------------
   3) Part (e) - REGISTER_SHIPMENT: one successful call, then one failing
      call per rule. Each block COMMITs on success (the procedure itself
      never commits) and prints the error on failure.
   --------------------------------------------------------------------------- */
PROMPT === e) Before: Cordless Drill (ItemID 7) ===
SELECT ItemID, Name, UnitCost, StockQuantity, IsDiscontinued FROM items WHERE ItemID = 7;

PROMPT === e) SUCCESS: 30 Cordless Drills from Pyramid Tools Trading ===
BEGIN
    register_shipment(p_item_id => 7, p_supplier_id => 4, p_quantity => 30);
    COMMIT;
END;
/

PROMPT === e) After: stock went from 25 to 55, new shipment with TotalCost = 30 x 95 ===
SELECT ItemID, Name, UnitCost, StockQuantity, IsDiscontinued FROM items WHERE ItemID = 7;
SELECT * FROM shipments WHERE ShipmentID = (SELECT MAX(ShipmentID) FROM shipments);

PROMPT === e) FAIL -20001: Fax Machine (ItemID 8) is discontinued ===
BEGIN
    register_shipment(p_item_id => 8, p_supplier_id => 1, p_quantity => 5);
    COMMIT;
EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK;
        DBMS_OUTPUT.PUT_LINE('Call failed -> ' || SQLERRM);
END;
/

PROMPT === e) FAIL -20002: item 99 does not exist ===
BEGIN
    register_shipment(p_item_id => 99, p_supplier_id => 1, p_quantity => 5);
    COMMIT;
EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK;
        DBMS_OUTPUT.PUT_LINE('Call failed -> ' || SQLERRM);
END;
/

PROMPT === e) FAIL -20003: supplier 99 does not exist ===
BEGIN
    register_shipment(p_item_id => 1, p_supplier_id => 99, p_quantity => 5);
    COMMIT;
EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK;
        DBMS_OUTPUT.PUT_LINE('Call failed -> ' || SQLERRM);
END;
/

PROMPT === e) FAIL -20004: quantity 0 is not allowed ===
BEGIN
    register_shipment(p_item_id => 1, p_supplier_id => 1, p_quantity => 0);
    COMMIT;
EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK;
        DBMS_OUTPUT.PUT_LINE('Call failed -> ' || SQLERRM);
END;
/

-- The same error raised without a handler, exactly as SQL*Plus shows it
EXEC register_shipment(8, 1, 5)

PROMPT === e) Nothing changed for the failed calls: Fax Machine stock is still 5 ===
SELECT ItemID, Name, StockQuantity, IsDiscontinued FROM items WHERE ItemID IN (1, 8) ORDER BY ItemID;

/* ---------------------------------------------------------------------------
   4) Part (f) - report block: Cursor FOR LOOP over one joined query,
      IF / ELSIF / ELSE on the item's state.
   --------------------------------------------------------------------------- */
PROMPT === f) Shipments report ===
DECLARE
    v_label VARCHAR2(20);
BEGIN
    DBMS_OUTPUT.PUT_LINE(
        RPAD('ID', 4)  || RPAD('Item Name', 21)   || RPAD('Category', 13) ||
        RPAD('Supplier Name', 28) || RPAD('Ship Date', 12) ||
        LPAD('Qty', 6) || LPAD('Total Cost', 12)  || '  Item Status');
    DBMS_OUTPUT.PUT_LINE(RPAD('-', 111, '-'));

    FOR r IN (
        SELECT s.ShipmentID,
               i.Name        AS item_name,
               i.Category,
               sp.Name       AS supplier_name,
               s.ShipDate,
               s.Quantity,
               s.TotalCost,
               i.StockQuantity,
               i.IsDiscontinued
        FROM   shipments s
        JOIN   items     i  ON i.ItemID      = s.ItemID
        JOIN   suppliers sp ON sp.SupplierID = s.SupplierID
        ORDER  BY s.ShipmentID
    ) LOOP
        IF r.IsDiscontinued = 1 THEN
            v_label := 'DISCONTINUED ITEM';
        ELSIF r.StockQuantity < 20 THEN
            v_label := 'LOW STOCK';
        ELSE
            v_label := 'IN STOCK';
        END IF;

        DBMS_OUTPUT.PUT_LINE(
            RPAD(r.ShipmentID, 4) ||
            RPAD(r.item_name, 21) ||
            RPAD(r.Category, 13) ||
            RPAD(r.supplier_name, 28) ||
            RPAD(TO_CHAR(r.ShipDate, 'YYYY-MM-DD'), 12) ||
            LPAD(r.Quantity, 6) ||
            LPAD(TO_CHAR(r.TotalCost, 'FM999,990.00'), 12) ||
            '  ' || v_label);
    END LOOP;
END;
/

/* ---------------------------------------------------------------------------
   5) Part (g) - extra query: every supplier with its number of shipments,
      total quantity, total cost and last delivery. LEFT JOIN keeps a
      supplier that has not delivered yet (Sinai Logistics).
   --------------------------------------------------------------------------- */
PROMPT === g) Supplier activity ===
COLUMN supplier_name FORMAT A27
SELECT sp.SupplierID,
       sp.Name                     AS supplier_name,
       COUNT(s.ShipmentID)         AS num_shipments,
       NVL(SUM(s.Quantity), 0)     AS total_quantity,
       NVL(SUM(s.TotalCost), 0)    AS total_cost,
       MAX(s.ShipDate)             AS last_shipment
FROM   suppliers sp
LEFT   JOIN shipments s ON s.SupplierID = sp.SupplierID
GROUP  BY sp.SupplierID, sp.Name
ORDER  BY total_cost DESC, sp.SupplierID;

/* ---------------------------------------------------------------------------
   6) Part (h) - the two views
   --------------------------------------------------------------------------- */
PROMPT === h1) V_SHIPMENTS_DETAILS ===
SELECT * FROM v_shipments_details ORDER BY ShipmentID;

PROMPT === h2) V_SHIPMENTS_SUMMARY ===
SELECT * FROM v_shipments_summary ORDER BY Category;
