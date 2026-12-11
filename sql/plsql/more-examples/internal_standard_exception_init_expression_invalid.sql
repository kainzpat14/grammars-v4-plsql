-- Only a single negative literal token is allowed, not a string expression.
CREATE PACKAGE SYS.STANDARD AS
  e EXCEPTION;
  PRAGMA EXCEPTION_INIT(e, '-6511' || '');
END;
/
