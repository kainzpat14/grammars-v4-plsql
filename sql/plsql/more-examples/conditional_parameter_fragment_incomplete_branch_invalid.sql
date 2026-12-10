-- Every conditional branch must finish the enclosing local declaration.
DECLARE PROCEDURE p(n NUMBER :=
$IF TRUE $THEN
1) IS BEGIN NULL; END;
$ELSE
2) IS BEGIN NULL; END
$END
BEGIN NULL; END;
/
