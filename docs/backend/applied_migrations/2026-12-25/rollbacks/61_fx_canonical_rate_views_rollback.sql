drop view if exists public.v_exchange_rate_history;

create or replace view public.v_latest_approved_exchange_rates as
select distinct on (from_currency_id,to_currency_id)
  id,from_currency_id,to_currency_id,rate,rate_date,source,note,
  is_approved,created_by,created_at,buy_quote,sell_quote,book_quote
from public.exchange_rates
where is_approved is true
order by from_currency_id,to_currency_id,rate_date desc,id desc;

notify pgrst,'reload schema';
