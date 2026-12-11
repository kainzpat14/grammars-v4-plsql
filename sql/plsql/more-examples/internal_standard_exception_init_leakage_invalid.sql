-- No context leakage: a protected annotation does not enable later ordinary packages.
CREATE PACKAGE SYS.STANDARD AS
  e EXCEPTION;
  PRAGMA EXCEPTION_INIT(e, '-6511');
END;
/
CREATE PACKAGE APP.ORDINARY AS
  f EXCEPTION;
  PRAGMA EXCEPTION_INIT(f, '-6511');
END;
/
