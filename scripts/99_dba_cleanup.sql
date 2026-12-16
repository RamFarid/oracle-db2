/* =============================================================================
   PROJECT 14 - WAREHOUSE INVENTORY SYSTEM
   Script 99 : Remove everything the project created, to run it again from 00
   -----------------------------------------------------------------------------
   Run as    : SYS AS SYSDBA, inside FREEPDB1
               sqlplus sys/<password>@localhost:1521/FREEPDB1 AS SYSDBA
   Warning   : drops USER1's tables and data. Disconnect every USER1, USER2
               and MANAGER_USER session first (otherwise ORA-01940).
   ========================================================================== */
SET ECHO ON
SET FEEDBACK ON

ALTER SESSION SET CONTAINER = FREEPDB1;

DROP USER user2        CASCADE;
DROP USER user1        CASCADE;
DROP USER manager_user CASCADE;
DROP ROLE manager_role;
