-- COLLECTION in a conditional-compilation formal parameter tail.
CREATE PACKAGE SYS.STANDARD AS
FUNCTION f(a NUMBER DEFAULT
$IF $$flag $THEN
 1, collection IN NUMBER) RETURN NUMBER;
$ELSE
 2, collection IN NUMBER) RETURN NUMBER;
$END
END;
/
