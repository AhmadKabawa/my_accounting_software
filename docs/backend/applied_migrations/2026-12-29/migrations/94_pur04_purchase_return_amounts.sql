-- Guard exact live function bodies before replacing any. Rollback definitions archived independently.
do $guard$ begin
  if (select md5(replace(prosrc,chr(13),'')) from pg_proc where oid='public.post_purchase_return(bigint)'::regprocedure) is distinct from '7777bf40158a789d0478f2941534d4fa' then raise exception 'PUR04 baseline changed: public.post_purchase_return(bigint)'; end if;
  if (select md5(replace(prosrc,chr(13),'')) from pg_proc where oid='public.save_purchase_return_draft(bigint,jsonb,jsonb)'::regprocedure) is distinct from 'd54f2104737215f2cb46df957a9cedfb' then raise exception 'PUR04 baseline changed: public.save_purchase_return_draft(bigint,jsonb,jsonb)'; end if;
  if (select md5(replace(prosrc,chr(13),'')) from pg_proc where oid='erp.post_payment_core(bigint)'::regprocedure) is distinct from '3ba79e93a6cfa221b517d10c07f8af42' then raise exception 'PUR04 baseline changed: erp.post_payment_core(bigint)'; end if;
  if (select md5(replace(prosrc,chr(13),'')) from pg_proc where oid='erp.guard_purchase_draft_refund()'::regprocedure) is distinct from '9e3e3b8e76d20667859cbe8f8c27b6df' then raise exception 'PUR04 baseline changed: erp.guard_purchase_draft_refund()'; end if;
end $guard$;
-- PUR-04: shared calculations and scoped APIs (test project only).
create table erp.purchase_return_refund_drafts (
  return_id bigint primary key references public.purchase_returns(id) on delete restrict,
  payment_id bigint not null unique references public.payments(id) on delete cascade
);
alter table erp.purchase_return_refund_drafts enable row level security;
revoke all on erp.purchase_return_refund_drafts from public, anon, authenticated;

-- Internal boundary: no direct API grant. Callers check permission and operate scope first.
create function erp.pur04_return_scope(p_return_id bigint)
returns public.purchase_returns language plpgsql stable security definer set search_path='' as $$
declare r public.purchase_returns; p public.purchase_invoices;
begin
  if auth.uid() is null then perform erp.raise_err('ERP16','PERMISSION_DENIED','Authentication required'); end if;
  select * into r from public.purchase_returns where id=p_return_id;
  if not found then perform erp.raise_err('ERP16','PERMISSION_DENIED','Return inaccessible'); end if;
  perform erp.require_branch(r.branch_id);
  perform erp.require_warehouse(r.warehouse_id);
  select * into p from public.purchase_invoices where id=r.purchase_invoice_id;
  if p.id is null or p.doc_status <> 'POSTED' or p.branch_id<>r.branch_id or p.supplier_id<>r.supplier_id
     or p.currency_id<>r.currency_id or not exists(select 1 from public.warehouses w
       where w.id=r.warehouse_id and w.is_active and (w.branch_id is null or w.branch_id=r.branch_id)) then
    perform erp.raise_err('ERP18','DOC_LINK_MISMATCH','Return provenance mismatch');
  end if;
  return r;
end $$;

-- B-73 invoice net and proportional header allocation. Assign header rounding residual
-- to the final positive-value invoice line. A final partial return consumes the
-- outstanding rounded net and tax, avoiding stranded fractions.
create function erp.pur04_return_lines(p_return_id bigint)
returns table(item_id bigint, variant_id bigint, quantity numeric, net numeric, tax numeric)
language plpgsql stable security definer set search_path='' as $$
declare r public.purchase_returns; p public.purchase_invoices; x record;
  v_total_net numeric; v_total_tax numeric; v_last bigint; v_hdr_residual numeric;
  v_net numeric; v_share numeric; v_prior_qty numeric; v_prior_net numeric;
begin
  select * into r from public.purchase_returns where id=p_return_id;
  select * into p from public.purchase_invoices where id=r.purchase_invoice_id;
  if r.status is distinct from 'DRAFT' then
    perform erp.raise_err('ERP22','INVALID_STATE','Return quote requires a draft');
  end if;
  select sum(round(i.quantity*i.unit_cost,4)-i.discount),sum(i.tax_amount),
    max(i.id) filter(where round(i.quantity*i.unit_cost,4)>i.discount)
  into v_total_net,v_total_tax,v_last
  from public.purchase_invoice_items i where i.purchase_invoice_id=p.id;
  if v_total_net is null or v_total_net<0 or p.discount>v_total_net
      or exists(select 1 from public.purchase_invoice_items i where i.purchase_invoice_id=p.id
         and i.discount>round(i.quantity*i.unit_cost,4)) then
    perform erp.raise_err('ERP22','INVALID_STATE','Invalid original invoice discounts');
  end if;
  -- Do not silently adjust legacy invoices whose header differs materially from the canonical item totals.
  if abs(p.total_amount-(v_total_net-p.discount+v_total_tax))>0.0001 then
    perform erp.raise_err('ERP22','INVALID_STATE','Original invoice header/items do not reconcile','PUR04_SOURCE_TOTAL_MISMATCH');
  end if;
  select p.discount-coalesce(sum(round(p.discount*(round(i.quantity*i.unit_cost,4)-i.discount)/nullif(v_total_net,0),4)),0)
    into v_hdr_residual from public.purchase_invoice_items i where i.purchase_invoice_id=p.id;
  if exists(select 1 from public.purchase_return_items i
      left join public.purchase_invoice_items s on s.id=i.purchase_invoice_item_id
      where i.purchase_return_id=r.id and (s.id is null or s.purchase_invoice_id<>p.id or s.variant_id<>i.variant_id))
      or exists(select 1 from public.purchase_return_items i where i.purchase_return_id=r.id
         group by i.purchase_invoice_item_id having count(*)>1) then
    perform erp.raise_err('ERP18','DOC_LINK_MISMATCH','Invalid or duplicate return line');
  end if;
  for x in select i.id,i.variant_id,i.quantity,s.id orig_id,s.quantity orig_qty,s.unit_cost,s.discount,s.tax_amount
    from public.purchase_return_items i join public.purchase_invoice_items s on s.id=i.purchase_invoice_item_id
    where i.purchase_return_id=r.id order by i.id
  loop
    v_net:=round(x.orig_qty*x.unit_cost,4)-x.discount;
    v_share:=coalesce(round(p.discount*v_net/nullif(v_total_net,0),4),0)
      +case when x.orig_id=v_last then v_hdr_residual else 0 end;
    v_net:=v_net-v_share;
    select coalesce(sum(i.quantity),0),coalesce(sum(i.total_cost),0)
      into v_prior_qty,v_prior_net from public.purchase_return_items i
      join public.purchase_returns rr on rr.id=i.purchase_return_id
      where i.purchase_invoice_item_id=x.orig_id and rr.status='POSTED';
    if v_prior_qty+x.quantity>x.orig_qty then
      perform erp.raise_err('ERP22','INVALID_STATE','Quantity exceeds returnable quantity','PUR04_RETURN_QUANTITY_EXCEEDED');
    end if;
    if v_net<0 or v_prior_net>v_net then
      perform erp.raise_err('ERP22','INVALID_STATE','Original invoice or legacy return needs reconciliation','PUR04_SOURCE_TOTAL_MISMATCH');
    end if;
    item_id:=x.id; variant_id:=x.variant_id; quantity:=x.quantity;
    net:=case when v_prior_qty+x.quantity=x.orig_qty then v_net-v_prior_net
      else round(x.quantity*v_net/x.orig_qty,4) end;
    tax:=round(x.tax_amount*(v_prior_qty+x.quantity)/x.orig_qty,4)
        -round(x.tax_amount*v_prior_qty/x.orig_qty,4);
    if net<0 or v_prior_net+net>v_net or tax<0 then
      perform erp.raise_err('ERP22','INVALID_STATE','Return exceeds original net or tax','PUR04_SOURCE_TOTAL_MISMATCH');
    end if;
    return next;
  end loop;
  if not found then perform erp.raise_err('ERP22','INVALID_STATE','Return has no lines'); end if;
end $$;

create function public.purchase_return_quote(p_return_id bigint)
returns jsonb language plpgsql stable security definer set search_path='' as $$
declare r public.purchase_returns; result jsonb;
begin
  perform erp.require_perm(array['purchasing.return']);
  perform erp.require_perm(array['costs.view']);
  r:=erp.pur04_return_scope(p_return_id);
  select jsonb_build_object('return_id',r.id,'currency_id',r.currency_id,
    'net',sum(l.net),'tax',sum(l.tax),'total',sum(l.net+l.tax),
    'lines',jsonb_agg(jsonb_build_object('item_id',l.item_id,'net',l.net,'tax',l.tax,
      'total',l.net+l.tax) order by l.item_id))
  into result from erp.pur04_return_lines(r.id) l;
  return result;
end $$;

create function erp.pur04_stock_ok(p_return_id bigint, p_lock boolean)
returns boolean language plpgsql security definer set search_path='' as $$
declare r public.purchase_returns;
begin
  select * into r from public.purchase_returns where id=p_return_id;
  if r.status is distinct from 'DRAFT' then return false; end if;
  if p_lock then
    perform b.id from public.inventory_balances b
      where b.warehouse_id=r.warehouse_id and exists(select 1 from public.purchase_return_items i
        where i.purchase_return_id=r.id and i.variant_id=b.variant_id)
      order by b.variant_id for update;
  end if;
  return exists(select 1 from public.purchase_return_items i where i.purchase_return_id=r.id)
    and not exists(select 1 from (
      select i.variant_id,sum(i.quantity) needed from public.purchase_return_items i
      where i.purchase_return_id=r.id group by i.variant_id
    ) v left join public.inventory_balances b on b.variant_id=v.variant_id and b.warehouse_id=r.warehouse_id
    where coalesce(b.quantity_on_hand-b.quantity_reserved,0)<v.needed);
end $$;

create function public.purchase_return_stock_available(p_return_id bigint)
returns boolean language plpgsql security definer set search_path='' as $$
declare r public.purchase_returns;
begin
  perform erp.require_perm(array['purchasing.return']);
  r:=erp.pur04_return_scope(p_return_id);
  return erp.pur04_stock_ok(r.id,false);
end $$;

-- Stable identity for a refund even if the client stops before creating its first allocation.
create function public.get_or_create_purchase_return_refund_draft(p_return_id bigint)
returns jsonb language plpgsql security definer set search_path='' as $$
declare r public.purchase_returns; v_payment public.payments; v_party bigint; v_count int; v_id bigint; v_total numeric;
begin
  perform erp.require_perm(array['purchasing.return']);
  perform erp.require_perm(array['costs.view']);
  perform erp.require_perm(array['finance.payments']);
  r:=erp.pur04_return_scope(p_return_id);
  select * into r from public.purchase_returns where id=r.id for update;
  r:=erp.pur04_return_scope(p_return_id);
  if r.status<>'DRAFT' or r.settlement_method<>'CASH_REFUND' then
    perform erp.raise_err('ERP18','DOC_LINK_MISMATCH','Cash refund draft required');
  end if;
  select s.party_id into v_party from public.suppliers s where s.id=r.supplier_id;
  select count(distinct p.id),min(p.id) into v_count,v_id from public.payments p
  where p.status in ('DRAFT','POSTED','REVERSED') and p.reversal_of_payment_id is null
    and (p.id=r.refund_payment_id or exists(select 1 from erp.purchase_return_refund_drafts d where d.return_id=r.id and d.payment_id=p.id)
      or exists(select 1 from public.payment_allocations a where a.purchase_return_id=r.id and a.payment_id=p.id and a.allocation_type='REFUND'));
  if v_count>1 then perform erp.raise_err('ERP18','DOC_LINK_MISMATCH','Ambiguous refund draft'); end if;
  if v_count=1 then
    select * into v_payment from public.payments where id=v_id;
    if v_payment.branch_id<>r.branch_id or v_payment.party_id is distinct from v_party or v_payment.payment_type<>'REFUND' then
      perform erp.raise_err('ERP18','DOC_LINK_MISMATCH','Invalid refund identity');
    end if;
    if v_payment.status='REVERSED' then perform erp.raise_err('ERP18','DOC_LINK_MISMATCH','Refund already reversed'); end if;
  else
    select sum(l.net+l.tax) into v_total from erp.pur04_return_lines(r.id) l;
    if v_total<=0 then perform erp.raise_err('ERP22','INVALID_STATE','Refund amount must be positive'); end if;
    if not erp.pur04_stock_ok(r.id,false) then perform erp.raise_err('ERP04','INSUFFICIENT_STOCK','Return stock unavailable'); end if;
    insert into public.payments(party_id,branch_id,payment_type,payment_context,payment_date)
      values(v_party,r.branch_id,'REFUND','REGULAR_PAYMENT',now()) returning * into v_payment;
  end if;
  insert into erp.purchase_return_refund_drafts(return_id,payment_id) values(r.id,v_payment.id)
    on conflict(return_id) do update set payment_id=excluded.payment_id;
  return jsonb_build_object('return_id',r.id,'payment_id',v_payment.id,'status',v_payment.status);
end $$;

create function erp.pur04_refund_reserved(p_return_id bigint)
returns boolean language plpgsql stable security definer set search_path='' as $$
declare r public.purchase_returns;
begin
  perform erp.require_perm(array['purchasing.return']);
  perform erp.require_perm(array['costs.view']);
  r:=erp.pur04_return_scope(p_return_id);
  return exists(select 1 from erp.purchase_return_refund_drafts d join public.payments p on p.id=d.payment_id
    where d.return_id=r.id and p.status in ('DRAFT','POSTED','REVERSED'))
    or exists(select 1 from public.payment_allocations a join public.payments p on p.id=a.payment_id
        where a.purchase_return_id=r.id and a.allocation_type='REFUND' and p.status in ('DRAFT','POSTED','REVERSED')
          and p.reversal_of_payment_id is null);
end $$;

create function public.purchase_return_totals(p_branch_id bigint default null)
returns table(currency_id bigint,total numeric,posted_count bigint)
language plpgsql stable security invoker set search_path='' as $$
begin
  perform erp.require_perm(array['purchasing.view','purchasing.return']);
  perform erp.require_perm(array['costs.view']);
  if p_branch_id is not null and not erp.can_access_branch(p_branch_id) then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','Branch inaccessible');
  end if;
  return query select r.currency_id,sum(r.subtotal),count(*) from public.purchase_returns r
    where r.status='POSTED' and (p_branch_id is null or r.branch_id=p_branch_id)
    and erp.can_access_branch(r.branch_id) group by r.currency_id order by r.currency_id;
end $$;

revoke all on function erp.pur04_return_scope(bigint),erp.pur04_return_lines(bigint),erp.pur04_stock_ok(bigint,boolean)
  from public,anon,authenticated;
revoke all on function erp.pur04_refund_reserved(bigint),public.purchase_return_quote(bigint),
  public.purchase_return_stock_available(bigint),public.get_or_create_purchase_return_refund_draft(bigint),
  public.purchase_return_totals(bigint) from public,anon;
grant execute on function erp.pur04_refund_reserved(bigint),public.purchase_return_quote(bigint),
  public.purchase_return_stock_available(bigint),public.get_or_create_purchase_return_refund_draft(bigint),
  public.purchase_return_totals(bigint) to authenticated;
-- Protect return provenance and quantities even when a caller bypasses the draft-save RPC.
-- Invoker trigger uses the same effective-role convention as the live B-71 status guard.
create function erp.pur04_guard_reserved_return()
returns trigger language plpgsql security invoker set search_path='' as $$
declare rid bigint; v_status text;
begin
  if current_user='postgres' and erp.sys_active() then return coalesce(new,old); end if;
  if tg_table_name='purchase_returns' then
    if old.status<>'DRAFT' then return coalesce(new,old); end if;
    if tg_op='UPDATE' and (to_jsonb(new)-array['refund_payment_id','updated_at']) is not distinct from
        (to_jsonb(old)-array['refund_payment_id','updated_at']) then return new; end if;
    if erp.pur04_refund_reserved(old.id) then
      perform erp.raise_err('ERP03','DOC_ITEMS_LOCKED','A refund voucher already exists');
    end if;
  else
    for rid in select distinct x from unnest(array[
        (to_jsonb(old)->>'purchase_return_id')::bigint,(to_jsonb(new)->>'purchase_return_id')::bigint]) x
      where x is not null order by x
    loop
      select r.status into v_status from public.purchase_returns r where r.id=rid for update;
      if v_status='DRAFT' and erp.pur04_refund_reserved(rid) then
        perform erp.raise_err('ERP03','DOC_ITEMS_LOCKED','A refund voucher already exists');
      end if;
    end loop;
  end if;
  return coalesce(new,old);
end $$;
revoke all on function erp.pur04_guard_reserved_return() from public,anon,authenticated;
create trigger trg_pur04_reserved_return before update or delete on public.purchase_returns
  for each row execute function erp.pur04_guard_reserved_return();
create trigger trg_pur04_reserved_item before insert or update or delete on public.purchase_return_items
  for each row execute function erp.pur04_guard_reserved_return();

-- Validate supplier-refund posting before any ledger/stock writes. Serialize with posting the return.
create function erp.pur04_validate_refund_payment(p_payment_id bigint)
returns void language plpgsql security definer set search_path='' as $$
declare pay public.payments; r public.purchase_returns; a record; v_total numeric; v_party bigint;
begin
  select * into pay from public.payments where id=p_payment_id;
  if pay.reversal_of_payment_id is not null then return; end if;
  if exists(select 1 from erp.purchase_return_refund_drafts d where d.payment_id=pay.id
    and not exists(select 1 from public.payment_allocations x where x.payment_id=pay.id
      and x.purchase_return_id=d.return_id and x.allocation_type='REFUND')) then
    perform erp.raise_err('ERP18','DOC_LINK_MISMATCH','Reserved refund must allocate to its return');
  end if;
  for a in select x.purchase_return_id,sum(x.settled_amount) settled
      from public.payment_allocations x where x.payment_id=pay.id and x.purchase_return_id is not null
      group by x.purchase_return_id order by x.purchase_return_id
  loop
    perform erp.require_perm(array['finance.payments']);
    perform erp.require_perm(array['costs.view']);
    r:=erp.pur04_return_scope(a.purchase_return_id);
    select * into r from public.purchase_returns where id=r.id for update;
    r:=erp.pur04_return_scope(a.purchase_return_id);
    perform p.id from public.purchase_invoices p where p.id=r.purchase_invoice_id for update;
    select s.party_id into v_party from public.suppliers s where s.id=r.supplier_id;
    if pay.payment_type<>'REFUND' or pay.branch_id<>r.branch_id or pay.party_id is distinct from v_party
      or r.status not in ('DRAFT','POSTED') or (r.status='DRAFT' and r.settlement_method<>'CASH_REFUND')
      or exists(select 1 from public.payment_allocations x
        left join public.payment_lines l on l.id=x.payment_line_id and l.payment_id=pay.id
        where x.payment_id=pay.id and x.purchase_return_id=r.id
          and (x.allocation_type<>'REFUND' or x.debt_currency_id<>r.currency_id
            or l.id is null or l.direction<>'IN' or l.line_type<>'SUPPLIER_REFUND'
            or (x.source_currency_id=x.debt_currency_id and x.source_amount<>x.settled_amount)))
      or exists(select 1 from public.payment_allocations x join public.payments pp on pp.id=x.payment_id
        where x.purchase_return_id=r.id and pp.id<>pay.id and pp.status in ('DRAFT','POSTED','REVERSED')
          and pp.reversal_of_payment_id is null and x.allocation_type='REFUND')
      or exists(select 1 from erp.purchase_return_refund_drafts d join public.payments pp on pp.id=d.payment_id
        where d.return_id=r.id and pp.id<>pay.id and pp.status in ('DRAFT','POSTED','REVERSED'))
      or exists(select 1 from erp.purchase_return_refund_drafts d where d.payment_id=pay.id and d.return_id<>r.id) then
      perform erp.raise_err('ERP18','DOC_LINK_MISMATCH','Invalid or duplicate purchase return refund');
    end if;
    if r.status='DRAFT' then
      if exists(select 1 from public.purchase_returns other
         join public.payment_allocations a2 on a2.purchase_return_id=other.id and a2.allocation_type='REFUND'
         join public.payments pp on pp.id=a2.payment_id and pp.status='POSTED' and pp.reversal_of_payment_id is null
         where other.purchase_invoice_id=r.purchase_invoice_id and other.id<>r.id and other.status='DRAFT'
         and exists(select 1 from public.purchase_return_items i join public.purchase_return_items j
           on j.purchase_invoice_item_id=i.purchase_invoice_item_id where i.purchase_return_id=r.id and j.purchase_return_id=other.id)) then
        perform erp.raise_err('ERP18','DOC_LINK_MISMATCH','Another paid return is pending posting','PUR04_PAID_RETURN_PENDING');
      end if;
      if not erp.pur04_stock_ok(r.id,true) then perform erp.raise_err('ERP04','INSUFFICIENT_STOCK','Return stock unavailable'); end if;
      select sum(l.net+l.tax) into v_total from erp.pur04_return_lines(r.id) l;
    else v_total:=r.subtotal;
    end if;
    if v_total is null or v_total<=0 or a.settled<>v_total then
      perform erp.raise_err('ERP22','INVALID_STATE','Refund allocation does not equal return','PUR04_REFUND_AMOUNT_MISMATCH');
    end if;
  end loop;
end $$;
revoke all on function erp.pur04_validate_refund_payment(bigint) from public,anon,authenticated;
CREATE OR REPLACE FUNCTION public.post_purchase_return(p_return_id bigint)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  r public.purchase_returns; p public.purchase_invoices; ri record; v_rate numeric; v_party bigint;
  v_already numeric; v_line numeric; v_tax numeric; v_cost numeric := 0; v_taxsum numeric := 0; v_total numeric;
  v_ref numeric; v_pay public.payments; v_lines jsonb; v_jid bigint;
begin
  perform erp.require_perm(array['purchasing.return']);
  perform erp.require_perm(array['costs.view']);
  r:=erp.pur04_return_scope(p_return_id);
  select * into r from public.purchase_returns where id=p_return_id for update;
  r:=erp.pur04_return_scope(p_return_id);
  if r.status <> 'DRAFT' then
    perform erp.raise_err('ERP02','DOC_BAD_TRANSITION', format('لا يمكن ترحيل مرتجع حالته %s', r.status));
  end if;
  select * into p from public.purchase_invoices where id = r.purchase_invoice_id for update;
  if p.doc_status <> 'POSTED' then perform erp.raise_err('ERP18','DOC_LINK_MISMATCH','فاتورة الشراء الأصلية غير مُرحَّلة'); end if;
  if not exists (select 1 from public.purchase_return_items where purchase_return_id = r.id) then
    perform erp.raise_err('ERP22','INVALID_STATE','المرتجع بلا بنود');
  end if;
  v_rate := p.exchange_rate;
  select s.party_id into v_party from public.suppliers s where s.id = p.supplier_id;
  -- A posted cash refund reserves its draft against another overlapping return.
  if exists(select 1 from public.purchase_returns other
     join public.payment_allocations a on a.purchase_return_id=other.id and a.allocation_type='REFUND'
     join public.payments pp on pp.id=a.payment_id and pp.status='POSTED' and pp.reversal_of_payment_id is null
     where other.purchase_invoice_id=p.id and other.id<>r.id and other.status='DRAFT'
     and exists(select 1 from public.purchase_return_items i join public.purchase_return_items j
       on j.purchase_invoice_item_id=i.purchase_invoice_item_id where i.purchase_return_id=r.id and j.purchase_return_id=other.id)) then
    perform erp.raise_err('ERP18','DOC_LINK_MISMATCH','Another paid return is pending posting','PUR04_PAID_RETURN_PENDING');
  end if;
  if not erp.pur04_stock_ok(r.id,true) then
    perform erp.raise_err('ERP04','INSUFFICIENT_STOCK','Return stock unavailable');
  end if;
  perform erp.sys_begin();

  for ri in
    select l.* from erp.pur04_return_lines(r.id) l order by l.item_id
  loop
    v_line := ri.net; v_tax := ri.tax;
    update public.purchase_return_items set total_cost=v_line,unit_cost=round(v_line/ri.quantity,4) where id=ri.item_id;
    perform erp.stock_move(ri.variant_id,r.warehouse_id,'PURCHASE_RETURN',ri.quantity,
      round(v_line/ri.quantity,4),r.currency_id,'PURCHASE_RETURN',r.id,ri.item_id,r.return_date);
    v_cost := v_cost + v_line; v_taxsum := v_taxsum + v_tax;
  end loop;
  v_total := v_cost + v_taxsum;

  if r.settlement_method = 'CASH_REFUND' then
    select * into v_pay from public.payments where id = r.refund_payment_id;
    if v_pay.id is null or v_pay.status <> 'POSTED' or v_pay.payment_type <> 'REFUND'
      or v_pay.reversal_of_payment_id is not null or v_pay.branch_id<>r.branch_id or v_pay.party_id is distinct from v_party then
      perform erp.raise_err('ERP18','DOC_LINK_MISMATCH','الاسترداد النقدي يتطلب دفعة REFUND مُرحَّلة');
    end if;
    select coalesce(sum(a.settled_amount), 0) into v_ref from public.payment_allocations a
     where a.payment_id = v_pay.id and a.purchase_return_id = r.id and a.allocation_type = 'REFUND'
        and a.debt_currency_id=r.currency_id;
    if v_ref <> v_total or v_total<=0 then
      perform erp.raise_err('ERP22','INVALID_STATE','مجموع تخصيصات الاسترداد لا يساوي إجمالي المرتجع', format('allocated=%s;total=%s', v_ref, v_total));
    end if;
  end if;

  v_lines := jsonb_build_array(
    jsonb_build_object('acct', erp.gl('AP_SUPPLIERS', r.branch_id), 'party', v_party, 'cur', r.currency_id, 'rate', v_rate, 'd', v_total, 'plug', true, 'desc', 'تخفيض ذمة المورد'),
    jsonb_build_object('acct', erp.gl('INVENTORY', r.branch_id), 'cur', r.currency_id, 'rate', v_rate, 'c', v_cost, 'desc', 'إخراج مخزون مرتجع'),
    jsonb_build_object('acct', erp.gl('TAX_INPUT', r.branch_id), 'cur', r.currency_id, 'rate', v_rate, 'c', v_taxsum, 'desc', 'عكس ضريبة المشتريات')
  );
  v_jid := erp.post_journal(erp.local_date(r.return_date), r.branch_id, 'مرتجع شراء ' || r.return_number, 'PURCHASE_RETURN', r.id, v_lines);

  if v_total > 0 then
    perform erp.ledger_add(v_party, r.currency_id, 'PURCHASE_RETURN', v_total, 0, 'PURCHASE_RETURN', r.id, r.return_date);
  end if;
  update public.purchase_returns set subtotal = v_total, total_base = round(v_total * v_rate, 4), status = 'POSTED', posted_at = now() where id = r.id;
  perform erp.refresh_payment_status('PURCHASE', r.purchase_invoice_id);

  return jsonb_build_object('return_id', r.id, 'return_number', r.return_number, 'total_credit', v_total,
    'total_base', round(v_total * v_rate, 4), 'journal_id', v_jid);
end $function$;

CREATE OR REPLACE FUNCTION public.save_purchase_return_draft(p_return_id bigint, p_header jsonb, p_items jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
declare
  v_return public.purchase_returns;
  v_invoice public.purchase_invoices;
  v_line record;
  v_warehouse public.warehouses;
  v_request uuid := (p_header->>'request_id')::uuid;
  v_invoice_id bigint := (p_header->>'purchase_invoice_id')::bigint;
  v_warehouse_id bigint := (p_header->>'warehouse_id')::bigint;
  v_version timestamptz := (p_header->>'updated_at')::timestamptz;
  v_date timestamptz := (p_header->>'return_date')::timestamptz;
  v_payment bigint := (p_header->>'refund_payment_id')::bigint;
  v_reason text := nullif(btrim(p_header->>'return_reason'), '');
  v_method text := p_header->>'settlement_method';
  v_item jsonb;
  v_quantity numeric;
  v_posted numeric;
  v_total numeric := 0;
begin
  perform erp.require_perm(array['purchasing.return']);
  perform erp.require_perm(array['costs.view']);
  if jsonb_typeof(p_header) is distinct from 'object'
    or jsonb_typeof(p_items) is distinct from 'array'
    or exists (select 1 from jsonb_object_keys(p_header) as h(key)
      where key not in ('request_id','purchase_invoice_id','warehouse_id',
        'return_date','return_reason','settlement_method','notes','updated_at','refund_payment_id','check_refund_service'))
  then
    perform erp.raise_err('ERP22','INVALID_STATE','Invalid return draft payload');
  end if;

  if p_return_id is not null then
    select * into v_return from public.purchase_returns where id=p_return_id for update;
    if not found then
      perform erp.raise_err('ERP16','PERMISSION_DENIED','Return inaccessible');
    end if;
    perform erp.require_branch(v_return.branch_id);
    perform erp.require_warehouse(v_return.warehouse_id);
    if v_return.status <> 'DRAFT' then
      perform erp.raise_err('ERP03','DOC_ITEMS_LOCKED','Return is locked');
    end if;
    if p_header ? 'check_refund_service' then
      if p_header <> jsonb_build_object('check_refund_service', true, 'updated_at', p_header->>'updated_at')
        or p_items <> '[]'::jsonb
        or v_return.settlement_method <> 'CASH_REFUND'
        or v_return.updated_at is distinct from v_version
      then
        perform erp.raise_err('ERP22','INVALID_STATE','Invalid refund service check');
      end if;
      return jsonb_build_object('id',v_return.id);
    end if;
    if v_payment is not null then
      if p_header <> jsonb_build_object('refund_payment_id', v_payment)
        or p_items <> '[]'::jsonb
        or v_return.settlement_method <> 'CASH_REFUND'
        or (v_return.refund_payment_id is not null and v_return.refund_payment_id <> v_payment)
      then
        perform erp.raise_err('ERP18','DOC_LINK_MISMATCH','Invalid refund link');
      end if;
      v_total := (public.purchase_return_quote(v_return.id)->>'total')::numeric;
      if v_total <= 0 or not exists (
        select 1 from public.payment_allocations a
        join public.payments p on p.id=a.payment_id
        join public.payment_lines l on l.id=a.payment_line_id and l.payment_id=p.id
        join public.suppliers s on s.id=v_return.supplier_id
        where a.purchase_return_id=v_return.id and p.id=v_payment
          and p.status='POSTED' and p.payment_type='REFUND' and p.reversal_of_payment_id is null
          and l.line_type='SUPPLIER_REFUND' and l.direction='IN'
          and p.branch_id=v_return.branch_id and p.party_id=s.party_id
          and a.allocation_type='REFUND' and a.debt_currency_id=v_return.currency_id
        group by p.id having sum(a.settled_amount)=v_total
      ) then
        perform erp.raise_err('ERP18','DOC_LINK_MISMATCH','Posted supplier refund allocation required');
      end if;
      if v_return.refund_payment_id is null then
        update public.purchase_returns set refund_payment_id=v_payment
          where id=v_return.id returning * into v_return;
      end if;
      return jsonb_build_object('id',v_return.id,'return_number',v_return.return_number,
        'updated_at',v_return.updated_at);
    end if;
    if v_return.refund_payment_id is not null or erp.pur04_refund_reserved(v_return.id) or exists (
      select 1 from public.payment_allocations a join public.payments p on p.id=a.payment_id
      where a.purchase_return_id=v_return.id and a.allocation_type='REFUND'
        and p.status in ('DRAFT','POSTED')
    ) then
      perform erp.raise_err('ERP03','DOC_ITEMS_LOCKED','A refund voucher already exists');
    end if;
    if v_return.updated_at is distinct from v_version then
      perform erp.raise_err('ERP22','INVALID_STATE','PURCHASE_RETURN_VERSION_CONFLICT');
    end if;
  elsif v_request is null or v_payment is not null or v_version is not null or p_header ? 'check_refund_service' then
    perform erp.raise_err('ERP22','INVALID_STATE','Invalid return request identity');
  end if;

  select * into v_invoice from public.purchase_invoices where id=v_invoice_id;
  if not found or v_invoice.doc_status <> 'POSTED' then
    perform erp.raise_err('ERP18','DOC_LINK_MISMATCH','A posted purchase invoice is required');
  end if;
  perform erp.require_branch(v_invoice.branch_id);
  perform erp.require_warehouse(v_warehouse_id);
  select * into v_warehouse from public.warehouses where id=v_warehouse_id and is_active;
  if not found or (v_warehouse.branch_id is not null and v_warehouse.branch_id <> v_invoice.branch_id) then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','Warehouse outside invoice branch');
  end if;

  if p_return_id is null then
    perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(v_request::text,61));
    select * into v_return from public.purchase_returns where draft_request_id=v_request;
    if found then
      perform erp.require_branch(v_return.branch_id);
      perform erp.require_warehouse(v_return.warehouse_id);
      if v_return.created_by is distinct from auth.uid() or v_return.status <> 'DRAFT' then
        perform erp.raise_err('ERP22','INVALID_STATE','PURCHASE_RETURN_VERSION_CONFLICT');
      end if;
      return jsonb_build_object('id',v_return.id,'return_number',v_return.return_number,
        'updated_at',v_return.updated_at);
    end if;
  end if;
  if v_date is null or v_reason is null or char_length(v_reason)>250
    or v_method is null or v_method not in ('SUPPLIER_CREDIT','CASH_REFUND')
    or jsonb_array_length(p_items)=0
    or exists (select 1 from jsonb_array_elements(p_items) i
      group by (i->>'purchase_invoice_item_id')::bigint having count(*)>1)
  then
    perform erp.raise_err('ERP22','INVALID_STATE','Invalid return header or duplicate lines');
  end if;
  for v_item in select value from jsonb_array_elements(p_items) loop
    select id, quantity into v_line from public.purchase_invoice_items
      where id=(v_item->>'purchase_invoice_item_id')::bigint and purchase_invoice_id=v_invoice.id;
    v_quantity := (v_item->>'quantity')::numeric;
    if not found or v_item - 'purchase_invoice_item_id' - 'quantity' <> '{}'::jsonb
      or v_quantity is null or v_quantity <= 0 or v_quantity <> round(v_quantity,4)
      or v_quantity::text in ('NaN','Infinity','-Infinity')
    then
      perform erp.raise_err('ERP22','INVALID_STATE','Invalid return line');
    end if;
    select coalesce(sum(i.quantity),0) into v_posted from public.purchase_return_items i
      join public.purchase_returns r on r.id=i.purchase_return_id
      where i.purchase_invoice_item_id=v_line.id and r.status='POSTED';
    if v_quantity > v_line.quantity - v_posted then
      perform erp.raise_err('ERP22','INVALID_STATE','Quantity exceeds returnable quantity');
    end if;
  end loop;
  if p_return_id is null then
    insert into public.purchase_returns(draft_request_id,purchase_invoice_id,supplier_id,
      branch_id,warehouse_id,currency_id,return_date,return_reason,settlement_method,notes)
    values(v_request,v_invoice.id,v_invoice.supplier_id,v_invoice.branch_id,v_warehouse_id,
      v_invoice.currency_id,v_date,v_reason,v_method,nullif(btrim(p_header->>'notes'),''))
    returning * into v_return;
  else
    if v_return.purchase_invoice_id <> v_invoice.id then
      perform erp.raise_err('ERP18','DOC_LINK_MISMATCH','Original invoice is fixed after creation');
    end if;
    update public.purchase_returns set warehouse_id=v_warehouse_id,return_date=v_date,
      return_reason=v_reason,settlement_method=v_method,notes=nullif(btrim(p_header->>'notes'),'')
      where id=v_return.id returning * into v_return;
    delete from public.purchase_return_items where purchase_return_id=v_return.id;
  end if;
  insert into public.purchase_return_items(purchase_return_id,purchase_invoice_item_id,
    variant_id,quantity,unit_cost,total_cost)
  select v_return.id,c.id,c.variant_id,(i->>'quantity')::numeric,c.unit_cost,
    round((i->>'quantity')::numeric*c.unit_cost,4)
  from jsonb_array_elements(p_items) i
  join public.v_purchase_items_costs c on c.id=(i->>'purchase_invoice_item_id')::bigint;
  return jsonb_build_object('id',v_return.id,'return_number',v_return.return_number,
    'updated_at',v_return.updated_at);
exception
  when invalid_text_representation or numeric_value_out_of_range
    or datetime_field_overflow or invalid_datetime_format or null_value_not_allowed then
    perform erp.raise_err('ERP22','INVALID_STATE','Invalid return data');
    return null;
end
$function$;

CREATE OR REPLACE FUNCTION erp.post_payment_core(p_payment_id bigint)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  pay public.payments; ln record; al record; rs public.payment_reasons;
  v_par record; v_rem record;
  v_base bigint:=erp.base_currency_id(); v_date date; v_exp text; v_pdir text;
  v_rate numeric; v_amt_base numeric; v_lines jsonb:='[]'::jsonb;
  v_net_in numeric:=0; v_alloc_sum numeric:=0; v_nlines int:=0; v_nalloc int:=0;
  v_party bigint; v_docrate numeric; v_doc_cur bigint; v_doc_party bigint;
  v_doc_status text; v_doc_kind text; v_acct bigint;
  v_line_rate numeric; v_credit boolean; v_dbase numeric; v_plugged boolean:=false;
  v_used numeric; v_dr numeric; v_cr numeric; v_diff numeric; v_jid bigint;
  v_ref_total numeric; v_ret_total numeric; v_tol_d numeric;
  v_cross_rate numeric; v_expected_settled numeric;
begin
  select * into pay from public.payments where id=p_payment_id for update;
  if pay.id is null then perform erp.raise_err('ERP22','INVALID_STATE','الدفعة غير موجودة'); end if;
  perform erp.require_perm(array['finance.payments']);
  perform erp.require_branch(pay.branch_id);
  if pay.status<>'DRAFT' then
    perform erp.raise_err('ERP02','DOC_BAD_TRANSITION',format('لا يمكن ترحيل دفعة حالتها %s',pay.status));
  end if;
  perform erp.pur04_validate_refund_payment(pay.id);
  perform erp.pos_lock_payment_sales(pay.id);
  perform erp.assert_session_open(pay.pos_session_id);
  v_date:=erp.local_date(pay.payment_date);
  perform erp.sys_begin();

  if pay.payment_type in ('EMPLOYEE_PAYMENT','OWNER_WITHDRAWAL','OWNER_CONTRIBUTION') then
    select * into rs from public.payment_reasons where id=pay.reason_id;
    if rs.id is null or rs.gl_account_id is null then
      perform erp.raise_err('ERP17','REASON_MISMATCH',
        'هذا النوع من الدفعات يتطلب سبباً مرتبطاً بحساب محاسبي');
    end if;
    if exists(select 1 from public.payment_allocations where payment_id=pay.id) then
      perform erp.raise_err('ERP22','INVALID_STATE','لا تُخصَّص هذه الدفعة على مستندات');
    end if;
  end if;
  if not exists(select 1 from public.payment_lines where payment_id=pay.id)
    and not exists(select 1 from public.payment_allocations
      where payment_id=pay.id and allocation_type='ADVANCE_APPLICATION') then
    perform erp.raise_err('ERP22','INVALID_STATE','الدفعة بلا أسطر نقدية');
  end if;

  for ln in
    select l.*,f.gl_account_id as f_gl,f.is_active as f_active
    from public.payment_lines l join public.financial_accounts f on f.id=l.financial_account_id
    where l.payment_id=pay.id order by l.id
  loop
    v_nlines:=v_nlines+1;
    if ln.line_type='CHANGE_GIVEN' then
      select direction into v_pdir from public.payment_lines where id=ln.parent_line_id;
      if ln.direction=v_pdir then
        perform erp.raise_err('ERP22','INVALID_STATE',
          'اتجاه سطر الباقي يجب أن يعاكس اتجاه السطر الأصل','line_id='||ln.id);
      end if;
    else
      v_exp:=case pay.payment_type
        when 'CUSTOMER_RECEIPT' then 'IN'
        when 'SUPPLIER_PAYMENT' then 'OUT'
        when 'EMPLOYEE_PAYMENT' then 'OUT'
        when 'OWNER_WITHDRAWAL' then 'OUT'
        when 'OWNER_CONTRIBUTION' then 'IN'
        when 'REFUND' then case ln.line_type
          when 'CUSTOMER_REFUND' then 'OUT'
          when 'SUPPLIER_REFUND' then 'IN' end
      end;
      if v_exp is null or ln.direction<>v_exp then
        perform erp.raise_err('ERP22','INVALID_STATE',
          format('اتجاه السطر لا يناسب نوع الدفعة %s',pay.payment_type),'line_id='||ln.id);
      end if;
    end if;
    if not ln.f_active then
      perform erp.raise_err('ERP20','ACCOUNT_TYPE_INVALID','الحساب المالي غير فعّال','line_id='||ln.id);
    end if;
    if ln.f_gl is null then
      perform erp.raise_err('ERP22','INVALID_STATE','الحساب المالي غير مرتبط بحساب محاسبي',
        'financial_account_id='||ln.financial_account_id);
    end if;

    if pay.payment_type='REFUND' or pay.reversal_of_payment_id is not null then
      v_rate:=case when ln.currency_id=v_base then 1 else ln.exchange_rate end;
      if v_rate is null or v_rate<=0 then
        perform erp.raise_err('ERP15','TRANSFER_RATE_INVALID',
          'سعر الصرف الأصلي لسطر الاسترداد غير موجود','line_id='||ln.id);
      end if;
    else
      v_rate:=erp.resolve_rate(ln.currency_id,ln.exchange_rate,pay.payment_date);
    end if;

    v_amt_base:=round(ln.amount*v_rate,4);
    update public.payment_lines set exchange_rate=v_rate where id=ln.id;
    insert into public.financial_transactions(
      financial_account_id,transaction_type,direction,amount,currency_id,pos_session_id,
      source_payment_line_id,reference_type,reference_id,transaction_date,notes
    ) values (
      ln.financial_account_id,'PAYMENT',ln.direction,ln.amount,ln.currency_id,pay.pos_session_id,
      ln.id,'PAYMENT',pay.id,pay.payment_date,ln.notes
    );
    v_lines:=v_lines||erp.jl_line(ln.f_gl,null,ln.currency_id,v_rate,ln.amount,
      ln.direction='OUT',v_amt_base,'حركة نقدية');
    v_net_in:=v_net_in+case when ln.direction='IN' then v_amt_base else -v_amt_base end;
    if rs.id is not null then
      v_lines:=v_lines||erp.payroll_payment_offset(pay.id,rs.gl_account_id,pay.party_id,ln.currency_id,v_rate,
        ln.amount,ln.direction='IN',v_amt_base,rs.name);
    end if;
  end loop;

  if rs.id is null then
    for al in
      select a.*,l.direction as l_dir,l.line_type as l_type,l.exchange_rate as l_rate
      from public.payment_allocations a left join public.payment_lines l on l.id=a.payment_line_id
      where a.payment_id=pay.id order by a.id
    loop
      v_nalloc:=v_nalloc+1;
      if not (
        (pay.payment_type='CUSTOMER_RECEIPT'
          and ((al.allocation_type='DEBT' and al.sale_id is not null)
            or al.allocation_type='ADVANCE'
            or (al.allocation_type='ADVANCE_APPLICATION' and al.sale_id is not null)))
        or
        (pay.payment_type='SUPPLIER_PAYMENT'
          and ((al.allocation_type='DEBT' and al.purchase_invoice_id is not null)
            or al.allocation_type='ADVANCE'
            or (al.allocation_type='ADVANCE_APPLICATION' and al.purchase_invoice_id is not null)))
        or
        (pay.payment_type='REFUND' and al.allocation_type='REFUND'
          and ((al.l_type='CUSTOMER_REFUND' and al.sales_return_id is not null)
            or (al.l_type='SUPPLIER_REFUND' and al.purchase_return_id is not null)))
      ) then
        perform erp.raise_err('ERP18','DOC_LINK_MISMATCH',
          'نوع التخصيص أو المستند لا يناسب نوع الدفعة','allocation_id='||al.id);
      end if;
      if al.allocation_type='ADVANCE_APPLICATION' then
        if al.payment_line_id is not null then
          perform erp.raise_err('ERP18','DOC_LINK_MISMATCH','تطبيق السلفة لا يرتبط بسطر نقدي');
        end if;
      elsif al.payment_line_id is null then
        perform erp.raise_err('ERP18','DOC_LINK_MISMATCH','التخصيص يتطلب سطر دفع','allocation_id='||al.id);
      end if;

      v_doc_party:=null; v_docrate:=null; v_doc_cur:=null; v_doc_status:=null; v_acct:=null;
      if al.sale_id is not null then
        select s.currency_id,s.exchange_rate,s.doc_status,c.party_id
          into v_doc_cur,v_docrate,v_doc_status,v_doc_party
        from public.sales s left join public.customers c on c.id=s.customer_id
        where s.id=al.sale_id;
        v_acct:=erp.gl('AR_CUSTOMERS',pay.branch_id);
      elsif al.purchase_invoice_id is not null then
        select p.currency_id,p.exchange_rate,p.doc_status,sp.party_id
          into v_doc_cur,v_docrate,v_doc_status,v_doc_party
        from public.purchase_invoices p left join public.suppliers sp on sp.id=p.supplier_id
        where p.id=al.purchase_invoice_id;
        v_acct:=erp.gl('AP_SUPPLIERS',pay.branch_id);
      elsif al.sales_return_id is not null then
        select r.currency_id,s.exchange_rate,r.status,c.party_id
          into v_doc_cur,v_docrate,v_doc_status,v_doc_party
        from public.sales_returns r join public.sales s on s.id=r.sale_id
        left join public.customers c on c.id=s.customer_id where r.id=al.sales_return_id;
        v_acct:=erp.gl('AR_CUSTOMERS',pay.branch_id);
      elsif al.purchase_return_id is not null then
        select r.currency_id,p.exchange_rate,r.status,sp.party_id
          into v_doc_cur,v_docrate,v_doc_status,v_doc_party
        from public.purchase_returns r join public.purchase_invoices p on p.id=r.purchase_invoice_id
        left join public.suppliers sp on sp.id=p.supplier_id where r.id=al.purchase_return_id;
        v_acct:=erp.gl('AP_SUPPLIERS',pay.branch_id);
      end if;
      if al.allocation_type in ('DEBT','ADVANCE_APPLICATION') and v_doc_status is distinct from 'POSTED' then
        perform erp.raise_err('ERP18','DOC_LINK_MISMATCH','لا يُسدَّد إلا مستند مُرحَّل','allocation_id='||al.id);
      end if;
      if al.allocation_type='REFUND' and v_doc_status not in ('DRAFT','POSTED') then
        perform erp.raise_err('ERP18','DOC_LINK_MISMATCH','المرتجع ملغى','allocation_id='||al.id);
      end if;
      v_party:=coalesce(al.party_id,pay.party_id,v_doc_party);
      if v_doc_party is not null and v_party is distinct from v_doc_party then
        perform erp.raise_err('ERP18','DOC_LINK_MISMATCH','طرف الدفعة لا يطابق طرف المستند','allocation_id='||al.id);
      end if;

      if al.allocation_type='ADVANCE' then
        if al.debt_currency_id<>al.source_currency_id or al.settled_amount<>al.source_amount then
          perform erp.raise_err('ERP10','CURRENCY_MISMATCH','السلفة تُسجَّل بعملة الدفع نفسها','allocation_id='||al.id);
        end if;
        if v_party is null then perform erp.raise_err('ERP22','INVALID_STATE','السلفة تتطلب طرفاً محدداً'); end if;
      elsif al.allocation_type in ('ADVANCE_APPLICATION','REFUND')
        or pay.payment_type='REFUND' or pay.reversal_of_payment_id is not null then
        null;
      elsif al.source_currency_id=al.debt_currency_id then
        if al.settled_amount<>al.source_amount then
          perform erp.raise_err('ERP15','TRANSFER_RATE_INVALID',
            'المبلغ المسدَّد يختلف عن مبلغ المصدر بنفس العملة','allocation_id='||al.id);
        end if;
      else
        v_cross_rate:=(erp.fx_operational_conversion(
          al.source_currency_id,al.debt_currency_id,pay.payment_date,pay.branch_id,
          case when pay.payment_type='CUSTOMER_RECEIPT' then 'RECEIPT' else 'PAYMENT' end
        )->>'rate')::numeric;
        v_expected_settled:=erp.round_currency(al.source_amount*v_cross_rate,al.debt_currency_id);
        if al.exchange_rate is null or round(al.exchange_rate,8)<>round(v_cross_rate,8)
          or al.settled_amount<>v_expected_settled then
          perform erp.raise_err('ERP15','TRANSFER_RATE_INVALID',
            'سعر الصرف أو مبلغ التسوية لا يطابق السعر المعتمد',
            format('allocation_id=%s;expected_rate=%s;given_rate=%s;expected_settled=%s;given_settled=%s',
              al.id,v_cross_rate,al.exchange_rate,v_expected_settled,al.settled_amount));
        end if;
      end if;

      if al.allocation_type='ADVANCE_APPLICATION' then
        select pa.*,pl.exchange_rate as p_rate,pp.status as p_status,
          pp.payment_type as p_ptype,coalesce(pa.party_id,pp.party_id) as p_party
          into v_par
        from public.payment_allocations pa join public.payments pp on pp.id=pa.payment_id
        left join public.payment_lines pl on pl.id=pa.payment_line_id
        where pa.id=al.parent_allocation_id;
        if v_par.id is null or v_par.p_status<>'POSTED' or v_par.p_ptype<>pay.payment_type
          or v_par.p_party is distinct from v_party or v_par.source_currency_id<>al.source_currency_id then
          perform erp.raise_err('ERP18','DOC_LINK_MISMATCH',
            'السلفة الأصل غير صالحة للتطبيق (غير مُرحَّلة/طرف/عملة/نوع)','allocation_id='||al.id);
        end if;
        select coalesce(sum(c.source_amount),0) into v_used
        from public.payment_allocations c join public.payments cp on cp.id=c.payment_id
        where c.parent_allocation_id=v_par.id and c.allocation_type='ADVANCE_APPLICATION' and cp.status='POSTED';
        if v_used+al.source_amount>v_par.source_amount+0.0001 then
          perform erp.raise_err('ERP22','INVALID_STATE','المبلغ المطبَّق يتجاوز رصيد السلفة',
            format('advance=%s;used=%s;requested=%s',v_par.source_amount,v_used,al.source_amount));
        end if;
        v_lines:=v_lines
          || erp.jl_line(erp.gl(case when pay.payment_type='CUSTOMER_RECEIPT'
            then 'CUSTOMER_ADVANCES' else 'SUPPLIER_ADVANCES' end,pay.branch_id),
            v_party,al.source_currency_id,v_par.p_rate,al.source_amount,
            pay.payment_type<>'CUSTOMER_RECEIPT',round(al.source_amount*v_par.p_rate,4),'تطبيق سلفة')
          || erp.jl_line(v_acct,v_party,al.debt_currency_id,v_docrate,al.settled_amount,
            pay.payment_type='CUSTOMER_RECEIPT',round(al.settled_amount*v_docrate,4),'تسديد بسلفة',not v_plugged);
        v_plugged:=true;
        if pay.payment_type='CUSTOMER_RECEIPT' then
          perform erp.ledger_add(v_party,al.source_currency_id,'ADVANCE',al.source_amount,0,'PAYMENT',pay.id,pay.payment_date);
          perform erp.ledger_add(v_party,al.debt_currency_id,'PAYMENT',0,al.settled_amount,'PAYMENT',pay.id,pay.payment_date);
        else
          perform erp.ledger_add(v_party,al.source_currency_id,'ADVANCE',0,al.source_amount,'PAYMENT',pay.id,pay.payment_date);
          perform erp.ledger_add(v_party,al.debt_currency_id,'PAYMENT',al.settled_amount,0,'PAYMENT',pay.id,pay.payment_date);
        end if;
      else
        v_line_rate:=al.l_rate;
        v_alloc_sum:=v_alloc_sum+case when al.l_dir='IN' then 1 else -1 end*round(al.source_amount*v_line_rate,4);
        v_credit:=(al.l_dir='IN');
        if al.allocation_type='ADVANCE' then
          v_lines:=v_lines||erp.jl_line(erp.gl(case when pay.payment_type='CUSTOMER_RECEIPT'
            then 'CUSTOMER_ADVANCES' else 'SUPPLIER_ADVANCES' end,pay.branch_id),
            v_party,al.source_currency_id,v_line_rate,al.source_amount,v_credit,
            round(al.source_amount*v_line_rate,4),'سلفة',not v_plugged);
          perform erp.ledger_add(v_party,al.source_currency_id,'ADVANCE',
            case when v_credit then 0 else al.source_amount end,
            case when v_credit then al.source_amount else 0 end,'PAYMENT',pay.id,pay.payment_date);
        else
          v_lines:=v_lines||erp.jl_line(v_acct,v_party,al.debt_currency_id,v_docrate,
            al.settled_amount,v_credit,round(al.settled_amount*v_docrate,4),'تسوية ذمة',not v_plugged);
          perform erp.ledger_add(v_party,al.debt_currency_id,'PAYMENT',
            case when v_credit then 0 else al.settled_amount end,
            case when v_credit then al.settled_amount else 0 end,'PAYMENT',pay.id,pay.payment_date);
        end if;
        v_plugged:=true;
      end if;
    end loop;

    if pay.payment_type='REFUND' or pay.reversal_of_payment_id is not null then
      v_tol_d:=0.02;
    else
      v_tol_d:=erp.rounding_tolerance(v_base)*greatest(v_nlines,1);
    end if;
    if v_nlines>0 and abs(v_net_in-v_alloc_sum)>v_tol_d then
      perform erp.raise_err('ERP22','INVALID_STATE',
        'المبالغ النقدية غير مخصَّصة بالكامل على مستندات/سلفة',
        format('cash_net_base=%s;allocated_base=%s;tolerance=%s',v_net_in,v_alloc_sum,v_tol_d));
    end if;

    for v_rem in
      select 'SALE' as k,sale_id as id,sum(settled_amount) as s
      from public.payment_allocations where payment_id=pay.id and sale_id is not null
        and allocation_type in ('DEBT','ADVANCE_APPLICATION') group by sale_id
      union all
      select 'PURCHASE',purchase_invoice_id,sum(settled_amount)
      from public.payment_allocations where payment_id=pay.id and purchase_invoice_id is not null
        and allocation_type in ('DEBT','ADVANCE_APPLICATION') group by purchase_invoice_id
    loop
      select o_due,o_paid,o_cur into v_ret_total,v_ref_total,v_doc_cur
      from erp.doc_due_paid(v_rem.k,v_rem.id);
      if v_rem.s>(v_ret_total-v_ref_total)+erp.rounding_tolerance(v_doc_cur) then
        perform erp.raise_err('ERP22','INVALID_STATE','المبلغ المخصَّص يتجاوز المتبقي على المستند',
          format('doc=%s:%s;remaining=%s;allocated=%s',v_rem.k,v_rem.id,v_ret_total-v_ref_total,v_rem.s));
      end if;
    end loop;
  end if;

  select coalesce(sum((e->>'db')::numeric),0),coalesce(sum((e->>'cb')::numeric),0)
    into v_dr,v_cr from jsonb_array_elements(v_lines) e;
  v_diff:=v_dr-v_cr;
  if v_diff>0.001 then
    v_lines:=v_lines||erp.jl_line(erp.gl('FX_GAIN',pay.branch_id),null,v_base,1,
      v_diff,true,v_diff,'أرباح فروق العملة');
  elsif v_diff< -0.001 then
    v_lines:=v_lines||erp.jl_line(erp.gl('FX_LOSS',pay.branch_id),null,v_base,1,
      -v_diff,false,-v_diff,'خسائر فروق العملة');
  end if;

  v_jid:=erp.post_journal(v_date,pay.branch_id,'دفعة #'||pay.id,'PAYMENT',pay.id,v_lines);
  update public.payments set status='POSTED' where id=pay.id;
  for v_rem in
    select distinct 'SALE' as k,sale_id as id from public.payment_allocations
    where payment_id=pay.id and sale_id is not null
    union
    select 'PURCHASE',purchase_invoice_id from public.payment_allocations
    where payment_id=pay.id and purchase_invoice_id is not null
  loop
    perform erp.refresh_payment_status(v_rem.k,v_rem.id);
  end loop;
  return jsonb_build_object('payment_id',pay.id,'lines',v_nlines,'allocations',v_nalloc,
    'fx_difference_base',round(v_diff,4),'journal_id',v_jid);
end
$function$;

CREATE OR REPLACE FUNCTION erp.guard_purchase_draft_refund()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_return_id bigint;
begin
  if new.purchase_return_id is null or new.allocation_type <> 'REFUND' then
    return new;
  end if;
  if exists (select 1 from public.payments
      where id=new.payment_id and reversal_of_payment_id is not null) then
    return new;
  end if;
  select id into v_return_id from public.purchase_returns
    where id=new.purchase_return_id and status in ('DRAFT','POSTED')
      and erp.can_access_branch(branch_id,true)
    for update;
  if not found then perform erp.raise_err('ERP16','PERMISSION_DENIED','Return inaccessible'); end if;
  if exists (
    select 1 from public.payment_allocations a join public.payments p on p.id=a.payment_id
    where a.purchase_return_id=v_return_id and a.allocation_type='REFUND'
      and p.id<>new.payment_id and p.payment_type='REFUND'
      and p.status in ('DRAFT','POSTED','REVERSED') and p.reversal_of_payment_id is null
  ) or exists(select 1 from erp.purchase_return_refund_drafts d join public.payments p on p.id=d.payment_id
     where d.return_id=v_return_id and d.payment_id<>new.payment_id and p.status in ('DRAFT','POSTED','REVERSED'))
    or exists(select 1 from erp.purchase_return_refund_drafts d where d.payment_id=new.payment_id and d.return_id<>v_return_id)
  then
    perform erp.raise_err('ERP18','DOC_LINK_MISMATCH','A supplier refund voucher already exists');
  end if;
  return new;
end
$function$;

notify pgrst,'reload schema';
