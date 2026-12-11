-- Quoted operator name in a conditional-compilation function specification.
CREATE PACKAGE SYS.STANDARD AS
FUNCTION '='(a NUMBER DEFAULT
$IF $$flag $THEN
 1) RETURN NUMBER;
$ELSE
 2) RETURN NUMBER;
$END
END;
/
