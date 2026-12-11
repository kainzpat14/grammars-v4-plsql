-- Protected package-local OBJECT and OPAQUE declarations from SYS.STANDARD.
CREATE PACKAGE standard_local_types_pkg AS
  TYPE "<ADT_1>" AS OBJECT(dummy CHAR(1));
  TYPE "<OPAQUE_1>" AS OPAQUE FIXED(1)
    USING LIBRARY dummy_lib (STATIC FUNCTION dummy RETURN NUMBER);
END standard_local_types_pkg;
/
