-- POS final read contracts. No existing records or tables are removed.
begin;

create function erp.pos_catalog_terminal58(p_terminal bigint)
returns public.pos_terminals language plpgsql stable security definer set search_path to ''
as $$
declare t public.pos_terminals;
begin
  if auth.uid() is null then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','Authentication required');
  end if;
  perform erp.require_perm(array['sales.create']);
  perform erp.require_perm(array['pos.session']);
  select * into t from public.pos_terminals where id=p_terminal and is_active;
  if t.id is null or not exists(select 1 from public.user_pos_terminals
      where user_id=auth.uid() and pos_terminal_id=t.id)
    or not exists(select 1 from public.pos_sessions where pos_terminal_id=t.id
      and cashier_user_id=auth.uid() and status='OPEN') then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','Assigned open shift required');
  end if;
  perform erp.require_branch(t.branch_id);
  if not exists(select 1 from public.warehouses w where w.id=t.default_warehouse_id
      and w.branch_id=t.branch_id and w.is_sellable and w.is_active) then
    perform erp.raise_err('ERP11','WAREHOUSE_NOT_ALLOWED','Invalid POS warehouse');
  end if;
  perform erp.require_warehouse(t.default_warehouse_id);
  return t;
end $$;

create function erp.pos_catalog_variant_rows58(p_terminal bigint,p_price_list bigint,
  p_currency bigint,p_product bigint default null)
returns table(variant_id bigint,product_id bigint,name text,sku text,color text,size text,
  barcode text,price numeric,available numeric,image text)
language plpgsql stable security definer set search_path to ''
as $$
declare t public.pos_terminals; v_currency bigint; v_rate numeric;
begin
  t:=erp.pos_catalog_terminal58(p_terminal);
  select l.currency_id into v_currency from public.price_lists l where l.id=p_price_list and l.is_active
    and exists(select 1 from erp.allowed_price_list_ids(t.branch_id,t.id) a(id) where a.id=l.id);
  if v_currency is null then
    perform erp.raise_err('ERP23','PRICE_LIST_NOT_ALLOWED','Price list not allowed');
  end if;
  if not exists(select 1 from public.currencies c where c.id=p_currency and c.is_active) then
    perform erp.raise_err('ERP10','CURRENCY_MISMATCH','Invalid invoice currency');
  end if;
  if p_currency<>v_currency then
    v_rate:=(erp.fx_operational_conversion(v_currency,p_currency,now(),t.branch_id,'PRICE')->>'rate')::numeric;
  end if;
  return query select v.id,p.id,p.name::text,v.sku::text,c.name::text,z.name::text,
    (select bc.barcode::text from public.barcodes bc where bc.variant_id=v.id and bc.is_active
      order by bc.is_primary desc,bc.id limit 1),
    case when q.amount is null then null when v_rate is null then round(q.amount,4)
      else round(erp.round_currency(round(q.amount,4)*v_rate,p_currency),4) end,
    greatest(0,coalesce(b.quantity_on_hand,0)-coalesce(b.quantity_reserved,0)),
    (select im.image_url::text from public.product_images im where im.product_id=p.id
      order by im.is_primary desc,im.sort_order,im.id limit 1)
  from public.product_variants v join public.products p on p.id=v.product_id
  left join public.product_colors c on c.id=v.product_color_id
  left join public.sizes z on z.id=v.size_id
  left join public.inventory_balances b on b.variant_id=v.id and b.warehouse_id=t.default_warehouse_id
  left join lateral public.resolve_price_detail(v.id,p_price_list,v_currency,now()) q on true
  where p.status='published' and v.is_active and (p_product is null or p.id=p_product);
end $$;

create function public.pos_catalog_products(p_terminal bigint,p_price_list bigint,p_currency bigint,
  p_query text default '',p_category bigint default null,p_only_available boolean default true,
  p_sort text default 'NAME',p_limit integer default 60,p_offset integer default 0)
returns table(product_id bigint,name text,category_id bigint,image text,price_min text,price_max text,
  available text,variant_count bigint,single_variant_id bigint,matched_variant_id bigint)
language plpgsql stable security definer set search_path to ''
as $$
declare t public.pos_terminals; needle text:=btrim(coalesce(p_query,''));
begin
  t:=erp.pos_catalog_terminal58(p_terminal);
  if p_sort is null or p_sort not in ('NAME','BEST_SELLING') then
    perform erp.raise_err('ERP22','INVALID_STATE','Invalid catalog sort');
  end if;
  return query with variants as materialized (
    select * from erp.pos_catalog_variant_rows58(p_terminal,p_price_list,p_currency)
  ), matches as (
    select v.product_id,count(distinct v.variant_id) filter(where exists(
      select 1 from public.barcodes bc where bc.variant_id=v.variant_id
        and bc.is_active and bc.barcode=needle)) barcode_count,
      min(v.variant_id) filter(where exists(select 1 from public.barcodes bc where bc.variant_id=v.variant_id
        and bc.is_active and bc.barcode=needle)) barcode_variant
    from variants v
    where needle='' or position(lower(needle) in lower(v.name))>0
      or position(lower(needle) in lower(v.sku))>0
      or exists(select 1 from public.barcodes bc where bc.variant_id=v.variant_id and bc.is_active and bc.barcode=needle)
    group by v.product_id
  ), sold as (
    select pv.product_id,sum(si.quantity) quantity
    from public.sales s join public.sale_items si on si.sale_id=s.id
    join public.product_variants pv on pv.id=si.variant_id
    where p_sort='BEST_SELLING' and s.branch_id=t.branch_id and s.doc_status='POSTED'
      and s.sale_date>=now()-interval '30 days'
    group by pv.product_id
  ), grouped as (
    select v.product_id,min(v.name) name,min(v.image) image,min(v.price) price_min,
      max(v.price) price_max,sum(v.available) available,count(*) variant_count,min(v.variant_id) single_variant_id
    from variants v join matches m on m.product_id=v.product_id
    where p_category is null or exists(select 1 from public.product_categories pc
      where pc.product_id=v.product_id and pc.category_id=p_category)
    group by v.product_id
  )
  select g.product_id,g.name,
    (select pc.category_id from public.product_categories pc join public.categories c on c.id=pc.category_id
      where pc.product_id=g.product_id and c.is_active
        and (p_category is null or pc.category_id=p_category)
      order by pc.is_primary desc,pc.category_id limit 1),
    g.image,g.price_min::text,g.price_max::text,g.available::text,g.variant_count,
    case when g.variant_count=1 then g.single_variant_id end,
    case when needle<>'' and m.barcode_count=1 then m.barcode_variant end
  from grouped g join matches m on m.product_id=g.product_id
  left join sold s on s.product_id=g.product_id
  where not coalesce(p_only_available,true) or g.available>0
  order by case when p_sort='BEST_SELLING' then coalesce(s.quantity,0) end desc,g.name,g.product_id
  limit greatest(1,least(coalesce(p_limit,60),100))
  offset greatest(0,least(coalesce(p_offset,0),10000));
end $$;

create function public.pos_product_variants(p_terminal bigint,p_price_list bigint,p_currency bigint,p_product bigint)
returns table(variant_id bigint,color text,size text,barcode text,price text,available text,image text)
language sql stable security definer set search_path to ''
as $$
  select v.variant_id,v.color,v.size,v.barcode,v.price::text,v.available::text,v.image
  from erp.pos_catalog_variant_rows58(p_terminal,p_price_list,p_currency,p_product) v
  where p_product is not null order by v.color,v.size,v.variant_id
$$;

create function public.pos_catalog_categories(p_terminal bigint)
returns table(category_id bigint,name text,product_count bigint,sold_30d text)
language plpgsql stable security definer set search_path to ''
as $$
declare t public.pos_terminals;
begin
  t:=erp.pos_catalog_terminal58(p_terminal);
  return query with eligible as (
    select p.id from public.products p where p.status='published'
      and exists(select 1 from public.product_variants v where v.product_id=p.id and v.is_active)
  ), sold as (
    select v.product_id,sum(si.quantity) quantity from public.sales s
    join public.sale_items si on si.sale_id=s.id join public.product_variants v on v.id=si.variant_id
    where s.branch_id=t.branch_id and s.doc_status='POSTED' and s.sale_date>=now()-interval '30 days'
    group by v.product_id
  ), totals as (
    select c.id,c.name,count(distinct e.id) product_count,coalesce(sum(s.quantity),0) sold
    from public.categories c join public.product_categories pc on pc.category_id=c.id
    join eligible e on e.id=pc.product_id left join sold s on s.product_id=e.id
    where c.is_active group by c.id,c.name
  )
  select x.id,x.name::text,x.product_count,x.sold::text from totals x
  order by x.sold desc,x.name,x.id;
end $$;

create function public.pos_shift_balances(p_session bigint) returns jsonb
language plpgsql stable security definer set search_path to ''
as $$
declare s public.pos_sessions; t public.pos_terminals; result jsonb;
begin
  select * into s from public.pos_sessions where id=p_session;
  select * into t from public.pos_terminals where id=s.pos_terminal_id;
  if auth.uid() is null or s.id is null or s.cashier_user_id=auth.uid()
    or not (erp.has_permission('pos.manage') or erp.has_permission('accounting.post'))
    or not erp.can_access_branch(t.branch_id) then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','Shift balances not permitted');
  end if;
  if s.status<>'OPEN' then
    perform erp.raise_err('ERP22','INVALID_STATE','Shift is not open');
  end if;
  with movements as (
    select tr.financial_account_id account_id,tr.currency_id,
      case when fa.type='CASH' then 'CASH' else coalesce(pl.payment_method,'OTHER') end payment_method,
      tr.direction,tr.amount,coalesce(pl.line_type='CHANGE_GIVEN',false) is_change
    from public.financial_transactions tr join public.financial_accounts fa on fa.id=tr.financial_account_id
    left join public.payment_lines pl on pl.id=tr.source_payment_line_id
    where tr.pos_session_id=p_session
  ), keys as (
    select a.account_id,a.currency_id,'CASH'::text payment_method
      from erp.pos_cash_accounts_to_count(p_session,t.id) a
    union select m.account_id,m.currency_id,m.payment_method from movements m
  ), amounts as (
    select k.account_id,k.currency_id,k.payment_method,
      case when k.payment_method='CASH' then coalesce((select b.opening_amount
        from public.pos_session_balances b where b.pos_session_id=p_session and b.currency_id=k.currency_id),0)
        else 0 end opening,
      coalesce(sum(m.amount) filter(where m.direction='IN' and not m.is_change),0) receipts,
      coalesce(sum(m.amount) filter(where m.direction='OUT' and not m.is_change),0) payouts,
      coalesce(sum(case when m.direction='OUT' then m.amount else -m.amount end)
        filter(where m.is_change),0) change_given
    from keys k left join movements m using(account_id,currency_id,payment_method)
    group by k.account_id,k.currency_id,k.payment_method
  )
  select jsonb_build_object('session_id',p_session,'as_of',now(),'lines',
    coalesce(jsonb_agg(jsonb_build_object('currency_id',a.currency_id,'currency_code',c.code,
      'payment_method',a.payment_method,'account_id',a.account_id,'opening',a.opening::text,
      'receipts',a.receipts::text,'payouts',a.payouts::text,'change_given',a.change_given::text,
      'expected',(a.opening+a.receipts-a.payouts-a.change_given)::text)
      order by a.currency_id,a.payment_method,a.account_id),'[]'::jsonb))
  into result from amounts a join public.currencies c on c.id=a.currency_id;
  return result;
end $$;

create or replace function erp.pos_hide_uncounted(p_session bigint) returns boolean
language sql stable security definer set search_path to ''
as $$
  select exists(select 1 from public.pos_sessions s
    join public.pos_terminals t on t.id=s.pos_terminal_id
    where s.id=p_session and s.status='OPEN' and auth.uid() is not null
      and s.cashier_user_id=auth.uid()
      and not exists(select 1 from erp.pos_count_attempts a where a.session_id=s.id))
$$;

create or replace function public.pos_customer_context(p_session bigint,p_customer bigint,p_currency bigint)
returns jsonb language plpgsql security definer set search_path to ''
as $$
declare t public.pos_terminals; c public.customers; p public.parties;
  debt numeric; v_limit numeric; v_rate numeric; v_total numeric:=0; v_invoice_rate numeric; b record;
begin
  perform erp.require_perm(array['sales.create']);
  t:=erp.pos_require_session(p_session,false);
  select * into c from public.customers where id=p_customer and is_active;
  select * into p from public.parties where id=c.party_id and is_active;
  if p.id is null then perform erp.raise_err('ERP22','INVALID_STATE','Invalid customer'); end if;
  select coalesce(sum(e.debit-e.credit),0) into debt from public.party_ledger_entries e
    where e.party_id=p.id and e.currency_id=p_currency;
  -- Credit limits span currencies; quote with approved book rates, never add
  -- native amounts in different currencies. The comparison is advisory only.
  if c.credit_limit_currency_id is not null then
    begin
    v_rate:=erp.resolve_rate(c.credit_limit_currency_id,null,now());
    for b in select e.currency_id,sum(e.debit-e.credit) balance from public.party_ledger_entries e
      where e.party_id=p.id group by e.currency_id loop
      v_total:=v_total+b.balance*erp.resolve_rate(b.currency_id,null,now())/v_rate;
    end loop;
    v_limit:=c.credit_limit;
    v_invoice_rate:=erp.resolve_rate(p_currency,null,now())/v_rate;
    exception when others then v_limit:=c.credit_limit;v_rate:=null;v_total:=null;v_invoice_rate:=null;
    end;
  end if;
  return jsonb_build_object('id',c.id,'name',p.name,'balance',debt::text,'currency_id',p_currency,
    'balances',coalesce((select jsonb_agg(jsonb_build_object(
      'currency_id',balances_by_currency.currency_id,'balance',balances_by_currency.balance::text,
      'credit_limit',case when balances_by_currency.currency_id=c.credit_limit_currency_id then c.credit_limit::text end)
      order by balances_by_currency.currency_id)
      from (select ids.currency_id,coalesce(sum(e.debit-e.credit),0) balance
        from (select currency_id from public.party_ledger_entries where party_id=p.id
          union select p_currency union select c.credit_limit_currency_id where c.credit_limit_currency_id is not null) ids
        left join public.party_ledger_entries e on e.party_id=p.id and e.currency_id=ids.currency_id
        where ids.currency_id is not null group by ids.currency_id) balances_by_currency),'[]'::jsonb),
    'credit_limit',v_limit::text,'credit_limit_currency_id',c.credit_limit_currency_id,
    'credit_used',v_total::text,'invoice_to_limit_rate',
      v_invoice_rate::text);
end $$;

create or replace function erp.pos_sale_snapshot(p_sale bigint) returns jsonb
language sql stable security definer set search_path to ''
as $$
  select jsonb_build_object('id',s.id,'uuid',s.uuid,'invoice_number',s.invoice_number,
    'session_id',s.pos_session_id,'customer_id',s.customer_id,
    'customer_name',(select p.name from public.customers c join public.parties p on p.id=c.party_id where c.id=s.customer_id),'price_list_id',s.price_list_id,
    'currency_id',s.currency_id,'sale_date',s.sale_date,'due_date',s.due_date,
    'trade_name',(select nullif(btrim(st.value_text),'') from public.settings st
      where st.scope_type='GLOBAL' and st.setting_key='COMPANY_TRADE_NAME' order by st.id limit 1),
    'branch_name',(select b.name from public.branches b where b.id=s.branch_id),
    'cashier_name',(select u.username from public.pos_sessions ps
      join public.users u on u.id=ps.cashier_user_id where ps.id=s.pos_session_id),
    'updated_at',s.updated_at,'status',s.doc_status,'payment_status',s.payment_status,
    'subtotal',s.subtotal::text,'discount',s.discount::text,'tax',s.tax::text,
    'rounding_amount',s.rounding_amount::text,'total_amount',s.total_amount::text,
    'items',coalesce((select jsonb_agg(jsonb_build_object(
      'id',i.id,'variant_id',i.variant_id,'warehouse_id',i.warehouse_id,
      'product_id',(select v.product_id from public.product_variants v where v.id=i.variant_id),
      'product_name',(select p.name from public.products p join public.product_variants v on v.product_id=p.id where v.id=i.variant_id),
      'sku',(select v.sku from public.product_variants v where v.id=i.variant_id),
      'color_name',(select c.name from public.product_colors c join public.product_variants v on v.product_color_id=c.id where v.id=i.variant_id),
      'size_name',(select z.name from public.sizes z join public.product_variants v on v.size_id=z.id where v.id=i.variant_id),
      'available',coalesce((select (b.quantity_on_hand-b.quantity_reserved)::text from public.inventory_balances b
        where b.variant_id=i.variant_id and b.warehouse_id=i.warehouse_id),'0'),
      'currency_id',s.currency_id,
      'quantity',i.quantity::text,'list_price',i.list_price::text,
      'list_price_currency_id',i.list_price_currency_id,'price_exchange_rate',i.price_exchange_rate::text,
      'unit_price',i.unit_price::text,'discount',i.discount::text,'tax_rate_id',i.tax_rate_id,
      'tax_amount',i.tax_amount::text,'total_price',i.total_price::text
      ) order by i.id) from public.sale_items i where i.sale_id=s.id),'[]'::jsonb))
  from public.sales s where s.id=p_sale
$$;

revoke all on function erp.pos_catalog_terminal58(bigint),
  erp.pos_catalog_variant_rows58(bigint,bigint,bigint,bigint) from public,anon,authenticated;
revoke all on function public.pos_catalog_products(bigint,bigint,bigint,text,bigint,boolean,text,integer,integer),
  public.pos_product_variants(bigint,bigint,bigint,bigint),public.pos_catalog_categories(bigint),
  public.pos_shift_balances(bigint) from public,anon;
grant execute on function public.pos_catalog_products(bigint,bigint,bigint,text,bigint,boolean,text,integer,integer),
  public.pos_product_variants(bigint,bigint,bigint,bigint),public.pos_catalog_categories(bigint),
  public.pos_shift_balances(bigint) to authenticated;
notify pgrst, 'reload schema';
commit;
