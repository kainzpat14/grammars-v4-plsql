-- The DEFAULT first argument still requires a second pragma argument.
CREATE PACKAGE p AS PROCEDURE q; PRAGMA SUPPLEMENTAL_LOG_DATA(DEFAULT); END;
/
