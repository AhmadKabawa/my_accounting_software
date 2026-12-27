-- Revert this proposal's read APIs. Existing documents and journals are retained.
begin;
drop trigger if exists trg_require_atomic_sales_return on public.sales_returns;
drop function if exists erp.require_atomic_sales_return();
drop function if exists public.create_and_post_sales_return(jsonb);
drop function if exists erp.post_sales_return_cash(bigint,bigint,numeric,numeric);
drop table if exists erp.sales_return_requests;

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
