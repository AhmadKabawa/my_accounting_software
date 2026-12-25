-- Test against mgtkjmkaydqrugvhplci: run BEGIN, FX-66, and this file together.
-- The final ROLLBACK reverts the migration and all fixtures.

create temp table fx66_sale_item_probe(
  sale_id bigint,list_price_currency_id bigint,list_price numeric,
  price_exchange_rate numeric,unit_price numeric
);
create trigger fx66_sale_item_probe_guard before insert on fx66_sale_item_probe
for each row execute function erp.sale_item_fx_guard();

create temp table fx66_allocation_probe(
  payment_id bigint,allocation_type text,source_currency_id bigint,debt_currency_id bigint,
  source_amount numeric,settled_amount numeric,exchange_rate numeric
);
create trigger fx66_allocation_probe_guard before insert on fx66_allocation_probe
for each row execute function erp.payment_allocation_fx_guard();

do $test$
declare
  v_usd bigint:=erp.base_currency_id();
  v_syp bigint;
  v_other bigint;
  v_actor uuid;
  v_branch bigint;
  v_sale_id bigint;
  v_payment_id bigint;
  v_saved_rate numeric;
  v_at constant timestamptz:=timestamptz '2999-12-01 10:00:00+00';
  v_case record;
  v_result jsonb;
  v_book numeric;
  v_sale_syp numeric;
  v_receipt_syp numeric;
begin
  select c.id into strict v_syp from public.currencies c where c.code='SYP' and c.is_active;
  select c.id into v_other from public.currencies c
  where c.id not in (v_usd,v_syp) and c.is_active order by c.id limit 1;
  select u.id,uba.branch_id into v_actor,v_branch
  from public.users u
  join auth.users a on a.id=u.id
  join public.user_roles ur on ur.user_id=u.id
  join public.role_permissions rp on rp.role_id=ur.role_id
  join public.permissions p on p.id=rp.permission_id
  join public.user_branch_access uba on uba.user_id=u.id and uba.can_operate
  where u.is_active and p.code='fx.rate.manage'
  order by u.id,uba.branch_id limit 1;
  if v_actor is null then
    raise exception 'FX-66 requires an FX manager with branch access';
  end if;
  perform set_config('request.jwt.claim.sub',v_actor::text,true);
  perform set_config('request.jwt.claims',jsonb_build_object('sub',v_actor,'role','authenticated')::text,true);
  if v_other is null then
    insert into public.currencies(code,name) values('XTS','FX Test Currency')
    returning id into v_other;
  end if;

  if erp.fx_side('SALE_PRICING')<>'SELL' or erp.fx_side('LOCAL_PRICE_IN_USD')<>'BUY'
    or erp.fx_side('RECEIPT_LOCAL')<>'SELL' or erp.fx_side('RECEIPT_USD')<>'BUY'
    or erp.fx_side('PAYMENT_LOCAL')<>'SELL' or erp.fx_side('PAYMENT_USD')<>'SELL' then
    raise exception 'FX-66 fixture requires the default operation policy';
  end if;
  insert into public.exchange_rates(from_currency_id,to_currency_id,rate,buy_quote,
    book_quote,sell_quote,rate_date,is_approved,source,note) values
    (v_usd,v_syp,152,150,152,155,v_at,true,'manual','FX-66 SYP test quote'),
    (v_usd,v_other,82,80,82,85,v_at,true,'manual','FX-66 second local test quote');

  for v_case in select * from (values
    (v_usd,v_syp,'PRICE',155::numeric),
    (v_syp,v_usd,'PRICE',1::numeric/150),
    (v_usd,v_syp,'RECEIPT',150::numeric),
    (v_syp,v_usd,'RECEIPT',1::numeric/155),
    (v_syp,v_usd,'PAYMENT',1::numeric/155),
    (v_usd,v_syp,'PAYMENT',155::numeric),
    (v_syp,v_other,'RECEIPT',80::numeric/155),
    (v_syp,v_other,'PAYMENT',85::numeric/150),
    (v_syp,v_syp,'PRICE',1::numeric)
  ) as cases(from_id,to_id,operation,expected)
  loop
    v_result:=erp.fx_operational_conversion(v_case.from_id,v_case.to_id,v_at,null,v_case.operation);
    if round((v_result->>'rate')::numeric,16) is distinct from round(v_case.expected,16) then
      raise exception 'FX-66 % conversion % -> % expected %, got %',
        v_case.operation,v_case.from_id,v_case.to_id,v_case.expected,v_result;
    end if;
  end loop;

  v_result:=erp.fx_print_amount(10,v_usd,v_syp,v_at,null);
  v_sale_syp:=(v_result->>'amount')::numeric;
  v_book:=(erp.fx_quote(v_syp,'BOOK',v_at,null)->>'quote')::numeric;
  v_receipt_syp:=10*(erp.fx_operational_conversion(v_usd,v_syp,v_at,null,'RECEIPT')->>'rate')::numeric;
  if v_sale_syp is distinct from 1550::numeric
    or v_result->>'target_side' is distinct from 'SELL'
    or (v_result->>'target_rate_at')::timestamptz is distinct from v_at
    or round(v_sale_syp/v_book,2) is distinct from 10.20
    or v_receipt_syp is distinct from 1500::numeric
    or v_sale_syp-v_receipt_syp is distinct from 50::numeric
    or round(10-v_receipt_syp/v_book,2) is distinct from 0.13 then
    raise exception 'FX-66 sale, cash receipt or book valuation example failed';
  end if;

  perform erp.sys_begin();
  insert into public.sales(branch_id,invoice_number,sale_date,currency_id,total_amount)
  values (v_branch,'FX66-'||replace(gen_random_uuid()::text,'-',''),v_at,v_syp,0)
  returning id into v_sale_id;
  insert into fx66_sale_item_probe values(v_sale_id,v_usd,10,155,1550)
  returning price_exchange_rate into v_saved_rate;
  if v_saved_rate is distinct from 155::numeric then
    raise exception 'FX-66 sale item did not store the SELL rate';
  end if;
  begin
    insert into fx66_sale_item_probe values(v_sale_id,v_usd,10,152,1520);
    raise exception 'FX-66 sale item accepted the BOOK rate';
  exception when sqlstate 'ERP24' then null;
  end;
  insert into public.payments(branch_id,payment_type,payment_date,status)
  values (v_branch,'CUSTOMER_RECEIPT',v_at,'DRAFT') returning id into v_payment_id;
  insert into fx66_allocation_probe values(v_payment_id,'DEBT',v_usd,v_syp,10,1500,150)
  returning exchange_rate into v_saved_rate;
  if v_saved_rate is distinct from 150::numeric then
    raise exception 'FX-66 receipt allocation did not store the BUY rate';
  end if;
  begin
    insert into fx66_allocation_probe values(v_payment_id,'DEBT',v_usd,v_syp,10,1520,152);
    raise exception 'FX-66 receipt allocation accepted the BOOK rate';
  exception when sqlstate 'ERP15' then null;
  end;
end
$test$;

rollback;
