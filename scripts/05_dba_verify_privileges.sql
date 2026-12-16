/* =============================================================================
   PROJECT 14 - WAREHOUSE INVENTORY SYSTEM
   Script 05 : DBA view of every privilege granted in part (a)
   -----------------------------------------------------------------------------
   Run as    : SYS AS SYSDBA, inside FREEPDB1 (after scripts 00-04)
               sqlplus sys/<password>@localhost:1521/FREEPDB1 AS SYSDBA
   Shows     : system privileges (with ADMIN OPTION), the role, and object
               privileges (with GRANT OPTION), including the grant USER2
               passed on to MANAGER_USER.
   ========================================================================== */
SET ECHO ON
SET FEEDBACK ON
SET TAB OFF
SET LINESIZE 200
SET PAGESIZE 100

ALTER SESSION SET CONTAINER = FREEPDB1;

COLUMN grantee      FORMAT A14
COLUMN privilege    FORMAT A22
COLUMN admin_option FORMAT A12
COLUMN granted_role FORMAT A14
COLUMN default_role FORMAT A12
COLUMN owner        FORMAT A8
COLUMN table_name   FORMAT A20
COLUMN grantor      FORMAT A10
COLUMN grantable    FORMAT A9
COLUMN username     FORMAT A14
COLUMN account_status   FORMAT A16
COLUMN default_tablespace FORMAT A18

PROMPT === Project users (DBA_USERS) ===
SELECT username, account_status, default_tablespace, created
FROM   dba_users
WHERE  username IN ('MANAGER_USER', 'USER1', 'USER2')
ORDER  BY username;

PROMPT === System privileges (DBA_SYS_PRIVS) ===
SELECT grantee, privilege, admin_option
FROM   dba_sys_privs
WHERE  grantee IN ('MANAGER_ROLE', 'MANAGER_USER', 'USER1', 'USER2')
ORDER  BY grantee, privilege;

PROMPT === Roles (DBA_ROLE_PRIVS) ===
SELECT grantee, granted_role, admin_option, default_role
FROM   dba_role_privs
WHERE  grantee IN ('MANAGER_USER', 'USER1', 'USER2');

PROMPT === Object privileges (DBA_TAB_PRIVS) ===
SELECT grantee, owner, table_name, grantor, privilege, grantable
FROM   dba_tab_privs
WHERE  grantee IN ('MANAGER_ROLE', 'MANAGER_USER', 'USER1', 'USER2')
ORDER  BY grantee, table_name, privilege;

PROMPT === Tablespace quotas (DBA_TS_QUOTAS); -1 = UNLIMITED ===
SELECT username, tablespace_name, max_bytes
FROM   dba_ts_quotas
WHERE  username IN ('USER1', 'USER2')
ORDER  BY username;
