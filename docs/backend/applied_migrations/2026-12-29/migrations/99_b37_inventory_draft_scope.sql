-- B-37: inventory and draft-price authorization before document reads.
do $baseline$ begin
  assert (select md5(replace(prosrc,chr(13),'')) from pg_proc where oid='public.approve_transfer(bigint)'::regprocedure)='69ad9933a108f679fe2234e18e573e62', 'Unexpected baseline: approve_transfer(bigint)';
  assert (select md5(replace(prosrc,chr(13),'')) from pg_proc where oid='public.cancel_transfer(bigint)'::regprocedure)='42a9fe15a1129f8582fdd3e9f870be24', 'Unexpected baseline: cancel_transfer(bigint)';
  assert (select md5(replace(prosrc,chr(13),'')) from pg_proc where oid='public.reverse_stock_adjustment(bigint,text)'::regprocedure)='bf0650f9348fb649490173ac1fc66c14', 'Unexpected baseline: reverse_stock_adjustment(bigint,text)';
  assert (select md5(replace(prosrc,chr(13),'')) from pg_proc where oid='public.refresh_draft_line_prices(bigint,bigint[])'::regprocedure)='0716a663aef7f263a509f638f2a8b1b2', 'Unexpected baseline: refresh_draft_line_prices(bigint,bigint[])';
  assert (select md5(replace(prosrc,chr(13),'')) from pg_proc where oid='public.get_draft_price_warnings(bigint)'::regprocedure)='744fbe3b0916bc1b6b457a94240ac1b6', 'Unexpected baseline: get_draft_price_warnings(bigint)';
end $baseline$;
CREATE OR REPLACE FUNCTION public.approve_transfer(p_transfer_id bigint)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare t public.stock_transfers;
begin
  perform erp.require_perm(array['inventory.transfer.approve']);
  select d.* into t from public.stock_transfers d where d.id=p_transfer_id
    and ((auth.uid() is null and erp.is_service_context()) or erp.can_access_warehouse(d.from_warehouse_id,true)) for update;
  if t.id is null then perform erp.raise_err('ERP16','PERMISSION_DENIED','Document unavailable in operating scope'); end if;
  if t.status <> 'DRAFT' then
    perform erp.raise_err('ERP02','DOC_BAD_TRANSITION', format('لا يُعتمد تحويل حالته %s', t.status));
  end if;
  if not exists (select 1 from public.stock_transfer_items where stock_transfer_id = t.id) then
    perform erp.raise_err('ERP22','INVALID_STATE','التحويل بلا بنود');
  end if;
  perform erp.sys_begin();
  update public.stock_transfers set status = 'APPROVED' where id = t.id;
  return jsonb_build_object('transfer_id', t.id, 'transfer_number', t.transfer_number, 'status', 'APPROVED');
end $function$;

CREATE OR REPLACE FUNCTION public.cancel_transfer(p_transfer_id bigint)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare t public.stock_transfers;
begin
  perform erp.require_perm(array['inventory.transfer']);
  select d.* into t from public.stock_transfers d where d.id=p_transfer_id
    and ((auth.uid() is null and erp.is_service_context()) or erp.can_access_warehouse(d.from_warehouse_id,true)) for update;
  if t.id is null then perform erp.raise_err('ERP16','PERMISSION_DENIED','Document unavailable in operating scope'); end if;
  if t.status not in ('DRAFT','APPROVED') then
    perform erp.raise_err('ERP02','DOC_BAD_TRANSITION', format('لا يُلغى تحويل حالته %s (بعد الشحن لا إلغاء؛ يُستلم ويُسجَّل الفرق)', t.status));
  end if;
  perform erp.sys_begin();
  update public.stock_transfers set status = 'CANCELLED' where id = t.id;
  return jsonb_build_object('transfer_id', t.id, 'transfer_number', t.transfer_number, 'status', 'CANCELLED');
end $function$;

CREATE OR REPLACE FUNCTION public.reverse_stock_adjustment(p_adjustment_id bigint, p_reason text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  a public.stock_adjustments; na public.stock_adjustments; w public.warehouses; i record; ni bigint;
  v_oj bigint; v_rj bigint; v_note text; v_cost numeric; v_base bigint := erp.base_currency_id(); v_moves int := 0;
begin
  perform erp.require_perm(array['inventory.adjust']);
  select d.* into a from public.stock_adjustments d where d.id=p_adjustment_id
    and ((auth.uid() is null and erp.is_service_context()) or erp.can_access_warehouse(d.warehouse_id,true)) for update;
  if a.id is null then perform erp.raise_err('ERP16','PERMISSION_DENIED','Document unavailable in operating scope'); end if;
  if a.status <> 'POSTED' then
    perform erp.raise_err('ERP02','DOC_BAD_TRANSITION', format('لا تُعكس إلا تسوية جرد مُرحَّلة (حالتها %s)', a.status));
  end if;
  if a.reversal_of_id is not null then perform erp.raise_err('ERP02','DOC_BAD_TRANSITION','المستند العكسي لا يُعكس'); end if;
  if exists (select 1 from public.stock_adjustments x where x.reversal_of_id = a.id) then
    perform erp.raise_err('ERP02','DOC_BAD_TRANSITION','تسوية الجرد معكوسة مسبقاً');
  end if;
  select * into w from public.warehouses where id = a.warehouse_id;
  select j.id into v_oj from public.journal_entries j
   where j.source_type = 'STOCK_ADJ' and j.source_id = a.id and j.reversal_of_id is null and j.status = 'POSTED' for update;
  if v_oj is null then perform erp.raise_err('ERP22','INVALID_STATE','لا يوجد قيد مُرحَّل لتسوية الجرد هذه'); end if;
  perform erp.assert_period_open(erp.local_date());

  v_note := 'عكس تسوية الجرد ' || a.adjustment_number || coalesce(' — ' || nullif(btrim(p_reason), ''), '');
  perform erp.sys_begin();
  insert into public.stock_adjustments (warehouse_id, adjustment_date, status, reason, approved_by, posted_at, notes, reversal_of_id)
  values (a.warehouse_id, now(), 'POSTED', 'OTHER', auth.uid(), now(), v_note, a.id)
  returning * into na;

  for i in select * from public.stock_adjustment_items where stock_adjustment_id = a.id and difference_quantity <> 0 order by id loop
    select m.unit_cost into v_cost from public.stock_movements m
     where m.reference_type = 'STOCK_ADJ' and m.reference_id = a.id and m.reference_item_id = i.id order by m.id limit 1;
    v_cost := coalesce(v_cost, i.unit_cost, erp.variant_cost_base(i.variant_id));
    insert into public.stock_adjustment_items (stock_adjustment_id, variant_id, system_quantity, counted_quantity, unit_cost, notes)
    values (na.id, i.variant_id, i.counted_quantity, i.system_quantity, v_cost, 'عكس البند #' || i.id)
    returning id into ni;
    if i.difference_quantity > 0 then
      perform erp.stock_move(i.variant_id, a.warehouse_id, 'ADJUSTMENT_OUT', i.difference_quantity, v_cost, v_base, 'STOCK_ADJ', na.id, ni, now(), v_note);
    else
      perform erp.stock_move(i.variant_id, a.warehouse_id, 'ADJUSTMENT_IN', -i.difference_quantity, v_cost, v_base, 'STOCK_ADJ', na.id, ni, now(), v_note);
    end if;
    v_moves := v_moves + 1;
  end loop;

  v_rj := erp.reverse_journal(v_oj, erp.local_date(), 'عكس تسوية جرد ' || a.adjustment_number);
  update public.stock_adjustments set status = 'REVERSED' where id = a.id;
  return jsonb_build_object('adjustment_id', a.id, 'reversal_adjustment_id', na.id, 'movements', v_moves, 'reversal_journal_id', v_rj);
end $function$;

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
      select r.amount into v_new from public.resolve_price(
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
      left join lateral public.resolve_price(i.variant_id, s.price_list_id, i.list_price_currency_id, now()) r on true
     where i.sale_id = s.id
       and (r.amount is null or abs(r.amount - i.list_price) > erp.rounding_tolerance(i.list_price_currency_id))
     order by i.id;
end $function$;
notify pgrst, 'reload schema';
