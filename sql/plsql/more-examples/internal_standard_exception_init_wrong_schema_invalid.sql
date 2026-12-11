-- Wrong schema: only the protected SYS.STANDARD specification is in scope.
CREATE PACKAGE APP.STANDARD AS
  e EXCEPTION;
  PRAGMA EXCEPTION_INIT(e, '-6511');
END;
/
