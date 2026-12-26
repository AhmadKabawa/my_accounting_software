-- Restore the pre-B7 posting body. Existing saved drafts are retained.
begin;
drop function if exists public.stock_adjustment_movements(bigint);
drop function if exists public.stock_adjustment_balances(bigint);
drop function if exists public.save_stock_adjustment(bigint,jsonb,jsonb,timestamptz);
CREATE OR REPLACE FUNCTION public.post_stock_adjustment(p_adjustment_id bigint)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  a public.stock_adjustments; w public.warehouses; i record;
  v_base bigint := erp.base_currency_id(); v_cost numeric; v_val numeric;
  v_gain numeric := 0; v_loss numeric := 0; v_moves int := 0; v_jid bigint; v_lines jsonb;
begin
  select * into a from public.stock_adjustments where id = p_adjustment_id for update;
  if a.id is null then perform erp.raise_err('ERP22','INVALID_STATE','تسوية الجرد غير موجودة'); end if;
  perform erp.require_perm(array['inventory.adjust']);
  perform erp.require_warehouse(a.warehouse_id);
  if a.status <> 'DRAFT' then
    perform erp.raise_err('ERP02','DOC_BAD_TRANSITION', format('لا يمكن ترحيل تسوية جرد حالتها %s', a.status));
  end if;
  select * into w from public.warehouses where id = a.warehouse_id;
  if w.id is null or not w.is_active then
    perform erp.raise_err('ERP22','INVALID_STATE','المستودع غير موجود أو غير فعّال');
  end if;
  if not exists (select 1 from public.stock_adjustment_items where stock_adjustment_id = a.id) then
    perform erp.raise_err('ERP22','INVALID_STATE','تسوية الجرد بلا بنود');
  end if;
  perform erp.assert_period_open(erp.local_date(a.adjustment_date));
  perform erp.sys_begin();

  for i in select * from public.stock_adjustment_items
            where stock_adjustment_id = a.id and difference_quantity <> 0 order by id
  loop
    v_cost := coalesce(i.unit_cost, erp.variant_cost_base(i.variant_id));
    if v_cost is null then
      perform erp.raise_err('ERP22','INVALID_STATE','لا توجد تكلفة لتقييم فرق الجرد: حدّد unit_cost في البند',
        format('item_id=%s;variant_id=%s', i.id, i.variant_id));
    end if;
    v_val := round(abs(i.difference_quantity) * v_cost, 4);
    if i.difference_quantity > 0 then
      perform erp.stock_move(i.variant_id, a.warehouse_id, 'ADJUSTMENT_IN', i.difference_quantity, v_cost, v_base,
                             'STOCK_ADJ', a.id, i.id, a.adjustment_date);
      v_gain := v_gain + v_val;
    else
      perform erp.stock_move(i.variant_id, a.warehouse_id, 'ADJUSTMENT_OUT', -i.difference_quantity, v_cost, v_base,
                             'STOCK_ADJ', a.id, i.id, a.adjustment_date);
      v_loss := v_loss + v_val;
    end if;
    v_moves := v_moves + 1;
  end loop;

  if v_moves = 0 then
    perform erp.raise_err('ERP22','INVALID_STATE','لا توجد فروقات في بنود الجرد لترحيلها (ألغِ المستند بدلاً من ترحيله)');
  end if;
  if v_gain + v_loss = 0 then
    perform erp.raise_err('ERP22','INVALID_STATE','قيمة فروقات الجرد صفر: تعذّر توليد القيد');
  end if;

  v_lines := jsonb_build_array(
    jsonb_build_object('acct', erp.gl('INVENTORY', w.branch_id),            'd', v_gain, 'desc', 'زيادة جرد'),
    jsonb_build_object('acct', erp.gl('INVENTORY_ADJUSTMENT', w.branch_id), 'c', v_gain, 'desc', 'زيادة جرد'),
    jsonb_build_object('acct', erp.gl('INVENTORY_ADJUSTMENT', w.branch_id), 'd', v_loss, 'desc', 'نقص جرد'),
    jsonb_build_object('acct', erp.gl('INVENTORY', w.branch_id),            'c', v_loss, 'desc', 'نقص جرد'));
  v_jid := erp.post_journal(erp.local_date(a.adjustment_date), w.branch_id, 'تسوية جرد ' || a.adjustment_number,
                            'STOCK_ADJ', a.id, v_lines);

  update public.stock_adjustments set status = 'POSTED', posted_at = now() where id = a.id;
  return jsonb_build_object('adjustment_id', a.id, 'movements', v_moves, 'gain_base', v_gain, 'loss_base', v_loss, 'journal_id', v_jid);
end $function$;
commit;

