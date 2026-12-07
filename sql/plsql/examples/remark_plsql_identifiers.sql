-- REM/REMARK identifiers must stay visible after internal PL/SQL semicolons.
<<remark_block>>
DECLARE
rem NUMBER;
remark NUMBER;
BEGIN
NULL;
rem := 1;
remark := 2;
END;
/

REM standalone SQL*Plus comment after an anonymous block
CREATE OR REPLACE PROCEDURE remark_proc IS
rem NUMBER;
remark NUMBER;
BEGIN
NULL;
rem := 3;
remark := 4;
END;
/

REMARK standalone SQL*Plus comment after a stored procedure
CREATE OR REPLACE PACKAGE BODY remark_pkg IS
  PROCEDURE nested_remark IS
  BEGIN
    NULL;
    rem := 5;
    remark := 6;
  END;
BEGIN
  NULL;
  rem := 7;
  remark := 8;
END remark_pkg;
/

REM standalone SQL*Plus comment after a nested package body
CREATE OR REPLACE PROCEDURE remark_call_spec AS LANGUAGE C
  LIBRARY c_utils
  NAME "remark_call_spec";
/

REM standalone SQL*Plus comment after a PL/SQL block
REMARK another standalone SQL*Plus comment
CREATE TABLE IF NOT EXISTS remark_ddl (id NUMBER);
REM standalone SQL*Plus comment after SQL DDL
ALTER DATABASE BEGIN BACKUP;
REM standalone SQL*Plus comment after SQL containing BEGIN
SELECT rem, remark FROM dual;
REM standalone SQL*Plus comment after SQL DML
