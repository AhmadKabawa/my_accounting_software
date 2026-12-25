-- Phase 2: preserve the legacy RPCs and record new cost FX snapshots only.
do $preflight$
begin
  if md5(pg_get_functiondef('public.set_variant_cost(bigint,numeric,bigint,text)'::regprocedure)) <> '9239cd6b7f71d2ad769db5916df2ab6c' then
    raise exception 'FX-63 set_variant_cost definition drift';
  end if;
  if md5(pg_get_functiondef('public.set_model_cost(bigint,numeric,bigint,text)'::regprocedure)) <> 'a7c25008ac48b1e2c28d12bf4596d9ec' then
    raise exception 'FX-63 set_model_cost definition drift';
  end if;
  if md5(pg_get_functiondef('public.set_variants_cost(bigint[],numeric,bigint,text)'::regprocedure)) <> '507c3bb80b00c3174840a2eabd0e539d' then
    raise exception 'FX-63 set_variants_cost definition drift';
  end if;
end
$preflight$;
alter table public.cost_adjustments
  add column fx_quote numeric,
  add column fx_side text,
  add column fx_rate_id bigint references public.exchange_rates(id),
  add column fx_at timestamptz,
  add column fx_reason text,
  add column fx_book_quote numeric,
  add constraint cost_adjustments_fx_snapshot_check check (
    (fx_quote is null and fx_side is null and fx_rate_id is null and fx_at is null
      and fx_reason is null and fx_book_quote is null)
    or (fx_quote is not null and fx_book_quote is not null and fx_side is not null
      and fx_quote > 0 and fx_book_quote > 0 and fx_at is not null
      and fx_side in ('BUY','SELL','BOOK','MANUAL')
      and (fx_side <> 'MANUAL' or nullif(btrim(fx_reason),'') is not null))
  );
CREATE OR REPLACE FUNCTION erp.set_variant_cost_fx(p_variant bigint, p_cost numeric, p_currency bigint, p_reason text, p_fx_quote numeric, p_fx_side text, p_fx_reason text)
 RETURNS numeric
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_old numeric; v_old_avg numeric; v_new numeric; v_adj bigint;
  r record; v_amt numeric; v_lines jsonb;
  v_at timestamptz := now(); v_ref jsonb; v_quote numeric; v_side text; v_book numeric;
begin
  perform erp.require_perm(array['costs.manage']);
  if p_cost is null or p_cost < 0 then perform erp.raise_err('ERP22','INVALID_STATE','التكلفة غير صالحة'); end if;
  if p_reason is null or length(trim(p_reason)) = 0 then perform erp.raise_err('ERP22','INVALID_STATE','يجب كتابة سبب تعديل التكلفة'); end if;

  v_old     := public.resolve_cost(p_variant);
  v_old_avg := erp.variant_cost_base(p_variant);
  v_side := erp.fx_side('COST_PURCHASE');
  v_ref := erp.fx_quote(p_currency, v_side, v_at, null);
  v_quote := (v_ref->>'quote')::numeric;
  v_book := (erp.fx_quote(p_currency,'BOOK',v_at,null)->>'quote')::numeric;
  if upper(btrim(coalesce(p_fx_side,''))) = 'MANUAL' then
    perform erp.require_perm(array['fx.rate.manual']);
    if p_currency = erp.base_currency_id() or p_fx_quote is null
      or p_fx_quote <= 0 or p_fx_quote::text in ('NaN','Infinity','-Infinity')
      or coalesce(length(btrim(p_fx_reason)),0) not between 1 and 500
      or abs(p_fx_quote-v_quote)*100/v_quote > (v_ref->>'max_deviation_percent')::numeric then
      perform erp.raise_err('ERP15','TRANSFER_RATE_INVALID','Invalid manual cost quote');
    end if;
    v_side := 'MANUAL';
    v_quote := p_fx_quote;
    v_book := p_fx_quote;
  elsif p_fx_side is not null or p_fx_quote is not null or p_fx_reason is not null then
    if upper(btrim(coalesce(p_fx_side,''))) <> v_side
      or p_fx_quote is distinct from v_quote or p_fx_reason is not null then
      perform erp.raise_err('ERP15','TRANSFER_RATE_INVALID','Cost quote does not match approved policy');
    end if;
  end if;
  v_new := round(p_cost / v_book, 4);

  insert into public.variant_costs (variant_id, currency_id, average_cost)
  values (p_variant, erp.base_currency_id(), v_new)
  on conflict (variant_id) do update
     set currency_id = excluded.currency_id,
         average_cost = excluded.average_cost;

  insert into public.cost_adjustments (target_type, target_id, old_cost_base, new_cost_base, input_cost, input_currency_id, reason, fx_quote, fx_side, fx_rate_id, fx_at, fx_reason, fx_book_quote)
  values ('VARIANT', p_variant, v_old, v_new, p_cost, p_currency, p_reason, v_quote, v_side, (v_ref->>'rate_id')::bigint, v_at, p_fx_reason, v_book)
  returning id into v_adj;

  -- إعادة تقييم المخزون الموجود: فقط إن كان للمتغير متوسط سابق (وإلا لا قاعدة لحساب الفرق)
  if v_old_avg is not null and v_new <> v_old_avg then
    for r in
      select w.branch_id, sum(ib.quantity_on_hand) as qty
        from public.inventory_balances ib
        join public.warehouses w on w.id = ib.warehouse_id
       where ib.variant_id = p_variant and ib.quantity_on_hand > 0
       group by w.branch_id
    loop
      v_amt := round((v_new - v_old_avg) * r.qty, 4);
      continue when v_amt = 0;
      if v_amt > 0 then
        v_lines := jsonb_build_array(
          jsonb_build_object('acct', erp.gl('INVENTORY', r.branch_id), 'd', v_amt, 'desc', 'إعادة تقييم مخزون'),
          jsonb_build_object('acct', erp.gl('INVENTORY_ADJUSTMENT', r.branch_id), 'c', v_amt, 'desc', 'فرق إعادة تقييم', 'plug', true));
      else
        v_lines := jsonb_build_array(
          jsonb_build_object('acct', erp.gl('INVENTORY_ADJUSTMENT', r.branch_id), 'd', -v_amt, 'desc', 'فرق إعادة تقييم'),
          jsonb_build_object('acct', erp.gl('INVENTORY', r.branch_id), 'c', -v_amt, 'desc', 'إعادة تقييم مخزون', 'plug', true));
      end if;
      perform erp.post_journal(current_date, r.branch_id,
        'إعادة تقييم تكلفة متغير ' || p_variant || ' - ' || p_reason, 'COST_ADJUSTMENT', v_adj, v_lines);
    end loop;
  end if;

  return v_new;
end $function$
;
CREATE OR REPLACE FUNCTION public.set_variant_cost(p_variant bigint, p_cost numeric, p_currency bigint, p_reason text)
 RETURNS numeric LANGUAGE plpgsql SECURITY DEFINER SET search_path TO ''
AS $function$
begin
  return erp.set_variant_cost_fx(p_variant,p_cost,p_currency,p_reason,null,null,null);
end
$function$;
CREATE OR REPLACE FUNCTION public.set_variant_cost(p_variant bigint, p_cost numeric, p_currency bigint, p_reason text, p_fx_quote numeric, p_fx_side text, p_fx_reason text)
 RETURNS numeric LANGUAGE plpgsql SECURITY DEFINER SET search_path TO ''
AS $function$
begin
  return erp.set_variant_cost_fx(p_variant,p_cost,p_currency,p_reason,p_fx_quote,p_fx_side,p_fx_reason);
end
$function$;

CREATE OR REPLACE FUNCTION public.set_model_cost(p_product bigint, p_cost numeric, p_currency bigint, p_reason text, p_fx_quote numeric, p_fx_side text, p_fx_reason text)
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_id bigint; n integer := 0;
begin
  perform erp.require_perm(array['costs.manage']);
  if not exists (select 1 from public.products where id = p_product) then
    perform erp.raise_err('ERP22','INVALID_STATE','الموديل غير موجود');
  end if;
  for v_id in select id from public.product_variants where product_id = p_product order by id loop
    perform public.set_variant_cost(v_id, p_cost, p_currency, p_reason,p_fx_quote,p_fx_side,p_fx_reason);
    n := n + 1;
  end loop;
  return n;
end $function$
;

CREATE OR REPLACE FUNCTION public.set_variants_cost(p_variant_ids bigint[], p_cost numeric, p_currency bigint, p_reason text, p_fx_quote numeric, p_fx_side text, p_fx_reason text)
 RETURNS TABLE(batch_id uuid, affected_count integer)
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_ids bigint[]; v_id bigint; v_product bigint; v_count integer; v_products integer;
  v_batch uuid := gen_random_uuid(); v_scope jsonb;
  v_old_batch text := coalesce(current_setting('erp.work_panel_batch_id',true),'');
  v_old_scope text := coalesce(current_setting('erp.work_panel_scope',true),'');
  v_period bigint; v_colors bigint[]; v_sizes bigint[];
begin
  if auth.uid() is null then perform erp.raise_err('ERP16','PERMISSION_DENIED','Login required'); end if;
  perform erp.require_perm(array['costs.manage']);
  if p_variant_ids is null or cardinality(p_variant_ids)=0 or cardinality(p_variant_ids)>500
     or array_position(p_variant_ids,null) is not null or p_cost is null or p_cost<0
     or p_reason is null or length(btrim(p_reason)) not between 1 and 500 then
    perform erp.raise_err('ERP22','INVALID_STATE','Invalid cost batch');
  end if;
  select array_agg(distinct id order by id) into v_ids from unnest(p_variant_ids) id;
  perform 1 from public.product_variants v where v.id=any(v_ids) order by v.id for update;
  select count(*),count(distinct v.product_id),min(v.product_id) into v_count,v_products,v_product
  from public.product_variants v where v.id=any(v_ids);
  if v_count<>cardinality(v_ids) or v_products<>1 or not exists(select 1 from public.currencies c where c.id=p_currency and c.is_active) then
    perform erp.raise_err('ERP22','INVALID_STATE','Invalid variant or currency in cost batch');
  end if;
  v_period := erp.period_for(current_date);
  if not exists(select 1 from public.fiscal_periods f where f.id=v_period and f.status='OPEN') then
    perform erp.raise_err('ERP08','PERIOD_CLOSED','Accounting period closed');
  end if;
  v_scope := jsonb_build_object('type','variants','variant_ids',to_jsonb(v_ids),'product_id',v_product);
  if v_count=(select count(*) from public.product_variants v where v.product_id=v_product) then
    v_scope := v_scope || jsonb_build_object('type','wholeProduct');
  elsif v_count=1 then
    v_scope := v_scope || jsonb_build_object('type','singleVariant');
  else
    select array_agg(distinct v.product_color_id),array_agg(distinct v.size_id)
      into v_colors,v_sizes from public.product_variants v where v.id=any(v_ids);
    if array_position(v_colors,null) is null and v_count=(select count(*) from public.product_variants v
        where v.product_id=v_product and v.product_color_id=any(v_colors)) then
      v_scope := v_scope || jsonb_build_object('type','byColors','color_ids',to_jsonb(v_colors));
    elsif array_position(v_sizes,null) is null and v_count=(select count(*) from public.product_variants v
        where v.product_id=v_product and v.size_id=any(v_sizes)) then
      v_scope := v_scope || jsonb_build_object('type','bySizes','size_ids',to_jsonb(v_sizes));
    elsif array_position(v_colors,null) is null and array_position(v_sizes,null) is null and
      v_count=(select count(*) from public.product_variants v where v.product_id=v_product
        and v.product_color_id=any(v_colors) and v.size_id=any(v_sizes)) then
      v_scope := v_scope || jsonb_build_object('type','byColorSize','color_ids',to_jsonb(v_colors),'size_ids',to_jsonb(v_sizes));
    end if;
  end if;
  perform set_config('erp.work_panel_batch_id',v_batch::text,true);
  perform set_config('erp.work_panel_scope',v_scope::text,true);
  foreach v_id in array v_ids loop
    perform public.set_variant_cost(v_id,p_cost,p_currency,btrim(p_reason),p_fx_quote,p_fx_side,p_fx_reason);
  end loop;
  perform set_config('erp.work_panel_batch_id',v_old_batch,true);
  perform set_config('erp.work_panel_scope',v_old_scope,true);
  return query select v_batch,v_count;
end $function$
;

revoke all on function erp.set_variant_cost_fx(bigint,numeric,bigint,text,numeric,text,text) from public,anon,authenticated;
revoke all on function public.set_variant_cost(bigint,numeric,bigint,text,numeric,text,text) from public,anon;
grant execute on function public.set_variant_cost(bigint,numeric,bigint,text,numeric,text,text) to authenticated;
revoke all on function public.set_model_cost(bigint,numeric,bigint,text,numeric,text,text) from public,anon;
grant execute on function public.set_model_cost(bigint,numeric,bigint,text,numeric,text,text) to authenticated;
revoke all on function public.set_variants_cost(bigint[],numeric,bigint,text,numeric,text,text) from public,anon;
grant execute on function public.set_variants_cost(bigint[],numeric,bigint,text,numeric,text,text) to authenticated;
CREATE OR REPLACE FUNCTION public.get_cost_fx_quote(p_currency bigint)
 RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path TO ''
AS $function$
declare v_side text:=erp.fx_side('COST_PURCHASE'); v_quote jsonb;
begin
  if auth.uid() is null then perform erp.raise_err('ERP16','PERMISSION_DENIED','Login required'); end if;
  perform erp.require_perm(array['costs.manage']);
  v_quote:=erp.fx_quote(p_currency,v_side,now(),null);
  return v_quote || jsonb_build_object('book_quote',(erp.fx_quote(p_currency,'BOOK',now(),null)->>'quote')::numeric);
end
$function$;
revoke all on function public.get_cost_fx_quote(bigint) from public,anon;
grant execute on function public.get_cost_fx_quote(bigint) to authenticated;
notify pgrst,'reload schema';
