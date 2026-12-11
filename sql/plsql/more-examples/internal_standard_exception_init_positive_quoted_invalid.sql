-- Quoted positive strings are not negative annotations.
CREATE PACKAGE SYS.STANDARD AS
  e EXCEPTION;
  PRAGMA EXCEPTION_INIT(e, '6511');
END;
/
