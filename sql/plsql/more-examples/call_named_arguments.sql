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
