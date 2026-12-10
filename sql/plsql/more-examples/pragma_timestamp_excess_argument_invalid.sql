-- PRAGMA TIMESTAMP accepts exactly one string argument.
CREATE PACKAGE p AS PROCEDURE q; PRAGMA TIMESTAMP('2000-01-01:00:00:00', 'extra'); END;
/
