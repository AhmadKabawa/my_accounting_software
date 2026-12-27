-- Revert only new 58 functions; retain all business data and committed snapshots.
begin;
drop function public.pos_catalog_products(bigint,bigint,bigint,text,bigint,boolean,text,integer,integer);
drop function public.pos_product_variants(bigint,bigint,bigint,bigint);
drop function public.pos_catalog_categories(bigint);
drop function public.pos_shift_balances(bigint);
drop function erp.pos_catalog_variant_rows58(bigint,bigint,bigint,bigint);
drop function erp.pos_catalog_terminal58(bigint);
create or replace function erp.pos_hide_uncounted(p_session bigint) returns boolean
language sql stable security definer set search_path to ''
as $$
  select exists(select 1 from public.pos_sessions s
    join public.pos_terminals t on t.id=s.pos_terminal_id
    where s.id=p_session and s.status='OPEN' and auth.uid() is not null
      and (s.cashier_user_id=auth.uid() or
        (erp.has_permission('pos.manage') and erp.can_access_branch(t.branch_id)))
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
    exception when others then v_limit:=null;v_rate:=null;v_total:=null;v_invoice_rate:=null;
    end;
  end if;
  return jsonb_build_object('id',c.id,'name',p.name,'balance',debt::text,'currency_id',p_currency,
    'balances',coalesce((select jsonb_agg(jsonb_build_object(
      'currency_id',balances_by_currency.currency_id,'balance',balances_by_currency.balance::text)
      order by balances_by_currency.currency_id)
      from (select e.currency_id,sum(e.debit-e.credit) balance from public.party_ledger_entries e
        where e.party_id=p.id group by e.currency_id) balances_by_currency),'[]'::jsonb),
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
notify pgrst, 'reload schema';
commit;
