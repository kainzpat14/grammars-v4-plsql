-- TRANSFORMS is an external-table keyword, but Oracle also permits it as an
-- unquoted formal parameter name in PL/SQL, including package specifications.
CREATE PACKAGE transforms_param_pkg AS
  PROCEDURE p(transforms NUMBER := NULL);
  FUNCTION f(transforms IN VARCHAR2) RETURN VARCHAR2;
END transforms_param_pkg;
/

DECLARE
  PROCEDURE p(transforms NUMBER := NULL) IS BEGIN NULL; END;
BEGIN
  p(transforms => 1);
END;
/
