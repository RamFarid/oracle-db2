/* =============================================================================
   PROJECT 14 - WAREHOUSE INVENTORY SYSTEM
   Script 01 : Manager creates USER1 (owner) and USER2 (data entry)
                                                                Part (a), step 2
   -----------------------------------------------------------------------------
   Run as    : MANAGER_USER
               sqlplus manager_user/Manager_123@localhost:1521/FREEPDB1
   Notes     : The Manager's privileges come from MANAGER_ROLE. That is enough
               here because these are plain SQL statements.
               USER1 gets its privileges DIRECTLY, not through a role, because
               privileges received through a role are disabled inside stored
               PL/SQL (functions, procedures, triggers) that USER1 will own.
   ========================================================================== */
SET ECHO ON
SET FEEDBACK ON
SET TAB OFF
SET LINESIZE 200
SET PAGESIZE 100

-- What this session can do (it comes from MANAGER_ROLE)
COLUMN role      FORMAT A20
COLUMN privilege FORMAT A30
PROMPT === Roles enabled in this session ===
SELECT role FROM session_roles;
PROMPT === System privileges available in this session ===
SELECT privilege FROM session_privs ORDER BY privilege;

-- 1) Create the two project users
CREATE USER user1 IDENTIFIED BY User1_123 DEFAULT TABLESPACE users;
CREATE USER user2 IDENTIFIED BY User2_123 DEFAULT TABLESPACE users;

-- 2) System privileges for USER1, granted directly.
--    WITH ADMIN OPTION lets USER1 pass CREATE SESSION on to USER2 (script 03).
GRANT CREATE SESSION TO user1 WITH ADMIN OPTION;

GRANT CREATE TABLE, CREATE SEQUENCE, CREATE VIEW,
      CREATE PROCEDURE, CREATE TRIGGER
TO    user1;

-- 3) Space for USER1's tables in its default tablespace
ALTER USER user1 QUOTA UNLIMITED ON users;

-- USER2 receives CREATE SESSION from USER1 (ADMIN OPTION demo) and object
-- privileges from USER1 (GRANT OPTION demo), so nothing more is granted here.
