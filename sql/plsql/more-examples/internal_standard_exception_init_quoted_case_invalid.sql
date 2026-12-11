-- Quoted identifiers keep Oracle case semantics: "sys" is not SYS.
CREATE PACKAGE "sys"."STANDARD" AS
  e EXCEPTION;
  PRAGMA EXCEPTION_INIT(e, '-6511');
END;
/
