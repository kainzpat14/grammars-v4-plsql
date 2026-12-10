-- %CHARSET in a function return datatype, in a package specification and in
-- an anonymous block function definition.
CREATE PACKAGE charset_return_pkg AS
  FUNCTION echo(s VARCHAR2 CHARACTER SET ANY_CS) RETURN VARCHAR2 CHARACTER SET s%CHARSET;
  FUNCTION echo2(s VARCHAR2 CHARACTER SET ANY_CS) RETURN CHAR CHARACTER SET s%CHARSET;
END charset_return_pkg;
/

DECLARE
  FUNCTION echo(s VARCHAR2 CHARACTER SET ANY_CS) RETURN VARCHAR2 CHARACTER SET s%CHARSET IS
  BEGIN
    RETURN s;
  END;
BEGIN
  NULL;
END;
/
