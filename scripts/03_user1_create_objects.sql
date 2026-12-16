/* =============================================================================
   PROJECT 14 - WAREHOUSE INVENTORY SYSTEM
   Script 03 : USER1 creates every project object, loads the reference data
               and grants USER2 its privileges.
               Part (a) steps 3-4, part (b), and the objects of parts
               (d), (e), (h) and (k).
   -----------------------------------------------------------------------------
   Run as    : USER1
               sqlplus user1/User1_123@localhost:1521/FREEPDB1
   Order     : sequences -> tables -> log table -> reference data -> functions
               -> procedure -> views -> trigger -> grants to USER2.
               Shipments (the transaction table) is left empty: USER2 inserts
               the first rows in script 04.
   Schema    : every listed table and column is kept as given. Nothing was
               added to the given tables; the only extra objects are the
               sequences and the Shipments_LOG table required by part (k).
   ========================================================================== */
SET ECHO ON
SET FEEDBACK ON
SET TAB OFF
SET LINESIZE 200
SET PAGESIZE 100
SET SERVEROUTPUT ON

/* ---------------------------------------------------------------------------
   0) ADMIN OPTION in action: USER1 received CREATE SESSION WITH ADMIN OPTION
      from the Manager, so USER1 can grant it to USER2.
   --------------------------------------------------------------------------- */
GRANT CREATE SESSION TO user2;

/* ---------------------------------------------------------------------------
   1) Sequences: one per table, used as the primary-key DEFAULT.
      NOCACHE keeps the generated IDs gap-free, so the demo IDs used in
      later scripts (Item 1..8, Supplier 1..6) are predictable.
   --------------------------------------------------------------------------- */
CREATE SEQUENCE items_seq         START WITH 1 INCREMENT BY 1 NOCACHE;
CREATE SEQUENCE suppliers_seq     START WITH 1 INCREMENT BY 1 NOCACHE;
CREATE SEQUENCE shipments_seq     START WITH 1 INCREMENT BY 1 NOCACHE;
CREATE SEQUENCE shipments_log_seq START WITH 1 INCREMENT BY 1 NOCACHE;

/* ---------------------------------------------------------------------------
   2) Reference tables
   --------------------------------------------------------------------------- */
CREATE TABLE items (
    ItemID          NUMBER(6)     DEFAULT items_seq.NEXTVAL
                                  CONSTRAINT items_pk PRIMARY KEY,
    Name            VARCHAR2(60)  CONSTRAINT items_name_nn NOT NULL,
    Category        VARCHAR2(30)  CONSTRAINT items_category_nn NOT NULL,
    UnitCost        NUMBER(10,2)  CONSTRAINT items_unitcost_nn NOT NULL,
    StockQuantity   NUMBER(8)     DEFAULT 0
                                  CONSTRAINT items_stock_nn NOT NULL,
    IsDiscontinued  NUMBER(1)     DEFAULT 0
                                  CONSTRAINT items_discont_nn NOT NULL,
    CONSTRAINT items_name_uk      UNIQUE (Name),
    CONSTRAINT items_unitcost_ck  CHECK (UnitCost > 0),
    CONSTRAINT items_stock_ck     CHECK (StockQuantity >= 0),
    CONSTRAINT items_discont_ck   CHECK (IsDiscontinued IN (0, 1))  -- 1 = can no longer be ordered
);

CREATE TABLE suppliers (
    SupplierID      NUMBER(6)     DEFAULT suppliers_seq.NEXTVAL
                                  CONSTRAINT suppliers_pk PRIMARY KEY,
    Name            VARCHAR2(60)  CONSTRAINT suppliers_name_nn NOT NULL,
    Phone           VARCHAR2(20)  CONSTRAINT suppliers_phone_nn NOT NULL,
    CONSTRAINT suppliers_phone_uk UNIQUE (Phone),
    CONSTRAINT suppliers_phone_ck CHECK (REGEXP_LIKE(Phone, '^\+?[0-9 ]{7,20}$'))
);

/* ---------------------------------------------------------------------------
   3) Transaction table: Shipments = inbound deliveries from suppliers.
      Rule TotalCost = Quantity x UnitCost: the procedure computes it, and
      every direct INSERT in these scripts computes it from Items.UnitCost.
   --------------------------------------------------------------------------- */
CREATE TABLE shipments (
    ShipmentID      NUMBER(8)     DEFAULT shipments_seq.NEXTVAL
                                  CONSTRAINT shipments_pk PRIMARY KEY,
    ItemID          NUMBER(6)     CONSTRAINT shipments_item_nn NOT NULL,
    SupplierID      NUMBER(6)     CONSTRAINT shipments_supplier_nn NOT NULL,
    ShipDate        DATE          DEFAULT SYSDATE
                                  CONSTRAINT shipments_shipdate_nn NOT NULL,
    Quantity        NUMBER(8)     CONSTRAINT shipments_qty_nn NOT NULL,
    TotalCost       NUMBER(10,2)  CONSTRAINT shipments_totalcost_nn NOT NULL,
    CONSTRAINT shipments_item_fk     FOREIGN KEY (ItemID)     REFERENCES items (ItemID),
    CONSTRAINT shipments_supplier_fk FOREIGN KEY (SupplierID) REFERENCES suppliers (SupplierID),
    CONSTRAINT shipments_qty_ck       CHECK (Quantity > 0),
    CONSTRAINT shipments_totalcost_ck CHECK (TotalCost > 0),
    CONSTRAINT shipments_shipdate_ck  CHECK (ShipDate >= DATE '2000-01-01')
);

-- Indexes on the foreign keys: used by the joins, and they stop an update of
-- a parent key from locking the whole Shipments table.
CREATE INDEX shipments_item_ix     ON shipments (ItemID);
CREATE INDEX shipments_supplier_ix ON shipments (SupplierID);

/* ---------------------------------------------------------------------------
   4) Log table for part (k): <Transaction table>_LOG
   --------------------------------------------------------------------------- */
CREATE TABLE shipments_log (
    LogID           NUMBER(10)    DEFAULT shipments_log_seq.NEXTVAL
                                  CONSTRAINT shipments_log_pk PRIMARY KEY,
    ShipmentID      NUMBER(8)     CONSTRAINT shipments_log_shipment_nn NOT NULL,
    ActionType      VARCHAR2(6)   CONSTRAINT shipments_log_action_nn NOT NULL,
    ActionTime      TIMESTAMP     DEFAULT SYSTIMESTAMP
                                  CONSTRAINT shipments_log_time_nn NOT NULL,
    CONSTRAINT shipments_log_action_ck CHECK (ActionType IN ('INSERT', 'UPDATE'))
);

/* ---------------------------------------------------------------------------
   5) Reference data
      Items: 4 categories. Initial stock is chosen so the report shows all
      three labels: Fax Machine is marked discontinued in script 06 (after
      its historical shipments are loaded); USB-C Cable and Steel Shelf Unit
      stay below 20 (LOW STOCK); the rest are IN STOCK.
   --------------------------------------------------------------------------- */
-- ItemIDs are assigned 1..8 in this order (comments stay on their own lines:
-- in SQL*Plus a "-- comment" after the ";" stops the ";" ending the statement).
--   1 Laptop Stand, 2 USB-C Cable 1m (low stock), 3 Office Chair,
--   4 Steel Shelf Unit (low stock), 5 Cardboard Box Large, 6 Bubble Wrap Roll,
--   7 Cordless Drill, 8 Fax Machine (discontinued in script 06)
INSERT INTO items (Name, Category, UnitCost, StockQuantity, IsDiscontinued)
VALUES ('Laptop Stand',        'Electronics',  45.00, 120, 0);
INSERT INTO items (Name, Category, UnitCost, StockQuantity, IsDiscontinued)
VALUES ('USB-C Cable 1m',      'Electronics',   6.50,  15, 0);
INSERT INTO items (Name, Category, UnitCost, StockQuantity, IsDiscontinued)
VALUES ('Office Chair',        'Furniture',   180.00,  35, 0);
INSERT INTO items (Name, Category, UnitCost, StockQuantity, IsDiscontinued)
VALUES ('Steel Shelf Unit',    'Furniture',   220.00,  12, 0);
INSERT INTO items (Name, Category, UnitCost, StockQuantity, IsDiscontinued)
VALUES ('Cardboard Box Large', 'Packaging',     1.20, 800, 0);
INSERT INTO items (Name, Category, UnitCost, StockQuantity, IsDiscontinued)
VALUES ('Bubble Wrap Roll',    'Packaging',    14.00,  60, 0);
INSERT INTO items (Name, Category, UnitCost, StockQuantity, IsDiscontinued)
VALUES ('Cordless Drill',      'Tools',        95.00,  25, 0);
INSERT INTO items (Name, Category, UnitCost, StockQuantity, IsDiscontinued)
VALUES ('Fax Machine',         'Electronics', 150.00,   5, 0);

-- SupplierIDs 1..6. Sinai Logistics (6) gets no shipments: it shows
-- fn_total_cost_by_supplier returning 0 and the LEFT JOIN of the part (g) query.
INSERT INTO suppliers (Name, Phone) VALUES ('Delta Electronics Supply',   '+20 2 2345 6701');
INSERT INTO suppliers (Name, Phone) VALUES ('Nile Office Furniture',      '+20 2 2345 6702');
INSERT INTO suppliers (Name, Phone) VALUES ('Cairo Packaging Co.',        '+20 3 4567 8803');
INSERT INTO suppliers (Name, Phone) VALUES ('Pyramid Tools Trading',      '+20 2 3456 7804');
INSERT INTO suppliers (Name, Phone) VALUES ('Alexandria General Imports', '+20 3 5678 9905');
INSERT INTO suppliers (Name, Phone) VALUES ('Sinai Logistics',            '+20 69 360 1106');

COMMIT;

/* ---------------------------------------------------------------------------
   6) Functions - part (d)
      Totals and averages return 0 when nothing matches (NVL).
   --------------------------------------------------------------------------- */

-- d1) Average shipment TotalCost for a given Item Category (case-insensitive)
CREATE OR REPLACE FUNCTION fn_avg_cost_by_category (
    p_category IN items.Category%TYPE
) RETURN NUMBER
AS
    v_avg NUMBER;
BEGIN
    SELECT NVL(ROUND(AVG(s.TotalCost), 2), 0)
    INTO   v_avg
    FROM   shipments s
    JOIN   items i ON i.ItemID = s.ItemID
    WHERE  UPPER(i.Category) = UPPER(TRIM(p_category));

    RETURN v_avg;
END fn_avg_cost_by_category;
/
SHOW ERRORS

-- d2) Total cost of all shipments from a given Supplier
CREATE OR REPLACE FUNCTION fn_total_cost_by_supplier (
    p_supplier_id IN suppliers.SupplierID%TYPE
) RETURN NUMBER
AS
    v_total NUMBER;
BEGIN
    SELECT NVL(SUM(s.TotalCost), 0)
    INTO   v_total
    FROM   shipments s
    WHERE  s.SupplierID = p_supplier_id;

    RETURN v_total;
END fn_total_cost_by_supplier;
/
SHOW ERRORS

-- d3) Most shipped Item by total quantity; returns the item Name.
--     Ties go to the smallest ItemID. Returns NULL when there are no shipments.
CREATE OR REPLACE FUNCTION fn_most_shipped_item
RETURN VARCHAR2
AS
    v_name items.Name%TYPE;
BEGIN
    SELECT i.Name
    INTO   v_name
    FROM   shipments s
    JOIN   items i ON i.ItemID = s.ItemID
    GROUP  BY i.ItemID, i.Name
    ORDER  BY SUM(s.Quantity) DESC, i.ItemID ASC
    FETCH FIRST 1 ROW ONLY;

    RETURN v_name;
EXCEPTION
    WHEN NO_DATA_FOUND THEN
        RETURN NULL;
END fn_most_shipped_item;
/
SHOW ERRORS

/* ---------------------------------------------------------------------------
   7) Stored procedure - part (e)
      Every rule stops with its own error code:
        -20004  quantity missing, not positive, or not a whole number
        -20002  item does not exist
        -20001  item is discontinued (IsDiscontinued = 1)
        -20003  supplier does not exist
      On success: inserts the shipment (ShipDate = SYSDATE,
      TotalCost = quantity x UnitCost) and adds p_quantity to StockQuantity.
      It does NOT commit: the calling block decides.
   --------------------------------------------------------------------------- */
CREATE OR REPLACE PROCEDURE register_shipment (
    p_item_id     IN shipments.ItemID%TYPE,
    p_supplier_id IN shipments.SupplierID%TYPE,
    p_quantity    IN shipments.Quantity%TYPE
)
AS
    v_item_name      items.Name%TYPE;
    v_unit_cost      items.UnitCost%TYPE;
    v_discontinued   items.IsDiscontinued%TYPE;
    v_supplier_count NUMBER;
    v_shipment_id    shipments.ShipmentID%TYPE;
    v_total_cost     shipments.TotalCost%TYPE;
BEGIN
    -- Rule: a positive whole quantity
    IF p_quantity IS NULL OR p_quantity <= 0 OR p_quantity <> TRUNC(p_quantity) THEN
        RAISE_APPLICATION_ERROR(-20004,
            'Invalid quantity (' || NVL(TO_CHAR(p_quantity), 'NULL') ||
            '): it must be a whole number greater than 0.');
    END IF;

    -- Rule: the item exists. FOR UPDATE locks the item row, so the stock
    -- increase below cannot be lost to a concurrent call.
    BEGIN
        SELECT Name, UnitCost, IsDiscontinued
        INTO   v_item_name, v_unit_cost, v_discontinued
        FROM   items
        WHERE  ItemID = p_item_id
        FOR UPDATE;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            RAISE_APPLICATION_ERROR(-20002,
                'Item ' || NVL(TO_CHAR(p_item_id), 'NULL') || ' does not exist.');
    END;

    -- Rule: the item can still be ordered
    IF v_discontinued = 1 THEN
        RAISE_APPLICATION_ERROR(-20001,
            'Item ' || p_item_id || ' (' || v_item_name ||
            ') is discontinued and can no longer be ordered.');
    END IF;

    -- Rule: the supplier exists
    SELECT COUNT(*)
    INTO   v_supplier_count
    FROM   suppliers
    WHERE  SupplierID = p_supplier_id;

    IF v_supplier_count = 0 THEN
        RAISE_APPLICATION_ERROR(-20003,
            'Supplier ' || NVL(TO_CHAR(p_supplier_id), 'NULL') || ' does not exist.');
    END IF;

    -- All rules passed: record the shipment and receive the stock
    v_total_cost := p_quantity * v_unit_cost;

    INSERT INTO shipments (ItemID, SupplierID, ShipDate, Quantity, TotalCost)
    VALUES (p_item_id, p_supplier_id, SYSDATE, p_quantity, v_total_cost)
    RETURNING ShipmentID INTO v_shipment_id;

    UPDATE items
    SET    StockQuantity = StockQuantity + p_quantity
    WHERE  ItemID = p_item_id;

    DBMS_OUTPUT.PUT_LINE('Shipment ' || v_shipment_id || ' registered: ' ||
                         p_quantity || ' x ' || v_item_name ||
                         ' = ' || TO_CHAR(v_total_cost, 'FM999,999,990.00') ||
                         '. Stock increased by ' || p_quantity || '.');
END register_shipment;
/
SHOW ERRORS

/* ---------------------------------------------------------------------------
   8) Views - part (h)
   --------------------------------------------------------------------------- */
CREATE OR REPLACE VIEW v_shipments_details AS
SELECT s.ShipmentID,
       s.ShipDate,
       s.ItemID,
       i.Name       AS ItemName,
       i.Category,
       s.SupplierID,
       sp.Name      AS SupplierName,
       s.Quantity,
       s.TotalCost
FROM   shipments s
JOIN   items     i  ON i.ItemID      = s.ItemID
JOIN   suppliers sp ON sp.SupplierID = s.SupplierID;

CREATE OR REPLACE VIEW v_shipments_summary AS
SELECT i.Category,
       COUNT(s.ShipmentID) AS NumShipments,
       SUM(s.Quantity)     AS TotalQuantity,
       SUM(s.TotalCost)    AS TotalCost
FROM   shipments s
JOIN   items     i ON i.ItemID = s.ItemID
GROUP  BY i.Category;

/* ---------------------------------------------------------------------------
   9) Trigger - part (k)
      Runs with USER1's rights, so USER2's inserts and updates are logged
      although USER2 has no privilege on Shipments_LOG.
   --------------------------------------------------------------------------- */
CREATE OR REPLACE TRIGGER trg_shipments_log
AFTER INSERT OR UPDATE ON shipments
FOR EACH ROW
BEGIN
    IF INSERTING THEN
        INSERT INTO shipments_log (ShipmentID, ActionType)
        VALUES (:NEW.ShipmentID, 'INSERT');
    ELSIF UPDATING THEN
        INSERT INTO shipments_log (ShipmentID, ActionType)
        VALUES (:NEW.ShipmentID, 'UPDATE');
    END IF;
END;
/
SHOW ERRORS

/* ---------------------------------------------------------------------------
   10) Object privileges for USER2 - part (a), step 4
   --------------------------------------------------------------------------- */
-- SELECT on every project table; on Items WITH GRANT OPTION (demonstrated in script 04)
GRANT SELECT ON items     TO user2 WITH GRANT OPTION;
GRANT SELECT ON suppliers TO user2;
GRANT SELECT ON shipments TO user2;

-- Data entry on the transaction table
GRANT INSERT, UPDATE ON shipments TO user2;

-- ShipmentID's DEFAULT is SHIPMENTS_SEQ.NEXTVAL, and Oracle checks the
-- sequence privilege of the user who inserts: without this grant USER2's
-- INSERT fails with ORA-00942 on USER1.SHIPMENTS_SEQ.
GRANT SELECT ON shipments_seq TO user2;

-- UPDATE on the reference table, needed for the deadlock demo (part j)
GRANT UPDATE ON items TO user2;

-- Run the stored procedure
GRANT EXECUTE ON register_shipment TO user2;

/* ---------------------------------------------------------------------------
   11) Verify in the data dictionary
   --------------------------------------------------------------------------- */
COLUMN object_name  FORMAT A26
COLUMN object_type  FORMAT A12
COLUMN status       FORMAT A8
COLUMN username     FORMAT A10
COLUMN privilege    FORMAT A20
COLUMN admin_option FORMAT A12
COLUMN grantee      FORMAT A10
COLUMN table_name   FORMAT A20
COLUMN grantor      FORMAT A10
COLUMN grantable    FORMAT A9

PROMPT === Objects owned by USER1 (USER_OBJECTS) ===
SELECT object_name, object_type, status
FROM   user_objects
ORDER  BY object_type, object_name;

PROMPT === USER1 system privileges (USER_SYS_PRIVS) - note ADMIN_OPTION on CREATE SESSION ===
SELECT username, privilege, admin_option
FROM   user_sys_privs
ORDER  BY privilege;

PROMPT === Object privileges USER1 granted (USER_TAB_PRIVS_MADE) ===
-- grantee <> 'PUBLIC' skips the automatic INHERIT PRIVILEGES row on USER1 itself.
SELECT grantee, table_name, privilege, grantable
FROM   user_tab_privs_made
WHERE  grantee <> 'PUBLIC'
ORDER  BY table_name, privilege;

-- Constraint types: P = primary key, R = foreign key, U = unique, C = check / NOT NULL
COLUMN constraint_name FORMAT A26
COLUMN constraint_type FORMAT A4 HEADING 'TYPE'
COLUMN columns         FORMAT A22
COLUMN rule            FORMAT A55
PROMPT === Constraints on the project tables (USER_CONSTRAINTS, USER_CONS_COLUMNS) ===
SELECT c.table_name,
       c.constraint_name,
       c.constraint_type,
       (SELECT LISTAGG(cc.column_name, ', ') WITHIN GROUP (ORDER BY cc.position)
        FROM   user_cons_columns cc
        WHERE  cc.constraint_name = c.constraint_name) AS columns,
       CASE c.constraint_type
           WHEN 'R' THEN 'references ' || (SELECT p.table_name FROM user_constraints p
                                           WHERE p.constraint_name = c.r_constraint_name)
           WHEN 'C' THEN c.search_condition_vc
       END AS rule
FROM   user_constraints c
WHERE  c.table_name IN ('ITEMS', 'SUPPLIERS', 'SHIPMENTS', 'SHIPMENTS_LOG')
ORDER  BY CASE c.table_name WHEN 'ITEMS' THEN 1 WHEN 'SUPPLIERS' THEN 2
                            WHEN 'SHIPMENTS' THEN 3 ELSE 4 END,
          DECODE(c.constraint_type, 'P', 1, 'R', 2, 'U', 3, 4),
          c.constraint_name;

COLUMN sequence_name FORMAT A20
PROMPT === Sequences (USER_SEQUENCES) ===
SELECT sequence_name, min_value, increment_by, cache_size, last_number
FROM   user_sequences
ORDER  BY sequence_name;

COLUMN name     FORMAT A27
COLUMN category FORMAT A12
COLUMN phone    FORMAT A16
PROMPT === Reference data ===
SELECT * FROM items     ORDER BY ItemID;
SELECT * FROM suppliers ORDER BY SupplierID;
