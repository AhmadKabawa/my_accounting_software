-- FX-04: base currency can never be manually overridden on a purchase invoice.
do $preflight$
begin
  if position('if p_currency = erp.base_currency_id()' in
      pg_get_functiondef('erp.resolve_purchase_rate(bigint,numeric,timestamp with time zone,text,bigint,uuid)'::regprocedure))>0 then
    raise exception 'FX-04 preflight failed: base-currency invariant is already present';
  end if;
end
$preflight$;

create or replace function erp.resolve_purchase_rate(
  p_currency bigint,p_given numeric,p_at timestamptz,p_reason text,
  p_branch bigint default null,p_user uuid default null
) returns numeric
language plpgsql stable security definer
set search_path to ''
as $function$
declare v_expected numeric; v_limit numeric;
begin
  v_expected:=erp.resolve_rate(p_currency,null,p_at);
  if p_given is null or round(p_given,8)=round(v_expected,8) then return v_expected; end if;
  if p_given<=0 then
    perform erp.raise_err('ERP15','TRANSFER_RATE_INVALID','سعر الصرف اليدوي يجب أن يكون موجباً');
  end if;
  if not erp.has_any_permission(array['fx.rate.manual']) then
    perform erp.raise_err('ERP16','PERMISSION_DENIED',
      'تعديل سعر الصرف يتطلب صلاحية fx.rate.manual','fx.rate.manual');
  end if;
  if nullif(btrim(p_reason),'') is null then
    perform erp.raise_err('ERP22','INVALID_STATE','سبب تعديل سعر الصرف اليدوي مطلوب');
  end if;
  v_limit:=erp.fx_max_deviation_percent(p_branch,p_user);
  if abs(p_given-v_expected)*100/v_expected>v_limit then
    perform erp.raise_err('ERP15','TRANSFER_RATE_INVALID',
      format('انحراف السعر اليدوي يتجاوز الحد المسموح (%s%%)',v_limit),
      format('expected=%s;given=%s;max_deviation_percent=%s',v_expected,p_given,v_limit));
  end if;
  return p_given;
end
$function$;

notify pgrst,'reload schema';
