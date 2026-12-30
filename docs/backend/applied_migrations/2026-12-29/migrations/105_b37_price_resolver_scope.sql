do $baseline$ begin
  assert (select md5(replace(prosrc,chr(13),'')) from pg_proc where oid='public.resolve_price(bigint,bigint,bigint,timestamp with time zone)'::regprocedure)='7831ab2b50f1825b8d8addd3a8e87fc0', 'Unexpected baseline for public.resolve_price(bigint,bigint,bigint,timestamp with time zone)';
  assert (select md5(replace(prosrc,chr(13),'')) from pg_proc where oid='erp.sale_item_guard()'::regprocedure)='1c026ee398fdb46e766edcbcd730d6e1', 'Unexpected baseline for erp.sale_item_guard()';
  assert (select md5(replace(prosrc,chr(13),'')) from pg_proc where oid='public.get_draft_price_warnings(bigint)'::regprocedure)='ef0fcf4a6caff56f9862b97384802de7', 'Unexpected baseline for public.get_draft_price_warnings(bigint)';
  assert (select md5(replace(prosrc,chr(13),'')) from pg_proc where oid='public.get_product_pricing(bigint,bigint)'::regprocedure)='01aec5468d57d099408445c5051b38b4', 'Unexpected baseline for public.get_product_pricing(bigint,bigint)';
  assert (select md5(replace(prosrc,chr(13),'')) from pg_proc where oid='public.refresh_draft_line_prices(bigint,bigint[])'::regprocedure)='74af07e2cc9bf6ba31e3f1d7eed8fb41', 'Unexpected baseline for public.refresh_draft_line_prices(bigint,bigint[])';
  assert (select md5(replace(prosrc,chr(13),'')) from pg_proc where oid='public.pos_save_draft(bigint,uuid,jsonb,jsonb)'::regprocedure)='8e8f53d97d72345c0e9ddeaf4024ba17', 'Unexpected baseline for public.pos_save_draft(bigint,uuid,jsonb,jsonb)';
  assert (select md5(replace(prosrc,chr(13),'')) from pg_proc where oid='public.get_product_variant_facts(bigint,bigint,bigint)'::regprocedure)='36dfcf6a94074c428014bdf1e59cae98', 'Unexpected baseline for public.get_product_variant_facts(bigint,bigint,bigint)';
  assert (select md5(replace(prosrc,chr(13),'')) from pg_proc where oid='public.get_product_rollups(bigint[],text[],bigint)'::regprocedure)='ad8138b837c3db9dbe790694f5bd4e37', 'Unexpected baseline for public.get_product_rollups(bigint[],text[],bigint)';
end $baseline$;
CREATE FUNCTION erp.resolve_price_result(p_variant bigint, p_price_list bigint, p_display_currency bigint DEFAULT NULL::bigint, p_at timestamp with time zone DEFAULT now())
 RETURNS TABLE(amount numeric, currency_id bigint, source text)
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  return query
  select r.amount, r.currency_id,
         case when r.source like 'RULE:%' and not erp.has_any_permission(array['pricing.manage','costs.view']) then 'RULE' else r.source end
    from erp.resolve_price_core(p_variant, p_price_list, p_display_currency, p_at) r;
end $function$;
revoke execute on function erp.resolve_price_result(bigint,bigint,bigint,timestamp with time zone) from public, anon, authenticated;
grant execute on function erp.resolve_price_result(bigint,bigint,bigint,timestamp with time zone) to service_role;
CREATE OR REPLACE FUNCTION erp.sale_item_guard()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_cur bigint; v_branch bigint; v_pl bigint;
  v_sellable boolean; v_active boolean; v_wbranch bigint;
  v_res_amt numeric; v_cap numeric; v_tol numeric; v_unit_tol numeric;
begin
  select s.currency_id, s.branch_id, s.price_list_id into v_cur, v_branch, v_pl
    from public.sales s where s.id = new.sale_id;
  select w.is_sellable, w.is_active, w.branch_id into v_sellable, v_active, v_wbranch
    from public.warehouses w where w.id = new.warehouse_id;
  if not coalesce(v_sellable, false) or not coalesce(v_active, false) then
    perform erp.raise_err('ERP11','WAREHOUSE_NOT_SELLABLE','المستودع غير قابل للبيع (تالف/مرتجعات/مركزي) أو غير فعّال',
      format('warehouse_id=%s', new.warehouse_id));
  end if;
  if v_wbranch is distinct from v_branch then
    perform erp.raise_err('ERP11','WAREHOUSE_NOT_SELLABLE','لا يمكن البيع إلا من مستودع تابع لفرع الفاتورة',
      format('warehouse_id=%s;sale_branch=%s', new.warehouse_id, v_branch));
  end if;
  if new.list_price_currency_id <> v_cur and new.price_exchange_rate is null then
    perform erp.raise_err('ERP19','PRICE_RATE_REQUIRED','عملة السعر تختلف عن عملة الفاتورة، يلزم سعر الصرف (price_exchange_rate)');
  end if;

  if auth.uid() is not null and not erp.sys_active() then
    -- صلاحية الخصم
    if (new.discount > 0 or new.discount_id is not null)
       and (tg_op = 'INSERT' or new.discount is distinct from old.discount or new.discount_id is distinct from old.discount_id)
       and not erp.has_any_permission(array['sales.discount']) then
      perform erp.raise_err('ERP16','PERMISSION_DENIED','لا تملك صلاحية منح الخصم','sales.discount');
    end if;

    -- التكلفة لا تأتي من العميل: تُحسب عند الترحيل من المتوسط
    new.unit_cost := null;
    new.unit_cost_currency_id := null;

    -- فحص السعر: لا يُعدَّل سعر السطر لأحد، والتخفيض بالخصم فقط
    if v_pl is not null
       and (tg_op = 'INSERT'
            or new.variant_id is distinct from old.variant_id
            or new.list_price is distinct from old.list_price
            or new.list_price_currency_id is distinct from old.list_price_currency_id
            or new.unit_price is distinct from old.unit_price
            or new.price_exchange_rate is distinct from old.price_exchange_rate) then
      select r.amount into v_res_amt
        from erp.resolve_price_result(new.variant_id, v_pl, new.list_price_currency_id, now()) r;
      if v_res_amt is null then
        perform erp.raise_err('ERP25','PRICE_NOT_FOUND',
          'لا يوجد سعر لهذا الصنف في قائمة الأسعار المحددة، ولا يمكن بيعه قبل تحديد سعره',
          format('variant_id=%s;price_list_id=%s', new.variant_id, v_pl));
      end if;
      v_tol := erp.rounding_tolerance(new.list_price_currency_id);
      if abs(new.list_price - v_res_amt) > v_tol then
        perform erp.raise_err('ERP24','PRICE_MISMATCH',
          format('سعر السطر لا يطابق سعر القائمة (المعتمد %s). لا يجوز تعديل السعر، استخدم الخصم', trim_scale(v_res_amt)),
          format('variant_id=%s;expected=%s;given=%s', new.variant_id, v_res_amt, new.list_price));
      end if;
      v_unit_tol := erp.rounding_tolerance(v_cur);
      if new.list_price_currency_id = v_cur then
        if abs(new.unit_price - new.list_price) > v_unit_tol then
          perform erp.raise_err('ERP24','PRICE_MISMATCH',
            'سعر الوحدة لا يطابق سعر القائمة. لا يجوز تعديل السعر، استخدم الخصم',
            format('list_price=%s;unit_price=%s', new.list_price, new.unit_price));
        end if;
      elsif abs(new.unit_price - new.list_price * new.price_exchange_rate) > v_unit_tol
        and abs(new.unit_price - new.list_price / nullif(new.price_exchange_rate, 0)) > v_unit_tol then
        perform erp.raise_err('ERP24','PRICE_MISMATCH',
          'سعر الوحدة لا يطابق سعر القائمة بعد التحويل بسعر الصرف. لا يجوز تعديل السعر، استخدم الخصم',
          format('list_price=%s;rate=%s;unit_price=%s', new.list_price, new.price_exchange_rate, new.unit_price));
      end if;
    end if;

    -- سقف الخصم على السطر
    if new.discount > 0 and not erp.has_any_permission(array['discount.exceptional']) then
      v_cap := erp.discount_cap_percent(v_branch);
      if v_cap is not null
         and new.discount > round(v_cap / 100 * new.quantity * new.unit_price, 4) + erp.rounding_tolerance(v_cur) then
        perform erp.raise_err('ERP26','DISCOUNT_CAP_EXCEEDED',
          format('الخصم على السطر يتجاوز السقف المسموح (%s%% من قيمة السطر)', trim_scale(v_cap)),
          format('discount=%s;line_value=%s;cap_percent=%s', new.discount, new.quantity * new.unit_price, v_cap));
      end if;
    end if;
  end if;
  return new;
end $function$;

CREATE OR REPLACE FUNCTION public.get_draft_price_warnings(p_sale_id bigint)
 RETURNS TABLE(line_id bigint, variant_id bigint, quantity numeric, locked_price numeric, current_price numeric, price_currency_id bigint, status text)
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare s public.sales;
begin
  perform erp.require_perm(array['sales.create','sales.view']);
  select d.* into s from public.sales d where d.id=p_sale_id
    and ((auth.uid() is null and erp.is_service_context()) or erp.can_access_branch(d.branch_id,false));
  if s.id is null then perform erp.raise_err('ERP16','PERMISSION_DENIED','Document unavailable in reading scope'); end if;
  if s.price_list_id is null or s.doc_status <> 'DRAFT' then
    return;
  end if;
  return query
    select i.id, i.variant_id, i.quantity, i.list_price, r.amount, i.list_price_currency_id,
           case when r.amount is null then 'NOT_FOUND' else 'CHANGED' end
      from public.sale_items i
      left join lateral erp.resolve_price_result(i.variant_id, s.price_list_id, i.list_price_currency_id, now()) r on true
     where i.sale_id = s.id
       and (r.amount is null or abs(r.amount - i.list_price) > erp.rounding_tolerance(i.list_price_currency_id))
     order by i.id;
end $function$;

CREATE OR REPLACE FUNCTION public.get_product_pricing(p_product_id bigint, p_price_list_id bigint)
 RETURNS TABLE(variant_id bigint, sku text, color_name text, size_name text, is_active boolean, quantity_on_hand numeric, manual_price numeric, manual_price_id bigint, manual_valid_from timestamp with time zone, has_future_price boolean, effective_price numeric, effective_currency_id bigint, price_source text, winning_rule_id bigint, winning_rule_name text, last_purchase_cost numeric, average_cost numeric, profit_margin numeric)
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_now timestamptz := now();
  v_list_currency bigint;
  v_can_view_cost boolean := erp.has_permission('costs.view');
  v_can_view_rule_details boolean := erp.has_permission('pricing.manage') or erp.has_permission('costs.view');
  v_can_view_stock boolean := erp.has_permission('inventory.view');
  r record;
  v_amount numeric;
  v_currency bigint;
  v_source text;
  v_rule_id bigint;
  v_rule_name text;
  v_last numeric;
  v_average numeric;
  v_margin numeric;
  v_cost_rate numeric;
begin
  if not (erp.has_permission('catalog.manage') or erp.has_permission('pricing.manage') or erp.has_permission('costs.view')) then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','غير مصرح بقراءة بيانات تسعير المنتج');
  end if;
  if not exists (select 1 from public.products p where p.id = p_product_id) then
    perform erp.raise_err('ERP22','INVALID_STATE','المنتج غير موجود');
  end if;

  select pl.currency_id into v_list_currency
    from public.price_lists pl
   where pl.id = p_price_list_id and pl.is_active;
  if v_list_currency is null then
    perform erp.raise_err('ERP22','INVALID_STATE','قائمة الأسعار غير موجودة أو غير فعالة');
  end if;

  for r in
    select v.id as variant_id, v.sku, pc.name as color_name, s.name as size_name,
      v.is_active, coalesce(ib.quantity_on_hand, 0)::numeric as quantity_on_hand,
      mp.id as manual_price_id, mp.amount as manual_price, mp.currency_id as manual_currency_id, mp.valid_from as manual_valid_from,
      coalesce(fp.has_future_price, false) as has_future_price,
      vc.last_purchase_cost, vc.average_cost
    from public.product_variants v
    left join public.product_colors pc on pc.id = v.product_color_id
    left join public.sizes s on s.id = v.size_id
    left join lateral (
      select sum(b.quantity_on_hand)::numeric as quantity_on_hand
        from public.inventory_balances b where b.variant_id = v.id
          and erp.can_access_warehouse(b.warehouse_id,false)
    ) ib on true
    left join lateral (
      select vp.id, vp.amount, vp.valid_from, vp.currency_id
        from public.variant_prices vp
       where vp.variant_id = v.id and vp.price_list_id = p_price_list_id
         and (vp.valid_from is null or vp.valid_from <= v_now)
         and (vp.valid_to is null or vp.valid_to > v_now)
       order by vp.valid_from desc nulls last, vp.id desc limit 1
    ) mp on true
    left join lateral (
      select exists (
        select 1 from public.variant_prices future
         where future.variant_id = v.id and future.price_list_id = p_price_list_id
           and future.valid_from > v_now
      ) as has_future_price
    ) fp on true
    left join public.variant_costs vc on vc.variant_id = v.id
    where v.product_id = p_product_id
    order by v.id
  loop
    v_amount := null; v_currency := null; v_source := 'NONE';
    v_rule_id := null; v_rule_name := null;
    v_last := null; v_average := null; v_margin := null;

    begin
      select rp.amount, rp.currency_id, rp.source
        into v_amount, v_currency, v_source
        from erp.resolve_price_result(r.variant_id, p_price_list_id, null, v_now) rp;
      if v_source = 'VARIANT_PRICE' then
        v_source := 'MANUAL';
      elsif v_source like 'RULE:%' then
        v_rule_id := nullif(split_part(v_source, ':', 2), '')::bigint;
        if v_can_view_rule_details then
          select pr.name into v_rule_name from public.price_rules pr where pr.id = v_rule_id;
        else
          v_rule_id := null;
          v_rule_name := null;
        end if;
        v_source := 'RULE';
      elsif v_amount is null then
        v_source := 'NONE';
      end if;
    exception when sqlstate 'ERP15' then
      v_amount := null; v_currency := v_list_currency; v_source := 'NO_RATE';
      v_rule_id := null; v_rule_name := null;
    end;

    if v_can_view_cost then
      begin
        v_last := erp.resolve_cost_basis(r.variant_id, v_now, 'last_purchase');
        v_average := erp.resolve_cost_basis(r.variant_id, v_now, 'average');
      exception when sqlstate 'ERP15' then
        v_last := null; v_average := null;
      end;
      if v_amount is not null and v_average is not null and v_amount <> 0 then
        begin
          v_cost_rate := erp.resolve_rate(v_list_currency, null, v_now);
          v_margin := ((v_amount - (v_average / v_cost_rate)) / v_amount) * 100;
        exception when sqlstate 'ERP15' then v_margin := null;
        end;
      end if;
    end if;

    variant_id := r.variant_id; sku := r.sku; color_name := r.color_name;
    size_name := r.size_name; is_active := r.is_active;
    quantity_on_hand := case when v_can_view_stock then r.quantity_on_hand else null end;
    manual_price := r.manual_price;
    if r.manual_price is not null and r.manual_currency_id <> v_list_currency then
      begin
        manual_price := erp.round_currency(r.manual_price * erp.resolve_rate(r.manual_currency_id, null, v_now)
                        / erp.resolve_rate(v_list_currency, null, v_now), v_list_currency);
      exception when sqlstate 'ERP15' then manual_price := null;
      end;
    end if;
    manual_price_id := r.manual_price_id;
    manual_valid_from := r.manual_valid_from; has_future_price := r.has_future_price;
    effective_price := v_amount; effective_currency_id := v_currency;
    price_source := v_source; winning_rule_id := v_rule_id; winning_rule_name := v_rule_name;
    last_purchase_cost := v_last; average_cost := v_average; profit_margin := v_margin;
    return next;
  end loop;
end
$function$;

CREATE OR REPLACE FUNCTION public.refresh_draft_line_prices(p_sale_id bigint, p_line_ids bigint[] DEFAULT NULL::bigint[])
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  s public.sales; it record; v_new numeric; v_rate numeric; v_head_rate numeric;
  v_unit numeric; v_updated int:=0; v_unchanged int:=0; v_failed jsonb:='[]'::jsonb;
begin
  perform erp.require_perm(array['sales.create']);
  select d.* into s from public.sales d where d.id=p_sale_id
    and ((auth.uid() is null and erp.is_service_context()) or erp.can_access_branch(d.branch_id,true)) for update;
  if s.id is null then perform erp.raise_err('ERP16','PERMISSION_DENIED','Document unavailable in operating scope'); end if;
  if s.doc_status<>'DRAFT' then
    perform erp.raise_err('ERP03','DOC_ITEMS_LOCKED','لا يمكن تحديث أسعار فاتورة ليست مسودة');
  end if;
  if s.price_list_id is null then perform erp.raise_err('ERP22','INVALID_STATE','الفاتورة بلا قائمة أسعار'); end if;

  v_head_rate:=erp.resolve_rate(s.currency_id,null,s.sale_date);
  update public.sales set exchange_rate=v_head_rate where id=s.id;

  for it in select i.* from public.sale_items i
    where i.sale_id=s.id and (p_line_ids is null or i.id=any(p_line_ids))
    order by i.id loop
    begin
      select r.amount into v_new from erp.resolve_price_result(
        it.variant_id,s.price_list_id,it.list_price_currency_id,s.sale_date
      ) r;
      if v_new is null then
        v_failed:=v_failed||jsonb_build_object('line_id',it.id,'reason','NOT_FOUND');
        continue;
      end if;
      if it.list_price_currency_id=s.currency_id then
        v_rate:=null;
        v_unit:=erp.round_currency(v_new,s.currency_id);
      else
        v_rate:=(erp.fx_operational_conversion(
          it.list_price_currency_id,s.currency_id,s.sale_date,s.branch_id,'PRICE')->>'rate')::numeric;
        v_unit:=erp.round_currency(v_new*v_rate,s.currency_id);
      end if;

      if abs(v_new-it.list_price)<=erp.rounding_tolerance(it.list_price_currency_id)
        and ((v_rate is null and it.price_exchange_rate is null)
          or (v_rate is not null and it.price_exchange_rate is not null
            and round(v_rate,8)=round(it.price_exchange_rate,8)))
        and abs(v_unit-it.unit_price)<=erp.rounding_tolerance(s.currency_id) then
        v_unchanged:=v_unchanged+1;
        continue;
      end if;

      update public.sale_items set list_price=v_new,price_exchange_rate=v_rate,unit_price=v_unit
      where id=it.id;
      v_updated:=v_updated+1;
    exception when others then
      v_failed:=v_failed||jsonb_build_object('line_id',it.id,'reason',sqlerrm);
    end;
  end loop;
  return jsonb_build_object('sale_id',s.id,'updated',v_updated,'unchanged',v_unchanged,'failed',v_failed);
end
$function$;

CREATE OR REPLACE FUNCTION public.pos_save_draft(p_session bigint, p_uuid uuid, p_header jsonb, p_items jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare t public.pos_terminals; s public.sales; old_line public.sale_items; j jsonb;
  v_list bigint; v_currency bigint; v_list_currency bigint; v_customer bigint;
  v_discount numeric; v_qty numeric; v_line_discount numeric; v_variant bigint; v_wh bigint;
  v_price numeric; v_unit numeric; v_rate numeric; v_tax_id bigint; v_tax numeric; v_tax_rate numeric;
  v_incl boolean; v_net numeric; v_gross numeric; v_gross_sum numeric:=0; v_disc_sum numeric:=0;
  v_sub numeric:=0; v_tax_sum numeric:=0; v_tax_exclusive numeric:=0; v_raw numeric; v_total numeric;
  v_kept bigint[]:='{}'; v_id bigint; v_reprice boolean; v_cap numeric;
begin
  perform erp.require_perm(array['sales.create']);
  t:=erp.pos_require_session(p_session,false);
  if p_uuid is null or jsonb_typeof(p_header) is distinct from 'object'
    or jsonb_typeof(p_items) is distinct from 'array' or jsonb_array_length(p_items)=0 then
    perform erp.raise_err('ERP22','INVALID_STATE','Invalid or empty sale draft');
  end if;
  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended('pos-sale:'||p_uuid::text,0));
  v_list:=(p_header->>'price_list_id')::bigint;
  v_currency:=(p_header->>'currency_id')::bigint;
  v_customer:=(p_header->>'customer_id')::bigint;
  v_discount:=erp.pos_number(coalesce(p_header->>'discount','0'),true);
  if v_discount>0 then perform erp.require_perm(array['sales.discount']); end if;
  select pl.currency_id into v_list_currency from public.price_lists pl
    where pl.id=v_list and pl.is_active and exists(select 1
      from erp.allowed_price_list_ids(t.branch_id,t.id) a(id) where a.id=pl.id);
  if v_list_currency is null then
    perform erp.raise_err('ERP23','PRICE_LIST_NOT_ALLOWED','قائمة الأسعار غير مسموحة');
  end if;
  if not exists(select 1 from public.currencies where id=v_currency and is_active) then
    perform erp.raise_err('ERP10','CURRENCY_MISMATCH','Invalid invoice currency');
  end if;
  if v_customer is not null and not exists(select 1 from public.customers c
    join public.parties p on p.id=c.party_id and p.is_active
    where c.id=v_customer and c.is_active) then
    perform erp.raise_err('ERP22','INVALID_STATE','Invalid customer');
  end if;
  select * into s from public.sales where uuid=p_uuid for update;
  if s.id is not null and (s.pos_session_id is distinct from p_session or
      s.branch_id<>t.branch_id or s.pos_terminal_id is distinct from t.id or
      s.created_by is distinct from auth.uid() or s.channel<>'POS') then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','Invalid draft identity');
  end if;
  if s.id is not null and s.doc_status<>'DRAFT' then
    perform erp.raise_err('ERP01','DOC_LOCKED','Draft is locked');
  end if;
  if s.id is not null and p_header ? 'expected_updated_at' and
     s.updated_at is distinct from (p_header->>'expected_updated_at')::timestamptz then
    perform erp.raise_err('ERP22','INVALID_STATE','Draft changed; reload before saving');
  end if;
  perform set_config('erp.pos_draft_v57',p_uuid::text,true);
  v_reprice:=s.id is null or s.price_list_id is distinct from v_list or
    s.currency_id is distinct from v_currency;
  if s.id is null then
    insert into public.sales(uuid,branch_id,pos_terminal_id,pos_session_id,customer_id,
      channel,sale_date,due_date,currency_id,exchange_rate,discount,total_amount,price_list_id)
    values(p_uuid,t.branch_id,t.id,p_session,v_customer,'POS',now(),
      (p_header->>'due_date')::date,v_currency,erp.resolve_rate(v_currency,null,now()),
      v_discount,0,v_list) returning * into s;
  else
    update public.sales set customer_id=v_customer,price_list_id=v_list,currency_id=v_currency,
      due_date=(p_header->>'due_date')::date,discount=v_discount
      where id=s.id returning * into s;
  end if;
  if exists(select 1 from jsonb_array_elements(p_items) e
    group by (e->>'variant_id')::bigint,coalesce((e->>'warehouse_id')::bigint,t.default_warehouse_id)
    having count(*)>1) then
    perform erp.raise_err('ERP22','INVALID_STATE','Duplicate basket variant');
  end if;
  for j in select value from jsonb_array_elements(p_items)
    order by (value->>'variant_id')::bigint,(value->>'warehouse_id')::bigint loop
    v_variant:=(j->>'variant_id')::bigint;
    v_wh:=coalesce((j->>'warehouse_id')::bigint,t.default_warehouse_id);
    v_qty:=erp.pos_number(j->>'quantity',false);
    v_line_discount:=erp.pos_number(coalesce(j->>'discount','0'),true);
    if v_line_discount>0 then perform erp.require_perm(array['sales.discount']); end if;
    if not exists(select 1 from public.warehouses w where w.id=v_wh and
       w.is_sellable and w.is_active and w.branch_id=t.branch_id) then
      perform erp.raise_err('ERP11','WAREHOUSE_NOT_SELLABLE','Invalid sale warehouse');
    end if;
    perform erp.require_warehouse(v_wh);
    if not exists(select 1 from public.product_variants pv join public.products p on p.id=pv.product_id
      where pv.id=v_variant and pv.is_active and p.status='published') then
      -- Do not assume a product is sellable based only on the variant id.
      perform erp.raise_err('ERP22','INVALID_STATE','Inactive variant or product');
    end if;
    select * into old_line from public.sale_items i where i.sale_id=s.id
      and i.variant_id=v_variant and i.warehouse_id=v_wh
      order by i.id limit 1 for update;
    if old_line.id is not null and not v_reprice then
      v_price:=old_line.list_price; v_unit:=old_line.unit_price; v_rate:=old_line.price_exchange_rate;
    else
      select r.amount into v_price from erp.resolve_price_result(v_variant,v_list,v_list_currency,now()) r;
      if v_price is null then
        perform erp.raise_err('ERP25','PRICE_NOT_FOUND','لا يوجد سعر للصنف');
      end if;
      v_price:=round(v_price,4);
      v_rate:=case when v_list_currency=v_currency then null else
        (erp.fx_operational_conversion(v_list_currency,v_currency,s.sale_date,t.branch_id,'PRICE')->>'rate')::numeric end;
      v_unit:=round(case when v_rate is null then v_price else erp.round_currency(v_price*v_rate,v_currency) end,4);
    end if;
    if j ? 'unit_price' and (j->>'unit_price')::numeric is distinct from v_unit then
      perform erp.raise_err('ERP24','PRICE_MISMATCH','راجع السعر الحالي');
    end if;
    v_gross:=round(v_qty*v_unit,4);
    if v_line_discount>v_gross then
      perform erp.raise_err('ERP26','DISCOUNT_CAP_EXCEEDED','خصم السطر يتجاوز قيمته');
    end if;
    v_cap:=erp.discount_cap_percent(t.branch_id);
    if not erp.has_permission('discount.exceptional') and v_cap is not null
       and v_line_discount>round(v_cap*v_gross/100,4)+erp.rounding_tolerance(v_currency) then
      perform erp.raise_err('ERP26','DISCOUNT_CAP_EXCEEDED','خصم السطر يتجاوز السقف');
    end if;
    v_net:=v_gross-v_line_discount;
    v_tax_id:=(j->>'tax_rate_id')::bigint;
    v_tax:=0; v_incl:=false;
    if v_tax_id is not null then
      select rate,is_inclusive into v_tax_rate,v_incl from public.tax_rates where id=v_tax_id and is_active;
      if v_tax_rate is null then perform erp.raise_err('ERP22','INVALID_STATE','Invalid tax rate'); end if;
      v_tax:=case when v_incl then round(v_net-v_net/(1+v_tax_rate),4)
                  else round(v_net*v_tax_rate,4) end;
    end if;
    if old_line.id is null then
      insert into public.sale_items(sale_id,variant_id,warehouse_id,quantity,list_price,
        list_price_currency_id,price_exchange_rate,unit_price,discount,tax_rate_id,tax_amount,total_price)
      values(s.id,v_variant,v_wh,v_qty,v_price,v_list_currency,v_rate,v_unit,v_line_discount,
        v_tax_id,v_tax,v_net+case when v_incl then 0 else v_tax end) returning id into v_id;
    elsif v_reprice then
      update public.sale_items set quantity=v_qty,list_price=v_price,list_price_currency_id=v_list_currency,
        price_exchange_rate=v_rate,unit_price=v_unit,discount=v_line_discount,tax_rate_id=v_tax_id,
        tax_amount=v_tax,total_price=v_net+case when v_incl then 0 else v_tax end
        where id=old_line.id returning id into v_id;
    else
      update public.sale_items set quantity=v_qty,discount=v_line_discount,tax_rate_id=v_tax_id,
        tax_amount=v_tax,total_price=v_net+case when v_incl then 0 else v_tax end
        where id=old_line.id returning id into v_id;
    end if;
    v_kept:=array_append(v_kept,v_id);
    v_gross_sum:=v_gross_sum+v_gross;
    v_disc_sum:=v_disc_sum+v_line_discount;
    v_sub:=v_sub+v_net; v_tax_sum:=v_tax_sum+v_tax;
    if not v_incl then v_tax_exclusive:=v_tax_exclusive+v_tax; end if;
  end loop;
  delete from public.sale_items where sale_id=s.id and not(id=any(v_kept));
  if v_discount>v_sub then
    perform erp.raise_err('ERP26','DISCOUNT_CAP_EXCEEDED','خصم الفاتورة يتجاوز إجمالي البنود');
  end if;
  v_cap:=erp.discount_cap_percent(t.branch_id);
  if not erp.has_permission('discount.exceptional') and v_cap is not null
     and v_disc_sum+v_discount>round(v_cap*v_gross_sum/100,4)+erp.rounding_tolerance(v_currency) then
    perform erp.raise_err('ERP26','DISCOUNT_CAP_EXCEEDED','إجمالي الخصم يتجاوز السقف');
  end if;
  v_raw:=v_sub-v_discount+v_tax_exclusive;
  v_total:=erp.round_currency(v_raw,v_currency);
  update public.sales set subtotal=v_sub,tax=v_tax_sum,rounding_amount=v_total-v_raw,
    total_amount=v_total,total_base=round(v_total*exchange_rate,4) where id=s.id;
  perform set_config('erp.pos_draft_v57','',true);
  return erp.pos_sale_snapshot(s.id);
end $function$;
CREATE OR REPLACE FUNCTION public.resolve_price(p_variant bigint, p_price_list bigint, p_display_currency bigint DEFAULT NULL::bigint, p_at timestamp with time zone DEFAULT now())
 RETURNS TABLE(amount numeric, currency_id bigint, source text)
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  perform erp.require_perm(array['catalog.manage','pricing.manage','sales.create','sales.view']);
  if auth.uid() is not null
     and not erp.has_any_permission(array['catalog.manage','pricing.manage'])
     and not exists(select 1 from erp.allowed_price_list_ids(null::bigint,null::bigint) a(id)
                    where a.id=p_price_list) then
    perform erp.raise_err('ERP23','PRICE_LIST_NOT_ALLOWED','Price list not allowed');
  end if;
  return query select * from erp.resolve_price_result(p_variant,p_price_list,p_display_currency,p_at);
end $function$;
notify pgrst,'reload schema';
