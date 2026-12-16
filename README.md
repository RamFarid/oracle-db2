# Project 14 — Warehouse Inventory System (Oracle)

Database 2 practical project, 12 marks, parts (a)–(k).
Spec: `Database-2_Projects_Ideas_Rules.pdf`, General Rules on pp. 1–3 and Project 14 on pp. 26–27.

**Team 71** · Instructor / TA: Eng. Hagar · Discussion: 1:15 PM (see `Final_Cover_Sheet.pdf`)

| # | ID (Ebn El-Haitham) | Name |
|---|---|---|
| 1 | 212400007 | ابانوب باسم ميخائيل حشمت |
| 2 | 212400228 | بيتر نمر يوسف تاوضروس |
| 3 | 212400243 | جان جورج يوسف تادرس |
| 4 | 212400416 | رام فريد توفيق عبدالملاك |
| 5 | 212400704 | مارتن جورج مملوك فخري |
| 6 | 212401205 | فادي أسامة حلمي عجبان |

## Environment

| | |
|---|---|
| Database | Oracle AI Database 26ai Free (23.26.4), installed in `E:\app\Oracle` |
| Container | Pluggable database **FREEPDB1** (never `CDB$ROOT`) |
| Connect string | `localhost:1521/FREEPDB1` |
| Clients | SQL*Plus or SQL Developer |

| Account | Password | Role in the project |
|---|---|---|
| `SYS` | in `_installer\LOCAL_DB_PASSWORD.txt` (also SYSTEM, PDBADMIN) | DBA (scripts 00, 05, 99) |
| `MANAGER_USER` | `Manager_123` | Manager, holds `MANAGER_ROLE` |
| `USER1` | `User1_123` | Owner of every project object |
| `USER2` | `User2_123` | Data entry |

These are throwaway passwords for a local course database.

## Schema

The transaction table is **Shipments** (inbound deliveries from suppliers).

```
ITEMS (ItemID PK, Name UK, Category, UnitCost, StockQuantity, IsDiscontinued 0/1)
SUPPLIERS (SupplierID PK, Name, Phone UK)
SHIPMENTS (ShipmentID PK, ItemID FK→ITEMS, SupplierID FK→SUPPLIERS, ShipDate, Quantity, TotalCost)
SHIPMENTS_LOG (LogID PK, ShipmentID, ActionType 'INSERT'/'UPDATE', ActionTime TIMESTAMP)
```

- All given tables and columns are kept unchanged. The only additions are the four sequences (`ITEMS_SEQ`, `SUPPLIERS_SEQ`, `SHIPMENTS_SEQ`, `SHIPMENTS_LOG_SEQ`, used as primary-key defaults) and `SHIPMENTS_LOG`, which part (k) requires. Two indexes on the Shipments foreign keys support the joins.
- Constraints: `UnitCost > 0`, `StockQuantity >= 0`, `IsDiscontinued IN (0,1)`, `Quantity > 0`, `TotalCost > 0`, `ShipDate >= 2000-01-01`, `ActionType IN ('INSERT','UPDATE')`, `UNIQUE` on item name and supplier phone, plus a phone format check. Money is `NUMBER(10,2)`, Phone is `VARCHAR2`, dates are `DATE`.
- Grants beyond the rules' list: `SELECT` on `SHIPMENTS_SEQ` to USER2. `ShipmentID` defaults to `SHIPMENTS_SEQ.NEXTVAL`, and Oracle checks the inserting user's privilege on that sequence (without it: ORA-00942).
- There is no Status column, so the report labels a row by the item's state.
- `TotalCost = Quantity × UnitCost`. The procedure computes it, and every direct insert in the scripts computes it from `Items.UnitCost`.
- Sample data: 8 items in 4 categories and 6 suppliers. Fax Machine is marked discontinued after its two historical shipments are loaded. USB-C Cable and Steel Shelf Unit stay below 20 in stock. Sinai Logistics has no shipments, which shows the "0 when nothing matches" rule.

## Run order

Run each script while connected as the account shown. In SQL Developer, open the file in a worksheet on that connection and press **F5** (Run Script). In SQL*Plus, use the command in the table.

| # | Script | Connect as | Parts |
|---|---|---|---|
| 00 | `scripts/00_dba_create_manager.sql` | SYS | a (step 1) |
| 01 | `scripts/01_manager_create_users.sql` | MANAGER_USER | a (step 2) |
| 02 | `scripts/02_manager_alter_user2.sql` | MANAGER_USER | c |
| 03 | `scripts/03_user1_create_objects.sql` | USER1 | a (steps 3–4), b; objects of d, e, h, k |
| 04 | `scripts/04_user2_insert_shipments.sql` | USER2 | a (step 5), GRANT OPTION demo |
| 05 | `scripts/05_dba_verify_privileges.sql` | SYS | a (data-dictionary check) |
| 06 | `scripts/06_user1_tests_and_report.sql` | USER1 | d, e, f, g, h |
| 07 | `scripts/07_user1_trigger_demo.sql` | USER1 | k |
| 08 | `scripts/08a/08b/08c_blocking_*.sql` | USER1 / USER2 / MANAGER_USER | i (interactive) |
| 09 | `scripts/09a/09b_deadlock_*.sql` | USER1 / USER2 | j (interactive) |
| 99 | `scripts/99_dba_cleanup.sql` | SYS | drops everything so you can start again |

SQL*Plus, from the `Project` folder:

```powershell
sqlplus sys/<password>@localhost:1521/FREEPDB1 as sysdba "@scripts/00_dba_create_manager.sql"
```

```powershell
sqlplus manager_user/Manager_123@localhost:1521/FREEPDB1 "@scripts/01_manager_create_users.sql"
```

…and so on: `@scripts/02…` as MANAGER_USER, `03` as USER1, `04` as USER2, `05` as SYS, then `06` and `07` as USER1.

### Part (i): blocking, in three windows

1. **08a**, USER1, STEP 1: update shipment 1 and do not commit.
2. **08b**, USER2, STEP 2: update the same row. The statement hangs.
3. **08c**, MANAGER_USER, STEP 3: V$SESSION shows both sessions (USERNAME, SID, SERIAL#, EVENT = `enq: TX - row lock contention`, BLOCKING_SESSION), labelled BLOCKER and WAITING.
4. **08a**, STEP 4: `COMMIT`. Session B's update completes. Then run **08b** STEP 5.

### Part (j): deadlock, in two windows

1. **09a**, USER1, STEP 1: lock shipment 2 (row A).
2. **09b**, USER2, STEP 2: lock item 6 (row R).
3. **09a**, STEP 3: ask for row R. It waits.
4. **09b**, STEP 4: ask for row A. Within a few seconds USER1 gets `ORA-00060: deadlock detected while waiting for resource`.
5. **09a**, STEP 5: `ROLLBACK`. USER2's STEP 4 then completes.
6. **09b**, STEP 6: `ROLLBACK`.

## Recorded output

`output/` holds the real output of every script, from a clean run on this machine (Oracle 23.26.4, 2026-12-16). The blocking and deadlock demos (08a–c, 09a–b) were run as live concurrent sessions, so the files show the actual SIDs, the `enq: TX - row lock contention` wait and the `ORA-00060` error. Those files show the same statements as the scripts, with timing prompts added. If you rerun everything, the SIDs, SERIAL#s and timestamps will differ.

## Where each part is

| Part | Marks | Where |
|---|---|---|
| a | 2 | 00, 01, 03 (§0, §10, §11), 04, 05: system and object privileges, ADMIN OPTION (USER1 → USER2 `CREATE SESSION`), GRANT OPTION (USER2 → MANAGER_USER `SELECT ON items`, and the refused grant on `suppliers`) |
| b | 1 | 03 §1–§5; constraint and sequence listing in 03 §11 |
| c | 0.5 | 02 |
| d | 1.5 | 03 §6 (`FN_AVG_COST_BY_CATEGORY`, `FN_TOTAL_COST_BY_SUPPLIER`, `FN_MOST_SHIPPED_ITEM`); tests in 06 §2 |
| e | 1.5 | 03 §7 (`REGISTER_SHIPMENT`); tests in 06 §3 |
| f | 1 | 06 §4 |
| g | 0.5 | 06 §5 |
| h | 1 | 03 §8 (`V_SHIPMENTS_DETAILS`, `V_SHIPMENTS_SUMMARY`); output in 06 §6 |
| i | 1 | 08a, 08b, 08c |
| j | 1 | 09a, 09b |
| k | 1 | 03 §9 (`TRG_SHIPMENTS_LOG`); demo in 07 |

### REGISTER_SHIPMENT error codes

| Code | Rule |
|---|---|
| -20001 | Item is discontinued (`IsDiscontinued = 1`) |
| -20002 | Item does not exist |
| -20003 | Supplier does not exist |
| -20004 | Quantity is missing, not above 0, or not a whole number |

The procedure never commits. The calling block commits on success.
