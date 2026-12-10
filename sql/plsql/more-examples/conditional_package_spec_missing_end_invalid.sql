-- A conditional declaration must be closed with $END.
CREATE PACKAGE p AS $IF TRUE $THEN n NUMBER; END;
/
