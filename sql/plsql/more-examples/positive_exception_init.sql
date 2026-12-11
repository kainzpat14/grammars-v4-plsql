-- Ordinary PL/SQL EXCEPTION_INIT accepts positive and negative numeric codes.
DECLARE
  positive_error EXCEPTION;
  negative_error EXCEPTION;
  PRAGMA EXCEPTION_INIT(positive_error, 100);
  PRAGMA EXCEPTION_INIT(negative_error, -20001);
BEGIN
  NULL;
END;
/
