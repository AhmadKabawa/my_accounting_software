begin;

create temp table fx60_fixture(
  user_id uuid,
  branch_id bigint,
  base_currency_id bigint,
  foreign_currency_id bigint,
  first_rate_id bigint,
  latest_rate_id bigint
);

do $setup$
declare
  v_user uuid;
  v_branch bigint;
  v_base bigint:=erp.base_currency_id();
  v_foreign bigint;
begin
  select usr.id,uba.branch_id into v_user,v_branch
  from public.users usr
  join public.user_roles ur on ur.user_id=usr.id
  join public.role_permissions rp on rp.role_id=ur.role_id
  join public.permissions p on p.id=rp.permission_id
  join public.user_branch_access uba on uba.user_id=usr.id and uba.can_operate
  where p.code='fx.rate.manage'
  order by usr.created_at,uba.branch_id
  limit 1;
  if v_user is null then
    raise exception 'FX-60 fixture missing: fx.rate.manage user with branch access required';
  end if;
  select id into v_foreign from public.currencies
  where is_active and id<>v_base order by id limit 1;
  if v_foreign is null then
    raise exception 'FX-60 fixture missing: an active non-base currency is required';
  end if;
  perform set_config('request.jwt.claim.sub',v_user::text,true);
  perform set_config('request.jwt.claims',
    jsonb_build_object('sub',v_user::text,'role','authenticated')::text,true);
  insert into pg_temp.fx60_fixture values(v_user,v_branch,v_base,v_foreign,null,null);
end
$setup$;

do $quotes$
declare
  f record;
  v_first bigint;
  v_latest bigint;
  v_result jsonb;
  v_value numeric;
  v_side text;
begin
  select * into f from pg_temp.fx60_fixture;
  insert into public.exchange_rates(
    from_currency_id,to_currency_id,rate,buy_quote,book_quote,sell_quote,
    rate_date,is_approved,source,note
  ) values (
    f.base_currency_id,f.foreign_currency_id,152,150,152,155,
    timestamptz '2999-01-02 10:00:00+00',true,'manual','FX-60 first approved quote'
  ) returning id into v_first;
  insert into public.exchange_rates(
    from_currency_id,to_currency_id,rate,buy_quote,book_quote,sell_quote,
    rate_date,is_approved,source,note
  ) values (
    f.base_currency_id,f.foreign_currency_id,162,160,162,165,
    timestamptz '2999-01-02 11:00:00+00',true,'manual','FX-60 latest approved quote'
  ) returning id into v_latest;
  -- Reverse-direction history is deliberately unapproved and must never win.
  insert into public.exchange_rates(
    from_currency_id,to_currency_id,rate,rate_date,is_approved,source,note
  ) values (
    f.foreign_currency_id,f.base_currency_id,1::numeric/165,
    timestamptz '2999-01-02 11:30:00+00',false,'manual','FX-60 inverse history only'
  );

  v_result:=erp.fx_quote(f.foreign_currency_id,'BUY',
    timestamptz '2999-01-02 12:00:00+00',f.branch_id);
  if (v_result->>'quote')::numeric<>160
     or (v_result->>'rate_id')::bigint<>v_latest
     or v_result->>'side'<>'BUY' then
    raise exception 'FX-60 BUY quote did not resolve latest canonical approved row: %',v_result;
  end if;
  v_result:=erp.fx_quote(f.foreign_currency_id,'SELL',
    timestamptz '2999-01-02 12:00:00+00',f.branch_id);
  if (v_result->>'quote')::numeric<>165 then
    raise exception 'FX-60 SELL quote expected 165, got %',v_result;
  end if;
  v_result:=erp.fx_quote(f.foreign_currency_id,'BOOK',
    timestamptz '2999-01-02 12:00:00+00',f.branch_id);
  if (v_result->>'quote')::numeric<>162 then
    raise exception 'FX-60 BOOK quote expected 162, got %',v_result;
  end if;

  v_result:=erp.fx_quote(f.base_currency_id,'BOOK',
    timestamptz '2999-01-02 12:00:00+00',f.branch_id);
  if (v_result->>'quote')::numeric<>1 or v_result->>'source'<>'base' then
    raise exception 'FX-60 base currency quote must be exactly one';
  end if;

  v_value:=erp.fx_cross_quote(f.base_currency_id,f.foreign_currency_id,'BUY',
    timestamptz '2999-01-02 12:00:00+00',f.branch_id);
  if v_value<>160 then raise exception 'FX-60 cross BUY expected 160, got %',v_value; end if;
  v_value:=erp.fx_cross_quote(f.base_currency_id,f.foreign_currency_id,'SELL',
    timestamptz '2999-01-02 12:00:00+00',f.branch_id);
  if v_value<>165 then raise exception 'FX-60 cross SELL expected 165, got %',v_value; end if;
  v_value:=erp.fx_cross_quote(f.foreign_currency_id,f.base_currency_id,'BUY',
    timestamptz '2999-01-02 12:00:00+00',f.branch_id);
  if v_value<>1::numeric/165 then raise exception 'FX-60 reverse cross BUY formula is wrong'; end if;
  v_value:=erp.fx_cross_quote(f.foreign_currency_id,f.base_currency_id,'SELL',
    timestamptz '2999-01-02 12:00:00+00',f.branch_id);
  if v_value<>1::numeric/160 then raise exception 'FX-60 reverse cross SELL formula is wrong'; end if;
  v_value:=erp.fx_cross_quote(f.foreign_currency_id,f.base_currency_id,'BOOK',
    timestamptz '2999-01-02 12:00:00+00',f.branch_id);
  if v_value<>1::numeric/162 then raise exception 'FX-60 reverse cross BOOK formula is wrong'; end if;

  if erp.fx_side('SALE_PRICING')<>'SELL'
     or erp.fx_side('LOCAL_PRICE_IN_USD')<>'BUY'
     or erp.fx_side('RECEIPT_USD')<>'BUY'
     or erp.fx_side('RECEIPT_LOCAL')<>'SELL'
     or erp.fx_side('PAYMENT_LOCAL')<>'SELL'
     or erp.fx_side('PAYMENT_USD')<>'SELL'
     or erp.fx_side('EXPENSE_SALARY')<>'SELL'
     or erp.fx_side('COST_PURCHASE')<>'BOOK'
     or erp.fx_side('BOOK_VALUATION')<>'BOOK' then
    raise exception 'FX-60 operation-side defaults do not match the approved map';
  end if;

  update public.settings set value_text='BOOK',updated_by=f.user_id
  where scope_type='GLOBAL' and setting_key='FX_SIDE_SALE_PRICING';
  if not found then
    insert into public.settings(scope_type,setting_key,value_text,updated_by)
    values ('GLOBAL','FX_SIDE_SALE_PRICING','BOOK',f.user_id);
  end if;
  update public.settings set value_text='BUY',updated_by=f.user_id
  where scope_type='BRANCH' and branch_id=f.branch_id
    and setting_key='FX_SIDE_SALE_PRICING';
  if not found then
    insert into public.settings(scope_type,branch_id,setting_key,value_text,updated_by)
    values ('BRANCH',f.branch_id,'FX_SIDE_SALE_PRICING','BUY',f.user_id);
  end if;
  update public.settings set value_text='BUY',updated_by=f.user_id
  where scope_type='USER' and user_id=f.user_id
    and setting_key='FX_SIDE_SALE_PRICING';
  if not found then
    insert into public.settings(scope_type,user_id,setting_key,value_text,updated_by)
    values ('USER',f.user_id,'FX_SIDE_SALE_PRICING','BUY',f.user_id);
  end if;
  if erp.fx_side('SALE_PRICING')<>'BOOK' then
    raise exception 'FX-60 fx_side must read GLOBAL only';
  end if;

  if erp.fx_base_amount(10000000,162)<>round(10000000::numeric/162,4) then
    raise exception 'FX-60 base amount must divide by book quote without a rounded inverse';
  end if;
  if erp.fx_base_amount(1550,152)<>10.1974 then
    raise exception 'FX-60 book conversion example expected 10.1974, got %',
      erp.fx_base_amount(1550,152);
  end if;

  update pg_temp.fx60_fixture set first_rate_id=v_first,latest_rate_id=v_latest;
end
$quotes$;

do $constraints$
declare
  f record;
  v_applied_at constant timestamptz:=timestamptz '2026-12-25 05:25:36+00';
begin
  select * into f from pg_temp.fx60_fixture;
  begin
    insert into public.exchange_rates(
      from_currency_id,to_currency_id,rate,buy_quote,book_quote,sell_quote,
      rate_date,is_approved,source,note
    ) values (
      f.base_currency_id,f.foreign_currency_id,150,170,160,165,
      timestamptz '2999-01-03 10:00:00+00',false,'manual','FX-60 invalid order'
    );
    raise exception 'FX-60 accepted buy_quote > book_quote';
  exception when check_violation then
    null;
  end;
  if exists(select 1 from public.purchase_invoices where id=28
    and (fx_quote is not null or fx_side is not null or fx_rate_id is not null or fx_at is not null)) then
    raise exception 'FX-60 changed historical purchase invoice 28 snapshot fields';
  end if;
  -- FX-60 backfilled rows that already existed, including inverse pairs.
  -- Current three-sided quotes can legitimately differ from the BOOK rate.
  if not exists(select 1 from public.exchange_rates where created_at<v_applied_at) then
    raise exception 'FX-60 test requires pre-migration rate history';
  end if;
  if exists(select 1 from public.exchange_rates where created_at<v_applied_at
      and (buy_quote is distinct from rate or sell_quote is distinct from rate
        or book_quote is distinct from rate)) then
    raise exception 'FX-60 legacy history was not backfilled from rate';
  end if;
end
$constraints$;

-- Verify the document snapshot trigger uses the correct operation side and
-- stores the quote and approved row identity separately from legacy rate.
create temp table fx60_sale_probe(
  branch_id bigint,currency_id bigint,sale_date timestamptz,doc_status text,
  fx_quote numeric,fx_side text,fx_rate_id bigint,fx_at timestamptz
);
create trigger fx60_sale_snapshot before insert or update
on fx60_sale_probe for each row execute function erp.fx_snapshot_sale();

create temp table fx60_purchase_probe(
  branch_id bigint,currency_id bigint,invoice_date date,doc_status text,
  exchange_rate numeric,exchange_rate_reason text,exchange_rate_set_by uuid,
  exchange_rate_reference_id bigint,fx_quote numeric,fx_side text,
  fx_rate_id bigint,fx_at timestamptz
);
create trigger fx60_purchase_snapshot before insert or update
on fx60_purchase_probe for each row execute function erp.fx_snapshot_purchase();

create temp table fx60_expense_probe(
  branch_id bigint,currency_id bigint,expense_date timestamptz,status text,
  reversal_of_id bigint,exchange_rate numeric,
  fx_quote numeric,fx_side text,fx_rate_id bigint,fx_at timestamptz
);
create trigger fx60_expense_snapshot before insert or update
on fx60_expense_probe for each row execute function erp.fx_snapshot_expense();

do $snapshots$
declare f record; r record; v_expected numeric;
begin
  select * into f from pg_temp.fx60_fixture;
  insert into fx60_sale_probe(branch_id,currency_id,sale_date,doc_status)
  values (f.branch_id,f.foreign_currency_id,
    timestamptz '2999-01-02 12:00:00+00','DRAFT');
  select * into r from fx60_sale_probe;
  if r.fx_quote<>162 or r.fx_side<>'BOOK'
     or r.fx_rate_id<>f.latest_rate_id
     or r.fx_at<>timestamptz '2999-01-02 12:00:00+00' then
    raise exception 'FX-60 sale snapshot incorrect: %',row_to_json(r);
  end if;

  insert into fx60_purchase_probe(branch_id,currency_id,invoice_date,doc_status,exchange_rate)
  values (f.branch_id,f.foreign_currency_id,date '2999-01-02','DRAFT',1::numeric/162);
  select * into r from fx60_purchase_probe;
  if r.fx_quote<>162 or r.fx_side<>'BOOK'
     or r.fx_rate_id<>f.latest_rate_id then
    raise exception 'FX-60 purchase snapshot incorrect: %',row_to_json(r);
  end if;

  insert into fx60_expense_probe(branch_id,currency_id,expense_date,status)
  values (f.branch_id,f.foreign_currency_id,
    timestamptz '2999-01-02 12:00:00+00','DRAFT');
  select * into r from fx60_expense_probe;
  if r.fx_quote<>162 or r.fx_side<>'BOOK'
     or r.fx_rate_id<>f.latest_rate_id then
    raise exception 'FX-60 expense snapshot incorrect: %',row_to_json(r);
  end if;
end
$snapshots$;

rollback;
