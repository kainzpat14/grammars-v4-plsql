-- Oracle-internal STANDARD pragma BUILTIN and ordinary BUILTIN identifier use.
CREATE PACKAGE internal_builtin_pkg AS
  FUNCTION "EXISTS" RETURN BOOLEAN;
  PRAGMA BUILTIN('EXISTS',10,240,240);
END internal_builtin_pkg;
/
DECLARE
  builtin NUMBER := 1;
BEGIN
  builtin := builtin + 1;
END;
/
