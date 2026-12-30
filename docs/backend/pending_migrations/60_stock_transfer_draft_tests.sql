-- Owner-run on disposable test DB only, using the test super-admin fixture.
-- This script makes no persistent changes. JWT/RLS REST tests remain required.
begin;
do $$
declare
  u uuid := 'e509914b-a309-4da1-8dab-210860c32e35';
  a bigint; b bigint; v bigint; h jsonb; items jsonb; saved jsonb;
  stale jsonb; failed boolean; err_detail text; invalid_uuid uuid := gen_random_uuid();
begin
  if has_function_privilege('anon','public.save_stock_transfer_draft(bigint,jsonb,jsonb)','execute')
     or not has_function_privilege('authenticated','public.save_stock_transfer_draft(bigint,jsonb,jsonb)','execute')
     or (select prosecdef from pg_proc where oid='public.save_stock_transfer_draft(bigint,jsonb,jsonb)'::regprocedure) then
    raise exception 'incorrect RPC privileges or security mode';
  end if;
  select id into a from public.warehouses where is_active order by id limit 1;
  select id into b from public.warehouses where is_active and id<>a order by id limit 1;
  select id into v from public.product_variants where is_active order by id limit 1;
  if a is null or b is null or v is null then raise exception 'fixture missing'; end if;
  perform set_config('request.jwt.claims',jsonb_build_object('sub',u,'role','authenticated')::text,true);
  set local role authenticated;
  h := jsonb_build_object('uuid',gen_random_uuid(),'from_warehouse_id',a,'to_warehouse_id',b);
  items := jsonb_build_array(jsonb_build_object('variant_id',v,'quantity_requested','2.5'));
  saved := public.save_stock_transfer_draft(null,h,items);
  if (select quantity_requested from public.stock_transfer_items
      where stock_transfer_id=(saved->>'id')::bigint and variant_id=v) is distinct from 2.5::numeric then
    raise exception 'line not saved';
  end if;
  stale := h || jsonb_build_object('updated_at',(saved->>'updated_at')::timestamptz-interval '1 second');
  failed := false;
  begin
    perform public.save_stock_transfer_draft((saved->>'id')::bigint,stale,'[]'::jsonb);
  exception when others then
    get stacked diagnostics err_detail = pg_exception_detail;
    if sqlstate <> 'ERP22' or err_detail is distinct from 'TRANSFER_VERSION_CONFLICT' then raise; end if;
    failed := true;
  end;
  if not failed or (select count(*) from public.stock_transfer_items
      where stock_transfer_id=(saved->>'id')::bigint) <> 1 then raise exception 'stale edit changed items'; end if;
  saved := public.save_stock_transfer_draft((saved->>'id')::bigint,h||jsonb_build_object('updated_at',saved->>'updated_at'),jsonb_build_array(jsonb_build_object('variant_id',v,'quantity_requested','3.5')));
  if (select quantity_requested from public.stock_transfer_items where stock_transfer_id=(saved->>'id')::bigint and variant_id=v) is distinct from 3.5::numeric then raise exception 'valid edit not saved'; end if;
  failed := false;
  begin
    perform public.save_stock_transfer_draft(null,h||jsonb_build_object('uuid',invalid_uuid),items||items);
  exception when others then
    if sqlstate <> 'ERP22' then raise; end if;
    failed:=true;
  end;
  if not failed or exists(select 1 from public.stock_transfers where uuid=invalid_uuid) then
    raise exception 'duplicate accepted or partial write';
  end if;
end $$;
rollback;
