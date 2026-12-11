-- Quoted negatives are bounded ASCII digits only, not exponent notation.
CREATE PACKAGE SYS.STANDARD AS
  e EXCEPTION;
  PRAGMA EXCEPTION_INIT(e, '-6e3');
END;
/
