-- Oracle-internal SYS.STANDARD quoted operator function names (issue 20).
-- The ordinary and delimited-identifier controls keep their existing shape.
CREATE PACKAGE SYS.STANDARD AS
  FUNCTION '='(a BOOLEAN,b BOOLEAN) RETURN BOOLEAN;
  FUNCTION 'IS NULL'(a BOOLEAN) RETURN BOOLEAN;
END;
/
CREATE PACKAGE SYS.STANDARD AS
  FUNCTION "="(a BOOLEAN,b BOOLEAN) RETURN BOOLEAN;
  FUNCTION is_null_control(a BOOLEAN) RETURN BOOLEAN;
END;
/
