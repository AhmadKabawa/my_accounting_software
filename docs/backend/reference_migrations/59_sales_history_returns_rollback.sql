-- Restore prior return posting and remove the POS-08/06 APIs.
begin;
drop trigger if exists trg_require_atomic_sales_return on public.sales_returns;
drop function if exists erp.require_atomic_sales_return();
drop function if exists public.create_and_post_sales_return(jsonb);
drop function if exists erp.post_sales_return_cash(bigint,bigint,numeric,numeric);
drop table if exists erp.sales_return_requests;

CREATE OR REPLACE FUNCTION public.post_sales_return(p_return_id bigint)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  r public.sales_returns; s public.sales; ri record;
  v_base bigint := erp.base_currency_id(); v_rate numeric; v_party bigint;
  v_already numeric; v_ref numeric; v_tax numeric; v_sum numeric := 0; v_rev numeric := 0; v_tax_sum numeric := 0;
  v_unit_base numeric; v_cogs numeric := 0; v_total numeric; v_round numeric; v_lines jsonb; v_jid bigint; v_pay public.payments;
  v_dmg_wh bigint; v_target_wh bigint;
begin
  select * into r from public.sales_returns where id = p_return_id for update;
  if r.id is null then perform erp.raise_err('ERP22','INVALID_STATE','مرتجع البيع غير موجود'); end if;
  perform erp.require_perm(array['sales.return']);
  perform erp.require_branch(r.branch_id);
  perform erp.require_warehouse(r.warehouse_id);
  if r.status <> 'DRAFT' then
    perform erp.raise_err('ERP02','DOC_BAD_TRANSITION', format('لا يمكن ترحيل مرتجع حالته %s', r.status));
  end if;
  select * into s from public.sales where id = r.sale_id;
  if s.doc_status <> 'POSTED' then perform erp.raise_err('ERP18','DOC_LINK_MISMATCH','فاتورة البيع الأصلية غير مُرحَّلة'); end if;
  if not exists (select 1 from public.sales_return_items where sales_return_id = r.id) then
    perform erp.raise_err('ERP22','INVALID_STATE','المرتجع بلا بنود');
  end if;
  v_rate := s.exchange_rate;
  select c.party_id into v_party from public.customers c where c.id = s.customer_id;
  perform erp.sys_begin();

  for ri in
    select x.*, si.quantity as sold_qty, si.total_price as si_total, si.tax_amount as si_tax,
           si.unit_cost as si_cost, si.unit_cost_currency_id as si_cost_cur
      from public.sales_return_items x join public.sale_items si on si.id = x.sale_item_id
     where x.sales_return_id = r.id order by x.id
  loop
    select coalesce(sum(y.quantity), 0) into v_already
      from public.sales_return_items y join public.sales_returns r2 on r2.id = y.sales_return_id
     where y.sale_item_id = ri.sale_item_id and r2.status = 'POSTED';
    if v_already + ri.quantity > ri.sold_qty then
      perform erp.raise_err('ERP22','INVALID_STATE','كمية المرتجع تتجاوز الكمية المباعة غير المرتجعة', format('sale_item_id=%s;sold=%s;returned=%s;requested=%s', ri.sale_item_id, ri.sold_qty, v_already, ri.quantity));
    end if;
    v_ref := round(ri.quantity * ri.unit_refund_price, 4);
    v_tax := case when ri.si_total > 0 then round(v_ref * ri.si_tax / ri.si_total, 4) else 0 end;
    update public.sales_return_items set total_refund = v_ref where id = ri.id;
    v_sum := v_sum + v_ref; v_tax_sum := v_tax_sum + v_tax; v_rev := v_rev + (v_ref - v_tax);

    if ri.restock then
      if ri.condition_type in ('DAMAGED','DEFECTIVE') then
        -- التالف/المعيب: مستودع DAMAGED في فرع المرتجع حصراً، بغض النظر عن r.warehouse_id
        if v_dmg_wh is null then
          select w.id into v_dmg_wh from public.warehouses w
           where w.warehouse_type = 'DAMAGED' and w.is_active and w.branch_id = r.branch_id
           order by w.id limit 1;
          if v_dmg_wh is null then
            perform erp.raise_err('ERP22','INVALID_STATE','لا يوجد مستودع تالف فعّال في فرع المرتجع؛ أنشئ مستودعاً تالفاً للفرع ثم أعد الترحيل',
                                  format('branch_id=%s', r.branch_id));
          end if;
        end if;
        v_target_wh := v_dmg_wh;
        perform erp.stock_move(ri.variant_id, v_target_wh, 'SALES_RETURN', ri.quantity, ri.si_cost, ri.si_cost_cur,
                               'SALES_RETURN', r.id, ri.id, r.return_date, 'مرتجع ' || ri.condition_type || ' إلى مستودع التالف');
      else
        perform erp.stock_move(ri.variant_id, r.warehouse_id, 'SALES_RETURN', ri.quantity, ri.si_cost, ri.si_cost_cur,
                               'SALES_RETURN', r.id, ri.id, r.return_date, null);
      end if;
      if ri.si_cost is not null then
        v_unit_base := case when ri.si_cost_cur = v_base then ri.si_cost else ri.si_cost * erp.resolve_rate(ri.si_cost_cur, null, r.return_date) end;
        v_cogs := v_cogs + round(ri.quantity * v_unit_base, 4);
      end if;
    end if;
  end loop;

  v_total := erp.round_currency(v_sum, r.currency_id);
  v_round := v_total - v_sum;

  if r.refund_method = 'CASH_REFUND' then
    select * into v_pay from public.payments where id = r.refund_payment_id;
    if v_pay.id is null or v_pay.status <> 'POSTED' or v_pay.payment_type <> 'REFUND' then
      perform erp.raise_err('ERP18','DOC_LINK_MISMATCH','الاسترداد النقدي يتطلب دفعة REFUND مُرحَّلة');
    end if;
    select coalesce(sum(a.settled_amount), 0) into v_ref from public.payment_allocations a
     where a.payment_id = v_pay.id and a.sales_return_id = r.id and a.allocation_type = 'REFUND';
    if abs(v_ref - v_total) > erp.rounding_tolerance(r.currency_id) then
      perform erp.raise_err('ERP22','INVALID_STATE','مجموع تخصيصات الاسترداد لا يساوي إجمالي المرتجع', format('allocated=%s;total=%s', v_ref, v_total));
    end if;
  end if;

  v_lines := jsonb_build_array(
    jsonb_build_object('acct', erp.gl('SALES_RETURNS', r.branch_id), 'cur', r.currency_id, 'rate', v_rate, 'd', v_rev, 'desc', 'مردودات المبيعات'),
    jsonb_build_object('acct', erp.gl('TAX_OUTPUT', r.branch_id), 'cur', r.currency_id, 'rate', v_rate, 'd', v_tax_sum, 'desc', 'عكس ضريبة المبيعات'),
    jsonb_build_object('acct', erp.gl('AR_CUSTOMERS', r.branch_id), 'party', v_party, 'cur', r.currency_id, 'rate', v_rate, 'c', v_total, 'plug', true, 'desc', 'تخفيض ذمة العميل'),
    jsonb_build_object('acct', erp.gl('ROUNDING_DIFF', r.branch_id), 'cur', r.currency_id, 'rate', v_rate,
                       'd', greatest(v_round, 0), 'c', greatest(-v_round, 0), 'desc', 'فرق التقريب'),
    jsonb_build_object('acct', erp.gl('INVENTORY', r.branch_id), 'd', v_cogs, 'desc', 'إعادة مخزون'),
    jsonb_build_object('acct', erp.gl('COGS', r.branch_id), 'c', v_cogs, 'desc', 'عكس تكلفة المبيعات')
  );
  v_jid := erp.post_journal(erp.local_date(r.return_date), r.branch_id, 'مرتجع بيع ' || r.return_number, 'SALES_RETURN', r.id, v_lines);

  if v_total > 0 then
    perform erp.ledger_add(v_party, r.currency_id, 'SALE_RETURN', 0, v_total, 'SALES_RETURN', r.id, r.return_date);
  end if;

  update public.sales_returns
     set subtotal = v_total, total_base = round(v_total * v_rate, 4), status = 'POSTED', posted_at = now()
   where id = r.id;
  perform erp.refresh_payment_status('SALE', r.sale_id);

  return jsonb_build_object('return_id', r.id, 'return_number', r.return_number, 'total_refund', v_total,
    'total_base', round(v_total * v_rate, 4), 'cogs_reversed_base', v_cogs, 'journal_id', v_jid);
end $function$;
grant execute on function public.post_sales_return(bigint) to authenticated;
drop function if exists erp.sales_return_cumulative_amount(bigint,bigint);
alter table public.sales_return_items drop column if exists refund_tax_amount;
alter table public.sales_returns drop constraint ck_sales_ret_refund;
-- Historical zero-cash returns have no payment. Enforce the old rule on new
-- writes while preserving those already posted rows.
alter table public.sales_returns add constraint ck_sales_ret_refund check
  (status<>'POSTED' or refund_method<>'CASH_REFUND' or refund_payment_id is not null) not valid;

create or replace function erp.sales_return_item_guard()
returns trigger language plpgsql security definer set search_path to ''
as $$
declare v_item public.sale_items; v_sale bigint; v_done numeric;
begin
  select * into v_item from public.sale_items where id=new.sale_item_id;
  select r.sale_id into v_sale from public.sales_returns r where r.id=new.sales_return_id;
  if v_item.id is null or v_item.sale_id<>v_sale or v_item.variant_id<>new.variant_id then
    perform erp.raise_err('ERP18','DOC_LINK_MISMATCH','بند المرتجع لا يطابق بند الفاتورة الأصلية (الفاتورة/الصنف)');
  end if;
  select coalesce(sum(ri.quantity),0) into v_done
    from public.sales_return_items ri join public.sales_returns r on r.id=ri.sales_return_id
   where ri.sale_item_id=new.sale_item_id and ri.id is distinct from new.id
     and r.status not in ('CANCELLED','REVERSED');
  if v_done+new.quantity>v_item.quantity then
    perform erp.raise_err('ERP22','INVALID_STATE','كمية المرتجع تتجاوز الكمية المتبقية من البند المباع',
      format('sale_item_id=%s;sold=%s;already_returned=%s',new.sale_item_id,v_item.quantity,v_done));
  end if;
  return new;
end $$;

drop function if exists public.get_sale_return_context(bigint);
drop function if exists public.get_sales_history_document(bigint,boolean);
drop function if exists public.get_sales_history_options(jsonb);
drop function if exists public.get_sales_history(jsonb);
drop function if exists erp.sales_history_items(bigint);
drop function if exists erp.sales_history_rows(boolean,boolean);
drop function if exists erp.sales_history_payment_visible(bigint);
commit;
