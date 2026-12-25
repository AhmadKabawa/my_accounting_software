-- FX phase 4: additive, scoped server print data. Do not rewrite existing price or invoice rows.
do $$
begin
  if to_regprocedure('erp.fx_print_amount(numeric,bigint,bigint,timestamp with time zone,bigint)') is not null
  or to_regprocedure('public.get_product_print_data_fx(bigint[],bigint[],bigint[],timestamp with time zone,bigint)') is not null
  or to_regprocedure('public.get_purchase_invoice_print_data_fx(bigint,bigint[])') is not null then
    raise exception 'Unexpected existing print FX implementation';
  end if;
  if to_regprocedure('public.get_product_print_data(bigint[],bigint[],bigint[],timestamp with time zone)') is not null
    and md5(pg_get_functiondef(to_regprocedure('public.get_product_print_data(bigint[],bigint[],bigint[],timestamp with time zone)'))) <> '9e468ef51382dc982d17f0dd6d812534' then
    raise exception 'Unexpected live product print definition';
  end if;
end $$;

CREATE OR REPLACE FUNCTION erp.fx_print_amount(
  p_amount numeric,p_from bigint,p_to bigint,p_at timestamptz,p_branch bigint)
RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path TO ''
AS $$
declare v_from jsonb; v_to jsonb; v_amount numeric;
begin
  if p_from=p_to then
    return jsonb_build_object('currency_id',p_to,'amount',p_amount,'approximate',false);
  end if;
  v_from:=erp.fx_quote(p_from,erp.fx_side('LOCAL_PRICE_IN_USD'),p_at,p_branch);
  v_to:=erp.fx_quote(p_to,erp.fx_side('SALE_PRICING'),p_at,p_branch);
  v_amount:=erp.round_currency(p_amount/(v_from->>'quote')::numeric*(v_to->>'quote')::numeric,p_to);
  return jsonb_build_object('currency_id',p_to,'amount',v_amount,'approximate',true,
    'source_rate_at',v_from->'rate_date','target_rate_at',v_to->'rate_date','price_at',p_at,
    'source_side',v_from->>'side','target_side',v_to->>'side');
end $$;
revoke all on function erp.fx_print_amount(numeric,bigint,bigint,timestamptz,bigint) from public,anon,authenticated;

CREATE OR REPLACE FUNCTION public.get_product_print_data_fx(
  p_variant_ids bigint[],p_price_list_ids bigint[] DEFAULT NULL,
  p_currency_ids bigint[] DEFAULT NULL,p_at timestamptz DEFAULT now(),p_branch bigint DEFAULT NULL)
RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path TO ''
AS $$
declare v_data jsonb; v_pref jsonb; v_curs bigint[]; v_id bigint; v_item jsonb; v_price jsonb;
  v_items jsonb:='[]'; v_prices jsonb; v_values jsonb; v_native jsonb;
  v_cur_meta jsonb; v_converted jsonb;
begin
  if auth.uid() is null then perform erp.raise_err('ERP16','PERMISSION_DENIED','Authentication required'); end if;
  if p_branch is not null and not erp.can_access_branch(p_branch,false) then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','Branch access required');
  end if;
  if coalesce(cardinality(p_price_list_ids),0)>0 and not erp.has_permission('pricing.manage') and exists(
    select 1 from unnest(p_price_list_ids) requested(id) where not exists(
      select 1 from erp.allowed_price_list_ids(p_branch,null) allowed(id) where allowed.id=requested.id)) then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','Price list outside permitted scope');
  end if;
  v_curs:=p_currency_ids;
  if coalesce(cardinality(v_curs),0)=0 and coalesce(cardinality(p_price_list_ids),0)>0 then
    v_pref:=public.get_display_preferences(p_branch);
    v_curs:=array[(v_pref->>'primary_currency_id')::bigint];
    if v_pref->>'print_mode'='DUAL' and v_pref->>'secondary_currency_id' is not null then
      v_curs:=array_append(v_curs,(v_pref->>'secondary_currency_id')::bigint);
    end if;
  end if;
  select coalesce(array_agg(id order by ord),'{}') into v_curs
    from (select id,min(ord) ord from unnest(coalesce(v_curs,'{}')) with ordinality u(id,ord) group by id) s;
  if cardinality(v_curs)>4
    or (select count(*) from public.currencies c where c.id=any(v_curs) and c.is_active)<>cardinality(v_curs) then
    perform erp.raise_err('ERP22','INVALID_STATE','Invalid print currency selection');
  end if;
  -- Existing RPC owns variant, price-list and price access validation.
  if to_regprocedure('public.get_product_print_data(bigint[],bigint[],bigint[],timestamp with time zone,bigint)') is not null then
    v_data:=public.get_product_print_data(p_variant_ids,p_price_list_ids,array[]::bigint[],p_at,p_branch);
  else
    v_data:=public.get_product_print_data(p_variant_ids,p_price_list_ids,array[]::bigint[],p_at);
  end if;
  for v_item in select value from jsonb_array_elements(v_data->'items') loop
    v_prices:='[]';
    for v_price in select value from jsonb_array_elements(v_item->'prices') loop
      v_native:=v_price#>'{values,0}';
      if v_price->>'status'='ok' and v_native->>'amount' is not null then
        v_values:='[]';
        foreach v_id in array v_curs loop
          begin
            v_converted:=erp.fx_print_amount((v_native->>'amount')::numeric,(v_native->>'currency_id')::bigint,v_id,p_at,p_branch);
          exception when sqlstate 'ERP15' then
            v_converted:=jsonb_build_object('currency_id',v_id,'amount',null,'approximate',true,'status','rate_missing');
          end;
          v_values:=v_values||jsonb_build_array(v_converted);
        end loop;
        v_price:=v_price||jsonb_build_object('values',v_values);
      elsif v_price->>'status'='ok' then
        v_price:=v_price||jsonb_build_object('status','missing','values','[]'::jsonb);
      end if;
      v_prices:=v_prices||jsonb_build_array(v_price);
    end loop;
    v_items:=v_items||jsonb_build_array(v_item||jsonb_build_object('prices',v_prices));
  end loop;
  select coalesce(jsonb_agg(jsonb_build_object('id',c.id,'code',c.code,'symbol',c.symbol,
    'decimal_places',c.decimal_places,'is_base',c.is_base) order by array_position(v_curs,c.id)),'[]')
    into v_cur_meta from public.currencies c where c.id=any(v_curs);
  return v_data||jsonb_build_object('items',v_items,'currencies',v_cur_meta,'selected_currency_ids',to_jsonb(v_curs));
end $$;

CREATE OR REPLACE FUNCTION public.get_purchase_invoice_print_data_fx(
  p_invoice bigint,p_currency_ids bigint[] DEFAULT NULL)
RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path TO ''
AS $$
declare v_doc public.purchase_invoices; v_base bigint:=erp.base_currency_id(); v_rate_at timestamptz;
  v_pref jsonb; v_curs bigint[]; v_target bigint; v_values jsonb:='[]'; v_rows jsonb; v_supplier text;
  v_currency jsonb; v_amount numeric; v_target_quote jsonb; v_value jsonb; v_currencies jsonb;
begin
  if auth.uid() is null then perform erp.raise_err('ERP16','PERMISSION_DENIED','Authentication required'); end if;
  perform erp.require_perm(array['purchasing.view','purchasing.create','purchasing.post','accounting.view','reports.view','finance.view']);
  perform erp.require_perm(array['costs.view']);
  select * into v_doc from public.purchase_invoices where id=p_invoice;
  if v_doc.id is null or v_doc.doc_status<>'POSTED' then
    perform erp.raise_err('ERP22','INVALID_STATE','Only posted purchase invoices can be printed');
  end if;
  if not erp.can_access_branch(v_doc.branch_id,false) then perform erp.raise_err('ERP16','PERMISSION_DENIED','Branch access required'); end if;
  v_pref:=public.get_display_preferences(v_doc.branch_id);
  v_curs:=p_currency_ids;
  if coalesce(cardinality(v_curs),0)=0 then
    v_curs:=array[(v_pref->>'primary_currency_id')::bigint];
    if v_pref->>'print_mode'='DUAL' and v_pref->>'secondary_currency_id' is not null then
      v_curs:=array_append(v_curs,(v_pref->>'secondary_currency_id')::bigint);
    end if;
  end if;
  if cardinality(v_curs)>2 or (select count(distinct id) from public.currencies where id=any(v_curs) and is_active)<>cardinality(v_curs) then
    perform erp.raise_err('ERP22','INVALID_STATE','Invalid purchase print currency selection');
  end if;
  v_rate_at:=v_doc.fx_at;
  if v_rate_at is null and v_doc.exchange_rate_reference_id is not null then
    select rate_date into v_rate_at from public.exchange_rates where id=v_doc.exchange_rate_reference_id;
  end if;
  foreach v_target in array v_curs loop
    if v_target=v_doc.currency_id then
      v_value:=jsonb_build_object('currency_id',v_target,'amount',v_doc.total_amount,'approximate',false);
    elsif v_target=v_base then
      v_value:=jsonb_build_object('currency_id',v_target,'amount',v_doc.total_base,'approximate',true,'rate_at',v_rate_at,'historical',true);
    elsif v_doc.fx_at is not null then
      v_target_quote:=erp.fx_quote(v_target,'BOOK',v_doc.fx_at,v_doc.branch_id);
      v_amount:=erp.round_currency(v_doc.total_base*(v_target_quote->>'quote')::numeric,v_target);
      v_value:=jsonb_build_object('currency_id',v_target,'amount',v_amount,'approximate',true,
        'rate_at',v_target_quote->'rate_date','source_rate_at',v_rate_at,'historical',true);
    else
      v_value:=jsonb_build_object('currency_id',v_target,'amount',null,'approximate',true,'status','rate_missing');
    end if;
    v_values:=v_values||jsonb_build_array(v_value);
  end loop;
  select p.name into v_supplier from public.suppliers s join public.parties p on p.id=s.party_id where s.id=v_doc.supplier_id;
  select coalesce(jsonb_agg(jsonb_build_object('sku',pv.sku,'product',p.name,'variant',pv.variant_name,
    'quantity',i.quantity,'unit_cost',i.unit_cost,'total_cost',i.total_cost) order by i.id),'[]')
    into v_rows from public.purchase_invoice_items i join public.product_variants pv on pv.id=i.variant_id
    join public.products p on p.id=pv.product_id where i.purchase_invoice_id=v_doc.id;
  select coalesce(jsonb_agg(jsonb_build_object('id',c.id,'code',c.code,'name',c.name,'symbol',c.symbol,
    'decimal_places',c.decimal_places) order by c.code),'[]') into v_currencies
    from public.currencies c where c.id=any(v_curs) or c.id=v_doc.currency_id or c.is_active;
  return jsonb_build_object('invoice_id',v_doc.id,'invoice_number',v_doc.invoice_number,'invoice_date',v_doc.invoice_date,
    'supplier',v_supplier,'currency_id',v_doc.currency_id,'subtotal',v_doc.subtotal,'discount',v_doc.discount,
    'tax',v_doc.tax,'total_amount',v_doc.total_amount,'totals',v_values,'items',v_rows,'currencies',v_currencies,
    'selected_currency_ids',to_jsonb(v_curs),'fx_at',v_doc.fx_at);
end $$;
revoke all on function public.get_product_print_data_fx(bigint[],bigint[],bigint[],timestamptz,bigint) from public,anon;
revoke all on function public.get_purchase_invoice_print_data_fx(bigint,bigint[]) from public,anon;
grant execute on function public.get_product_print_data_fx(bigint[],bigint[],bigint[],timestamptz,bigint) to authenticated;
grant execute on function public.get_purchase_invoice_print_data_fx(bigint,bigint[]) to authenticated;
