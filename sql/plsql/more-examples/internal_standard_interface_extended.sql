-- Oracle-internal extended INTERFACE forms (issue 12).
-- The third operand is a double-quoted identifier; the fourth is numeric.
CREATE PACKAGE SYS.STANDARD AS
  FUNCTION demo_fn RETURN NUMBER;
  PRAGMA INTERFACE(C,demo_fn);
  PRAGMA INTERFACE(C,demo_fn,"demo_symbol");
  PRAGMA INTERFACE(C,demo_fn,"demo_symbol",1);
  PRAGMA INTERFACE(C,'=',"demo_symbol",1);
END;
/
