-- Unqualified STANDARD is ambiguous and remains ordinary; quoted codes stay rejected.
CREATE PACKAGE STANDARD AS
  e EXCEPTION;
  PRAGMA EXCEPTION_INIT(e, '-6511');
END;
/
