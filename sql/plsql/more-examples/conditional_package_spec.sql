-- Conditional declarations in a package specification. The directives are
-- preserved in the parse tree; no branch is evaluated here.
CREATE PACKAGE cond_pkg_spec AS
$IF TRUE $THEN
  n CONSTANT NUMBER := 1;
  PROCEDURE p(x IN NUMBER);
  FUNCTION f(x IN NUMBER) RETURN NUMBER;
  SUBTYPE small_number IS NUMBER(3);
  TYPE number_list IS TABLE OF NUMBER;
  TYPE rec_t IS RECORD (n NUMBER);
  CURSOR c IS SELECT 1 AS n FROM dual;
  CURSOR c2 RETURN rec_t;
  e EXCEPTION;
$ELSE
  n CONSTANT NUMBER := 2;
  PROCEDURE p(x IN NUMBER);
$END
$IF DBMS_DB_VERSION.VERSION >= 12 $THEN
  $IF TRUE $THEN
    n2 CONSTANT NUMBER := 3;
  $ELSIF FALSE $THEN
    n2 CONSTANT NUMBER := 4;
  $ELSE
    n2 CONSTANT NUMBER := 5;
  $END
$END
$IF FALSE $THEN
  $ERROR 'unsupported build' $END
$ELSE
  PRAGMA SERIALLY_REUSABLE;
$END
END cond_pkg_spec;
/
