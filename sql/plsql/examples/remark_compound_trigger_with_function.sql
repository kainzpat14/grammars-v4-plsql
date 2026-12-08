-- Column-zero REM/REMARK identifiers in compound triggers and WITH routines.
CREATE OR REPLACE TRIGGER demo_trigger
FOR INSERT ON demo_table
COMPOUND TRIGGER
n NUMBER;
rem NUMBER;
remark NUMBER;
BEFORE STATEMENT IS
BEGIN
NULL;
rem := 2;
remark := 1;
END BEFORE STATEMENT;
END demo_trigger;
/

REMARK genuine SQL*Plus comment after a compound trigger
WITH FUNCTION demo_fn RETURN NUMBER IS
n NUMBER;
rem NUMBER;
remark NUMBER;
BEGIN
NULL;
rem := 2;
remark := 1;
RETURN remark;
END;
SELECT demo_fn() FROM dual;
/

WITH function AS (SELECT 1 n FROM dual) SELECT n FROM function;
REM standalone SQL*Plus comment after ordinary WITH CTE named function
