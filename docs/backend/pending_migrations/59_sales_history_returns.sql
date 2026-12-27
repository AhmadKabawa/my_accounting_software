-- POS-08 / POS-06. Apply after the POS 57 and final cashier migrations.
begin;

-- Preserve the pending POS blind-count policy even inside definer RPCs.
create function erp.sales_history_payment_visible(p_session bigint)
returns boolean language plpgsql stable security definer set search_path to ''
as $$
begin
  if p_session is null or to_regprocedure('erp.pos_hide_uncounted(bigint)') is null then
    return true;
  end if;
  return not erp.pos_hide_uncounted(p_session);
end $$;
revoke all on function erp.sales_history_payment_visible(bigint) from public,anon,authenticated;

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
    and erp.sales_history_payment_visible(rp.pos_session_id)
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
  barcodes jsonb, refund_price numeric, refund_value numeric
)
language sql stable security definer set search_path to ''
as $$
  with weighted as (
    select i.*,greatest(round(i.quantity*i.unit_price,4)-i.discount,0) as discount_weight
    from public.sale_items i where i.sale_id=p_sale_id
  ), cumulative as (
    select w.*,sum(w.discount_weight) over (order by w.id) as weight_through
    from weighted w
  )
  select i.id,i.variant_id,i.warehouse_id,p.name::text,v.sku::text,c.name::text,z.name::text,
    i.quantity,coalesce(r.quantity,0),i.unit_price,i.discount,i.total_price,
    coalesce(b.codes,'[]'::jsonb),
    round(value.net_refundable/i.quantity,4),value.net_refundable
  from cumulative i
  join public.sales s on s.id=i.sale_id
  cross join lateral (
    select i.total_price-coalesce(
      round(s.discount*i.weight_through/nullif(s.subtotal,0),4)
      -round(s.discount*(i.weight_through-i.discount_weight)/nullif(s.subtotal,0),4),0
    ) as net_refundable
  ) value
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
    select jsonb_agg(bc.barcode order by bc.id) as codes from public.barcodes bc
    where bc.variant_id=i.variant_id and bc.is_active
  ) b on true
  where i.sale_id=p_sale_id
$$;
revoke all on function erp.sales_history_items(bigint) from public, anon, authenticated;

create function public.get_sales_history_document(p_id bigint, p_returns boolean default false)
returns jsonb language plpgsql stable security definer set search_path to ''
as $$
declare h record; s public.sales; r public.sales_returns; v_lines jsonb; v_payments jsonb;
  v_checkout jsonb; v_payments_hidden boolean;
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
      filter (where erp.sales_history_payment_visible(p.pos_session_id)),
    coalesce(bool_or(not erp.sales_history_payment_visible(p.pos_session_id)),false)
    into v_payments,v_payments_hidden from public.payment_allocations a
    join public.payments p on p.id=a.payment_id and p.status='POSTED' and p.branch_id=s.branch_id
    left join public.payment_lines l on l.id=a.payment_line_id and l.payment_id=p.id
    where case when p_returns then a.sales_return_id=r.id and p.id=r.refund_payment_id
      else a.sale_id=s.id and a.allocation_type in ('DEBT','ADVANCE_APPLICATION') end;
  -- v57 stores the original receipt. Only explicit display fields leave
  -- the private table, and only after the caller was scoped to this invoice.
  if not p_returns and erp.sales_history_payment_visible(s.pos_session_id)
      and to_regclass('erp.pos_checkout_requests') is not null then
    select jsonb_build_object('branch',request.response->>'branch_name',
      'cashier',request.response->>'cashier_name','customer',request.response->>'customer_name',
      'paid',request.response->>'paid','remaining',request.response->>'remaining',
      'items',coalesce((select jsonb_agg(jsonb_build_object(
        'product',i->>'product_name','sku',i->>'sku','color',i->>'color_name','size',i->>'size_name',
        'quantity',i->>'quantity','price',i->>'unit_price','net',i->>'total_price') order by ord)
        from jsonb_array_elements(request.response->'items') with ordinality x(i,ord)),'[]'::jsonb),
      'tenders',coalesce((select jsonb_agg(jsonb_build_object(
        'method',i->>'method','amount',i->>'amount','settled',i->>'settled',
        'currency_id',cur.id,'currency',cur.code,'decimals',cur.decimal_places) order by ord)
        from jsonb_array_elements(request.response->'tenders') with ordinality x(i,ord)
        join public.currencies cur on cur.id=(i->>'currency_id')::bigint),'[]'::jsonb),
      'change',(select jsonb_build_object('amount',request.response->'change'->>'amount',
        'currency_id',cur.id,'currency',cur.code,'decimals',cur.decimal_places)
        from public.currencies cur where cur.id=(request.response->'change'->>'currency_id')::bigint)
    ) into v_checkout from erp.pos_checkout_requests request where request.sale_id=s.id;
  end if;
  return to_jsonb(h) || jsonb_build_object('amount',h.amount::text,'invoice_code',s.invoice_code,
    'receipt',v_checkout,'rounding',s.rounding_amount::text,'payments_hidden',v_payments_hidden,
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
  v_session bigint; v_warehouse bigint; v_damaged boolean; v_items jsonb; v_cash_account boolean;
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
  select exists(
    select 1 from public.pos_sessions ps join public.pos_terminals t on t.id=ps.pos_terminal_id
    join public.cashbox_accounts ca on ca.cashbox_id=t.cashbox_id and ca.is_active
    join public.financial_accounts a on a.cashbox_account_id=ca.id and a.currency_id=ca.currency_id
    where ps.id=v_session and t.is_active and a.currency_id=s.currency_id and a.type='CASH'
      and a.is_active and a.gl_account_id is not null and (a.branch_id is null or a.branch_id=s.branch_id)
  ) into v_cash_account;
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
    'refund_value',i.refund_value::text,
    'barcodes',i.barcodes) order by i.id) into v_items from erp.sales_history_items(s.id) i;
  return to_jsonb(h) || jsonb_build_object('amount',h.amount::text,
    'exchange_rate',s.exchange_rate::text,'paid',v_paid::text,'cash_limit',greatest(v_paid-v_refunded,0)::text,
    'previous_refund',(select coalesce(sum(r.subtotal),0)::text from public.sales_returns r
      where r.sale_id=s.id and r.status='POSTED'),
    'rounding_increment',c.rounding_increment::text,'rounding_method',c.rounding_method,
    'warehouse_id',v_warehouse,'refund_session_id',v_session,'has_damaged_warehouse',v_damaged,
    'blocked_reasons',to_jsonb(array_remove(array[
      case when v_session is null then 'NO_SHIFT'
           when not v_cash_account then 'NO_CASH_ACCOUNT' end,
      case when v_warehouse is null then 'NO_WAREHOUSE' end,
      case when s.customer_id is null then 'NO_CUSTOMER' end
    ],null)),
    'items',coalesce(v_items,'[]'::jsonb));
end $$;

revoke all on function public.get_sales_history(jsonb),public.get_sales_history_options(jsonb),
  public.get_sales_history_document(bigint,boolean),public.get_sale_return_context(bigint) from public,anon;
grant execute on function public.get_sales_history(jsonb),public.get_sales_history_options(jsonb),
  public.get_sales_history_document(bigint,boolean),public.get_sale_return_context(bigint) to authenticated;

-- Preserve replay independently of draft IDs and protect the completed payload.
create table erp.sales_return_requests (
  actor uuid not null,
  request_id uuid not null,
  request jsonb not null,
  response jsonb not null,
  primary key (actor,request_id)
);
alter table erp.sales_return_requests enable row level security;
revoke all on erp.sales_return_requests from public,anon,authenticated;

-- Drafts are not reservations. Posted quantities are counted under the sale
-- lock in the atomic RPC. This guard still validates legacy draft item writes.
create or replace function erp.sales_return_item_guard()
returns trigger language plpgsql security definer set search_path to ''
as $$
declare v_item public.sale_items; v_sale bigint; v_done numeric;
begin
  select * into v_item from public.sale_items where id=new.sale_item_id;
  select r.sale_id into v_sale from public.sales_returns r where r.id=new.sales_return_id;
  if v_item.id is null or v_item.sale_id<>v_sale or v_item.variant_id<>new.variant_id then
    perform erp.raise_err('ERP18','DOC_LINK_MISMATCH','Return item does not match the invoice');
  end if;
  select coalesce(sum(ri.quantity),0) into v_done
    from public.sales_return_items ri join public.sales_returns r on r.id=ri.sales_return_id
   where ri.sale_item_id=new.sale_item_id and ri.id is distinct from new.id and r.status='POSTED';
  if v_done+new.quantity>v_item.quantity then
    perform erp.raise_err('ERP22','INVALID_STATE','Return quantity exceeds the sale');
  end if;
  return new;
end $$;

-- Existing document posting still owns inventory, return journal and payment
-- status. All authenticated status writes must first go through this RPC.
create function erp.require_atomic_sales_return() returns trigger
language plpgsql set search_path to ''
as $$
begin
  if new.status='POSTED' and (tg_op='INSERT' or old.status is distinct from new.status)
    and (current_user<>'postgres'
      or current_setting('erp.atomic_sales_return',true) is distinct from new.id::text) then
    perform erp.raise_err('ERP02','DOC_BAD_TRANSITION','Use the atomic return operation');
  end if;
  return new;
end $$;
create trigger trg_require_atomic_sales_return before insert or update of status
  on public.sales_returns for each row execute function erp.require_atomic_sales_return();

-- This path is restricted to cash refunds for a newly created return.
-- The general payment RPC still requires finance.payments.
create function erp.post_sales_return_cash(
  p_return_id bigint,p_session bigint,p_amount numeric,p_exchange_rate numeric
) returns bigint language plpgsql security definer set search_path to ''
as $$
declare
  r public.sales_returns; a public.financial_accounts; v_party bigint;
  v_payment bigint; v_line bigint; v_base numeric; v_at timestamptz;
begin
  select * into strict r from public.sales_returns where id=p_return_id and status='DRAFT';
  select fa.* into a
    from public.pos_sessions ps join public.pos_terminals t on t.id=ps.pos_terminal_id
    join public.cashbox_accounts ca on ca.cashbox_id=t.cashbox_id and ca.is_active
    join public.financial_accounts fa on fa.cashbox_account_id=ca.id and fa.currency_id=ca.currency_id
   where ps.id=p_session and ps.cashier_user_id=auth.uid() and ps.status='OPEN'
     and t.branch_id=r.branch_id and t.is_active and fa.currency_id=r.currency_id
     and fa.type='CASH' and fa.is_active and fa.gl_account_id is not null
     and (fa.branch_id is null or fa.branch_id=r.branch_id)
   order by fa.id limit 1 for update of ps;
  if a.id is null then
    perform erp.raise_err('ERP22','INVALID_STATE','Own open shift and invoice-currency cash account required');
  end if;

  select party_id into v_party from public.customers where id=r.customer_id;
  v_at:=r.return_date;
  v_base:=round(p_amount*p_exchange_rate,4);
  perform erp.sys_begin();
  insert into public.payments(branch_id,party_id,pos_session_id,payment_type,payment_date)
    values(r.branch_id,v_party,p_session,'REFUND',v_at) returning id into v_payment;
  insert into public.payment_lines(payment_id,financial_account_id,currency_id,amount,
    direction,line_type,payment_method,exchange_rate)
    values(v_payment,a.id,r.currency_id,p_amount,'OUT','CUSTOMER_REFUND','CASH',p_exchange_rate)
    returning id into v_line;
  insert into public.payment_allocations(payment_id,payment_line_id,party_id,sales_return_id,
    debt_currency_id,source_currency_id,settled_amount,source_amount,exchange_rate,allocation_type)
    values(v_payment,v_line,v_party,r.id,r.currency_id,r.currency_id,p_amount,p_amount,1,'REFUND');

  insert into public.financial_transactions(financial_account_id,transaction_type,direction,amount,
    currency_id,pos_session_id,source_payment_line_id,reference_type,reference_id,transaction_date)
    values(a.id,'PAYMENT','OUT',p_amount,r.currency_id,p_session,v_line,'PAYMENT',v_payment,v_at);
  perform erp.post_journal(erp.local_date(v_at),r.branch_id,'دفعة استرداد '||r.return_number,
    'PAYMENT',v_payment,
    jsonb_build_array(
      erp.jl_line(a.gl_account_id,null,r.currency_id,p_exchange_rate,p_amount,true,v_base,'استرداد نقدي'),
      erp.jl_line(erp.gl('AR_CUSTOMERS',r.branch_id),v_party,r.currency_id,
        p_exchange_rate,p_amount,false,v_base,'تسوية ذمة الاسترداد',true)));
  perform erp.ledger_add(v_party,r.currency_id,'PAYMENT',p_amount,0,'PAYMENT',v_payment,v_at);
  update public.payments set status='POSTED' where id=v_payment;
  return v_payment;
end $$;
revoke all on function erp.post_sales_return_cash(bigint,bigint,numeric,numeric) from public,anon,authenticated;

-- A zero cash return still requires an open shift and can move stock,
-- but a payment amount must be positive in the existing payment model.
alter table public.sales_returns drop constraint ck_sales_ret_refund;
alter table public.sales_returns add constraint ck_sales_ret_refund check
  (status<>'POSTED' or refund_method<>'CASH_REFUND' or subtotal=0 or refund_payment_id is not null);
alter table public.sales_return_items add column refund_tax_amount numeric(20,4)
  check (refund_tax_amount>=0);

-- Cumulative money is measured against actual posted refunds, including
-- legacy documents. The last selected quantity uses the original saved total.
create function erp.sales_return_cumulative_amount(p_sale bigint,p_return bigint)
returns numeric language plpgsql stable security definer set search_path to ''
as $$
declare s public.sales; v_prior numeric; v_raw numeric; v_complete boolean;
begin
  select * into strict s from public.sales where id=p_sale;
  select coalesce(sum(subtotal),0) into v_prior from public.sales_returns
    where sale_id=p_sale and status='POSTED';
  if v_prior>s.total_amount then
    perform erp.raise_err('ERP22','INVALID_STATE','Existing refunds already exceed the invoice total');
  end if;
  select coalesce(sum(round(i.refund_value*(i.returned+coalesce(x.quantity,0))/i.sold,4)),0),
    bool_and(i.returned+coalesce(x.quantity,0)=i.sold)
    into v_raw,v_complete
    from erp.sales_history_items(p_sale) i
    left join public.sales_return_items x on x.sales_return_id=p_return and x.sale_item_id=i.id;
  return greatest(0,(case when v_complete then s.total_amount else
    least(s.total_amount,round(erp.round_currency(v_raw,s.currency_id),4)) end)-v_prior);
end $$;
revoke all on function erp.sales_return_cumulative_amount(bigint,bigint) from public,anon,authenticated;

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
  v_dmg_wh bigint; v_target_wh bigint; v_tax_already numeric;
begin
  select * into r from public.sales_returns where id = p_return_id for update;
  if r.id is null then perform erp.raise_err('ERP22','INVALID_STATE','مرتجع البيع غير موجود'); end if;
  perform erp.require_perm(array['sales.return']);
  perform erp.require_branch(r.branch_id);
  perform erp.require_warehouse(r.warehouse_id);
  if current_setting('erp.atomic_sales_return',true) is distinct from r.id::text then
    perform erp.raise_err('ERP02','DOC_BAD_TRANSITION','Use the atomic return operation');
  end if;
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
    v_ref := ri.total_refund;
    -- The prior journal of a legacy line used its posted refund as the tax
    -- basis. New lines retain the exact tax posted by this return routine.
    select coalesce(sum(coalesce(y.refund_tax_amount,
      round(y.total_refund*ri.si_tax/nullif(ri.si_total,0),4),0)),0)
      into v_tax_already
      from public.sales_return_items y join public.sales_returns r2 on r2.id=y.sales_return_id
      where y.sale_item_id=ri.sale_item_id and r2.status='POSTED';
    v_tax := greatest(0,round(ri.si_tax*(v_already+ri.quantity)/ri.sold_qty,4)-v_tax_already);
    update public.sales_return_items set refund_tax_amount=v_tax where id=ri.id;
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

  v_total := erp.sales_return_cumulative_amount(s.id,r.id);
  v_round := v_total - v_sum;

  if r.refund_method = 'CASH_REFUND' and v_total>0 then
    select * into v_pay from public.payments where id = r.refund_payment_id;
    if v_pay.id is null or v_pay.status <> 'POSTED' or v_pay.payment_type <> 'REFUND' then
      perform erp.raise_err('ERP18','DOC_LINK_MISMATCH','الاسترداد النقدي يتطلب دفعة REFUND مُرحَّلة');
    end if;
    select coalesce(sum(a.settled_amount), 0) into v_ref from public.payment_allocations a
     where a.payment_id = v_pay.id and a.sales_return_id = r.id and a.allocation_type = 'REFUND';
    if v_ref<>v_total then
      perform erp.raise_err('ERP22','INVALID_STATE','مجموع تخصيصات الاسترداد لا يساوي إجمالي المرتجع', format('allocated=%s;total=%s', v_ref, v_total));
    end if;
  end if;

  v_lines := jsonb_build_array(
    jsonb_build_object('acct', erp.gl('SALES_RETURNS', r.branch_id), 'cur', r.currency_id, 'rate', v_rate, 'd', greatest(v_rev,0), 'c', greatest(-v_rev,0), 'desc', 'مردودات المبيعات'),
    jsonb_build_object('acct', erp.gl('TAX_OUTPUT', r.branch_id), 'cur', r.currency_id, 'rate', v_rate, 'd', v_tax_sum, 'desc', 'عكس ضريبة المبيعات'),
    jsonb_build_object('acct', erp.gl('AR_CUSTOMERS', r.branch_id), 'party', v_party, 'cur', r.currency_id, 'rate', v_rate, 'c', v_total, 'plug', true, 'desc', 'تخفيض ذمة العميل'),
    jsonb_build_object('acct', erp.gl('ROUNDING_DIFF', r.branch_id), 'cur', r.currency_id, 'rate', v_rate,
                       'd', greatest(v_round, 0), 'c', greatest(-v_round, 0), 'desc', 'فرق التقريب'),
    jsonb_build_object('acct', erp.gl('INVENTORY', r.branch_id), 'd', v_cogs, 'desc', 'إعادة مخزون'),
    jsonb_build_object('acct', erp.gl('COGS', r.branch_id), 'c', v_cogs, 'desc', 'عكس تكلفة المبيعات')
  );
  if v_total<>0 or v_rev<>0 or v_tax_sum<>0 or v_round<>0 or v_cogs<>0 then
    v_jid := erp.post_journal(erp.local_date(r.return_date), r.branch_id,
      'مرتجع بيع ' || r.return_number, 'SALES_RETURN', r.id, v_lines);
  end if;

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
revoke all on function public.post_sales_return(bigint) from public,anon,authenticated;

create function public.create_and_post_sales_return(p_request jsonb)
returns jsonb language plpgsql security definer set search_path to ''
as $$
declare
  v_actor uuid:=auth.uid(); v_request_id uuid; s public.sales;
  v_method text; v_warehouse bigint; v_session bigint; v_return bigint; v_payment bigint;
  v_context jsonb; v_response jsonb; v_existing jsonb; v_item jsonb; v_line record;
  v_quantity numeric; v_subtotal numeric; v_line_total numeric; v_reason text;
  v_condition text; v_restock boolean; v_previous_system text:=current_setting('erp.system_post',true);
begin
  if v_actor is null or not erp.has_permission('sales.return') then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','Sale returns require sales.return');
  end if;
  if jsonb_typeof(p_request) is distinct from 'object' or
     p_request-array['request_id','sale_id','warehouse_id','refund_method','session_id','items']<>'{}'::jsonb then
    perform erp.raise_err('ERP22','INVALID_STATE','Invalid return request fields');
  end if;
  v_request_id:=(p_request->>'request_id')::uuid;
  if v_request_id is null then
    perform erp.raise_err('ERP22','INVALID_STATE','Missing request UUID');
  end if;
  perform pg_advisory_xact_lock(hashtextextended(v_actor::text||v_request_id::text,58));
  select * into s from public.sales where id=(p_request->>'sale_id')::bigint for update;
  if s.id is null or s.doc_status<>'POSTED' then
    perform erp.raise_err('ERP18','DOC_LINK_MISMATCH','Invoice must be posted');
  end if;
  perform erp.require_branch(s.branch_id);
  select q.request,q.response into v_existing,v_response from erp.sales_return_requests q
    where q.actor=v_actor and q.request_id=v_request_id;
  if found then
    if v_existing is distinct from p_request then
      perform erp.raise_err('ERP22','INVALID_STATE','Request UUID has already been used with another payload');
    end if;
    return v_response;
  end if;

  v_warehouse:=(p_request->>'warehouse_id')::bigint;
  v_session:=(p_request->>'session_id')::bigint;
  v_method:=p_request->>'refund_method';
  if v_method is null or v_method not in ('CASH_REFUND','CUSTOMER_CREDIT')
      or (v_method='CUSTOMER_CREDIT' and (s.customer_id is null or v_session is not null)) then
    perform erp.raise_err('ERP22','INVALID_STATE','Credit requires a named customer; a shift applies to cash only');
  end if;
  if not exists(select 1 from public.warehouses w where w.id=v_warehouse
    and w.branch_id=s.branch_id and w.is_active and w.is_sellable) then
    perform erp.raise_err('ERP18','DOC_LINK_MISMATCH','Return warehouse is outside invoice scope');
  end if;
  perform erp.require_warehouse(v_warehouse);
  if jsonb_typeof(p_request->'items') is distinct from 'array' then
    perform erp.raise_err('ERP22','INVALID_STATE','Missing return items');
  end if;
  if jsonb_array_length(p_request->'items')=0 or exists (
    select 1 from jsonb_array_elements(p_request->'items') i
    group by i->>'sale_item_id' having count(*)>1
  ) then
    perform erp.raise_err('ERP22','INVALID_STATE','Each selected invoice line must appear once');
  end if;

  v_context:=public.get_sale_return_context(s.id);
  insert into public.sales_returns(sale_id,customer_id,branch_id,warehouse_id,currency_id,return_date,refund_method)
    values(s.id,s.customer_id,s.branch_id,v_warehouse,s.currency_id,now(),v_method) returning id into v_return;
  for v_item in select value from jsonb_array_elements(p_request->'items') loop
    if jsonb_typeof(v_item) is distinct from 'object' or
       v_item-array['sale_item_id','quantity','condition','reason','restock']<>'{}'::jsonb
       or jsonb_typeof(v_item->'restock') is distinct from 'boolean'
       or coalesce(v_item->>'quantity','') !~ '^[0-9]+([.][0-9]{1,4})?$' then
      perform erp.raise_err('ERP22','INVALID_STATE','Invalid return line');
    end if;
    select * into v_line from erp.sales_history_items(s.id) i where i.id=(v_item->>'sale_item_id')::bigint;
    if not found then
      perform erp.raise_err('ERP18','DOC_LINK_MISMATCH','Return item does not match the invoice');
    end if;
    v_quantity:=(v_item->>'quantity')::numeric;
    v_reason:=trim(v_item->>'reason');
    v_condition:=v_item->>'condition';
    v_restock:=(v_item->>'restock')::boolean;
    if v_quantity<=0 or v_quantity+v_line.returned>v_line.sold or v_reason is null or
      char_length(v_reason) not between 1 and 250 or v_condition is null or
      v_condition not in ('SELLABLE','DAMAGED','DEFECTIVE') then
      perform erp.raise_err('ERP22','INVALID_STATE','Return quantity, condition or reason is invalid');
    end if;
    if v_restock and v_condition in ('DAMAGED','DEFECTIVE')
      and not (v_context->>'has_damaged_warehouse')::boolean then
      perform erp.raise_err('ERP22','INVALID_STATE','Active damaged warehouse required');
    end if;

    v_line_total:=round(v_line.refund_value*(v_line.returned+v_quantity)/v_line.sold,4)
      -round(v_line.refund_value*v_line.returned/v_line.sold,4);
    insert into public.sales_return_items(sales_return_id,sale_item_id,variant_id,
      quantity,unit_refund_price,total_refund,condition_type,return_reason,restock)
    values(v_return,v_line.id,v_line.variant_id,v_quantity,v_line.refund_price,
      v_line_total,v_condition,v_reason,v_restock);
  end loop;

  v_subtotal:=erp.sales_return_cumulative_amount(s.id,v_return);
  if v_method='CASH_REFUND' then
    if v_session is null or v_session is distinct from (v_context->>'refund_session_id')::bigint
      or v_subtotal>(v_context->>'cash_limit')::numeric then
      perform erp.raise_err('ERP22','INVALID_STATE','Cash refund exceeds the available amount or needs an open shift');
    end if;
    perform 1 from public.pos_sessions ps join public.pos_terminals t on t.id=ps.pos_terminal_id
      where ps.id=v_session and ps.cashier_user_id=v_actor and ps.status='OPEN' and t.branch_id=s.branch_id
      for update of ps;
    if not found then
      perform erp.raise_err('ERP22','INVALID_STATE','Own open shift required');
    end if;
    if v_subtotal>0 then
      v_payment:=erp.post_sales_return_cash(v_return,v_session,v_subtotal,s.exchange_rate);
      update public.sales_returns set refund_payment_id=v_payment where id=v_return;
    end if;
  end if;

  perform set_config('erp.atomic_sales_return',v_return::text,true);
  v_response:=(public.post_sales_return(v_return) - array['cogs_reversed_base','journal_id','total_base'])
    || jsonb_build_object('total_refund',v_subtotal::text,'payment_id',v_payment);
  perform set_config('erp.atomic_sales_return','',true);
  perform set_config('erp.system_post',coalesce(v_previous_system,''),true);
  insert into erp.sales_return_requests(actor,request_id,request,response)
    values(v_actor,v_request_id,p_request,v_response);
  return v_response;
end $$;
revoke all on function public.create_and_post_sales_return(jsonb) from public,anon;
grant execute on function public.create_and_post_sales_return(jsonb) to authenticated;
commit;
