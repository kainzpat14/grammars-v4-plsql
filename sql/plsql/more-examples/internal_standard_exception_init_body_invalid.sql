-- Package bodies are ordinary compilation units, not the protected specification.
CREATE PACKAGE BODY SYS.STANDARD AS
  e EXCEPTION;
  PRAGMA EXCEPTION_INIT(e, '-6511');
END;
/
