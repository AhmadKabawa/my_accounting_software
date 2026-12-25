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
