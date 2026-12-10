-- A conditional compilation fragment may begin in a formal parameter default
-- expression and finish the local subprogram declaration in each branch.
DECLARE PROCEDURE p(n NUMBER :=
$IF TRUE $THEN
1) IS BEGIN NULL; END;
$ELSE
2) IS BEGIN NULL; END;
$END
FUNCTION f(n NUMBER :=
$IF DBMS_DB_VERSION.VERSION >= 12 $THEN
1, m NUMBER := $IF TRUE $THEN 11 $ELSE 22 $END) RETURN NUMBER IS BEGIN RETURN 1; END;
$ELSIF FALSE $THEN
2, m NUMBER) RETURN NUMBER IS BEGIN RETURN 2; END;
$ELSE
3, m NUMBER) RETURN NUMBER IS BEGIN RETURN 3; END;
$END
BEGIN NULL; END;
/
