-- Wrong package: schema SYS is not enough without package STANDARD.
CREATE PACKAGE SYS.OTHER AS
  e EXCEPTION;
  PRAGMA EXCEPTION_INIT(e, '-6511');
END;
/
