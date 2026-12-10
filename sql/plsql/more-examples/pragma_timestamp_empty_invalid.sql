-- PRAGMA TIMESTAMP does not accept an empty argument list.
CREATE PACKAGE p AS PROCEDURE q; PRAGMA TIMESTAMP(); END;
/
