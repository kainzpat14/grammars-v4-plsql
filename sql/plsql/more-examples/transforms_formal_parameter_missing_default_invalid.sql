-- A TRANSFORMS formal parameter still requires a complete default expression.
DECLARE PROCEDURE p(transforms NUMBER := ) IS BEGIN NULL; END; BEGIN NULL; END;
/
