DECLARE
  max_len CONSTANT PLS_INTEGER := 128;
  v VARCHAR2(2 * max_len);
  nv NVARCHAR2((max_len + 2) * 2 CHAR);
  c CHAR(max_len BYTE);
  q VARCHAR2(pkg.len);
  r VARCHAR2("max_len");
  SUBTYPE txt IS CHARACTER(max_len);
  TYPE rec IS RECORD (name VARCHAR2(max_len));
  TYPE li IS TABLE OF NUMBER INDEX BY VARCHAR2(max_len);
  TYPE arr IS VARRAY(10) OF VARCHAR2(max_len CHAR);
  PROCEDURE p(arg VARCHAR2(max_len)) IS BEGIN NULL; END;
BEGIN
  NULL;
END;
/
