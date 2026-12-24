BEGIN
  r.m.extend;
  r.m.trim;
  r.m.delete;
  r.m.trim(2);
  r.m.extend(2);
  r.m.extend(2, 1);
  r.v(1).m.extend;
  pkg.r.m.delete(1);
  a.b.c.extend;
  v.trim;
  r.a.b.trim;
  r.a.b.delete(1);
  (r.m).extend;
  -r.m.extend(2);
  r.m.delete(x => r.m.extend);
  r.m.delete(r.m.extend);
  r.m.extend(r.m.trim(2));
  tab(1).delete(m.count_x.b(p => id.name('k').name(i).value(1)(2), q => 1));
  x := f(1).next(1).foo;
  x := f(1)[0].field;
  f(1).delete;
  f(1).trim(2);
  tab(1).delete;
  x := decode(1, 2).field;
  x := decode(1, 2).COUNT();
  x := to_date(u using nchar_cs);
  x := nvl(a NUMBER, b);
  x := to_char(1, 'FM', 'NLS');
  x := chr(65 USING NCHAR_CS);
END;
/

DECLARE
  p1 VECTOR;
  p2 NATIONAL;
  p3 INTERVAL;
  p4 DOMAIN;
  p5 JSON;
  p6 NUMBER;
  p7 VARCHAR2(10);
  p8 T.C%TYPE;
  p9 NUMBER%TYPE;
  p10 VECTOR.FOO;
BEGIN
  x := cast(y AS VECTOR);
  x := cast(y AS NATIONAL);
  x := cast(y AS INTERVAL);
  x := cast(y AS JSON);
  x := cast(y AS VECTOR(3));
  x := cast(y AS NATIONAL CHAR);
  x := cast(y AS INTERVAL DAY TO SECOND);
  x := cast(y AS DOMAIN D);
  x := treat(y AS VECTOR).FIELD;
  x := treat(y AS NATIONAL).FIELD;
  x := treat(y AS INTERVAL).FIELD;
END;
/

DECLARE
  CURSOR c(n NUMBER) IS SELECT t.id FROM tab t WHERE t.id = n;
BEGIN
  FOR r IN :c LOOP NULL; END LOOP;
  FOR r IN :c(1) LOOP NULL; END LOOP;
  FOR r IN :c.d(1) LOOP NULL; END LOOP;
  FOR :r IN c(1) LOOP NULL; END LOOP;
  FOR r IN (SELECT 1 FROM dual) LOOP NULL; END LOOP;
  FOR r IN c(1) WHILE :b = 1 LOOP NULL; END LOOP;
  FOR i IN :a AND :b LOOP NULL; END LOOP;
  FOR i IN 1..10 LOOP NULL; END LOOP;
END;
/

BEGIN
  FOR r IN (SELECT m, n FROM lg FOR UPDATE) LOOP NULL; END LOOP;
  FOR r IN (SELECT m, n FROM lg FOR UPDATE OF m, n) LOOP NULL; END LOOP;
  FOR r IN (SELECT m, n FROM lg WHERE n = 1 FOR UPDATE NOWAIT) LOOP NULL; END LOOP;
  FOR r IN (SELECT m FROM lg ORDER BY m FOR UPDATE OF m WAIT 5) LOOP NULL; END LOOP;
END;
/

BEGIN
  FOR r IN (SELECT x FROM t ORDER BY x ORDER BY y) LOOP NULL; END LOOP;
  FOR r IN (SELECT x FROM t FETCH NEXT ROW ONLY ORDER BY x) LOOP NULL; END LOOP;
  NULL;
EXCEPTION
  WHEN OTHERS THEN
    FORALL i IN INDICES OF tab (SELECT x, y FROM t);
END;
/

BEGIN
  PARALLEL_ENABLE @ "Q" . _ lg . "Q" . "Q" count_x ( );
END;
/
