-- Run after migration 67 in psql/SQL editor on mgtkjmkaydqrugvhplci.
begin;
do $$
declare
  v_actor uuid;
  v_usd bigint:=erp.base_currency_id();
  v_syp bigint;
  v_at timestamptz:=statement_timestamp();
  v_result jsonb;
  v_quote numeric;
begin
  select c.id into strict v_syp from public.currencies c where c.code='SYP' and c.is_active;
  perform set_config('request.jwt.claim.sub','',true);
  perform set_config('request.jwt.claims','{}',true);
  begin
    perform public.get_fx_display_amounts('[]',array[v_usd],'PRICE',null);
    raise exception 'Anonymous display batch was accepted';
  exception when sqlstate 'ERP16' then null;
  end;
  select u.id into v_actor
  from public.users u join auth.users a on a.id=u.id
  join public.user_roles ur on ur.user_id=u.id
  join public.role_permissions rp on rp.role_id=ur.role_id
  join public.permissions p on p.id=rp.permission_id
  where u.is_active and p.code='fx.rate.manage'
    and exists (
      select 1 from public.user_roles pur
      join public.role_permissions prp on prp.role_id=pur.role_id
      join public.permissions pp on pp.id=prp.permission_id
      where pur.user_id=u.id and pp.code in ('catalog.manage','pricing.manage','costs.view',
        'finance.view','finance.payments','accounting.view','reports.view',
        'purchasing.view','purchasing.create','purchasing.post')
    )
  order by u.id limit 1;
  if v_actor is null then raise exception 'Fixture requires an FX rate manager'; end if;
  perform set_config('request.jwt.claim.sub',v_actor::text,true);
  perform set_config('request.jwt.claims',jsonb_build_object('sub',v_actor,'role','authenticated')::text,true);
  insert into public.exchange_rates(from_currency_id,to_currency_id,rate,buy_quote,
    book_quote,sell_quote,rate_date,is_approved,source,note)
  values(v_usd,v_syp,152,150,152,155,v_at,true,'manual','FX-67 batch fixture');
  v_result:=public.get_fx_display_amounts(
    jsonb_build_array(jsonb_build_object('currency_id',v_usd,'amount','10'),
      jsonb_build_object('currency_id',v_usd,'amount','10.00')),
    array[v_usd,v_syp],'PRICE',null);
  if jsonb_array_length(v_result->'amounts')<>2 then
    raise exception 'Expected one result per distinct amount and target';
  end if;
  v_quote:=(erp.fx_quote(v_syp,erp.fx_side('SALE_PRICING'),v_at,null)->>'quote')::numeric;
  if not exists(select 1 from jsonb_array_elements(v_result->'amounts') e
      where (e->>'currency_id')::bigint=v_syp and (e->>'amount')::numeric=erp.round_currency(10*v_quote,v_syp))
    or not exists(select 1 from jsonb_array_elements(v_result->'amounts') e
      where (e->>'currency_id')::bigint=v_usd and (e->>'amount')::numeric=10) then
    raise exception 'Expected operational conversion and unchanged native amount';
  end if;
  v_result:=public.get_fx_display_amounts(jsonb_build_array(jsonb_build_object(
    'currency_id',v_usd,'amount','10')),array[v_syp],'BOOK',null);
  if (v_result#>>'{amounts,0,amount}')::numeric is distinct from erp.round_currency(1520,v_syp) then
    raise exception 'Book display did not use the book quote';
  end if;
end $$;
rollback;
