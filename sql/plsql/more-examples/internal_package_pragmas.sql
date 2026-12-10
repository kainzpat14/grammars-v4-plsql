-- Oracle-internal package specification pragmas.
CREATE PACKAGE internal_pragmas_pkg AS
  PROCEDURE p;
  PRAGMA SUPPLEMENTAL_LOG_DATA(p, AUTO_WITH_COMMIT);
  PRAGMA TIMESTAMP('2000-01-01:00:00:00');
END internal_pragmas_pkg;
/
