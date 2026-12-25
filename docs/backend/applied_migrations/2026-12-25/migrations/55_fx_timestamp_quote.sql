-- FX-02: return an approved quote at the exact transaction timestamp.
do $preflight$
begin
  if to_regprocedure('public.get_fx_rate(bigint,timestamp with time zone,bigint)') is not null then
    raise exception 'FX-02 preflight failed: public.get_fx_rate already exists';
  end if;
  if md5(pg_get_functiondef('erp.get_rate(bigint,bigint,timestamp with time zone)'::regprocedure))
     <> '85ef20870fdbb39a45a6f95e6c91e7d3' then
    raise exception 'FX-02 preflight failed: erp.get_rate changed after phase 0';
  end if;
end
$preflight$;

create function public.get_fx_rate(
  p_currency_id bigint,
  p_at timestamp with time zone,
  p_branch_id bigint default null
) returns jsonb
language plpgsql
stable
security definer
set search_path to ''
as $function$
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
$function$;

revoke all on function public.get_fx_rate(bigint,timestamp with time zone,bigint)
  from public,anon;
grant execute on function public.get_fx_rate(bigint,timestamp with time zone,bigint)
  to authenticated;
notify pgrst,'reload schema';
