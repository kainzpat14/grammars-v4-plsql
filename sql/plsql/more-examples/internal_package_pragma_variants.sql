-- Additional Oracle-internal specification pragma forms.
CREATE PACKAGE internal_pragma_variants_pkg AS
  PROCEDURE p;
  PRAGMA SUPPLEMENTAL_LOG_DATA(DEFAULT, NONE);
  PRAGMA INTERFACE(C, p);
END internal_pragma_variants_pkg;
/
