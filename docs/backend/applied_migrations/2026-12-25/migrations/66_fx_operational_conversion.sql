-- FX-66 separates operational conversion from accounting valuation.
-- The caller owns currency rounding. Sales and allocations retain their existing
-- line exchange-rate columns as the operational rates used for their amounts.
create function erp.fx_operational_conversion(
  p_from bigint,p_to bigint,p_at timestamptz,p_branch bigint,p_operation text
)
returns jsonb language plpgsql stable security definer set search_path to ''
as $function$
declare
  v_base bigint:=erp.base_currency_id();
  v_from_side text;
  v_to_side text;
  v_from jsonb;
  v_to jsonb;
begin
  case p_operation
    when 'PRICE' then
      v_from_side:=erp.fx_side('LOCAL_PRICE_IN_USD');
      v_to_side:=erp.fx_side('SALE_PRICING');
    when 'RECEIPT' then
      v_from_side:=erp.fx_side('RECEIPT_LOCAL');
      v_to_side:=erp.fx_side('RECEIPT_USD');
    when 'PAYMENT' then
      v_from_side:=erp.fx_side('PAYMENT_LOCAL');
      v_to_side:=erp.fx_side('PAYMENT_USD');
      if p_from<>v_base and p_to<>v_base then
        v_from_side:=case v_from_side
          when 'BUY' then 'SELL' when 'SELL' then 'BUY' else v_from_side end;
      end if;
    else
      raise exception 'Unsupported operational FX conversion: %',p_operation;
  end case;
  if p_from=p_to then
    return jsonb_build_object('rate',1);
  end if;
  v_from:=erp.fx_quote(p_from,v_from_side,p_at,p_branch);
  v_to:=erp.fx_quote(p_to,v_to_side,p_at,p_branch);
  return jsonb_build_object('rate',(v_to->>'quote')::numeric/(v_from->>'quote')::numeric,
    'source_rate_at',v_from->'rate_date','target_rate_at',v_to->'rate_date',
    'source_side',v_from->>'side','target_side',v_to->>'side');
end
$function$;
revoke all on function erp.fx_operational_conversion(bigint,bigint,timestamptz,bigint,text)
  from public,anon,authenticated;

-- Match the existing bodies before changing them. The pricing resolver has
-- two supported signatures of the conversion expression in migration history.
do $patch$
declare
  p record;
  v_body text;
  v_definitions jsonb:='{}'::jsonb;
  v_matches integer;
  v_pricing_matches integer:=0;
begin
  for p in select * from (values
    ('erp.resolve_price_core(bigint,bigint,bigint,timestamptz)',$old$ / erp.resolve_rate(v_list_cur, null, p_at)$old$,$new$ * (erp.fx_operational_conversion(v_base,v_list_cur,p_at,null,'PRICE')->>'rate')::numeric$new$,null),
    ('erp.resolve_price_core(bigint,bigint,bigint,timestamptz)',$old$v_amt * erp.resolve_rate(v_cur, null, p_at) / erp.resolve_rate(v_target, null, p_at)$old$,$new$v_amt * (erp.fx_operational_conversion(v_cur,v_target,p_at,null,'PRICE')->>'rate')::numeric$new$,'v_target'),
    ('erp.resolve_price_core(bigint,bigint,bigint,timestamptz)',$old$v_amt * erp.resolve_rate(v_cur, null, p_at) / erp.resolve_rate(p_display_currency, null, p_at)$old$,$new$v_amt * (erp.fx_operational_conversion(v_cur,p_display_currency,p_at,null,'PRICE')->>'rate')::numeric$new$,'p_display_currency'),
    ('erp.sale_item_fx_guard()',$old$erp.resolve_rate(new.list_price_currency_id,null,v_sale_at)
      / erp.resolve_rate(v_sale_currency,null,v_sale_at)$old$,$new$(erp.fx_operational_conversion(
      new.list_price_currency_id,v_sale_currency,v_sale_at,v_branch_id,'PRICE')->>'rate')::numeric$new$,null),
    ('erp.sale_item_fx_guard()',$old$  v_sale_currency bigint;$old$,$new$  v_sale_currency bigint;
  v_branch_id bigint;$new$,null),
    ('erp.sale_item_fx_guard()',$old$select s.currency_id,s.sale_date into v_sale_currency,v_sale_at$old$,$new$select s.currency_id,s.sale_date,s.branch_id into v_sale_currency,v_sale_at,v_branch_id$new$,null),
    ('public.refresh_draft_line_prices(bigint,bigint[])',$old$erp.resolve_rate(it.list_price_currency_id,null,s.sale_date)/v_head_rate$old$,$new$(erp.fx_operational_conversion(
          it.list_price_currency_id,s.currency_id,s.sale_date,s.branch_id,'PRICE')->>'rate')::numeric$new$,null),
    ('erp.payment_allocation_fx_guard()',$old$erp.resolve_rate(new.source_currency_id,null,v_payment.payment_date)
    / erp.resolve_rate(new.debt_currency_id,null,v_payment.payment_date)$old$,$new$(erp.fx_operational_conversion(
    new.source_currency_id,new.debt_currency_id,v_payment.payment_date,v_payment.branch_id,
    case when v_payment.payment_type='CUSTOMER_RECEIPT' then 'RECEIPT' else 'PAYMENT' end
  )->>'rate')::numeric$new$,null),
    ('erp.post_payment_core(bigint)',$old$erp.resolve_rate(al.source_currency_id,null,pay.payment_date)
          / erp.resolve_rate(al.debt_currency_id,null,pay.payment_date)$old$,$new$(erp.fx_operational_conversion(
          al.source_currency_id,al.debt_currency_id,pay.payment_date,pay.branch_id,
          case when pay.payment_type='CUSTOMER_RECEIPT' then 'RECEIPT' else 'PAYMENT' end
        )->>'rate')::numeric$new$,null),
    ('erp.fx_print_amount(numeric,bigint,bigint,timestamptz,bigint)',$old$declare v_from jsonb; v_to jsonb; v_amount numeric;
begin
  if p_from=p_to then
    return jsonb_build_object('currency_id',p_to,'amount',p_amount,'approximate',false);
  end if;
  v_from:=erp.fx_quote(p_from,erp.fx_side('LOCAL_PRICE_IN_USD'),p_at,p_branch);
  v_to:=erp.fx_quote(p_to,erp.fx_side('SALE_PRICING'),p_at,p_branch);
  v_amount:=erp.round_currency(p_amount/(v_from->>'quote')::numeric*(v_to->>'quote')::numeric,p_to);
  return jsonb_build_object('currency_id',p_to,'amount',v_amount,'approximate',true,
    'source_rate_at',v_from->'rate_date','target_rate_at',v_to->'rate_date','price_at',p_at,
    'source_side',v_from->>'side','target_side',v_to->>'side');$old$,$new$declare v_conversion jsonb; v_amount numeric;
begin
  if p_from=p_to then
    return jsonb_build_object('currency_id',p_to,'amount',p_amount,'approximate',false);
  end if;
  v_conversion:=erp.fx_operational_conversion(p_from,p_to,p_at,p_branch,'PRICE');
  v_amount:=erp.round_currency(p_amount*(v_conversion->>'rate')::numeric,p_to);
  return v_conversion - 'rate' || jsonb_build_object(
    'currency_id',p_to,'amount',v_amount,'approximate',true,'price_at',p_at);$new$,null)
  ) as patches(signature,before_text,after_text,pricing_target)
  loop
    v_body:=coalesce(v_definitions->>p.signature,
      replace(pg_get_functiondef(p.signature::regprocedure),E'\r\n',E'\n'));
    v_matches:=(length(v_body)-length(replace(v_body,p.before_text,'')))/length(p.before_text);
    if p.pricing_target is not null and v_matches=0 then continue; end if;
    if v_matches<>1 then
      raise exception 'FX-66 expected one match in %, got %',p.signature,v_matches;
    end if;
    if p.pricing_target is not null then v_pricing_matches:=v_pricing_matches+1; end if;
    v_definitions:=v_definitions||jsonb_build_object(p.signature,
      replace(v_body,p.before_text,p.after_text));
  end loop;
  if v_pricing_matches<>1 then
    raise exception 'FX-66 expected exactly one known price conversion expression';
  end if;
  for v_body in select value from jsonb_each_text(v_definitions) loop
    execute v_body;
  end loop;
end
$patch$;
