-- Only a bounded negative integer is accepted, not a decimal string.
CREATE PACKAGE SYS.STANDARD AS
  e EXCEPTION;
  PRAGMA EXCEPTION_INIT(e, '-65.11');
END;
/
