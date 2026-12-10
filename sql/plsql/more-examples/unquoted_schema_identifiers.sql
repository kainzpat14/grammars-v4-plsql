-- Unquoted XDB, quoted owners, and ordinary identifiers that happen to be
-- lexer keywords.
DECLARE
  x XDB.DBMS_XMLDOM.DOMDOCUMENT;
  y "XDB".DBMS_XMLDOM.DOMDOCUMENT;
  z SYS.DBMS_AQ.DEQUEUE_OPTIONS_T;
  w "SYS".DBMS_AQ.DEQUEUE_OPTIONS_T;
  a APP.DEMO_PKG.RECORD_T;
  b "APP".DEMO_PKG.RECORD_T;
  charset NUMBER;
  supplemental_log_data NUMBER;
  xdb NUMBER;
BEGIN
  charset := 1;
  supplemental_log_data := charset;
  xdb := supplemental_log_data;
  NULL;
END;
/
