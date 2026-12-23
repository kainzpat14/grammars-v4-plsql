BEGIN
  g.p1('m1', 'x');
  g.p1(a => 'm1');
  g.p1(a => h.f(k.g(1)));
  x := g.f(1);
  v := t(1 => 10, 'alpha' => 21, first_key + 5 => 5, OTHERS => 4);
  v := t(FOR i IN 1..2 => i * 2);
END;
/
CALL warehouse_typ(456, 'Warehouse 456', 2236).ret_name() INTO :x;

DECLARE
  p NUMBER;
  r tab%ROWTYPE;
  x NUMBER;
  y VARCHAR2(20);
  v my_type;
  CURSOR c(n NUMBER) IS SELECT t.a FROM tab t WHERE t.id = n;
BEGIN
  x := f(1);
  x := g.f(1);
  x := g.f('a');
  x := g.f(y);
  x := g.f(a => 1);
  p(g.f(1));
  x := a.b.c(1);
  x := r.a.b.c;
  x := NVL(1, 2);
  x := DECODE(y, 1, 2);
  x := TO_CHAR(1, 'FM');
  x := TO_CHAR(y);
  x := TO_DATE(y);
  x := TRIM(y);
  x := CHR(65 USING NCHAR_CS);
  x := JSON_VALUE(y, '$.a');
  INSERT INTO t (a) VALUES (g.f(1));
  FOR r IN c(1) LOOP NULL; END LOOP;
  IF g.f(1) > 0 THEN NULL; END IF;
END;
/
