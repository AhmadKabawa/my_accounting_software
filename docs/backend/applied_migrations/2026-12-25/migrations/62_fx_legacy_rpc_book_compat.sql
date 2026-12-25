do $preflight$
begin
  if md5(pg_get_functiondef('public.get_fx_rate(bigint,timestamp with time zone,bigint)'::regprocedure))
     is distinct from 'f7b4c859f2dc3f6cf701da3f76dd6a96' then
    raise exception 'FX-62 preflight: legacy get_fx_rate changed';
  end if;
end
$preflight$;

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
  -- Compatibility RPCs keep the legacy book multiplier. New callers use fx_quote
  -- with an explicit side instead of interpreting this legacy field.
  v_result:=erp.fx_quote(p_currency_id,'BOOK',p_at,p_branch_id);
  return v_result;
end
$function$;
