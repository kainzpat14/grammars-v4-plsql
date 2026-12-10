-- Oracle-internal variadic formal parameter notation from installed package
-- specifications such as SYS.UTL_LMS.
CREATE PACKAGE variadic_param_pkg AS
  FUNCTION format_value(fmt VARCHAR2, args ...) RETURN VARCHAR2;
  PROCEDURE log_message(fmt VARCHAR2, args ...);
END variadic_param_pkg;
/
