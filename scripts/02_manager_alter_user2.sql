/* =============================================================================
   PROJECT 14 - WAREHOUSE INVENTORY SYSTEM
   Script 02 : ALTER USER on USER2, then show this session's identity  Part (c)
   -----------------------------------------------------------------------------
   Run as    : MANAGER_USER
               sqlplus manager_user/Manager_123@localhost:1521/FREEPDB1
   Notes     : USER2 is locked and then unlocked again (it must not stay locked),
               and its quota is changed. While it is locked, a login as USER2
               fails with ORA-28000: The account is locked.
   ========================================================================== */
SET ECHO ON
SET FEEDBACK ON
SET TAB OFF
SET LINESIZE 200
SET PAGESIZE 100

-- 1) Lock the account
ALTER USER user2 ACCOUNT LOCK;

-- (Optional, in another window while it is locked:
--    sqlplus user2/User2_123@localhost:1521/FREEPDB1
--    ERROR: ORA-28000: The account is locked.)

-- 2) Unlock it again, so USER2 can work in the next scripts
ALTER USER user2 ACCOUNT UNLOCK;

-- 3) Change USER2's quota on its default tablespace
ALTER USER user2 QUOTA 10M ON users;

-- 4) Current session's username, SID and SERIAL#
COLUMN username FORMAT A15
PROMPT === Current Manager session (V$SESSION) ===
SELECT username, sid, serial#
FROM   v$session
WHERE  sid = SYS_CONTEXT('USERENV', 'SID');
