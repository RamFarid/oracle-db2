/* =============================================================================
   PROJECT 14 - WAREHOUSE INVENTORY SYSTEM
   Script 08c : Blocking demo - SESSION C (the observer)           Part (i)
   -----------------------------------------------------------------------------
   Run as     : MANAGER_USER (it can read V$SESSION through MANAGER_ROLE)
                sqlplus manager_user/Manager_123@localhost:1521/FREEPDB1
   Order      : 08a STEP 1  ->  08b STEP 2  ->  08c STEP 3  ->  08a STEP 4
   Run STEP 3 while Session B is still hanging.
   ========================================================================== */
SET TAB OFF
SET LINESIZE 200
SET PAGESIZE 100
COLUMN username         FORMAT A10
COLUMN event            FORMAT A30
COLUMN session_role     FORMAT A30
COLUMN waiting_user     FORMAT A12
COLUMN blocking_user    FORMAT A13

-- STEP 3a: both sessions, labelled BLOCKER / WAITING
SELECT s.username,
       s.sid,
       s.serial#,
       s.event,
       s.blocking_session,
       s.seconds_in_wait,
       CASE
           WHEN s.blocking_session IS NOT NULL
               THEN 'WAITING (blocked by SID ' || s.blocking_session || ')'
           WHEN EXISTS (SELECT 1 FROM v$session w WHERE w.blocking_session = s.sid)
               THEN 'BLOCKER'
           ELSE 'not involved'
       END AS session_role
FROM   v$session s
WHERE  s.username IN ('USER1', 'USER2')
ORDER  BY s.blocking_session NULLS FIRST, s.sid;

-- STEP 3b: one row per waiting session, paired with its blocker
SELECT w.username  AS waiting_user,
       w.sid       AS waiting_sid,
       w.serial#   AS waiting_serial,
       w.event,
       b.username  AS blocking_user,
       b.sid       AS blocking_sid,
       b.serial#   AS blocking_serial
FROM   v$session w
JOIN   v$session b ON b.sid = w.blocking_session
WHERE  w.blocking_session IS NOT NULL;

-- Now go back to Session A (08a) and run STEP 4 (COMMIT).
-- Re-running STEP 3a afterwards shows no BLOCKER / WAITING rows any more.
