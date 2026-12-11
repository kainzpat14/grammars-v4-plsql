-- A quoted sign does not admit whitespace or a plus sign.
CREATE PACKAGE SYS.STANDARD AS
  e EXCEPTION;
  PRAGMA EXCEPTION_INIT(e, '- 6511');
END;
/
