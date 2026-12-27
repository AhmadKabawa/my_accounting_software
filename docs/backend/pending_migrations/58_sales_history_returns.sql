-- Pending owner approval. Read contracts for POS-08 and POS-06.
begin;

-- Customer and cashier identities are scoped to visible sales documents.
-- The entity policies alone hide customer names and other cashiers from some
-- sales.view users, so these functions project only the permitted identities.
create function erp.sales_history_rows(p_returns boolean, p_operate boolean default false)
returns table (
  id bigint, sale_id bigint, number text, invoice_number text, at timestamptz,
  customer_id bigint, customer text, cashier_id uuid, cashier text,
  branch_id bigint, branch text, session_id bigint, currency_id bigint,
  currency text, symbol text, decimals integer, amount numeric,
  payment_status text, refund_method text, has_return boolean
)
language sql stable security definer set search_path to ''
as $$
  select coalesce(r.id,s.id),s.id,coalesce(r.return_number,s.invoice_number)::text,
    s.invoice_number::text,coalesce(r.return_date,s.sale_date),s.customer_id,
    p.name::text,coalesce(r.created_by,ps.cashier_user_id,s.created_by),
    u.username::text,s.branch_id,b.name::text,coalesce(rp.pos_session_id,s.pos_session_id),
    c.id,c.code::text,c.symbol::text,c.decimal_places::integer,
    coalesce(r.subtotal,s.total_amount),s.payment_status::text,r.refund_method::text,
    case when p_returns then true else exists (
      select 1 from public.sales_returns sr where sr.sale_id=s.id and sr.status='POSTED'
      and sr.branch_id=s.branch_id
    ) end
  from public.sales s
  left join public.sales_returns r on p_returns and r.sale_id=s.id and r.status='POSTED'
    and r.branch_id=s.branch_id
  left join public.payments rp on rp.id=r.refund_payment_id and rp.branch_id=s.branch_id
  left join public.pos_sessions ps on ps.id=s.pos_session_id
  left join public.users u on u.id=coalesce(r.created_by,ps.cashier_user_id,s.created_by)
  left join public.customers cu on cu.id=s.customer_id
  left join public.parties p on p.id=cu.party_id
  join public.branches b on b.id=s.branch_id
  join public.currencies c on c.id=s.currency_id
  where s.doc_status='POSTED' and (not p_returns or r.id is not null)
    and erp.can_access_branch(s.branch_id,p_operate)
$$;
revoke all on function erp.sales_history_rows(boolean,boolean) from public, anon, authenticated;

create function public.get_sales_history(p_query jsonb)
returns jsonb language plpgsql stable security definer set search_path to ''
as $$
declare
  v_returns boolean := coalesce((p_query->>'returns')::boolean,false);
  v_limit int := least(greatest(coalesce((p_query->>'limit')::int,25),1),100);
  v_offset int := greatest(coalesce((p_query->>'offset')::int,0),0);
  v_search text := lower(trim(coalesce(p_query->>'search','')));
  v_total boolean := coalesce(p_query->>'sort','')='amount';
  v_asc boolean := coalesce((p_query->>'ascending')::boolean,false);
  v_result jsonb;
begin
  if auth.uid() is null or not erp.has_permission('sales.view') then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','Sales history requires sales.view');
  end if;
  with filtered as materialized (
    select h.* from erp.sales_history_rows(v_returns) h
    where (v_search='' or strpos(lower(h.number),v_search)>0
      or strpos(lower(h.invoice_number),v_search)>0 or strpos(lower(h.customer),v_search)>0)
      and (p_query->>'branch_id' is null or h.branch_id=(p_query->>'branch_id')::bigint)
      and (p_query->>'customer_id' is null or h.customer_id=(p_query->>'customer_id')::bigint)
      and (p_query->>'cashier_id' is null or h.cashier_id=(p_query->>'cashier_id')::uuid)
      and (p_query->>'session_id' is null or h.session_id=(p_query->>'session_id')::bigint)
      and (p_query->>'from' is null or h.at >= (p_query->>'from')::timestamptz)
      and (p_query->>'until' is null or h.at < (p_query->>'until')::timestamptz)
      and (p_query->>'payment_status' is null or h.payment_status=p_query->>'payment_status')
  ), page as (
    select f.*, row_number() over w as position from filtered f
    window w as (order by case when v_total and not v_asc then f.amount end desc,
      case when v_total and v_asc then f.amount end asc,
      case when not v_total and v_asc then f.at end asc, f.at desc, f.id desc)
    order by position limit v_limit offset v_offset
  )
  select jsonb_build_object(
    'rows',coalesce((select jsonb_agg(to_jsonb(page)-'position'
      || jsonb_build_object('amount',page.amount::text) order by position) from page),'[]'::jsonb),
    'count',count(*),
    'secondary_count',count(*) filter (where case when v_returns then refund_method='CASH_REFUND' else has_return end)
  ) into v_result from filtered;
  return v_result;
end $$;

create function public.get_sales_history_options(p_query jsonb)
returns jsonb language plpgsql stable security definer set search_path to ''
as $$
declare v_result jsonb;
begin
  if auth.uid() is null or not erp.has_permission('sales.view') then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','Sales history requires sales.view');
  end if;
  with options as (
    select distinct x.id,x.label from erp.sales_history_rows(coalesce((p_query->>'returns')::boolean,false)) h
    cross join lateral (
      select case p_query->>'kind' when 'branch' then h.branch_id::text
          when 'customer' then h.customer_id::text when 'cashier' then h.cashier_id::text
          when 'session' then h.session_id::text end as id,
        case p_query->>'kind' when 'branch' then h.branch when 'customer' then h.customer
          when 'cashier' then h.cashier when 'session' then '#'||h.session_id end as label
    ) x
    where x.id is not null and x.label is not null
      and (p_query->>'branch_id' is null or h.branch_id=(p_query->>'branch_id')::bigint)
      and strpos(lower(x.label),lower(coalesce(p_query->>'search','')))>0
  ), page as (
    select * from options order by label,id limit 40
    offset greatest(coalesce((p_query->>'offset')::int,0),0)
  )
  select jsonb_build_object('rows',coalesce(jsonb_agg(to_jsonb(page) order by label,id),'[]'::jsonb),
    'count',(select count(*) from options)) into v_result from page;
  return v_result;
end $$;

create function erp.sales_history_items(p_sale_id bigint)
returns table (
  id bigint, variant_id bigint, warehouse_id bigint, product text, sku text, color text,
  size text, sold numeric, returned numeric, price numeric, discount numeric, net numeric,
  barcodes jsonb, refund_price numeric
)
language sql stable security definer set search_path to ''
as $$
  select i.id,i.variant_id,i.warehouse_id,p.name::text,v.sku::text,c.name::text,z.name::text,
    i.quantity,coalesce(r.quantity,0),i.unit_price,i.discount,i.total_price,
    coalesce(b.values,'[]'::jsonb),
    round(greatest(i.total_price-coalesce(s.discount
      * greatest(round(i.quantity*i.unit_price,4)-i.discount,0)/nullif(s.subtotal,0),0),0)
      /i.quantity,4)
  from public.sale_items i
  join public.sales s on s.id=i.sale_id
  join public.product_variants v on v.id=i.variant_id
  join public.products p on p.id=v.product_id
  left join public.product_colors c on c.id=v.product_color_id
  left join public.sizes z on z.id=v.size_id
  left join lateral (
    select sum(x.quantity) as quantity from public.sales_return_items x
    join public.sales_returns sr on sr.id=x.sales_return_id
    where x.sale_item_id=i.id and sr.sale_id=i.sale_id and sr.branch_id=s.branch_id and sr.status='POSTED'
  ) r on true
  left join lateral (
    select jsonb_agg(bc.barcode order by bc.id) as values from public.barcodes bc
    where bc.variant_id=i.variant_id and bc.is_active
  ) b on true
  where i.sale_id=p_sale_id
$$;
revoke all on function erp.sales_history_items(bigint) from public, anon, authenticated;

create function public.get_sales_history_document(p_id bigint, p_returns boolean default false)
returns jsonb language plpgsql stable security definer set search_path to ''
as $$
declare h record; s public.sales; r public.sales_returns; v_lines jsonb; v_payments jsonb;
begin
  if auth.uid() is null or not erp.has_permission('sales.view') then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','Sales history requires sales.view');
  end if;
  select * into h from erp.sales_history_rows(p_returns) where id=p_id;
  if h.id is null then return '{}'::jsonb; end if;
  select * into s from public.sales where id=h.sale_id;
  if p_returns then
    select * into r from public.sales_returns where id=h.id;
    select jsonb_agg(jsonb_build_object('id',x.id,'product',i.product,'sku',i.sku,
      'color',i.color,'size',i.size,'quantity',x.quantity::text,'price',x.unit_refund_price::text,
      'net',x.total_refund::text,'condition',x.condition_type,'reason',x.return_reason,
      'restock',x.restock) order by x.id) into v_lines
      from public.sales_return_items x join erp.sales_history_items(s.id) i on i.id=x.sale_item_id
      where x.sales_return_id=r.id;
  else
    select jsonb_agg(jsonb_build_object('id',i.id,'product',i.product,'sku',i.sku,
      'color',i.color,'size',i.size,'quantity',i.sold::text,'returned',i.returned::text,
      'price',i.price::text,'discount',i.discount::text,'net',i.net::text) order by i.id)
      into v_lines from erp.sales_history_items(s.id) i;
  end if;
  select jsonb_agg(jsonb_build_object('id',a.id,'payment_id',p.id,
    'reference',p.reference_number,'date',p.payment_date,'method',l.payment_method,
    'type',a.allocation_type,'amount',a.settled_amount::text) order by a.id)
    into v_payments from public.payment_allocations a
    join public.payments p on p.id=a.payment_id and p.status='POSTED' and p.branch_id=s.branch_id
    left join public.payment_lines l on l.id=a.payment_line_id and l.payment_id=p.id
    where case when p_returns then a.sales_return_id=r.id and p.id=r.refund_payment_id
      else a.sale_id=s.id and a.allocation_type in ('DEBT','ADVANCE_APPLICATION') end;
  return to_jsonb(h) || jsonb_build_object('amount',h.amount::text,'invoice_code',s.invoice_code,
    'exchange_rate',s.exchange_rate::text,'due_date',s.due_date,'notes',case when p_returns then r.notes else s.notes end,
    'subtotal',s.subtotal::text,'discount',s.discount::text,'tax',s.tax::text,
    'items',coalesce(v_lines,'[]'::jsonb),'payments',coalesce(v_payments,'[]'::jsonb),
    'can_return',erp.has_permission('sales.return') and erp.can_access_branch(s.branch_id,true),
    'returns',case when p_returns then '[]'::jsonb else coalesce((
      select jsonb_agg(jsonb_build_object('id',x.id,'number',x.return_number,'at',x.return_date,
        'amount',x.subtotal::text,'refund_method',x.refund_method) order by x.return_date desc,x.id desc)
      from public.sales_returns x where x.sale_id=s.id and x.branch_id=s.branch_id and x.status='POSTED'
    ),'[]'::jsonb) end);
end $$;

create function public.get_sale_return_context(p_sale_id bigint)
returns jsonb language plpgsql stable security definer set search_path to ''
as $$
declare h record; s public.sales; c public.currencies; v_paid numeric; v_refunded numeric;
  v_session bigint; v_warehouse bigint; v_damaged boolean; v_items jsonb;
begin
  if auth.uid() is null or not erp.has_permission('sales.return') then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','Sale returns require sales.return');
  end if;
  select * into s from public.sales where id=p_sale_id and doc_status='POSTED';
  if s.id is null then return '{}'::jsonb; end if;
  perform erp.require_branch(s.branch_id);
  select * into h from erp.sales_history_rows(false,true) where id=s.id;
  select * into c from public.currencies where id=s.currency_id;
  select coalesce(sum(a.settled_amount),0) into v_paid from public.payment_allocations a
    join public.payments p on p.id=a.payment_id and p.status='POSTED'
    where a.sale_id=s.id and a.allocation_type in ('DEBT','ADVANCE_APPLICATION')
      and p.payment_type='CUSTOMER_RECEIPT' and a.debt_currency_id=s.currency_id;
  select coalesce(sum(a.settled_amount),0) into v_refunded from public.payment_allocations a
    join public.payments p on p.id=a.payment_id and p.status='POSTED' and p.payment_type='REFUND'
    join public.payment_lines l on l.id=a.payment_line_id and l.line_type='CUSTOMER_REFUND'
    join public.sales_returns r on r.id=a.sales_return_id and r.status='POSTED'
    where r.sale_id=s.id and r.refund_method='CASH_REFUND' and a.allocation_type='REFUND'
      and a.debt_currency_id=s.currency_id;
  select ps.id into v_session from public.pos_sessions ps
    join public.pos_terminals t on t.id=ps.pos_terminal_id
    where ps.cashier_user_id=auth.uid() and ps.status='OPEN' and t.branch_id=s.branch_id;
  select w.id into v_warehouse from public.warehouses w
    where w.branch_id=s.branch_id and w.is_active and w.is_sellable
      and erp.can_access_warehouse(w.id,true)
    order by exists(select 1 from public.sale_items i where i.sale_id=s.id and i.warehouse_id=w.id) desc,w.id
    limit 1;
  select exists(select 1 from public.warehouses
    where branch_id=s.branch_id and is_active and warehouse_type='DAMAGED') into v_damaged;
  select jsonb_agg(jsonb_build_object('id',i.id,'product',i.product,'sku',i.sku,'color',i.color,
    'size',i.size,'sold',i.sold::text,'returned',i.returned::text,
    'remaining',greatest(i.sold-i.returned,0)::text,'refund_price',i.refund_price::text,
    'barcodes',i.barcodes) order by i.id) into v_items from erp.sales_history_items(s.id) i;
  return to_jsonb(h) || jsonb_build_object('amount',h.amount::text,
    'exchange_rate',s.exchange_rate::text,'paid',v_paid::text,'cash_limit',greatest(v_paid-v_refunded,0)::text,
    'rounding_increment',c.rounding_increment::text,'rounding_method',c.rounding_method,
    'warehouse_id',v_warehouse,'refund_session_id',v_session,'has_damaged_warehouse',v_damaged,
    'items',coalesce(v_items,'[]'::jsonb));
end $$;

revoke all on function public.get_sales_history(jsonb),public.get_sales_history_options(jsonb),
  public.get_sales_history_document(bigint,boolean),public.get_sale_return_context(bigint) from public,anon;
grant execute on function public.get_sales_history(jsonb),public.get_sales_history_options(jsonb),
  public.get_sales_history_document(bigint,boolean),public.get_sale_return_context(bigint) to authenticated;
commit;
