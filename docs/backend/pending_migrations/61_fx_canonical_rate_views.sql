do $preflight$
begin
  if md5(pg_get_viewdef('public.v_latest_approved_exchange_rates'::regclass,true))
     is distinct from 'b7bbb84d3b85e73762d51e0c219a185a' then
    raise exception 'FX-61 preflight: latest approved view changed';
  end if;
  if to_regclass('public.v_exchange_rate_history') is not null then
    raise exception 'FX-61 preflight: canonical history view already exists';
  end if;
end
$preflight$;

create or replace view public.v_latest_approved_exchange_rates as
select distinct on (from_currency_id,to_currency_id)
  id,from_currency_id,to_currency_id,rate,rate_date,source,note,
  is_approved,created_by,created_at,buy_quote,sell_quote,book_quote
from public.exchange_rates
where is_approved is true
  and from_currency_id=erp.base_currency_id()
order by from_currency_id,to_currency_id,rate_date desc,id desc;

create view public.v_exchange_rate_history as
select
  id,from_currency_id,to_currency_id,rate,rate_date,source,note,
  is_approved,created_by,created_at,buy_quote,sell_quote,book_quote
from public.exchange_rates
where from_currency_id=erp.base_currency_id();

notify pgrst,'reload schema';
