begin;
set local role anon;
do $$
begin
 begin
  perform public.portal_catalog_products(1,'{}','customer');
  raise exception 'anonymous RPC allowed';
 exception when insufficient_privilege then null;
 end;
 begin
  perform 1 from public.sales_carts limit 1;
  raise exception 'anonymous cart read allowed';
 exception when insufficient_privilege then null;
 end;
end $$;
reset role;
set local role authenticated;
do $$
begin
 begin
  perform 1 from public.sales_cart_items limit 1;
  raise exception 'direct cart read allowed';
 exception when insufficient_privilege then null;
 end;
 begin
  perform public.portal_settings_get(-1);
  raise exception 'no JWT accepted';
 exception when sqlstate 'ERP16' then null;
 end;
end $$;
select 'role checks passed' as result;
rollback;
