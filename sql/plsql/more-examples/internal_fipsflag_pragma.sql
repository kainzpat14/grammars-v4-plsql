-- Oracle-internal STANDARD pragma FIPSFLAG and ordinary identifier use.
CREATE PACKAGE internal_fipsflag_pkg AS
  FUNCTION demo_fn RETURN VARCHAR2;
  PRAGMA FIPSFLAG('DEMO_FN', 1452);
END internal_fipsflag_pkg;
/
CREATE PACKAGE app.fipsflag_controls AS
  PROCEDURE p;
  PRAGMA FIPSFLAG('SQLERRM',1452);
END;
/
DECLARE
  fipsflag NUMBER := 1;
BEGIN
  fipsflag := fipsflag + 1;
END;
/
