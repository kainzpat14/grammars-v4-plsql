-- Oracle-internal SYS.STANDARD NEW_NAMES annotation (issue 12),
-- plus ordinary identifiers named new_names.
CREATE PACKAGE SYS.STANDARD AS
  TYPE TIME IS NEW DATE_BASE;
  PRAGMA NEW_NAMES('8.1.5',TIME);
  PRAGMA NEW_NAMES('8.1.5',TIME,second_name);
  PRAGMA NEW_NAMES('8.1.5',TIME,"mixed_name");
END;
/
CREATE PACKAGE app.new_names_control AS
  PROCEDURE p;
END;
/
DECLARE
  new_names NUMBER := 1;
BEGIN
  NULL;
END;
/
