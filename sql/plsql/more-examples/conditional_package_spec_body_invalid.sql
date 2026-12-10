-- A subprogram body is not legal in a package specification branch.
CREATE PACKAGE p AS $IF TRUE $THEN PROCEDURE q IS BEGIN NULL; END; $END END;
/
