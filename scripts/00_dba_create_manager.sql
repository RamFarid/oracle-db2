/* =============================================================================
   PROJECT 14 - WAREHOUSE INVENTORY SYSTEM
   Script 00 : DBA creates MANAGER_ROLE and MANAGER_USER       Part (a), step 1
   -----------------------------------------------------------------------------
   Run as    : SYS AS SYSDBA, inside the pluggable database FREEPDB1
               sqlplus sys/<password>@localhost:1521/FREEPDB1 AS SYSDBA
               (or in SQL Developer: a SYS connection, role SYSDBA,
                service name FREEPDB1)
   Why a PDB : on 12c+ users created in CDB$ROOT are common users and must be
               named C##..., so everything in this project lives in FREEPDB1.
   ========================================================================== */
SET ECHO ON
SET FEEDBACK ON
SET TAB OFF
SET LINESIZE 200
SET PAGESIZE 100

-- If you logged in with "sqlplus / as sysdba" you are in CDB$ROOT: move to the PDB.
ALTER SESSION SET CONTAINER = FREEPDB1;
SHOW CON_NAME

-- 1) The custom role holding the Manager's system privileges
CREATE ROLE manager_role;

GRANT CREATE SESSION, CREATE USER, ALTER USER, GRANT ANY PRIVILEGE TO manager_role;

-- Object privilege on the dynamic performance view behind V$SESSION
-- (V$SESSION is a public synonym for SYS.V_$SESSION).
GRANT SELECT ON SYS.V_$SESSION TO manager_role;

-- 2) The Manager account, receiving the role
CREATE USER manager_user IDENTIFIED BY Manager_123;

GRANT manager_role TO manager_user;

-- 3) Verify in the data dictionary
COLUMN grantee      FORMAT A15
COLUMN privilege    FORMAT A25
COLUMN admin_option FORMAT A12
COLUMN owner        FORMAT A8
COLUMN table_name   FORMAT A12
COLUMN granted_role FORMAT A15
COLUMN default_role FORMAT A12

PROMPT === System privileges held by MANAGER_ROLE (DBA_SYS_PRIVS) ===
SELECT grantee, privilege, admin_option
FROM   dba_sys_privs
WHERE  grantee = 'MANAGER_ROLE'
ORDER  BY privilege;

PROMPT === Object privileges held by MANAGER_ROLE (DBA_TAB_PRIVS) ===
SELECT grantee, owner, table_name, privilege
FROM   dba_tab_privs
WHERE  grantee = 'MANAGER_ROLE';

PROMPT === Roles granted to MANAGER_USER (DBA_ROLE_PRIVS) ===
SELECT grantee, granted_role, admin_option, default_role
FROM   dba_role_privs
WHERE  grantee = 'MANAGER_USER';
