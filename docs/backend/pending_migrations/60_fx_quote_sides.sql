do $preflight$
begin
  if md5(pg_get_functiondef('public.get_fx_rate(bigint,timestamp with time zone,bigint)'::regprocedure))
     is distinct from '533803b12b2c49804c61390c8bf4ce7a' then
    raise exception 'FX-60 preflight: get_fx_rate changed';
  end if;
  if md5(pg_get_functiondef('public.get_purchase_fx_rate(bigint,date,bigint)'::regprocedure))
     is distinct from '11678ccd8e55934bfb964b8db2650be4' then
    raise exception 'FX-60 preflight: get_purchase_fx_rate changed';
  end if;
  if to_regprocedure('erp.fx_side(text)') is not null
     or to_regprocedure('erp.fx_quote(bigint,text,timestamp with time zone,bigint)') is not null
     or to_regprocedure('public.fx_quote(bigint,text,timestamp with time zone,bigint)') is not null then
    raise exception 'FX-60 preflight: quote functions already exist';
  end if;
  if exists (
    select 1 from information_schema.columns
    where table_schema='public' and table_name='exchange_rates'
      and column_name in ('buy_quote','sell_quote','book_quote')
  ) then
    raise exception 'FX-60 preflight: quote columns already exist';
  end if;
end
$preflight$;

alter table public.exchange_rates
  add column buy_quote numeric(20,8),
  add column sell_quote numeric(20,8),
  add column book_quote numeric(20,8);

-- The rate history is immutable. Temporarily disable only its immutability
-- trigger while backfilling the three new snapshots from the legacy rate.
alter table public.exchange_rates disable trigger trg_fx_guard;
alter table public.exchange_rates disable trigger trg_audit_rate;
alter table public.exchange_rates disable trigger trg_set_updated_at;
update public.exchange_rates
set buy_quote=rate, sell_quote=rate, book_quote=rate;
alter table public.exchange_rates enable trigger trg_set_updated_at;
alter table public.exchange_rates enable trigger trg_audit_rate;
alter table public.exchange_rates enable trigger trg_fx_guard;

alter table public.exchange_rates
  alter column buy_quote set not null,
  alter column sell_quote set not null,
  alter column book_quote set not null,
  add constraint ck_exchange_rates_quotes_positive
    check (buy_quote>0 and book_quote>0 and sell_quote>0),
  add constraint ck_exchange_rates_quotes_order
    check (buy_quote<=book_quote and book_quote<=sell_quote),
  add constraint ck_exchange_rates_legacy_book
    check (rate=book_quote);

create or replace function erp.fx_rate_quotes_default()
returns trigger
language plpgsql
security definer
set search_path to ''
as $function$
begin
  if tg_op='INSERT' then
    new.buy_quote:=coalesce(new.buy_quote,new.rate);
    new.book_quote:=coalesce(new.book_quote,new.rate);
    new.sell_quote:=coalesce(new.sell_quote,new.rate);
    new.rate:=new.book_quote;
  end if;
  return new;
end
$function$;

create trigger trg_00_fx_quote_defaults
before insert on public.exchange_rates
for each row execute function erp.fx_rate_quotes_default();

create or replace function erp.fx_side(p_operation text)
returns text
language plpgsql
stable
security definer
set search_path to ''
as $function$
declare
  v_operation text:=upper(btrim(coalesce(p_operation,'')));
  v_default text;
  v_setting text;
begin
  v_default:=case v_operation
    when 'SALE_PRICING' then 'SELL'
    when 'LOCAL_PRICE_IN_USD' then 'BUY'
    when 'RECEIPT_USD' then 'BUY'
    when 'RECEIPT_LOCAL' then 'SELL'
    when 'PAYMENT_LOCAL' then 'SELL'
    when 'PAYMENT_USD' then 'SELL'
    when 'EXPENSE_SALARY' then 'SELL'
    when 'COST_PURCHASE' then 'BOOK'
    when 'BOOK_VALUATION' then 'BOOK'
    else null
  end;
  if v_default is null then
    perform erp.raise_err('ERP22','INVALID_STATE',
      'عملية سعر الصرف غير معروفة','operation='||v_operation);
  end if;
  select upper(btrim(s.value_text)) into v_setting
  from public.settings s
  where s.scope_type='GLOBAL'
    and s.setting_key='FX_SIDE_'||v_operation
  order by s.updated_at desc,s.id desc
  limit 1;
  if v_setting in ('BUY','SELL','BOOK') then
    return v_setting;
  end if;
  return v_default;
end
$function$;

create or replace function erp.fx_quote(
  p_currency_id bigint,
  p_side text,
  p_at timestamptz,
  p_branch_id bigint default null
)
returns jsonb
language plpgsql
stable
security definer
set search_path to ''
as $function$
declare
  v_base bigint:=erp.base_currency_id();
  v_side text:=upper(btrim(coalesce(p_side,'')));
  v_rate_id bigint;
  v_rate_date timestamptz;
  v_source text;
  v_buy numeric;
  v_sell numeric;
  v_book numeric;
  v_quote numeric;
  v_age numeric;
  v_max_age numeric;
  v_max_deviation numeric;
begin
  if p_currency_id is null or p_at is null
     or v_side not in ('BUY','SELL','BOOK')
     or not exists(select 1 from public.currencies c
       where c.id=p_currency_id and c.is_active) then
    perform erp.raise_err('ERP22','INVALID_STATE',
      'عملة أو جهة أو تاريخ سعر الصرف غير صالح');
  end if;
  v_max_age:=erp.fx_max_age_hours(p_branch_id,auth.uid());
  v_max_deviation:=erp.fx_max_deviation_percent(p_branch_id,auth.uid());
  if p_currency_id=v_base then
    return jsonb_build_object(
      'rate_id',null,'base_currency_id',v_base,'quote',1,
      'exchange_rate',1,'side',v_side,'rate_date',null,'source','base',
      'is_stale',false,'max_age_hours',v_max_age,
      'max_deviation_percent',v_max_deviation
    );
  end if;

  -- Only the canonical USD -> foreign-currency pair is operational.
  -- Historical inverse rows remain stored but are never selected here.
  select e.id,e.rate_date,e.source,e.buy_quote,e.sell_quote,e.book_quote
    into v_rate_id,v_rate_date,v_source,v_buy,v_sell,v_book
  from public.exchange_rates e
  where e.from_currency_id=v_base
    and e.to_currency_id=p_currency_id
    and e.is_approved
    and e.rate_date<=p_at
  order by e.rate_date desc,e.id desc
  limit 1;
  if v_rate_id is null then
    perform erp.raise_err('ERP15','TRANSFER_RATE_INVALID',
      'لا يوجد سعر صرف معتمد لهذه العملة عند تاريخ العملية',
      format('currency_id=%s;side=%s;at=%s',p_currency_id,v_side,p_at));
  end if;
  v_quote:=case v_side
    when 'BUY' then v_buy
    when 'SELL' then v_sell
    else v_book
  end;
  v_age:=extract(epoch from (p_at-v_rate_date))/3600;
  return jsonb_build_object(
    'rate_id',v_rate_id,'base_currency_id',v_base,'quote',v_quote,
    'exchange_rate',1/v_quote,'side',v_side,'rate_date',v_rate_date,
    'source',v_source,'is_stale',v_age>v_max_age,
    'max_age_hours',v_max_age,'max_deviation_percent',v_max_deviation
  );
end
$function$;

create or replace function erp.fx_cross_quote(
  p_from_currency_id bigint,
  p_to_currency_id bigint,
  p_side text,
  p_at timestamptz,
  p_branch_id bigint default null
)
returns numeric
language plpgsql
stable
security definer
set search_path to ''
as $function$
declare
  v_side text:=upper(btrim(coalesce(p_side,'')));
  v_from_buy numeric;
  v_from_sell numeric;
  v_from_book numeric;
  v_to_buy numeric;
  v_to_sell numeric;
  v_to_book numeric;
begin
  if p_from_currency_id=p_to_currency_id then return 1; end if;
  if v_side not in ('BUY','SELL','BOOK') then
    perform erp.raise_err('ERP22','INVALID_STATE','جهة السعر المتقاطع غير صالحة');
  end if;
  select
    (erp.fx_quote(p_from_currency_id,'BUY',p_at,p_branch_id)->>'quote')::numeric,
    (erp.fx_quote(p_from_currency_id,'SELL',p_at,p_branch_id)->>'quote')::numeric,
    (erp.fx_quote(p_from_currency_id,'BOOK',p_at,p_branch_id)->>'quote')::numeric
    into v_from_buy,v_from_sell,v_from_book;
  select
    (erp.fx_quote(p_to_currency_id,'BUY',p_at,p_branch_id)->>'quote')::numeric,
    (erp.fx_quote(p_to_currency_id,'SELL',p_at,p_branch_id)->>'quote')::numeric,
    (erp.fx_quote(p_to_currency_id,'BOOK',p_at,p_branch_id)->>'quote')::numeric
    into v_to_buy,v_to_sell,v_to_book;
  return case v_side
    when 'BUY' then v_to_buy/v_from_sell
    when 'SELL' then v_to_sell/v_from_buy
    else v_to_book/v_from_book
  end;
end
$function$;

create or replace function erp.fx_base_amount(p_amount numeric,p_book_quote numeric)
returns numeric
language plpgsql
immutable
set search_path to ''
as $function$
begin
  if p_amount is null or p_book_quote is null or p_book_quote<=0 then
    raise exception 'FX base amount requires a positive book quote';
  end if;
  return round(p_amount/p_book_quote,4);
end
$function$;

create or replace function public.fx_quote(
  p_currency_id bigint,
  p_side text,
  p_at timestamptz,
  p_branch_id bigint default null
)
returns jsonb
language plpgsql
stable
security definer
set search_path to ''
as $function$
begin
  if auth.uid() is null then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','تسجيل الدخول مطلوب');
  end if;
  perform erp.require_perm(array[
    'finance.payments','finance.expenses','sales.create','sales.post',
    'purchasing.view','purchasing.create','purchasing.post'
  ]);
  perform erp.require_branch(p_branch_id);
  return erp.fx_quote(p_currency_id,p_side,p_at,p_branch_id);
end
$function$;

create or replace function public.get_fx_rate(
  p_currency_id bigint,
  p_at timestamptz,
  p_branch_id bigint default null
)
returns jsonb
language plpgsql
stable
security definer
set search_path to ''
as $function$
declare v_result jsonb;
begin
  if auth.uid() is null then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','تسجيل الدخول مطلوب');
  end if;
  perform erp.require_perm(array[
    'finance.payments','finance.expenses','sales.create','sales.post',
    'purchasing.view','purchasing.create','purchasing.post'
  ]);
  perform erp.require_branch(p_branch_id);
  v_result:=erp.fx_quote(
    p_currency_id,erp.fx_side('PAYMENT_LOCAL'),p_at,p_branch_id);
  return v_result;
end
$function$;

create or replace function public.get_purchase_fx_rate(
  p_currency_id bigint,
  p_invoice_date date,
  p_branch_id bigint default null
)
returns jsonb
language plpgsql
stable
security definer
set search_path to ''
as $function$
declare
  v_at timestamptz;
  v_result jsonb;
begin
  if auth.uid() is null then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','تسجيل الدخول مطلوب');
  end if;
  perform erp.require_perm(array['purchasing.view','purchasing.create','purchasing.post']);
  perform erp.require_branch(p_branch_id);
  if p_invoice_date is null then
    perform erp.raise_err('ERP22','INVALID_STATE','تاريخ فاتورة الشراء غير صالح');
  end if;
  v_at:=((p_invoice_date+1)::timestamp at time zone
    coalesce(nullif(erp.get_setting('TIMEZONE',p_branch_id,auth.uid()),''),'UTC'))
    - interval '1 microsecond';
  v_result:=erp.fx_quote(
    p_currency_id,erp.fx_side('COST_PURCHASE'),v_at,p_branch_id);
  return v_result;
end
$function$;

alter table public.sales
  add column fx_quote numeric(30,12),
  add column fx_side text,
  add column fx_rate_id bigint references public.exchange_rates(id) on delete restrict,
  add column fx_at timestamptz;
alter table public.purchase_invoices
  add column fx_quote numeric(30,12),
  add column fx_side text,
  add column fx_rate_id bigint references public.exchange_rates(id) on delete restrict,
  add column fx_at timestamptz;
alter table public.expenses
  add column fx_quote numeric(30,12),
  add column fx_side text,
  add column fx_rate_id bigint references public.exchange_rates(id) on delete restrict,
  add column fx_at timestamptz;
alter table public.payment_lines
  add column fx_quote numeric(30,12),
  add column fx_side text,
  add column fx_rate_id bigint references public.exchange_rates(id) on delete restrict,
  add column fx_at timestamptz;
alter table public.sales_returns
  add column fx_quote numeric(30,12),
  add column fx_side text,
  add column fx_rate_id bigint references public.exchange_rates(id) on delete restrict,
  add column fx_at timestamptz;
alter table public.purchase_returns
  add column fx_quote numeric(30,12),
  add column fx_side text,
  add column fx_rate_id bigint references public.exchange_rates(id) on delete restrict,
  add column fx_at timestamptz;

alter table public.sales add constraint ck_sales_fx_snapshot
  check ((fx_quote is null and fx_side is null and fx_rate_id is null and fx_at is null)
      or (fx_quote>0 and fx_side in ('BUY','SELL','BOOK') and fx_at is not null));
alter table public.purchase_invoices add constraint ck_purchase_invoices_fx_snapshot
  check ((fx_quote is null and fx_side is null and fx_rate_id is null and fx_at is null)
      or (fx_quote>0 and fx_side in ('BUY','SELL','BOOK') and fx_at is not null));
alter table public.expenses add constraint ck_expenses_fx_snapshot
  check ((fx_quote is null and fx_side is null and fx_rate_id is null and fx_at is null)
      or (fx_quote>0 and fx_side in ('BUY','SELL','BOOK') and fx_at is not null));
alter table public.payment_lines add constraint ck_payment_lines_fx_snapshot
  check ((fx_quote is null and fx_side is null and fx_rate_id is null and fx_at is null)
      or (fx_quote>0 and fx_side in ('BUY','SELL','BOOK') and fx_at is not null));
alter table public.sales_returns add constraint ck_sales_returns_fx_snapshot
  check ((fx_quote is null and fx_side is null and fx_rate_id is null and fx_at is null)
      or (fx_quote>0 and fx_side in ('BUY','SELL','BOOK') and fx_at is not null));
alter table public.purchase_returns add constraint ck_purchase_returns_fx_snapshot
  check ((fx_quote is null and fx_side is null and fx_rate_id is null and fx_at is null)
      or (fx_quote>0 and fx_side in ('BUY','SELL','BOOK') and fx_at is not null));

create or replace function erp.fx_snapshot_sale()
returns trigger
language plpgsql
security definer
set search_path to ''
as $function$
declare v_quote jsonb; v_side text;
begin
  if tg_op='INSERT' then
    if new.fx_quote is not null or new.fx_side is not null
       or new.fx_rate_id is not null or new.fx_at is not null then
      perform erp.raise_err('ERP16','PERMISSION_DENIED','بيانات سعر الصرف المحفوظة يحددها الخادم');
    end if;
  elsif new.fx_quote is distinct from old.fx_quote
     or new.fx_side is distinct from old.fx_side
     or new.fx_rate_id is distinct from old.fx_rate_id
     or new.fx_at is distinct from old.fx_at then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','بيانات سعر الصرف المحفوظة غير قابلة للتعديل');
  end if;
  if new.doc_status<>'DRAFT' then return new; end if;
  if tg_op='UPDATE' and new.currency_id is not distinct from old.currency_id
     and new.sale_date is not distinct from old.sale_date then
    return new;
  end if;
  v_side:=erp.fx_side('SALE_PRICING');
  v_quote:=erp.fx_quote(new.currency_id,v_side,new.sale_date,new.branch_id);
  new.fx_quote:=(v_quote->>'quote')::numeric;
  new.fx_side:=v_side;
  new.fx_rate_id:=(v_quote->>'rate_id')::bigint;
  new.fx_at:=new.sale_date;
  return new;
end
$function$;

create or replace function erp.fx_snapshot_purchase()
returns trigger
language plpgsql
security definer
set search_path to ''
as $function$
declare
  v_at timestamptz;
  v_quote jsonb;
  v_side text:='BOOK';
begin
  if tg_op='INSERT' then
    if new.fx_quote is not null or new.fx_side is not null
       or new.fx_rate_id is not null or new.fx_at is not null then
      perform erp.raise_err('ERP16','PERMISSION_DENIED','بيانات سعر الصرف المحفوظة يحددها الخادم');
    end if;
  elsif new.fx_quote is distinct from old.fx_quote
     or new.fx_side is distinct from old.fx_side
     or new.fx_rate_id is distinct from old.fx_rate_id
     or new.fx_at is distinct from old.fx_at then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','بيانات سعر الصرف المحفوظة غير قابلة للتعديل');
  end if;
  if new.doc_status<>'DRAFT' then return new; end if;
  if tg_op='UPDATE' and new.currency_id is not distinct from old.currency_id
     and new.invoice_date is not distinct from old.invoice_date
     and new.exchange_rate is not distinct from old.exchange_rate
     and new.exchange_rate_reason is not distinct from old.exchange_rate_reason then
    return new;
  end if;
  v_at:=((new.invoice_date+1)::timestamp at time zone
    coalesce(nullif(erp.get_setting('TIMEZONE',new.branch_id,auth.uid()),''),'UTC'))
    - interval '1 microsecond';
  v_quote:=erp.fx_quote(new.currency_id,v_side,v_at,new.branch_id);
  if new.exchange_rate_set_by is not null then
    if new.exchange_rate is null or new.exchange_rate<=0 then
      perform erp.raise_err('ERP15','TRANSFER_RATE_INVALID','سعر الصرف اليدوي غير صالح');
    end if;
    new.fx_quote:=1/new.exchange_rate;
    new.fx_rate_id:=new.exchange_rate_reference_id;
  else
    new.fx_quote:=(v_quote->>'quote')::numeric;
    new.fx_rate_id:=(v_quote->>'rate_id')::bigint;
  end if;
  new.fx_side:=v_side;
  new.fx_at:=v_at;
  return new;
end
$function$;

create or replace function erp.fx_snapshot_expense()
returns trigger
language plpgsql
security definer
set search_path to ''
as $function$
declare v_quote jsonb; v_side text:='BOOK';
begin
  if tg_op='INSERT' then
    if new.fx_quote is not null or new.fx_side is not null
       or new.fx_rate_id is not null or new.fx_at is not null then
      perform erp.raise_err('ERP16','PERMISSION_DENIED','بيانات سعر الصرف المحفوظة يحددها الخادم');
    end if;
  elsif new.fx_quote is distinct from old.fx_quote
     or new.fx_side is distinct from old.fx_side
     or new.fx_rate_id is distinct from old.fx_rate_id
     or new.fx_at is distinct from old.fx_at then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','بيانات سعر الصرف المحفوظة غير قابلة للتعديل');
  end if;
  if new.reversal_of_id is not null then
    select coalesce(e.fx_quote,case when e.exchange_rate>0 then 1/e.exchange_rate end),
      coalesce(e.fx_side,'BOOK'),e.fx_rate_id,coalesce(e.fx_at,e.expense_date)
    into new.fx_quote,new.fx_side,new.fx_rate_id,new.fx_at
    from public.expenses e where e.id=new.reversal_of_id;
    return new;
  end if;
  if tg_op='UPDATE' and new.status<>'DRAFT' then return new; end if;
  if tg_op='UPDATE' and new.currency_id is not distinct from old.currency_id
     and new.expense_date is not distinct from old.expense_date then
    return new;
  end if;
  v_quote:=erp.fx_quote(new.currency_id,v_side,new.expense_date,new.branch_id);
  new.fx_quote:=(v_quote->>'quote')::numeric;
  new.fx_side:=v_side;
  new.fx_rate_id:=(v_quote->>'rate_id')::bigint;
  new.fx_at:=new.expense_date;
  return new;
end
$function$;

create or replace function erp.fx_snapshot_payment_line()
returns trigger
language plpgsql
security definer
set search_path to ''
as $function$
declare
  v_payment public.payments;
  v_parent public.payment_lines;
  v_operation text;
  v_side text;
  v_quote jsonb;
begin
  if tg_op='INSERT' then
    if new.fx_quote is not null or new.fx_side is not null
       or new.fx_rate_id is not null or new.fx_at is not null then
      perform erp.raise_err('ERP16','PERMISSION_DENIED','بيانات سعر الصرف المحفوظة يحددها الخادم');
    end if;
  elsif new.fx_quote is distinct from old.fx_quote
     or new.fx_side is distinct from old.fx_side
     or new.fx_rate_id is distinct from old.fx_rate_id
     or new.fx_at is distinct from old.fx_at then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','بيانات سعر الصرف المحفوظة غير قابلة للتعديل');
  end if;
  select * into v_payment from public.payments p where p.id=new.payment_id;
  if v_payment.id is null or v_payment.status<>'DRAFT' then return new; end if;
  if v_payment.reversal_of_payment_id is not null or v_payment.payment_type='REFUND'
     or new.line_type='CHANGE_GIVEN' then
    if new.parent_line_id is not null then
      select * into v_parent from public.payment_lines l where l.id=new.parent_line_id;
    end if;
    if v_parent.id is null and v_payment.reversal_of_payment_id is not null then
      select * into v_parent
      from public.payment_lines l
      where l.payment_id=v_payment.reversal_of_payment_id
        and l.financial_account_id=new.financial_account_id
        and l.currency_id=new.currency_id
        and l.amount=new.amount
        and l.line_type=new.line_type
      order by l.id
      limit 1;
    end if;
    if v_parent.id is not null then
      new.fx_quote:=coalesce(v_parent.fx_quote,
        case when v_parent.exchange_rate>0 then 1/v_parent.exchange_rate end);
      new.fx_side:=coalesce(v_parent.fx_side,'BOOK');
      new.fx_rate_id:=v_parent.fx_rate_id;
      select coalesce(v_parent.fx_at,p.payment_date) into new.fx_at
      from public.payments p where p.id=v_parent.payment_id;
    end if;
    return new;
  end if;
  v_operation:=case
    when v_payment.payment_type='CUSTOMER_RECEIPT' and new.currency_id=erp.base_currency_id()
      then 'RECEIPT_USD'
    when v_payment.payment_type='CUSTOMER_RECEIPT' then 'RECEIPT_LOCAL'
    when new.currency_id=erp.base_currency_id() then 'PAYMENT_USD'
    else 'PAYMENT_LOCAL'
  end;
  v_side:=erp.fx_side(v_operation);
  v_quote:=erp.fx_quote(new.currency_id,v_side,v_payment.payment_date,v_payment.branch_id);
  new.fx_quote:=(v_quote->>'quote')::numeric;
  new.fx_side:=v_side;
  new.fx_rate_id:=(v_quote->>'rate_id')::bigint;
  new.fx_at:=v_payment.payment_date;
  return new;
end
$function$;

create or replace function erp.fx_snapshot_sales_return()
returns trigger
language plpgsql
security definer
set search_path to ''
as $function$
declare v_sale public.sales;
begin
  if tg_op='INSERT' and (new.fx_quote is not null or new.fx_side is not null
      or new.fx_rate_id is not null or new.fx_at is not null) then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','بيانات سعر المرتجع يحددها الخادم');
  elsif tg_op='UPDATE' and (new.fx_quote is distinct from old.fx_quote
      or new.fx_side is distinct from old.fx_side
      or new.fx_rate_id is distinct from old.fx_rate_id
      or new.fx_at is distinct from old.fx_at) then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','بيانات سعر المرتجع غير قابلة للتعديل');
  end if;
  select * into v_sale from public.sales s where s.id=new.sale_id;
  if v_sale.id is null then
    perform erp.raise_err('ERP22','INVALID_STATE','فاتورة البيع الأصلية غير موجودة');
  end if;
  new.fx_quote:=coalesce(v_sale.fx_quote,
    case when v_sale.exchange_rate>0 then 1/v_sale.exchange_rate end);
  new.fx_side:=coalesce(v_sale.fx_side,'BOOK');
  new.fx_rate_id:=v_sale.fx_rate_id;
  new.fx_at:=coalesce(v_sale.fx_at,v_sale.sale_date);
  return new;
end
$function$;

create or replace function erp.fx_snapshot_purchase_return()
returns trigger
language plpgsql
security definer
set search_path to ''
as $function$
declare v_invoice public.purchase_invoices;
begin
  if tg_op='INSERT' and (new.fx_quote is not null or new.fx_side is not null
      or new.fx_rate_id is not null or new.fx_at is not null) then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','بيانات سعر المرتجع يحددها الخادم');
  elsif tg_op='UPDATE' and (new.fx_quote is distinct from old.fx_quote
      or new.fx_side is distinct from old.fx_side
      or new.fx_rate_id is distinct from old.fx_rate_id
      or new.fx_at is distinct from old.fx_at) then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','بيانات سعر المرتجع غير قابلة للتعديل');
  end if;
  select * into v_invoice from public.purchase_invoices p
  where p.id=new.purchase_invoice_id;
  if v_invoice.id is null then
    perform erp.raise_err('ERP22','INVALID_STATE','فاتورة الشراء الأصلية غير موجودة');
  end if;
  new.fx_quote:=coalesce(v_invoice.fx_quote,
    case when v_invoice.exchange_rate>0 then 1/v_invoice.exchange_rate end);
  new.fx_side:=coalesce(v_invoice.fx_side,'BOOK');
  new.fx_rate_id:=v_invoice.fx_rate_id;
  new.fx_at:=coalesce(v_invoice.fx_at,
    ((v_invoice.invoice_date+1)::timestamp at time zone
      coalesce(nullif(erp.get_setting('TIMEZONE',v_invoice.branch_id,auth.uid()),''),'UTC'))
      - interval '1 microsecond');
  return new;
end
$function$;

create or replace function erp.fx_refresh_payment_lines()
returns trigger
language plpgsql
security definer
set search_path to ''
as $function$
declare v_line record;
begin
  if new.status='DRAFT' and new.payment_date is distinct from old.payment_date then
    for v_line in
      select id from public.payment_lines where payment_id=new.id order by id
    loop
      update public.payment_lines set exchange_rate=exchange_rate where id=v_line.id;
    end loop;
  end if;
  return new;
end
$function$;

create trigger trg_z_fx_snapshot before insert or update on public.sales
for each row execute function erp.fx_snapshot_sale();
create trigger trg_z_fx_snapshot before insert or update on public.purchase_invoices
for each row execute function erp.fx_snapshot_purchase();
create trigger trg_z_fx_snapshot before insert or update on public.expenses
for each row execute function erp.fx_snapshot_expense();
create trigger trg_z_fx_snapshot before insert or update on public.payment_lines
for each row execute function erp.fx_snapshot_payment_line();
create trigger trg_z_fx_snapshot before insert or update on public.sales_returns
for each row execute function erp.fx_snapshot_sales_return();
create trigger trg_z_fx_snapshot before insert or update on public.purchase_returns
for each row execute function erp.fx_snapshot_purchase_return();
create trigger trg_fx_refresh_payment_lines after update of payment_date on public.payments
for each row execute function erp.fx_refresh_payment_lines();

create or replace view public.v_latest_approved_exchange_rates as
select distinct on (from_currency_id,to_currency_id)
  id,from_currency_id,to_currency_id,rate,rate_date,source,note,
  is_approved,created_by,created_at,buy_quote,sell_quote,book_quote
from public.exchange_rates
where is_approved is true
order by from_currency_id,to_currency_id,rate_date desc,id desc;

revoke all on function erp.fx_rate_quotes_default() from public,anon,authenticated;
revoke all on function erp.fx_side(text) from public,anon,authenticated;
revoke all on function erp.fx_quote(bigint,text,timestamp with time zone,bigint) from public,anon,authenticated;
revoke all on function erp.fx_cross_quote(bigint,bigint,text,timestamp with time zone,bigint) from public,anon,authenticated;
revoke all on function erp.fx_base_amount(numeric,numeric) from public,anon,authenticated;
revoke all on function erp.fx_snapshot_sale() from public,anon,authenticated;
revoke all on function erp.fx_snapshot_purchase() from public,anon,authenticated;
revoke all on function erp.fx_snapshot_expense() from public,anon,authenticated;
revoke all on function erp.fx_snapshot_payment_line() from public,anon,authenticated;
revoke all on function erp.fx_snapshot_sales_return() from public,anon,authenticated;
revoke all on function erp.fx_snapshot_purchase_return() from public,anon,authenticated;
revoke all on function erp.fx_refresh_payment_lines() from public,anon,authenticated;
revoke all on function public.fx_quote(bigint,text,timestamp with time zone,bigint) from public,anon;
grant execute on function public.fx_quote(bigint,text,timestamp with time zone,bigint) to authenticated,service_role;
notify pgrst,'reload schema';
