-- Oracle specifications can complete a formal parameter declaration through
-- conditional branches, including extra parameters and nested directives.
CREATE PACKAGE conditional_param_fragment_pkg AS
  PROCEDURE p(n NUMBER :=
$IF DBMS_DB_VERSION.VERSION >= 12 $THEN
1, m NUMBER := $IF TRUE $THEN 11 $ELSE 22 $END);
$ELSIF FALSE $THEN
2, m NUMBER := 21);
$ELSE
3, m NUMBER := 31);
$END
  FUNCTION f(n NUMBER :=
$IF TRUE $THEN
1, m NUMBER) RETURN NUMBER;
$ELSE
2, m NUMBER) RETURN NUMBER;
$END
  $IF TRUE $THEN
    PROCEDURE q(n NUMBER :=
    $IF TRUE $THEN
      1, m NUMBER := 2);
    $ELSE
      3, m NUMBER := 4);
    $END
  $END
END conditional_param_fragment_pkg;
/
