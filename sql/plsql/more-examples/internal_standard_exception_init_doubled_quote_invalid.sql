-- A doubled quote after the digits makes the string malformed.
CREATE PACKAGE SYS.STANDARD AS
  e EXCEPTION;
  PRAGMA EXCEPTION_INIT(e, '-6511''x');
END;
/
