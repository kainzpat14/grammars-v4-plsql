-- INTERFACE is still an ordinary identifier outside PRAGMA INTERFACE, and the
-- new ELLIPSIS token does not consume DOUBLE_PERIOD range syntax.
DECLARE
  interface NUMBER := 0;
  transforms NUMBER := 0;
BEGIN
  FOR i IN 1..3 LOOP
    interface := interface + i;
  END LOOP;
  transforms := interface;
END;
/
