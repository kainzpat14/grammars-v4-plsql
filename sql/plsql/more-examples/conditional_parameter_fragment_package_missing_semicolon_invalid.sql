-- A package-specification branch must complete the declaration semicolon.
CREATE PACKAGE p AS PROCEDURE q(n NUMBER :=
$IF TRUE $THEN
1)
$ELSE
2)
$END
END;
/
