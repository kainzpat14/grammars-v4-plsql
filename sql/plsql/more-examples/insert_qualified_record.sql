CREATE TABLE l (n NUMBER, a NUMBER, subrec NUMBER);

CREATE PACKAGE pk AS
  TYPE gr_t IS RECORD (a NUMBER, subrec NUMBER);
  TYPE g_t IS TABLE OF gr_t INDEX BY PLS_INTEGER;
  gr gr_t;
  g g_t;
END pk;
/

DECLARE
  TYPE local_t IS RECORD (subrec NUMBER);
  local local_t;
  v NUMBER;
  i PLS_INTEGER;
BEGIN
  INSERT INTO l VALUES pk.gr;
  INSERT INTO l VALUES app.pk.gr;
  INSERT INTO l VALUES pk.g(i);
  INSERT INTO l VALUES pk.gr.subrec;
  INSERT INTO l VALUES local.subrec;
  <<lbl>>
  DECLARE
    rec pk.gr_t;
  BEGIN
    INSERT INTO l VALUES lbl.rec;
    INSERT INTO l VALUES pk.g(i).subrec;
  END;
  INSERT INTO l VALUES pk.g(i) RETURNING n INTO v;
  FORALL i IN 1..2 INSERT INTO l VALUES pk.g(i);
  UPDATE l SET ROW = pk.gr WHERE n = 1;
  v := 1;
  INSERT INTO l VALUES pk.gr;
END;
/
