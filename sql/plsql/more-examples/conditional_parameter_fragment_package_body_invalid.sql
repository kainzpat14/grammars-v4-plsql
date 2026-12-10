-- A package specification branch may not complete a subprogram body.
CREATE PACKAGE p AS PROCEDURE q(n NUMBER :=
$IF TRUE $THEN
1) IS BEGIN NULL; END;
$ELSE
2) IS BEGIN NULL; END;
$END
END;
/
