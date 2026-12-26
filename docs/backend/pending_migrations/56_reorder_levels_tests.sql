-- Run AFTER migration 56 on a disposable database ONLY, as postgres.
-- Fixture uses an existing warehouse and variant without a balance.
BEGIN;
DO $$
DECLARE
  w bigint;
  v bigint;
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
  SELECT wh.id, pv.id INTO w,v FROM public.warehouses wh
    CROSS JOIN public.product_variants pv
    WHERE wh.is_active AND NOT EXISTS (SELECT 1 FROM public.inventory_balances b
      WHERE b.warehouse_id=wh.id AND b.variant_id=pv.id) LIMIT 1;
  ASSERT w IS NOT NULL, 'fixture needs warehouse/variant without balance';
  INSERT INTO public.variant_reorder_levels(warehouse_id,variant_id,min_quantity,reorder_quantity)
    VALUES(w,v,0,NULL) ON CONFLICT(variant_id,warehouse_id)
    DO UPDATE SET min_quantity=0,reorder_quantity=NULL;
  -- Set the JWT claims to an authorized inventory operator before running
  -- these row-level checks (erp.has_permission uses the request identity).
  IF erp.has_any_permission('{inventory.view,accounting.view,reports.view}'::text[])
      AND erp.can_access_warehouse(w) THEN
    ASSERT (SELECT count(*) FROM public.v_low_stock WHERE warehouse_id=w AND variant_id=v
      AND quantity_available=0 AND min_quantity=0 AND below_min)=1, 'zero balance missing';
  ELSE
    RAISE NOTICE 'Row assertion requires authorized JWT; rerun with owner test identity';
  END IF;
  IF erp.has_permission('inventory.view') AND erp.can_access_warehouse(w) THEN
    DELETE FROM public.variant_reorder_levels WHERE warehouse_id=w AND variant_id=v;
    ASSERT (SELECT count(*) FROM public.v_reorder_levels WHERE warehouse_id=w AND variant_id=v
      AND min_quantity IS NULL AND quantity_available=0)=1, 'no-limit row missing';
  END IF;
END $$;
ROLLBACK;
