-- Quoted package names keep exact Oracle case: "standard" is not STANDARD.
CREATE PACKAGE SYS."standard" AS
  e EXCEPTION;
  PRAGMA EXCEPTION_INIT(e, '-6511');
END;
/
