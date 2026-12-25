do $preflight$
begin
  if exists(select 1 from public.exchange_rates
    where buy_quote is distinct from rate
       or sell_quote is distinct from rate
       or book_quote is distinct from rate) then
    raise exception 'FX-60 rollback blocked: side quotes contain data not representable by the legacy rate column';
  end if;
  if exists(select 1 from public.sales where fx_quote is not null or fx_side is not null or fx_rate_id is not null or fx_at is not null)
     or exists(select 1 from public.purchase_invoices where fx_quote is not null or fx_side is not null or fx_rate_id is not null or fx_at is not null)
     or exists(select 1 from public.expenses where fx_quote is not null or fx_side is not null or fx_rate_id is not null or fx_at is not null)
     or exists(select 1 from public.payment_lines where fx_quote is not null or fx_side is not null or fx_rate_id is not null or fx_at is not null)
     or exists(select 1 from public.sales_returns where fx_quote is not null or fx_side is not null or fx_rate_id is not null or fx_at is not null)
     or exists(select 1 from public.purchase_returns where fx_quote is not null or fx_side is not null or fx_rate_id is not null or fx_at is not null) then
    raise exception 'FX-60 rollback blocked: documents already contain FX snapshots';
  end if;
end
$preflight$;

drop trigger if exists trg_z_fx_snapshot on public.sales;
drop trigger if exists trg_z_fx_snapshot on public.purchase_invoices;
drop trigger if exists trg_z_fx_snapshot on public.expenses;
drop trigger if exists trg_z_fx_snapshot on public.payment_lines;
drop trigger if exists trg_z_fx_snapshot on public.sales_returns;
drop trigger if exists trg_z_fx_snapshot on public.purchase_returns;
drop trigger if exists trg_fx_refresh_payment_lines on public.payments;
drop trigger if exists trg_00_fx_quote_defaults on public.exchange_rates;

drop function if exists erp.fx_snapshot_sale();
drop function if exists erp.fx_snapshot_purchase();
drop function if exists erp.fx_snapshot_expense();
drop function if exists erp.fx_snapshot_payment_line();
drop function if exists erp.fx_snapshot_sales_return();
drop function if exists erp.fx_snapshot_purchase_return();
drop function if exists erp.fx_refresh_payment_lines();
drop function if exists erp.fx_rate_quotes_default();
drop function if exists public.fx_quote(bigint,text,timestamp with time zone,bigint);
drop function if exists erp.fx_cross_quote(bigint,bigint,text,timestamp with time zone,bigint);
drop function if exists erp.fx_quote(bigint,text,timestamp with time zone,bigint);
drop function if exists erp.fx_side(text);
drop function if exists erp.fx_base_amount(numeric,numeric);

alter table public.sales drop constraint ck_sales_fx_snapshot,
  drop column fx_quote,drop column fx_side,drop column fx_rate_id,drop column fx_at;
alter table public.purchase_invoices drop constraint ck_purchase_invoices_fx_snapshot,
  drop column fx_quote,drop column fx_side,drop column fx_rate_id,drop column fx_at;
alter table public.expenses drop constraint ck_expenses_fx_snapshot,
  drop column fx_quote,drop column fx_side,drop column fx_rate_id,drop column fx_at;
alter table public.payment_lines drop constraint ck_payment_lines_fx_snapshot,
  drop column fx_quote,drop column fx_side,drop column fx_rate_id,drop column fx_at;
alter table public.sales_returns drop constraint ck_sales_returns_fx_snapshot,
  drop column fx_quote,drop column fx_side,drop column fx_rate_id,drop column fx_at;
alter table public.purchase_returns drop constraint ck_purchase_returns_fx_snapshot,
  drop column fx_quote,drop column fx_side,drop column fx_rate_id,drop column fx_at;

alter table public.exchange_rates
  drop constraint ck_exchange_rates_quotes_positive,
  drop constraint ck_exchange_rates_quotes_order,
  drop constraint ck_exchange_rates_legacy_book,
  drop column buy_quote,drop column sell_quote,drop column book_quote;

create or replace view public.v_latest_approved_exchange_rates as
 select distinct on (from_currency_id,to_currency_id) id,from_currency_id,to_currency_id,rate,
   rate_date,source,note,is_approved,created_by,created_at
 from public.exchange_rates er
 where is_approved is true
 order by from_currency_id,to_currency_id,rate_date desc,id desc;

CREATE OR REPLACE FUNCTION public.get_fx_rate(p_currency_id bigint, p_at timestamp with time zone, p_branch_id bigint DEFAULT NULL::bigint)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_base bigint:=erp.base_currency_id();
  v_user uuid:=auth.uid();
  v_rate numeric;
  v_rate_id bigint;
  v_rate_date timestamptz;
  v_source text;
  v_age numeric;
  v_max_age numeric;
  v_max_deviation numeric;
begin
  if v_user is null then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','تسجيل الدخول مطلوب');
  end if;
  perform erp.require_perm(array[
    'finance.payments','finance.expenses','sales.create','sales.post',
    'purchasing.view','purchasing.create','purchasing.post'
  ]);
  perform erp.require_branch(p_branch_id);
  if p_currency_id is null or p_at is null
     or not exists(select 1 from public.currencies c where c.id=p_currency_id and c.is_active) then
    perform erp.raise_err('ERP22','INVALID_STATE','عملة أو تاريخ سعر الصرف غير صالح');
  end if;

  v_max_age:=erp.fx_max_age_hours(p_branch_id,v_user);
  v_max_deviation:=erp.fx_max_deviation_percent(p_branch_id,v_user);
  if p_currency_id=v_base then
    return jsonb_build_object(
      'rate_id',null,'base_currency_id',v_base,'exchange_rate',1,
      'rate_date',null,'source','base','is_stale',false,
      'max_age_hours',v_max_age,'max_deviation_percent',v_max_deviation
    );
  end if;

  select e.id,e.rate_date,e.source
    into v_rate_id,v_rate_date,v_source
  from public.exchange_rates e
  where e.is_approved and e.rate_date<=p_at
    and ((e.from_currency_id=p_currency_id and e.to_currency_id=v_base)
      or (e.from_currency_id=v_base and e.to_currency_id=p_currency_id))
  order by e.rate_date desc,e.id desc
  limit 1;
  v_rate:=erp.get_rate(p_currency_id,v_base,p_at);
  if v_rate is null or v_rate_id is null then
    perform erp.raise_err('ERP15','TRANSFER_RATE_INVALID',
      'لا يوجد سعر صرف معتمد لهذه العملة عند تاريخ العملية',
      format('currency_id=%s;at=%s',p_currency_id,p_at));
  end if;

  v_age:=extract(epoch from (p_at-v_rate_date))/3600;
  return jsonb_build_object(
    'rate_id',v_rate_id,'base_currency_id',v_base,'exchange_rate',v_rate,
    'rate_date',v_rate_date,'source',v_source,'is_stale',v_age>v_max_age,
    'max_age_hours',v_max_age,'max_deviation_percent',v_max_deviation
  );
end
$function$


CREATE OR REPLACE FUNCTION public.get_purchase_fx_rate(p_currency_id bigint, p_invoice_date date, p_branch_id bigint DEFAULT NULL::bigint)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_base bigint:=erp.base_currency_id();
  v_user uuid:=auth.uid();
  v_at timestamptz;
  v_rate numeric;
  v_rate_date timestamptz;
  v_rate_id bigint;
  v_source text;
  v_age numeric;
  v_max_age numeric;
  v_max_deviation numeric;
begin
  if v_user is null then perform erp.raise_err('ERP16','PERMISSION_DENIED','تسجيل الدخول مطلوب'); end if;
  perform erp.require_perm(array['purchasing.view','purchasing.create','purchasing.post']);
  perform erp.require_branch(p_branch_id);
  if p_invoice_date is null or not exists (
    select 1 from public.currencies c where c.id=p_currency_id and c.is_active
  ) then
    perform erp.raise_err('ERP22','INVALID_STATE','عملة أو تاريخ فاتورة الشراء غير صالح');
  end if;
  v_max_age:=erp.fx_max_age_hours(p_branch_id,v_user);
  v_max_deviation:=erp.fx_max_deviation_percent(p_branch_id,v_user);
  if p_currency_id=v_base then
    return jsonb_build_object('rate_id',null,'exchange_rate',1,'rate_date',null,
      'source','base','is_stale',false,'max_age_hours',v_max_age,
      'max_deviation_percent',v_max_deviation);
  end if;
  v_at:=((p_invoice_date+1)::timestamp at time zone
    coalesce(nullif(erp.get_setting('TIMEZONE',p_branch_id,v_user),''),'UTC'))
    - interval '1 microsecond';
  select e.id,e.rate_date,e.source into v_rate_id,v_rate_date,v_source
  from public.exchange_rates e
  where e.is_approved and e.rate_date<=v_at
    and ((e.from_currency_id=p_currency_id and e.to_currency_id=v_base)
      or (e.from_currency_id=v_base and e.to_currency_id=p_currency_id))
  order by e.rate_date desc,e.id desc limit 1;
  v_rate:=erp.get_rate(p_currency_id,v_base,v_at);
  if v_rate is null or v_rate_id is null then
    perform erp.raise_err('ERP15','TRANSFER_RATE_INVALID',
      'لا يوجد سعر صرف معتمد لهذه العملة في تاريخ الفاتورة',
      format('currency_id=%s;invoice_date=%s',p_currency_id,p_invoice_date));
  end if;
  v_age:=extract(epoch from (v_at-v_rate_date))/3600;
  return jsonb_build_object('rate_id',v_rate_id,'exchange_rate',v_rate,
    'rate_date',v_rate_date,'source',v_source,'is_stale',v_age>v_max_age,
    'max_age_hours',v_max_age,'max_deviation_percent',v_max_deviation);
end
$function$

notify pgrst,'reload schema';
