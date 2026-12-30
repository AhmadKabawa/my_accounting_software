-- Run AFTER live additive 56b on a disposable DB, not production.
-- Uses existing authorized TEST user fixture below.
-- The test user must have inventory.view and access to at least one warehouse
-- with a variant missing its balance. No committed fixture changes.
BEGIN;
SET LOCAL b9.test_owner_id = 'e509914b-a309-4da1-8dab-210860c32e35';
DO $$
DECLARE
  w bigint;
  v bigint;
  test_uid text := current_setting('b9.test_owner_id',true);
  allowed_privilege text;
  expected_types text[] := ARRAY['bigint','character varying(50)','character varying(150)',
    'bigint','boolean','bigint','character varying(100)','character varying(250)',
    'bigint','character varying(250)','numeric(20,4)','numeric(20,4)','numeric',
    'numeric','numeric(20,4)','numeric(20,4)','boolean'];
BEGIN
  ASSERT (SELECT array_agg(format_type(atttypid, atttypmod) ORDER BY attnum)
    FROM pg_attribute WHERE attrelid='public.v_low_stock'::regclass
    AND attnum>0 AND NOT attisdropped) = expected_types, 'low stock shape changed';
  ASSERT (SELECT reloptions @> ARRAY['security_invoker=true']
    FROM pg_class WHERE oid='public.v_low_stock'::regclass), 'low stock invoker';
  ASSERT (SELECT reloptions @> ARRAY['security_invoker=true']
    FROM pg_class WHERE oid='public.v_reorder_levels'::regclass), 'levels invoker';
  ASSERT has_table_privilege('authenticated','public.v_reorder_levels','SELECT');
  ASSERT NOT has_table_privilege('anon','public.v_reorder_levels','SELECT');
  ASSERT NOT has_table_privilege('authenticated','public.v_reorder_levels','INSERT');
  FOREACH allowed_privilege IN ARRAY ARRAY['SELECT','INSERT','UPDATE','DELETE','TRUNCATE','REFERENCES','TRIGGER'] LOOP
    ASSERT has_table_privilege('authenticated','public.v_low_stock',allowed_privilege), 'low stock ACL changed';
    ASSERT has_table_privilege('service_role','public.v_low_stock',allowed_privilege), 'service role ACL changed';
  END LOOP;
  ASSERT test_uid IS NOT NULL AND test_uid <> '', 'Set b9.test_owner_id first';
  PERFORM set_config('request.jwt.claims',jsonb_build_object('sub',test_uid,'role','authenticated')::text,true);
  ASSERT erp.has_permission('inventory.view'), 'test identity missing inventory.view';
  SELECT wh.id, pv.id INTO w,v FROM public.warehouses wh
    CROSS JOIN public.product_variants pv
    WHERE wh.is_active AND erp.can_access_warehouse(wh.id)
      AND NOT EXISTS (SELECT 1 FROM public.inventory_balances b
      WHERE b.warehouse_id=wh.id AND b.variant_id=pv.id) LIMIT 1;
  ASSERT w IS NOT NULL, 'fixture needs warehouse/variant without balance';
  PERFORM set_config('b9.fixture_warehouse',w::text,true);
  PERFORM set_config('b9.fixture_variant',v::text,true);
  DELETE FROM public.variant_reorder_levels WHERE warehouse_id=w AND variant_id=v;
  ASSERT (SELECT count(*) FROM public.v_reorder_levels WHERE warehouse_id=w AND variant_id=v
    AND min_quantity IS NULL AND quantity_available=0)=1, 'no-limit row missing';
  INSERT INTO public.variant_reorder_levels(warehouse_id,variant_id,min_quantity,reorder_quantity)
    VALUES(w,v,0,NULL) ON CONFLICT(variant_id,warehouse_id)
    DO UPDATE SET min_quantity=0,reorder_quantity=NULL;
  ASSERT (SELECT count(*) FROM public.v_reorder_levels WHERE warehouse_id=w AND variant_id=v
    AND quantity_available=0 AND min_quantity=0 AND below_min)=1, 'zero balance missing from additive reorder view';
  BEGIN
    UPDATE public.variant_reorder_levels SET min_quantity=-1 WHERE warehouse_id=w AND variant_id=v;
    RAISE EXCEPTION 'negative min accepted';
  EXCEPTION WHEN check_violation THEN NULL;
  END;
  INSERT INTO public.inventory_balances(warehouse_id,variant_id,quantity_on_hand)
    VALUES(w,v,0);
  ASSERT (SELECT count(*) FROM public.v_low_stock WHERE warehouse_id=w AND variant_id=v)=1,
    'existing balance duplicated';
  UPDATE public.inventory_balances SET quantity_on_hand=2 WHERE warehouse_id=w AND variant_id=v;
  ASSERT NOT EXISTS(SELECT 1 FROM public.v_low_stock WHERE warehouse_id=w AND variant_id=v),
    'sufficient row returned';
  UPDATE public.variant_reorder_levels SET min_quantity=3,reorder_quantity=0 WHERE warehouse_id=w AND variant_id=v;
  ASSERT (SELECT count(*) FROM public.v_low_stock WHERE warehouse_id=w AND variant_id=v)=1,
    'existing balance under limit missing';
END $$;

SET LOCAL ROLE authenticated;
DO $$
DECLARE w bigint:=current_setting('b9.fixture_warehouse')::bigint;
        v bigint:=current_setting('b9.fixture_variant')::bigint;
BEGIN
  ASSERT (SELECT count(*) FROM public.v_reorder_levels WHERE warehouse_id=w AND variant_id=v
    AND min_quantity=3 AND reorder_quantity=0 AND below_min)=1, 'authorized row missing';
  ASSERT NOT EXISTS(SELECT 1 FROM public.v_reorder_levels WHERE NOT erp.can_access_warehouse(warehouse_id)),
    'warehouse scope leak';
  ASSERT NOT EXISTS(SELECT 1 FROM public.v_low_stock WHERE NOT erp.can_access_warehouse(warehouse_id)),
    'low stock warehouse scope leak';
  PERFORM set_config('request.jwt.claims','{"role":"authenticated"}',true);
  ASSERT NOT EXISTS(SELECT 1 FROM public.v_reorder_levels), 'unauthenticated identity read levels';
  ASSERT NOT EXISTS(SELECT 1 FROM public.v_low_stock), 'unauthenticated identity read low stock';
END $$;
RESET ROLE;
ROLLBACK;
