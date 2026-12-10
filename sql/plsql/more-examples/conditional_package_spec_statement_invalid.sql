-- Executable statements are not legal package specification declarations.
CREATE PACKAGE p AS $IF TRUE $THEN x := 1; $END END;
/
