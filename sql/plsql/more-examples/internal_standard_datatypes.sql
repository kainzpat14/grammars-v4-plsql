-- Oracle-internal scalar datatype declarations from the SYS.STANDARD
-- specification: enumeration, scalar base and NEW base forms.
CREATE PACKAGE standard_datatype_pkg AS
  TYPE BOOLEAN IS (FALSE, TRUE);
  TYPE DATE IS DATE_BASE;
  TYPE VARCHAR2 IS NEW CHAR_BASE;
END standard_datatype_pkg;
/
