-- The NEW datatype form requires a base type name, not a numeric literal.
-- NEW is already a non-reserved identifier, so bare NEW can also be read as a
-- scalar base name; this fixture isolates the unambiguous malformed form.
CREATE PACKAGE p AS TYPE t IS NEW 123; END;
/
