-- Owner-run on a disposable test DB only, after migration 54.
-- Requires a test account with inventory.adjust and warehouse operate.
-- Uses existing super-admin fixture, open accounting period and non-production inventory.
begin;
do $$
declare
  u uuid := 'e509914b-a309-4da1-8dab-210860c32e35';
  wh bigint;
  v bigint;
  h jsonb;
  items jsonb;
  saved jsonb;
  retry jsonb;
  actual numeric;
  old_version timestamptz;
  invalid_uuid uuid := gen_random_uuid();
  failed boolean;
  err_detail text;
begin
  if has_function_privilege('anon','public.save_stock_adjustment(bigint,jsonb,jsonb,timestamptz)','execute')
     or has_function_privilege('anon','public.post_stock_adjustment(bigint)','execute')
     or has_function_privilege('anon','public.stock_adjustment_balances(bigint)','execute')
     or has_function_privilege('anon','public.stock_adjustment_movements(bigint)','execute') then
    raise exception 'anon execute granted';
  end if;
  select id into wh from public.warehouses where is_active order by id limit 1;
  select id into v from public.product_variants order by id limit 1;
  if wh is null or v is null then raise exception 'fixture missing'; end if;
  perform set_config('request.jwt.claims',jsonb_build_object('sub',u,'role','authenticated')::text,true);
  set local role authenticated;
  h := jsonb_build_object('uuid',gen_random_uuid(),'warehouse_id',wh,
    'adjustment_date',now(),'reason','COUNT_CORRECTION');
  select coalesce((select quantity_on_hand from public.inventory_balances where variant_id=v and warehouse_id=wh),0) into actual;
  items := jsonb_build_array(jsonb_build_object('variant_id',v,'counted_quantity',0,'system_quantity',999999));
  saved := public.save_stock_adjustment(null,h,items,null);
  retry := public.save_stock_adjustment(null,h,items,null);
  if saved is distinct from retry or (saved->'items'->0->>'system_quantity')::numeric <> actual
     or (saved->'items'->0->>'counted_quantity')::numeric <> 0 then
    raise exception 'snapshot or uuid retry failed';
  end if;
  old_version := (saved->>'updated_at')::timestamptz;
  failed := false;
  begin
    perform public.save_stock_adjustment((saved->>'id')::bigint,h,items,old_version - interval '1 second');
  exception when others then
    get stacked diagnostics err_detail = pg_exception_detail;
    if sqlstate <> 'P0001' or err_detail is distinct from 'STOCK_ADJUSTMENT_VERSION_CONFLICT' then raise; end if;
    failed := true;
  end;
  if not failed then raise exception 'stale version accepted'; end if;
  failed := false;
  begin
    perform public.save_stock_adjustment(null,h || jsonb_build_object('uuid',invalid_uuid),
      items || jsonb_build_array(jsonb_build_object('variant_id',v,'counted_quantity',-1)),null);
  exception when others then
    if sqlstate <> 'ERP22' then raise; end if;
    failed := true;
  end;
  if not failed or exists(select 1 from public.stock_adjustments where uuid=invalid_uuid) then
    raise exception 'invalid duplicate was not rejected atomically';
  end if;
  if (select count(*) from public.stock_adjustments where uuid=(h->>'uuid')::uuid) <> 1 then
    raise exception 'duplicate draft';
  end if;
  saved := public.save_stock_adjustment((saved->>'id')::bigint,h,items,old_version);
  if (saved->'items'->0->>'system_quantity')::numeric <> actual then raise exception 'valid edit failed'; end if;
  reset role;
  -- Simulate another stock write, including the absent-balance case.
  insert into public.inventory_balances(warehouse_id,variant_id,quantity_on_hand)
    values(wh,v,actual+1) on conflict(variant_id,warehouse_id)
    do update set quantity_on_hand=excluded.quantity_on_hand;
  set local role authenticated;
  failed := false;
  begin
    perform public.post_stock_adjustment((saved->>'id')::bigint);
  exception when others then
    get stacked diagnostics err_detail = pg_exception_detail;
    if sqlstate <> 'P0001' or not (err_detail::jsonb->'variant_ids' @> jsonb_build_array(v)) then raise; end if;
    failed := true;
  end;
  if not failed or (select status from public.stock_adjustments where id=(saved->>'id')::bigint) <> 'DRAFT' then
    raise exception 'stale post was not rejected atomically';
  end if;
end $$;
rollback;
