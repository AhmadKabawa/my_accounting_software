-- Test project only, rollback-only, no fixture writes.
begin;
do $$
declare
  v_admin uuid;
  v_first jsonb;
  v_next jsonb;
  v_denied boolean := false;
begin
  select u.id into v_admin
  from public.users u join public.user_roles ur on ur.user_id=u.id
  join public.roles r on r.id=ur.role_id
  where u.is_active and r.is_active and r.code='SUPER_ADMIN'
  order by u.id limit 1;
  if v_admin is null then raise exception 'Missing product cost test identity'; end if;

  perform set_config('request.jwt.claim.sub','',true);
  perform set_config('request.jwt.claims','{}',true);
  begin
    perform public.get_product_cost_page('',null,0,1,false);
  exception when sqlstate 'ERP16' then
    v_denied := true;
  end;
  if not v_denied then raise exception 'Anonymous product cost page succeeded'; end if;
  if has_function_privilege('anon',
      'public.get_product_cost_page(text,bigint,integer,integer,boolean)','EXECUTE') then
    raise exception 'Anonymous role has product cost execution grant';
  end if;

  perform set_config('request.jwt.claim.sub',v_admin::text,true);
  perform set_config('request.jwt.claims',
    jsonb_build_object('sub',v_admin,'role','authenticated')::text,true);
  execute 'set local role authenticated';
  v_first := public.get_product_cost_page('',null,0,1,false);
  v_next := public.get_product_cost_page('',null,1,1,false);
  if jsonb_array_length(v_first->'items') <> 1 then
    raise exception 'Missing product cost data on the test project';
  end if;
  if v_first->'total_count' is distinct from v_next->'total_count' then
    raise exception 'Product count changed between pages';
  end if;
  if exists (
    select from jsonb_array_elements(v_first->'items') first_page
    join jsonb_array_elements(v_next->'items') next_page
      on first_page->>'product_id' = next_page->>'product_id'
  ) then raise exception 'Product repeated across pages'; end if;
  if exists (
    select from jsonb_array_elements(v_first->'items') product
    cross join lateral jsonb_array_elements(product->'rollups') measure
    where measure->>'product_id' <> product->>'product_id'
       or (measure->>'variant_count')::int <> jsonb_array_length(measure->'variant_ids')
       or measure->>'measure' not in ('average_cost','last_purchase_cost')
  ) then raise exception 'Product cost partition scope mismatch'; end if;
  execute 'reset role';
end $$;
rollback;
