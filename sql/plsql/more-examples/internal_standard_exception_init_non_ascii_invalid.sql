-- Quoted negatives are ASCII digits only; non-ASCII digits are rejected.
CREATE PACKAGE SYS.STANDARD AS
  e EXCEPTION;
  PRAGMA EXCEPTION_INIT(e, '-６５１１');
END;
/
