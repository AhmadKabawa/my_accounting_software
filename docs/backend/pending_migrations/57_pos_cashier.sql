-- POS phase C. Pending owner approval; never deploy from CI.
begin;

-- Keep the committed response private. Its transaction is the same one as the
-- sale, journal entries, stock movements, customer ledger and cash receipt.
create table if not exists erp.pos_checkout_requests (
  uuid uuid primary key,
  cashier_user_id uuid not null,
  session_id bigint not null references public.pos_sessions(id),
  sale_id bigint not null unique references public.sales(id),
  request jsonb not null,
  response jsonb not null
);
alter table erp.pos_checkout_requests enable row level security;
revoke all on erp.pos_checkout_requests from public, anon, authenticated;

-- Append-only count evidence. Neither the cashier nor a manager has table
-- access; the RPC locks the shift and records the exact input before returning.
create table if not exists erp.pos_count_attempts (
  id bigint generated always as identity primary key,
  attempt_uuid uuid not null unique,
  session_id bigint not null references public.pos_sessions(id),
  actor_id uuid not null,
  counted_at timestamptz not null default clock_timestamp(),
  recount_reason text,
  counts jsonb not null,
  review jsonb not null
);
create index if not exists pos_count_attempts_session on erp.pos_count_attempts(session_id,id desc);
alter table erp.pos_count_attempts enable row level security;
revoke all on erp.pos_count_attempts from public, anon, authenticated;
revoke all on sequence erp.pos_count_attempts_id_seq from public, anon, authenticated;

create function erp.pos_require_session(p_session bigint, p_manage boolean)
returns public.pos_terminals
language plpgsql security definer set search_path to ''
as $$
declare s public.pos_sessions; t public.pos_terminals;
begin
  if auth.uid() is null then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','Authentication required');
  end if;
  perform erp.require_perm(array['pos.session','pos.manage']);
  select * into s from public.pos_sessions where id=p_session for update;
  if s.id is null or s.status<>'OPEN' then
    perform erp.raise_err('ERP22','INVALID_STATE','الوردية غير مفتوحة');
  end if;
  select * into t from public.pos_terminals where id=s.pos_terminal_id;
  perform erp.require_branch(t.branch_id);
  if s.cashier_user_id is distinct from auth.uid() and
     not (p_manage and erp.has_permission('pos.manage')) then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','هذه الوردية تخص كاشيراً آخر');
  end if;
  if not p_manage then
    perform erp.require_perm(array['pos.session']);
    if not t.is_active or not exists(select 1 from public.user_pos_terminals
      where user_id=auth.uid() and pos_terminal_id=t.id) then
      perform erp.raise_err('ERP16','PERMISSION_DENIED','نقطة البيع غير مسندة أو غير فعالة');
    end if;
  end if;
  return t;
end $$;

-- Available tender accounts are determined by actual terminal links, not
-- account labels or arbitrary branch accounts.
create function erp.pos_tender_accounts(p_terminal bigint)
returns table(account_id bigint, currency_id bigint, account_name text, account_type text)
language sql stable security definer set search_path to ''
as $$
  select f.id,f.currency_id,f.name::text,f.type::text
    from public.pos_terminals t
    join public.financial_accounts f on f.is_active and f.gl_account_id is not null
      and (f.branch_id=t.branch_id or f.branch_id is null)
    join public.currencies c on c.id=f.currency_id and c.is_active
    where t.id=p_terminal and (
      (f.type='CASH' and exists(select 1 from public.cashbox_accounts ca
        join public.cashboxes cb on cb.id=ca.cashbox_id and cb.is_active
        where ca.id=f.cashbox_account_id and ca.cashbox_id=t.cashbox_id
          and ca.is_active and ca.currency_id=f.currency_id and cb.branch_id=t.branch_id))
      or (f.type='BANK' and exists(select 1 from public.bank_accounts ba
        where ba.id=f.bank_account_id and ba.id=t.default_bank_account_id
          and ba.is_active and ba.currency_id=f.currency_id
          and (ba.branch_id=t.branch_id or ba.branch_id is null))))
$$;

create function public.pos_payment_accounts(p_session bigint)
returns table(account_id bigint, currency_id bigint, account_name text, account_type text)
language plpgsql security definer set search_path to ''
as $$
declare t public.pos_terminals;
begin
  perform erp.require_perm(array['finance.payments','sales.create']);
  t:=erp.pos_require_session(p_session,false);
  return query select a.account_id,a.currency_id,a.account_name,a.account_type
    from erp.pos_tender_accounts(t.id) a order by a.currency_id,a.account_id;
end $$;

create function erp.pos_number(p_value text, p_zero boolean)
returns numeric language plpgsql immutable set search_path to ''
as $$
declare n numeric;
begin
  if p_value is null or p_value !~ '^[0-9]{1,16}(\.[0-9]{1,4})?$' then
    perform erp.raise_err('ERP22','INVALID_STATE','Invalid decimal amount');
  end if;
  n:=p_value::numeric;
  if n=0 and not p_zero then
    perform erp.raise_err('ERP22','INVALID_STATE','Amount must be positive');
  end if;
  return n;
end $$;

create function public.pos_open_shift(p_uuid uuid,p_terminal bigint,p_opening jsonb)
returns jsonb language plpgsql security definer set search_path to ''
as $$
declare t public.pos_terminals; s public.pos_sessions; a record; j jsonb;
        n numeric; v_count integer; v_seen bigint[]:='{}';
begin
  if auth.uid() is null or p_uuid is null or jsonb_typeof(p_opening) is distinct from 'array' then
    perform erp.raise_err('ERP22','INVALID_STATE','Invalid opening counts');
  end if;
  perform erp.require_perm(array['pos.session']);
  select * into t from public.pos_terminals where id=p_terminal and is_active;
  if t.id is null or not exists(select 1 from public.user_pos_terminals
      where user_id=auth.uid() and pos_terminal_id=t.id) then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','نقطة البيع غير مسندة أو غير فعالة');
  end if;
  perform erp.require_branch(t.branch_id);
  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended('pos-open:'||auth.uid()::text,0));
  select * into s from public.pos_sessions where uuid=p_uuid for update;
  if s.id is not null then
    if s.cashier_user_id is distinct from auth.uid() or s.pos_terminal_id<>p_terminal
       or s.status<>'OPEN' then
      perform erp.raise_err('ERP16','PERMISSION_DENIED','Invalid opening identity');
    end if;
    if jsonb_array_length(p_opening)<>(select count(*) from public.pos_session_balances where pos_session_id=s.id)
       or exists(select 1 from public.pos_session_balances b where b.pos_session_id=s.id
          and (select count(*) from jsonb_array_elements(p_opening) e
             where (e->>'currency_id')::bigint=b.currency_id and
                   erp.pos_number(e->>'amount',true)=b.opening_amount)<>1) then
      perform erp.raise_err('ERP22','INVALID_STATE','Opening UUID already used with different counts');
    end if;
    return jsonb_build_object('session_id',s.id,'status',s.status);
  end if;
  if exists(select 1 from public.pos_sessions where cashier_user_id=auth.uid() and status='OPEN') then
    perform erp.raise_err('ERP22','INVALID_STATE','لديك وردية مفتوحة');
  end if;
  select count(*) into v_count from erp.pos_tender_accounts(t.id) where account_type='CASH';
  if v_count=0 or jsonb_array_length(p_opening)<>v_count then
    perform erp.raise_err('ERP22','INVALID_STATE','Opening count required for every cash currency');
  end if;
  perform set_config('erp.pos_open_v57',p_uuid::text,true);
  insert into public.pos_sessions(uuid,pos_terminal_id,cashier_user_id,opened_at)
    values(p_uuid,t.id,auth.uid(),now()) returning * into s;
  for j in select value from jsonb_array_elements(p_opening) loop
    select * into a from erp.pos_tender_accounts(t.id)
      where account_type='CASH' and currency_id=(j->>'currency_id')::bigint;
    if a.account_id is null or a.currency_id=any(v_seen) then
      perform erp.raise_err('ERP22','INVALID_STATE','Invalid or duplicate opening currency');
    end if;
    v_seen:=array_append(v_seen,a.currency_id);
    n:=erp.pos_number(j->>'amount',true);
    insert into public.pos_session_balances(pos_session_id,currency_id,opening_amount)
      values(s.id,a.currency_id,n);
  end loop;
  perform set_config('erp.pos_open_v57','',true);
  return jsonb_build_object('session_id',s.id,'status',s.status);
end $$;

-- Serialize opening/closing and ledger mutations. The opening amount cannot
-- be rewritten after the count; corrections need a reviewed accounting path.
create function erp.pos_shift_guard_v57() returns trigger
language plpgsql security definer set search_path to ''
as $$
begin
  if tg_op='INSERT' then
    if auth.uid() is not null and current_setting('erp.pos_open_v57',true)
         is distinct from new.uuid::text then
      perform erp.raise_err('ERP22','INVALID_STATE','Use pos_open_shift');
    end if;
  elsif tg_op='UPDATE' then
    if new.cashier_user_id is distinct from old.cashier_user_id or
       new.pos_terminal_id is distinct from old.pos_terminal_id or
       new.opened_at is distinct from old.opened_at or new.uuid is distinct from old.uuid then
      perform erp.raise_err('ERP01','DOC_LOCKED','Shift identity is immutable');
    end if;
    if old.status='OPEN' and new.status='CLOSED' and
       current_setting('erp.pos_close_v57',true) is distinct from old.id::text then
      perform erp.raise_err('ERP12','POS_SESSION_NOT_RECONCILED','Use pos_close_shift');
    end if;
  else
    perform erp.raise_err('ERP01','DOC_LOCKED','Shift history cannot be deleted');
  end if;
  return new;
end $$;
create trigger trg_pos_shift_v57 before insert or update or delete on public.pos_sessions
for each row execute function erp.pos_shift_guard_v57();

create function erp.pos_opening_guard_v57() returns trigger
language plpgsql security definer set search_path to ''
as $$
declare s public.pos_sessions;
begin
  if tg_op<>'INSERT' then
    perform erp.raise_err('ERP01','DOC_LOCKED','Opening cash is immutable');
  end if;
  select * into s from public.pos_sessions where id=new.pos_session_id for update;
  if auth.uid() is not null and current_setting('erp.pos_open_v57',true)
     is distinct from s.uuid::text then
    perform erp.raise_err('ERP22','INVALID_STATE','Use pos_open_shift');
  end if;
  return new;
end $$;
create trigger trg_pos_opening_v57 before insert or update or delete on public.pos_session_balances
for each row execute function erp.pos_opening_guard_v57();

create function erp.pos_ledger_lock_v57() returns trigger
language plpgsql security definer set search_path to ''
as $$
declare s public.pos_sessions;
begin
  if new.pos_session_id is not null then
    select * into s from public.pos_sessions where id=new.pos_session_id for update;
    if s.id is null or s.status<>'OPEN' then
      perform erp.raise_err('ERP22','INVALID_STATE','الوردية غير مفتوحة');
    end if;
  end if;
  return new;
end $$;
create trigger trg_pos_ledger_lock_v57 before insert on public.financial_transactions
for each row execute function erp.pos_ledger_lock_v57();

-- Safe explicit projection: never return sale_items.unit_cost or cogs_base.
create function erp.pos_sale_snapshot(p_sale bigint) returns jsonb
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

-- An atomic full draft save. Existing lines preserve the server snapshot when
-- variant, warehouse, list and invoice currency are unchanged. New lines and
-- a changed list/currency resolve price on the server; no client-supplied cost.
create function public.pos_save_draft(p_session bigint,p_uuid uuid,p_header jsonb,p_items jsonb)
returns jsonb language plpgsql security definer set search_path to ''
as $$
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
      select r.amount into v_price from public.resolve_price(v_variant,v_list,v_list_currency,now()) r;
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
end $$;

-- POS-specific direct posting would defeat atomic checkout. Non-POS channels
-- and privileged maintenance without an authenticated user retain the old API.
create function erp.pos_sale_post_guard_v57() returns trigger
language plpgsql security definer set search_path to ''
as $$
begin
  if auth.uid() is not null and new.channel='POS' and new.doc_status='POSTED'
     and (tg_op='INSERT' or old.doc_status is distinct from 'POSTED')
     and current_setting('erp.pos_checkout_v57',true) is distinct from new.uuid::text then
    perform erp.raise_err('ERP22','INVALID_STATE','Use pos_checkout');
  end if;
  return new;
end $$;
create trigger trg_pos_sale_post_v57 before insert or update on public.sales
for each row execute function erp.pos_sale_post_guard_v57();

-- Expected cash = the immutable opening count plus signed ledger entries
-- belonging to this shift and this account, never the global box balance.
-- Excluding a reconciliation's own generated transaction enables rechecking
-- at post time (the existing posting function inserts its movement first).
create function erp.pos_expected_for_account(p_session bigint,p_account bigint,p_exclude bigint default null)
returns numeric language sql stable security definer set search_path to ''
as $$
  select coalesce((select b.opening_amount from public.pos_session_balances b
    where b.pos_session_id=p_session and b.currency_id=f.currency_id),0)
    + coalesce((select sum(case when t.direction='IN' then t.amount else -t.amount end)
      from public.financial_transactions t where t.pos_session_id=p_session
        and t.financial_account_id=f.id
        and (p_exclude is null or t.source_cash_reconciliation_id is distinct from p_exclude)),0)
  from public.financial_accounts f where f.id=p_account and f.type='CASH'
$$;

-- Payment plan: source currency from eligible account; server book and
-- operational receipt quotes. Change reduces the cash parent allocation in
-- its own currency (book-equivalent), never a card allocation. Reject rather
-- than inventing a rate or concealing a residual.
create function erp.pos_plan_payment(p_terminal bigint,p_session bigint,p_currency bigint,
  p_tenders jsonb,p_change jsonb,p_at timestamptz)
returns jsonb language plpgsql security definer set search_path to ''
as $$
declare t public.pos_terminals; a record; c record; j jsonb; n numeric; v_net numeric;
  v_book numeric; v_rate numeric; v_settled numeric; v_paid numeric:=0;
  v_change numeric:=0; v_change_rate numeric; v_parent int; v_index int:=0;
  v_plan jsonb:='[]'; v_change_json jsonb:=null; v_in_same numeric:=0; v_quote jsonb;
begin
  if jsonb_typeof(p_tenders) is distinct from 'array' then
    perform erp.raise_err('ERP22','INVALID_STATE','Invalid tenders');
  end if;
  select * into t from public.pos_terminals where id=p_terminal;
  if p_change is not null and p_change<>'null'::jsonb then
    select * into c from erp.pos_tender_accounts(t.id)
      where account_id=(p_change->>'account_id')::bigint and account_type='CASH';
    v_parent:=(p_change->>'parent_index')::int;
    v_change:=erp.pos_number(p_change->>'amount',false);
    if c.account_id is null or v_parent is null or v_parent<0 or v_parent>=jsonb_array_length(p_tenders) then
      perform erp.raise_err('ERP22','INVALID_STATE','Invalid cash change');
    end if;
    v_change_rate:=erp.resolve_rate(c.currency_id,null,p_at);
    v_change_json:=jsonb_build_object('account_id',c.account_id,'currency_id',c.currency_id,
      'amount',v_change::text,'parent_index',v_parent,'book_rate',v_change_rate::text);
  end if;
  for j in select value from jsonb_array_elements(p_tenders) loop
    select * into a from erp.pos_tender_accounts(t.id) where account_id=(j->>'account_id')::bigint;
    if a.account_id is null or not coalesce(
      (a.account_type='CASH' and j->>'method'='CASH') or
      (a.account_type='BANK' and j->>'method' in ('CARD','BANK_TRANSFER','E_WALLET')),false) then
      perform erp.raise_err('ERP20','ACCOUNT_TYPE_INVALID','Account or tender is not available on terminal');
    end if;
    n:=erp.pos_number(j->>'amount',false);
    v_book:=erp.resolve_rate(a.currency_id,null,p_at);
    v_net:=n;
    if v_change>0 then
      if a.account_id=c.account_id then v_in_same:=v_in_same+n; end if;
      if v_index=v_parent then
        if a.account_type<>'CASH' then
          perform erp.raise_err('ERP22','INVALID_STATE','Change requires a cash parent');
        end if;
        v_net:=round(n-v_change*v_change_rate/v_book,4);
        if v_net<0 then perform erp.raise_err('ERP22','INVALID_STATE','Cash change exceeds parent'); end if;
      end if;
    end if;
    v_quote:=erp.fx_operational_conversion(a.currency_id,p_currency,p_at,t.branch_id,'RECEIPT');
    v_rate:=(v_quote->>'rate')::numeric;
    v_settled:=case when a.currency_id=p_currency then v_net
       else erp.round_currency(v_net*v_rate,p_currency) end;
    if v_net>0 and v_settled<=0 then
      perform erp.raise_err('ERP22','INVALID_STATE','Tender is below rounding increment');
    end if;
    v_paid:=v_paid+v_settled;
    v_plan:=v_plan||jsonb_build_array(jsonb_build_object('account_id',a.account_id,
      'currency_id',a.currency_id,'method',j->>'method','amount',n::text,'net_source',v_net::text,
      'settled',v_settled::text,'book_rate',v_book::text,'settlement_rate',v_rate::text,
      'source_rate_at',v_quote->'source_rate_at','target_rate_at',v_quote->'target_rate_at'));
    v_index:=v_index+1;
  end loop;
  if v_change>0 then
    if v_change>erp.pos_expected_for_account(p_session,c.account_id)+v_in_same then
      perform erp.raise_err('ERP22','INVALID_STATE','لا يوجد نقد كاف لإرجاع الباقي');
    end if;
  end if;
  return jsonb_build_object('paid',v_paid::text,'tenders',v_plan,'change',v_change_json);
end $$;

-- The draft UUID identifies the server total; no client-side FX or totals.
create function public.pos_payment_preview(p_session bigint,p_currency bigint,p_tenders jsonb,
  p_change jsonb,p_uuid uuid)
returns jsonb language plpgsql security definer set search_path to ''
as $$
declare t public.pos_terminals; s public.sales; plan jsonb;
begin
  perform erp.require_perm(array['sales.post']);
  perform erp.require_perm(array['finance.payments']);
  t:=erp.pos_require_session(p_session,false);
  select * into s from public.sales where uuid=p_uuid and pos_session_id=p_session
    and doc_status='DRAFT' and currency_id=p_currency;
  if s.id is null then perform erp.raise_err('ERP22','INVALID_STATE','Save the current draft first'); end if;
  plan:=erp.pos_plan_payment(t.id,p_session,p_currency,p_tenders,p_change,now());
  return plan||jsonb_build_object('plan',plan,'total',s.total_amount::text,
    'remaining',(s.total_amount-(plan->>'paid')::numeric)::text);
end $$;

-- Quote an exact remaining tender in the chosen account's native currency.
-- The other tenders exclude the field being filled. Check the nearest native
-- minor-unit candidates through the very same planner used for checkout.
create function public.pos_remaining_tender(p_session bigint,p_uuid uuid,p_tenders jsonb,
  p_account bigint,p_method text)
returns jsonb language plpgsql security definer set search_path to ''
as $$
declare t public.pos_terminals; s public.sales; a record; plan jsonb; trial jsonb;
  remaining numeric; rate numeric; unit numeric; amount numeric; ideal numeric;
begin
  perform erp.require_perm(array['sales.post']);
  perform erp.require_perm(array['finance.payments']);
  t:=erp.pos_require_session(p_session,false);
  select * into s from public.sales where uuid=p_uuid and pos_session_id=p_session and doc_status='DRAFT';
  if s.id is null then perform erp.raise_err('ERP22','INVALID_STATE','Save the current draft first'); end if;
  select * into a from erp.pos_tender_accounts(t.id) where account_id=p_account;
  if a.account_id is null or not coalesce((a.account_type='CASH' and p_method='CASH')
    or (a.account_type='BANK' and p_method in ('CARD','BANK_TRANSFER','E_WALLET')),false) then
    perform erp.raise_err('ERP20','ACCOUNT_TYPE_INVALID','Account or tender is not available on terminal');
  end if;
  plan:=erp.pos_plan_payment(t.id,p_session,s.currency_id,p_tenders,null,now());
  remaining:=s.total_amount-(plan->>'paid')::numeric;
  if remaining<=0 then perform erp.raise_err('ERP22','INVALID_STATE','No positive remainder'); end if;
  rate:=(erp.fx_operational_conversion(a.currency_id,s.currency_id,now(),t.branch_id,'RECEIPT')->>'rate')::numeric;
  select greatest(0.0001::numeric,power(10::numeric,-decimal_places)) into unit
    from public.currencies where id=a.currency_id;
  ideal:=remaining/rate/unit;
  -- Currency rounding is monotone, so if neither adjacent native amount
  -- settles the exact remainder, no other native minor-unit amount can.
  for amount in select distinct n*unit from unnest(array[floor(ideal),ceil(ideal)]) n
      where n>0 order by n*unit loop
    if (case when a.currency_id=s.currency_id then amount
      else erp.round_currency(amount*rate,s.currency_id) end) = remaining then
      trial:=erp.pos_plan_payment(t.id,p_session,s.currency_id,p_tenders||jsonb_build_array(
        jsonb_build_object('account_id',p_account,'method',p_method,'amount',trim_scale(amount)::text)),null,now());
      if (trial->>'paid')::numeric=s.total_amount then
        return jsonb_build_object('amount',trim_scale(amount)::text,'currency_id',a.currency_id,
          'settled',remaining::text,'plan',trial);
      end if;
    end if;
  end loop;
  perform erp.raise_err('ERP22','INVALID_STATE','No exact native-currency amount for remainder');
  return null;
end $$;

create function public.pos_checkout_status(p_uuid uuid)
returns jsonb language plpgsql security definer set search_path to ''
as $$
declare r erp.pos_checkout_requests; s public.sales;
begin
  if auth.uid() is null then perform erp.raise_err('ERP16','PERMISSION_DENIED','Authentication required'); end if;
  perform erp.require_perm(array['sales.post']);
  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended('pos-sale:'||p_uuid::text,0));
  select * into r from erp.pos_checkout_requests where uuid=p_uuid;
  if r.uuid is null then return jsonb_build_object('status','NOT_FOUND'); end if;
  if r.cashier_user_id is distinct from auth.uid() then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','Invalid checkout identity');
  end if;
  select * into s from public.sales where id=r.sale_id;
  perform erp.require_branch(s.branch_id);
  return r.response;
end $$;

create function public.pos_checkout(p_session bigint,p_uuid uuid,p_header jsonb,p_items jsonb,
  p_tenders jsonb,p_change jsonb,p_expected_total numeric,p_accept_credit boolean,
  p_expected_plan jsonb)
returns jsonb language plpgsql security definer set search_path to ''
as $$
declare t public.pos_terminals; s public.sales; r erp.pos_checkout_requests;
  v_request jsonb; v_response jsonb; v_draft jsonb; v_plan jsonb; j jsonb;
  v_party bigint; v_payment bigint; v_line bigint; v_parent bigint; v_index int:=0;
  v_paid numeric; v_amount numeric; v_source numeric; v_settled numeric; v_at timestamptz:=now();
begin
  if auth.uid() is null or p_uuid is null or p_expected_total is null then
    perform erp.raise_err('ERP22','INVALID_STATE','Invalid checkout');
  end if;
  perform erp.require_perm(array['sales.create']);
  perform erp.require_perm(array['sales.post']);
  perform erp.require_perm(array['finance.payments']);
  perform erp.require_perm(array['pos.session']);
  -- Lock order always shift -> UUID for open shift actions. Completed retries
  -- can be read after closing; status lookup never locks/writes the shift.
  select * into r from erp.pos_checkout_requests where uuid=p_uuid;
  v_request:=jsonb_build_object('session',p_session,'header',p_header,'items',p_items,
    'tenders',p_tenders,'change',p_change,'expected_total',p_expected_total,'credit',p_accept_credit,
    'expected_plan',p_expected_plan);
  if r.uuid is not null then
    if r.cashier_user_id is distinct from auth.uid() or r.session_id is distinct from p_session then
      perform erp.raise_err('ERP16','PERMISSION_DENIED','Invalid checkout identity');
    end if;
    if r.request is distinct from v_request then
      perform erp.raise_err('ERP22','INVALID_STATE','Checkout UUID already used with different request');
    end if;
    return public.pos_checkout_status(p_uuid);
  end if;
  t:=erp.pos_require_session(p_session,false);
  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended('pos-sale:'||p_uuid::text,0));
  select * into r from erp.pos_checkout_requests where uuid=p_uuid;
  if r.uuid is not null then
    if r.cashier_user_id is distinct from auth.uid() or r.session_id is distinct from p_session then
      perform erp.raise_err('ERP16','PERMISSION_DENIED','Invalid checkout identity');
    end if;
    if r.request is distinct from v_request then
      perform erp.raise_err('ERP22','INVALID_STATE','Checkout UUID already used with different request');
    end if;
    return public.pos_checkout_status(p_uuid);
  end if;
  v_draft:=public.pos_save_draft(p_session,p_uuid,p_header,p_items);
  select * into s from public.sales where id=(v_draft->>'id')::bigint for update;
  if s.total_amount<>p_expected_total then
    perform erp.raise_err('ERP22','INVALID_STATE','Total changed; review before confirming');
  end if;
  -- Available (not reserved) stock rechecked; stock_move remains authoritative
  -- and serializes concurrent stock changes when posting.
  perform 1 from public.inventory_balances b join public.sale_items i
    on i.variant_id=b.variant_id and i.warehouse_id=b.warehouse_id
    where i.sale_id=s.id order by b.variant_id,b.warehouse_id for update of b;
  if exists(select 1 from public.sale_items i left join public.inventory_balances b
    on b.variant_id=i.variant_id and b.warehouse_id=i.warehouse_id
    where i.sale_id=s.id and i.quantity>coalesce(b.quantity_on_hand-b.quantity_reserved,0)) then
    perform erp.raise_err('ERP04','INSUFFICIENT_STOCK','الرصيد غير كافٍ');
  end if;
  v_plan:=erp.pos_plan_payment(t.id,p_session,s.currency_id,p_tenders,p_change,v_at);
  if v_plan is distinct from p_expected_plan then
    perform erp.raise_err('ERP22','INVALID_STATE','Payment quote changed; review before confirming');
  end if;
  v_paid:=(v_plan->>'paid')::numeric;
  if v_paid>s.total_amount then
    perform erp.raise_err('ERP22','INVALID_STATE','Overpayment requires cash change');
  end if;
  if v_paid<s.total_amount and (s.customer_id is null or p_accept_credit is not true or s.due_date is null
     or (v_plan->'change')<>'null'::jsonb) then
    perform erp.raise_err('ERP22','INVALID_STATE','البيع الآجل يتطلب زبوناً وتاريخ استحقاق وتأكيداً');
  end if;
  select party_id into v_party from public.customers where id=s.customer_id;
  perform set_config('erp.pos_checkout_v57',p_uuid::text,true);
  perform public.post_sale(s.id);
  perform set_config('erp.pos_checkout_v57','',true);
  select * into s from public.sales where id=s.id;
  if s.total_amount<>p_expected_total then
    perform erp.raise_err('ERP22','INVALID_STATE','Total changed; review before confirming');
  end if;
  if jsonb_array_length(v_plan->'tenders')>0 then
    insert into public.payments(party_id,branch_id,pos_session_id,payment_type,payment_context,payment_date)
      values(v_party,t.branch_id,p_session,'CUSTOMER_RECEIPT','SALE_RECEIPT',v_at) returning id into v_payment;
    for j in select value from jsonb_array_elements(v_plan->'tenders') loop
      v_amount:=(j->>'amount')::numeric; v_source:=(j->>'net_source')::numeric; v_settled:=(j->>'settled')::numeric;
      insert into public.payment_lines(payment_id,financial_account_id,currency_id,amount,
        direction,line_type,payment_method,exchange_rate)
      values(v_payment,(j->>'account_id')::bigint,(j->>'currency_id')::bigint,
        v_amount,'IN','PAYMENT',j->>'method',(j->>'book_rate')::numeric) returning id into v_line;
      if v_index=(v_plan->'change'->>'parent_index')::int then v_parent:=v_line; end if;
      if v_source>0 then
        insert into public.payment_allocations(payment_id,payment_line_id,party_id,sale_id,
          debt_currency_id,source_currency_id,settled_amount,source_amount,exchange_rate,allocation_type)
        values(v_payment,v_line,v_party,s.id,s.currency_id,(j->>'currency_id')::bigint,
          v_settled,v_source,(j->>'settlement_rate')::numeric,'DEBT');
      end if;
      v_index:=v_index+1;
    end loop;
    if (v_plan->'change')<>'null'::jsonb then
      j:=v_plan->'change';
      insert into public.payment_lines(payment_id,financial_account_id,currency_id,amount,
        direction,line_type,parent_line_id,payment_method,exchange_rate)
      values(v_payment,(j->>'account_id')::bigint,(j->>'currency_id')::bigint,(j->>'amount')::numeric,
        'OUT','CHANGE_GIVEN',v_parent,'CASH',(j->>'book_rate')::numeric);
    end if;
    perform public.post_payment(v_payment);
  end if;
  -- Use exact accounting settlement here, not the status tolerance alone.
  if s.customer_id is null and v_paid<>s.total_amount then
    perform erp.raise_err('ERP22','INVALID_STATE','Anonymous invoice must be fully paid');
  end if;
  if v_paid=s.total_amount and (select payment_status from public.sales where id=s.id)<>'PAID' then
    perform erp.raise_err('ERP22','INVALID_STATE','Checkout payment status inconsistent');
  end if;
  v_response:=erp.pos_sale_snapshot(s.id)||jsonb_build_object('payment_id',v_payment,
    'paid',v_paid::text,'remaining',(s.total_amount-v_paid)::text,
    'tenders',v_plan->'tenders','change',v_plan->'change');
  insert into erp.pos_checkout_requests(uuid,cashier_user_id,session_id,sale_id,request,response)
    values(p_uuid,auth.uid(),p_session,s.id,v_request,v_response);
  perform set_config('erp.system_post','off',true);
  return v_response;
end $$;

-- Cash accounts required by the original ERP12 rule (opening and actual cash
-- movements) plus current terminal cash currencies. Historical accounts stay
-- included if disabled. Reject legacy movements in a different cashbox rather
-- than silently counting them in the wrong drawer.
create function erp.pos_cash_accounts_to_count(p_session bigint,p_terminal bigint)
returns table(account_id bigint,currency_id bigint)
language plpgsql stable security definer set search_path to ''
as $$
begin
  if exists(select 1 from public.financial_transactions tr join public.financial_accounts fa on fa.id=tr.financial_account_id
    join public.pos_terminals pt on pt.id=p_terminal
    left join public.cashbox_accounts ca on ca.id=fa.cashbox_account_id
    where tr.pos_session_id=p_session and fa.type='CASH' and ca.cashbox_id is distinct from pt.cashbox_id) then
    perform erp.raise_err('ERP22','INVALID_STATE','Shift contains cash movements outside terminal cashbox');
  end if;
  return query select fa.id,fa.currency_id from public.pos_terminals pt
    join public.cashbox_accounts ca on ca.cashbox_id=pt.cashbox_id
    join public.financial_accounts fa on fa.cashbox_account_id=ca.id and fa.type='CASH'
    join public.currencies cur on cur.id=fa.currency_id
    where pt.id=p_terminal and (
      (fa.is_active and ca.is_active and cur.is_active)
      or exists(select 1 from public.pos_session_balances b where b.pos_session_id=p_session and b.currency_id=fa.currency_id)
      or exists(select 1 from public.financial_transactions tr where tr.pos_session_id=p_session and tr.financial_account_id=fa.id))
    order by cur.is_base desc,fa.currency_id;
end $$;

create function erp.pos_cash_count_plan(p_session bigint,p_terminal bigint,p_counts jsonb)
returns jsonb language plpgsql security definer set search_path to ''
as $$
declare a record; j jsonb; n numeric; exp numeric; result jsonb:='[]'; cnt int:=0;
begin
  if jsonb_typeof(p_counts) is distinct from 'array' then
    perform erp.raise_err('ERP22','INVALID_STATE','Invalid cash counts');
  end if;
  for a in select * from erp.pos_cash_accounts_to_count(p_session,p_terminal) loop
    cnt:=cnt+1;
    if (select count(*) from jsonb_array_elements(p_counts) e where (e->>'currency_id')::bigint=a.currency_id)<>1 then
      perform erp.raise_err('ERP12','POS_SESSION_NOT_RECONCILED','Count every currency exactly once');
    end if;
    select value into j from jsonb_array_elements(p_counts) where (value->>'currency_id')::bigint=a.currency_id;
    n:=erp.pos_number(j->>'counted_amount',true);
    exp:=erp.pos_expected_for_account(p_session,a.account_id);
    result:=result||jsonb_build_array(jsonb_build_object('account_id',a.account_id,'currency_id',a.currency_id,
      'expected_amount',exp::text,'counted_amount',n::text,'difference',(n-exp)::text));
  end loop;
  if cnt=0 or cnt<>jsonb_array_length(p_counts) then
    perform erp.raise_err('ERP12','POS_SESSION_NOT_RECONCILED','Invalid cash currency count');
  end if;
  -- A terminal account removed since opening is a configuration error.
  if exists(select 1 from public.pos_session_balances b where b.pos_session_id=p_session and
    not exists(select 1 from jsonb_array_elements(result) e where (e->>'currency_id')::bigint=b.currency_id)) then
    perform erp.raise_err('ERP12','POS_SESSION_NOT_RECONCILED','Missing opening currency account');
  end if;
  return result;
end $$;

create function public.pos_expected_cash(p_session bigint,p_counts jsonb,
  p_attempt uuid,p_recount_reason text default null)
returns jsonb language plpgsql security definer set search_path to ''
as $$
declare t public.pos_terminals; previous erp.pos_count_attempts; plan jsonb;
  reason text:=nullif(btrim(p_recount_reason),'');
begin
  perform erp.require_perm(array['reconcile.cash']);
  t:=erp.pos_require_session(p_session,true);
  if p_attempt is null then perform erp.raise_err('ERP22','INVALID_STATE','Count attempt UUID required'); end if;
  select * into previous from erp.pos_count_attempts where attempt_uuid=p_attempt;
  if previous.id is not null then
    if previous.session_id<>p_session or previous.actor_id is distinct from auth.uid()
       or previous.counts is distinct from p_counts or previous.recount_reason is distinct from reason then
      perform erp.raise_err('ERP22','INVALID_STATE','Count attempt UUID already used');
    end if;
    return previous.review;
  end if;
  if reason is null and exists(select 1 from erp.pos_count_attempts where session_id=p_session) then
    perform erp.raise_err('ERP22','INVALID_STATE','Recount reason required');
  end if;
  plan:=erp.pos_cash_count_plan(p_session,t.id,p_counts);
  insert into erp.pos_count_attempts(attempt_uuid,session_id,actor_id,recount_reason,counts,review)
    values(p_attempt,p_session,auth.uid(),reason,p_counts,plan);
  return plan;
end $$;

-- Restrictive policies AND the existing permissive permissions. Only the
-- cashier (or a manager with branch access) awaiting an initial count loses
-- the raw shift payment information. Finance outside that scope is unchanged.
create function erp.pos_hide_uncounted(p_session bigint) returns boolean
language sql stable security definer set search_path to ''
as $$
  select exists(select 1 from public.pos_sessions s
    join public.pos_terminals t on t.id=s.pos_terminal_id
    where s.id=p_session and s.status='OPEN' and auth.uid() is not null
      and (s.cashier_user_id=auth.uid() or
        (erp.has_permission('pos.manage') and erp.can_access_branch(t.branch_id)))
      and not exists(select 1 from erp.pos_count_attempts a where a.session_id=s.id))
$$;
revoke all on function erp.pos_hide_uncounted(bigint) from public, anon, authenticated;
grant execute on function erp.pos_hide_uncounted(bigint) to authenticated;

create policy pos_blind_read_v57 on public.financial_transactions
  as restrictive for select to authenticated using (not erp.pos_hide_uncounted(pos_session_id));
create policy pos_blind_read_v57 on public.payments
  as restrictive for select to authenticated using (not erp.pos_hide_uncounted(pos_session_id));
create policy pos_blind_read_v57 on public.cash_reconciliations
  as restrictive for select to authenticated using (not erp.pos_hide_uncounted(pos_session_id));
-- Line and allocation policies already depend on the authorized parent
-- payment. Additionally require that parent for every SELECT policy.
create policy pos_blind_read_v57 on public.payment_lines
  as restrictive for select to authenticated using
    (exists(select 1 from public.payments p where p.id=payment_lines.payment_id));
create policy pos_blind_read_v57 on public.payment_allocations
  as restrictive for select to authenticated using
    (exists(select 1 from public.payments p where p.id=payment_allocations.payment_id));

-- Direct client writes must not bypass the count/close RPCs. Other cash
-- reconciliations remain governed by the original policies.
create policy pos_close_insert_v57 on public.cash_reconciliations
  as restrictive for insert to authenticated with check (pos_session_id is null);
create policy pos_close_update_v57 on public.cash_reconciliations
  as restrictive for update to authenticated using (pos_session_id is null)
    with check (pos_session_id is null);
create policy pos_close_delete_v57 on public.cash_reconciliations
  as restrictive for delete to authenticated using (pos_session_id is null);

-- Do not show a misleading partial balance if RLS has removed transactions.
create function erp.pos_account_has_hidden_cash(p_account bigint) returns boolean
language sql stable security definer set search_path to ''
as $$
  select exists(select 1 from public.financial_transactions f
    where f.financial_account_id=p_account and erp.pos_hide_uncounted(f.pos_session_id))
$$;
revoke all on function erp.pos_account_has_hidden_cash(bigint) from public, anon, authenticated;
grant execute on function erp.pos_account_has_hidden_cash(bigint) to authenticated;

create or replace view public.v_financial_account_balances with (security_invoker=true) as
  select fa.id as financial_account_id,fa.name,fa.type,fa.branch_id,fa.currency_id,
    cu.code as currency_code,
    coalesce(sum(case t.direction when 'IN' then t.amount else -t.amount end),0::numeric) as balance,
    coalesce(sum(case t.direction when 'IN' then t.amount else null::numeric end),0::numeric) as total_in,
    coalesce(sum(case t.direction when 'OUT' then t.amount else null::numeric end),0::numeric) as total_out,
    max(t.transaction_date) as last_transaction_date,fa.is_active
  from public.financial_accounts fa
  left join public.currencies cu on cu.id=fa.currency_id
  left join public.financial_transactions t on t.financial_account_id=fa.id
  where not erp.pos_account_has_hidden_cash(fa.id)
  group by fa.id,fa.name,fa.type,fa.branch_id,fa.currency_id,cu.code,fa.is_active;

-- Do not treat hidden POS allocations as unpaid debt in this shared view.
create or replace view public.v_open_documents with (security_invoker=true) as
SELECT 'SALE'::text AS doc_type,
    s.id AS doc_id,
    s.invoice_number AS doc_number,
    s.branch_id,
    c.party_id,
    p.name AS party_name,
    s.currency_id,
    s.sale_date AS doc_date,
    s.due_date,
    s.total_amount,
    COALESCE(a.paid, 0::numeric) AS paid_amount,
    s.total_amount - COALESCE(a.paid, 0::numeric) AS remaining_amount,
    s.payment_status,
        CASE
            WHEN s.due_date IS NOT NULL AND s.due_date < CURRENT_DATE THEN CURRENT_DATE - s.due_date
            ELSE 0
        END AS days_overdue
   FROM sales s
     LEFT JOIN customers c ON c.id = s.customer_id
     LEFT JOIN parties p ON p.id = c.party_id
     LEFT JOIN LATERAL ( SELECT sum(pa.settled_amount) AS paid
           FROM payment_allocations pa
             JOIN payments pm ON pm.id = pa.payment_id
          WHERE pa.sale_id = s.id AND (pa.allocation_type::text = ANY (ARRAY['DEBT'::character varying, 'ADVANCE_APPLICATION'::character varying]::text[])) AND pm.status::text = 'POSTED'::text) a ON true
  WHERE s.doc_status::text = 'POSTED'::text AND s.payment_status::text <> 'PAID'::text
    AND NOT erp.pos_hide_uncounted(s.pos_session_id)
UNION ALL
 SELECT 'PURCHASE'::text AS doc_type,
    pi.id AS doc_id,
    COALESCE(pi.invoice_number, pi.id::text::character varying) AS doc_number,
    pi.branch_id,
    sp.party_id,
    p.name AS party_name,
    pi.currency_id,
    pi.invoice_date AS doc_date,
    pi.due_date,
    pi.total_amount,
    COALESCE(a.paid, 0::numeric) AS paid_amount,
    pi.total_amount - COALESCE(a.paid, 0::numeric) AS remaining_amount,
    pi.payment_status,
        CASE
            WHEN pi.due_date IS NOT NULL AND pi.due_date < CURRENT_DATE THEN CURRENT_DATE - pi.due_date
            ELSE 0
        END AS days_overdue
   FROM purchase_invoices pi
     LEFT JOIN suppliers sp ON sp.id = pi.supplier_id
     LEFT JOIN parties p ON p.id = sp.party_id
     LEFT JOIN LATERAL ( SELECT sum(pa.settled_amount) AS paid
           FROM payment_allocations pa
             JOIN payments pm ON pm.id = pa.payment_id
          WHERE pa.purchase_invoice_id = pi.id AND (pa.allocation_type::text = ANY (ARRAY['DEBT'::character varying, 'ADVANCE_APPLICATION'::character varying]::text[])) AND pm.status::text = 'POSTED'::text) a ON true
  WHERE pi.doc_status::text = 'POSTED'::text AND pi.payment_status::text <> 'PAID'::text;

-- Hide direct ledger/journal rows linked to uncounted shift payments.
create function erp.pos_hide_payment_source(p_type text,p_id bigint) returns boolean
language sql stable security definer set search_path to ''
as $$
  select case p_type
    when 'PAYMENT' then exists(select 1 from public.payments p
      where p.id=p_id and erp.pos_hide_uncounted(p.pos_session_id))
    when 'CASH_RECON' then exists(select 1 from public.cash_reconciliations r
      where r.id=p_id and erp.pos_hide_uncounted(r.pos_session_id))
    else false end
$$;
revoke all on function erp.pos_hide_payment_source(text,bigint) from public, anon, authenticated;
grant execute on function erp.pos_hide_payment_source(text,bigint) to authenticated;
create policy pos_blind_read_v57 on public.journal_entries
  as restrictive for select to authenticated using (not erp.pos_hide_payment_source(source_type,source_id));
create policy pos_blind_read_v57 on public.journal_entry_lines
  as restrictive for select to authenticated using
    (exists(select 1 from public.journal_entries j where j.id=journal_entry_lines.journal_entry_id));
create policy pos_blind_read_v57 on public.party_ledger_entries
  as restrictive for select to authenticated using (not erp.pos_hide_payment_source(source_type,source_id));

-- A partial general-ledger balance is not a valid financial statement.
-- The journal RLS above hides the source rows; omit any affected GL account
-- from the shared aggregate while that actor is waiting for a blind count.
create function erp.pos_gl_has_hidden_journal(p_gl bigint) returns boolean
language sql stable security definer set search_path to ''
as $$
  select exists(select 1 from public.journal_entry_lines l
    join public.journal_entries j on j.id=l.journal_entry_id
    where l.gl_account_id=p_gl
      and erp.pos_hide_payment_source(j.source_type,j.source_id))
$$;
revoke all on function erp.pos_gl_has_hidden_journal(bigint) from public, anon, authenticated;
grant execute on function erp.pos_gl_has_hidden_journal(bigint) to authenticated;

create or replace view public.v_account_balances with (security_invoker=true) as
  select a.id as gl_account_id,a.code,a.name,a.account_type,a.normal_balance,a.parent_id,a.is_postable,
    coalesce(sum(l.debit_base),0::numeric) as debit_base,
    coalesce(sum(l.credit_base),0::numeric) as credit_base,
    coalesce(sum(case a.normal_balance when 'DEBIT' then l.debit_base-l.credit_base
      else l.credit_base-l.debit_base end),0::numeric) as balance_base
  from public.gl_accounts a
  left join (public.journal_entry_lines l join public.journal_entries e
    on e.id=l.journal_entry_id and e.status::text=any(array['POSTED','REVERSED']))
    on l.gl_account_id=a.id
  where not erp.pos_gl_has_hidden_journal(a.id)
  group by a.id,a.code,a.name,a.account_type,a.normal_balance,a.parent_id,a.is_postable;

-- These generic ledger views must not report a partial customer balance
-- when blind-count RLS has withheld payment entries. POS uses the
-- separately authorized pos_customer_context company aggregate.
create function erp.pos_party_has_hidden_payment(p_party bigint,p_currency bigint) returns boolean
language sql stable security definer set search_path to ''
as $$
  select exists(select 1 from public.party_ledger_entries l
    where l.party_id=p_party and l.currency_id=p_currency
      and erp.pos_hide_payment_source(l.source_type,l.source_id))
$$;
revoke all on function erp.pos_party_has_hidden_payment(bigint,bigint) from public, anon, authenticated;
grant execute on function erp.pos_party_has_hidden_payment(bigint,bigint) to authenticated;

create or replace view public.v_party_balances with (security_invoker=true) as
  select l.party_id,p.name as party_name,p.party_type,
    exists(select 1 from public.customers c where c.party_id=l.party_id) as is_customer,
    exists(select 1 from public.suppliers s where s.party_id=l.party_id) as is_supplier,
    l.currency_id,cu.code as currency_code,
    sum(l.debit) as total_debit,sum(l.credit) as total_credit,
    sum(l.debit-l.credit) as balance,max(l.entry_date) as last_entry_date
  from public.party_ledger_entries l
  left join public.parties p on p.id=l.party_id
  left join public.currencies cu on cu.id=l.currency_id
  where not erp.pos_party_has_hidden_payment(l.party_id,l.currency_id)
  group by l.party_id,p.name,p.party_type,l.currency_id,cu.code;

create or replace view public.v_party_balances_by_branch with (security_invoker=true) as
  select l.party_id,p.name as party_name,p.party_type,l.currency_id,cu.code as currency_code,
    erp.ledger_entry_branch_id(l.source_type::text,l.source_id) as branch_id,
    sum(l.debit) as total_debit,sum(l.credit) as total_credit,
    sum(l.debit-l.credit) as balance,max(l.entry_date) as last_entry_date,count(*) as entries_count
  from public.party_ledger_entries l
  left join public.parties p on p.id=l.party_id
  left join public.currencies cu on cu.id=l.currency_id
  where not erp.pos_party_has_hidden_payment(l.party_id,l.currency_id)
  group by l.party_id,p.name,p.party_type,l.currency_id,cu.code,
    erp.ledger_entry_branch_id(l.source_type::text,l.source_id);

-- Audit log rows may contain both old and new values, including deleted rows.
-- Fail closed on amount-bearing audit entity types during a blind count. This
-- intentionally pauses those audit records for the affected actor only.
create function erp.pos_has_uncounted_shift() returns boolean
language sql stable security definer set search_path to ''
as $$
  select exists(select 1 from public.pos_sessions s where erp.pos_hide_uncounted(s.id))
$$;
revoke all on function erp.pos_has_uncounted_shift() from public, anon, authenticated;
grant execute on function erp.pos_has_uncounted_shift() to authenticated;
create policy pos_blind_read_v57 on public.audit_logs
  as restrictive for select to authenticated using (
    not (erp.pos_has_uncounted_shift() and entity_type in (
      'payments','payment_lines','payment_allocations','financial_transactions',
      'cash_reconciliations','journal_entries','journal_entry_lines','party_ledger_entries')));

create function public.pos_cash_currencies(p_session bigint)
returns table(account_id bigint,currency_id bigint)
language plpgsql security definer set search_path to ''
as $$
declare t public.pos_terminals;
begin
  perform erp.require_perm(array['reconcile.cash']);
  t:=erp.pos_require_session(p_session,true);
  return query select a.account_id,a.currency_id from erp.pos_cash_accounts_to_count(p_session,t.id) a;
end $$;

-- Existing index forbade a reversal row or fresh reconciliation after reversal.
-- Keep at most one active, original reconciliation per shift/account.
drop index public.ux_cash_recon_session_account;
create unique index ux_cash_recon_session_account on public.cash_reconciliations(pos_session_id,financial_account_id)
  where pos_session_id is not null and reversal_of_id is null and status in ('DRAFT','POSTED');

create function erp.pos_recon_expected_guard_v57() returns trigger
language plpgsql security definer set search_path to ''
as $$
declare s public.pos_sessions; t public.pos_terminals; exp numeric;
begin
  if new.pos_session_id is null then return new; end if;
  -- Reversal is a compensating historical row, not a fresh count. Existing
  -- post protections verify the system context and original reversal link.
  if new.reversal_of_id is not null and erp.sys_active() then return new; end if;
  if tg_op='UPDATE' and old.status='POSTED' and new.status='REVERSED' and erp.sys_active() then return new; end if;
  select * into s from public.pos_sessions where id=new.pos_session_id for update;
  if s.id is null or s.status<>'OPEN' then
    perform erp.raise_err('ERP22','INVALID_STATE','الوردية غير مفتوحة');
  end if;
  -- Do not allow a direct reconciliation write or legacy RPC to serve as
  -- an expected-amount guessing oracle. Only the reviewed close path sets
  -- this transaction marker; restrictive RLS also denies direct client DML.
  if current_setting('erp.pos_close_v57',true) is distinct from s.id::text then
    perform erp.raise_err('ERP22','INVALID_STATE','Use pos_close_shift after recording count');
  end if;
  select * into t from public.pos_terminals where id=s.pos_terminal_id;
  if auth.uid() is not null then
    perform erp.require_perm(array['reconcile.cash']);
    perform erp.require_branch(t.branch_id);
    if s.cashier_user_id is distinct from auth.uid() and not erp.has_permission('pos.manage') then
      perform erp.raise_err('ERP16','PERMISSION_DENIED','هذه الوردية تخص كاشيراً آخر');
    end if;
  end if;
  if not exists(select 1 from erp.pos_cash_accounts_to_count(s.id,t.id) a where a.account_id=new.financial_account_id) then
    perform erp.raise_err('ERP20','ACCOUNT_TYPE_INVALID','Invalid terminal cash account');
  end if;
  exp:=erp.pos_expected_for_account(s.id,new.financial_account_id,new.id);
  if new.expected_amount is distinct from exp or new.difference_amount is distinct from new.counted_amount-exp then
    perform erp.raise_err('ERP22','INVALID_STATE','Expected cash changed; recount');
  end if;
  if new.difference_amount<>0 and nullif(btrim(new.reason),'') is null then
    perform erp.raise_err('ERP22','INVALID_STATE','سبب الفرق مطلوب');
  end if;
  return new;
end $$;
create trigger trg_pos_recon_expected_v57 before insert or update on public.cash_reconciliations
for each row execute function erp.pos_recon_expected_guard_v57();

create function public.pos_close_shift(p_session bigint,p_counts jsonb,p_attempt uuid)
returns jsonb language plpgsql security definer set search_path to ''
as $$
declare t public.pos_terminals; plan jsonb; a jsonb; j jsonb; rid bigint; reason text;
  previous erp.pos_count_attempts;
begin
  perform erp.require_perm(array['reconcile.cash']);
  t:=erp.pos_require_session(p_session,true);
  select * into previous from erp.pos_count_attempts where session_id=p_session order by id desc limit 1;
  if previous.id is null or previous.attempt_uuid is distinct from p_attempt
     or previous.actor_id is distinct from auth.uid() then
    perform erp.raise_err('ERP22','INVALID_STATE','Latest recorded count required');
  end if;
  plan:=erp.pos_cash_count_plan(p_session,t.id,p_counts);
  if plan is distinct from previous.review then
    perform erp.raise_err('ERP22','INVALID_STATE','Count or expected amount changed; record a recount');
  end if;
  perform set_config('erp.pos_close_v57',p_session::text,true);
  -- Recalculate under session row lock. Client expected is only a compare-and-
  -- confirm token; never used as the persisted amount.
  for a in select value from jsonb_array_elements(plan) loop
    select value into j from jsonb_array_elements(p_counts)
      where value->>'currency_id'=a->>'currency_id';
    if (j->>'expected_amount')::numeric is distinct from (a->>'expected_amount')::numeric then
      perform erp.raise_err('ERP22','INVALID_STATE','Expected cash changed; review again');
    end if;
    reason:=nullif(btrim(j->>'reason'),'');
    if (a->>'difference')::numeric<>0 and reason is null then
      perform erp.raise_err('ERP22','INVALID_STATE','سبب الفرق مطلوب');
    end if;
    if exists(select 1 from public.cash_reconciliations r where r.pos_session_id=p_session
       and r.financial_account_id=(a->>'account_id')::bigint and r.status in ('DRAFT','POSTED') and r.reversal_of_id is null) then
      perform erp.raise_err('ERP22','INVALID_STATE','Existing reconciliation must be resolved first');
    end if;
    insert into public.cash_reconciliations(financial_account_id,pos_session_id,count_date,
      expected_amount,counted_amount,difference_amount,reason)
    values((a->>'account_id')::bigint,p_session,now(),(a->>'expected_amount')::numeric,
      (a->>'counted_amount')::numeric,(a->>'difference')::numeric,reason) returning id into rid;
    perform public.post_cash_reconciliation(rid);
    perform set_config('erp.system_post','off',true);
  end loop;
  perform set_config('erp.pos_close_v57',p_session::text,true);
  update public.pos_sessions set status='CLOSED',closed_at=now(),closed_by=auth.uid() where id=p_session;
  perform set_config('erp.pos_close_v57','',true);
  return jsonb_build_object('session_id',p_session,'status','CLOSED','counts',plan);
end $$;

-- Before opening, provide only assigned cash currency identifiers.
create function public.pos_opening_currencies(p_terminal bigint)
returns table(account_id bigint,currency_id bigint)
language plpgsql security definer set search_path to ''
as $$
declare t public.pos_terminals;
begin
  if auth.uid() is null then perform erp.raise_err('ERP16','PERMISSION_DENIED','Authentication required'); end if;
  perform erp.require_perm(array['pos.session']);
  select * into t from public.pos_terminals where id=p_terminal and is_active;
  if t.id is null or not exists(select 1 from public.user_pos_terminals
      where user_id=auth.uid() and pos_terminal_id=t.id) then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','نقطة البيع غير مسندة أو غير فعالة');
  end if;
  perform erp.require_branch(t.branch_id);
  return query select a.account_id,a.currency_id from erp.pos_tender_accounts(t.id) a
    join public.currencies c on c.id=a.currency_id where a.account_type='CASH'
    order by c.is_base desc,a.currency_id;
end $$;

-- Keep draft mutations atomic even if a REST client tries direct table DML.
-- Posting/settlement from existing trusted routines must still be able to
-- update costs, tax and payment status.
create function erp.pos_draft_guard_v57() returns trigger
language plpgsql security definer set search_path to ''
as $$
declare s public.sales; u uuid; v_channel text;
begin
  if auth.uid() is null or erp.sys_active() then
    if tg_op='DELETE' then return old; else return new; end if;
  end if;
  if tg_table_name='sales' then
    if tg_op='DELETE' then u:=old.uuid; v_channel:=old.channel;
    else u:=new.uuid; v_channel:=new.channel; end if;
    if tg_op='UPDATE' and (old.channel='POS' or new.channel='POS') and
       (new.uuid is distinct from old.uuid or new.channel is distinct from old.channel or
        new.pos_session_id is distinct from old.pos_session_id or new.branch_id is distinct from old.branch_id or
        new.pos_terminal_id is distinct from old.pos_terminal_id or new.created_by is distinct from old.created_by) then
      perform erp.raise_err('ERP01','DOC_LOCKED','POS draft scope is immutable');
    end if;
  else
    if tg_op='UPDATE' and new.sale_id is distinct from old.sale_id then
      perform erp.raise_err('ERP18','DOC_LINK_MISMATCH','Sale line identity is immutable');
    end if;
    select * into s from public.sales where id=case when tg_op='DELETE' then old.sale_id else new.sale_id end;
    u:=s.uuid; v_channel:=s.channel;
  end if;
  if v_channel='POS' and current_setting('erp.pos_draft_v57',true) is distinct from u::text then
    perform erp.raise_err('ERP22','INVALID_STATE','Use POS draft RPC');
  end if;
  if tg_op='DELETE' then return old; else return new; end if;
end $$;
create trigger trg_pos_draft_v57 before insert or update or delete on public.sales
for each row execute function erp.pos_draft_guard_v57();
create trigger trg_pos_draft_v57 before insert or update or delete on public.sale_items
for each row execute function erp.pos_draft_guard_v57();

create function erp.pos_require_draft(p_session bigint,p_uuid uuid) returns public.sales
language plpgsql security definer set search_path to ''
as $$
declare t public.pos_terminals; s public.sales;
begin
  perform erp.require_perm(array['sales.create']);
  t:=erp.pos_require_session(p_session,false);
  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended('pos-sale:'||p_uuid::text,0));
  select * into s from public.sales where uuid=p_uuid for update;
  if s.id is null or s.created_by is distinct from auth.uid() or s.branch_id<>t.branch_id
      or s.pos_session_id is distinct from p_session or s.pos_terminal_id is distinct from t.id or s.channel<>'POS' then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','Invalid draft identity');
  end if;
  if s.doc_status<>'DRAFT' then perform erp.raise_err('ERP01','DOC_LOCKED','Draft is locked'); end if;
  return s;
end $$;

create function public.pos_read_draft(p_session bigint,p_uuid uuid) returns jsonb
language plpgsql security definer set search_path to ''
as $$
declare s public.sales;
begin
  s:=erp.pos_require_draft(p_session,p_uuid);
  return erp.pos_sale_snapshot(s.id);
end $$;

create function public.pos_discard_draft(p_session bigint,p_uuid uuid) returns void
language plpgsql security definer set search_path to ''
as $$
declare s public.sales;
begin
  s:=erp.pos_require_draft(p_session,p_uuid);
  perform set_config('erp.pos_draft_v57',p_uuid::text,true);
  delete from public.sale_items where sale_id=s.id;
  delete from public.sales where id=s.id;
  perform set_config('erp.pos_draft_v57','',true);
end $$;

create function public.pos_refresh_draft_prices(p_session bigint,p_uuid uuid) returns jsonb
language plpgsql security definer set search_path to ''
as $$
declare s public.sales; warnings jsonb; snapshot jsonb; recalc jsonb;
begin
  s:=erp.pos_require_draft(p_session,p_uuid);
  perform set_config('erp.pos_draft_v57',p_uuid::text,true);
  warnings:=public.refresh_draft_line_prices(s.id,null);
  snapshot:=erp.pos_sale_snapshot(s.id);
  recalc:=public.pos_save_draft(p_session,p_uuid,snapshot,snapshot->'items');
  return jsonb_build_object('refresh',warnings,'draft',recalc);
end $$;

-- Payment methods and currencies are never added together for display.
create function public.pos_shift_summary(p_session bigint) returns jsonb
language plpgsql security definer set search_path to ''
as $$
declare t public.pos_terminals; v_sales bigint; v_held bigint; v_pay jsonb; v_total jsonb;
begin
  perform erp.require_perm(array['reconcile.cash']);
  t:=erp.pos_require_session(p_session,true);
  select count(*) into v_sales from public.sales where pos_session_id=p_session and doc_status='POSTED';
  select count(*) into v_held from public.sales where pos_session_id=p_session and doc_status='DRAFT';
  -- Withhold amounts until a durable count has been recorded.
  if not exists(select 1 from erp.pos_count_attempts where session_id=p_session) then
    return jsonb_build_object('invoice_count',v_sales,'held_count',v_held,
      'sales',null,'tenders',null,'count_recorded',false);
  end if;
  select coalesce(jsonb_agg(to_jsonb(k)),'[]'::jsonb) into v_pay from (
    select l.currency_id,l.payment_method,sum(case when l.direction='IN' then l.amount else -l.amount end)::text as amount
      from public.payment_lines l join public.payments p on p.id=l.payment_id
      where p.pos_session_id=p_session and p.status='POSTED' and p.payment_context='SALE_RECEIPT'
      group by l.currency_id,l.payment_method order by l.currency_id,l.payment_method
  ) k;
  select coalesce(jsonb_agg(to_jsonb(k)),'[]'::jsonb) into v_total from (
    select currency_id,sum(total_amount)::text as amount from public.sales
      where pos_session_id=p_session and doc_status='POSTED' group by currency_id order by currency_id
  ) k;
  return jsonb_build_object('invoice_count',v_sales,'held_count',v_held,'sales',v_total,'tenders',v_pay,'count_recorded',true);
end $$;

create function public.pos_reverse_reconciliation(p_id bigint,p_reason text) returns jsonb
language plpgsql security definer set search_path to ''
as $$
declare v_branch bigint;
begin
  if auth.uid() is null or nullif(btrim(p_reason),'') is null then
    perform erp.raise_err('ERP22','INVALID_STATE','سبب العكس مطلوب');
  end if;
  select t.branch_id into v_branch from public.cash_reconciliations r
    join public.pos_sessions s on s.id=r.pos_session_id
    join public.pos_terminals t on t.id=s.pos_terminal_id where r.id=p_id;
  if v_branch is null then perform erp.raise_err('ERP22','INVALID_STATE','Invalid POS reconciliation'); end if;
  perform erp.require_branch(v_branch);
  return public.reverse_cash_reconciliation(p_id,p_reason);
end $$;

-- Bounded, terminal-scoped catalog lookup. Never return cost fields.
create function public.pos_catalog_lookup(p_session bigint,p_list bigint,p_query text default '',
  p_barcode boolean default false,p_available boolean default true,
  p_category bigint default null,p_color text default null,p_size text default null,
  p_offset integer default 0,p_product bigint default null,p_invoice_currency bigint default null)
returns table(variant_id bigint,product_id bigint,product_name text,sku text,color_name text,
  size_name text,warehouse_id bigint,available text,unit_price text,currency_id bigint,image_url text)
language plpgsql security definer set search_path to ''
as $$
declare t public.pos_terminals; v_currency bigint; v_invoice_currency bigint; v_rate numeric;
begin
  perform erp.require_perm(array['sales.create']);
  t:=erp.pos_require_session(p_session,false);
  select l.currency_id into v_currency from public.price_lists l where l.id=p_list and l.is_active
    and exists(select 1 from erp.allowed_price_list_ids(t.branch_id,t.id) a(id) where a.id=l.id);
  if v_currency is null then
    perform erp.raise_err('ERP23','PRICE_LIST_NOT_ALLOWED','قائمة الأسعار غير مسموحة');
  end if;
  if not exists(select 1 from public.warehouses w where w.id=t.default_warehouse_id
      and w.branch_id=t.branch_id and w.is_sellable and w.is_active) then
    perform erp.raise_err('ERP11','WAREHOUSE_NOT_ALLOWED','Invalid POS warehouse');
  end if;
  perform erp.require_warehouse(t.default_warehouse_id);
  v_invoice_currency:=coalesce(p_invoice_currency,v_currency);
  if not exists(select 1 from public.currencies c where c.id=v_invoice_currency and c.is_active) then
    perform erp.raise_err('ERP10','CURRENCY_MISMATCH','Invalid invoice currency');
  end if;
  if v_invoice_currency<>v_currency then
    v_rate:=(erp.fx_operational_conversion(v_currency,v_invoice_currency,now(),t.branch_id,'PRICE')->>'rate')::numeric;
  end if;
  return query
    select v.id,p.id,p.name::text,v.sku::text,c.name::text,z.name::text,t.default_warehouse_id,
      (coalesce(b.quantity_on_hand,0)-coalesce(b.quantity_reserved,0))::text,
      (case when q.amount is null then null when v_rate is null then round(q.amount,4)
        else round(erp.round_currency(round(q.amount,4)*v_rate,v_invoice_currency),4) end)::text,v_invoice_currency,
      (select im.image_url::text from public.product_images im where im.product_id=p.id
        order by im.is_primary desc,im.sort_order,im.id limit 1)
    from public.product_variants v join public.products p on p.id=v.product_id
    left join public.product_colors c on c.id=v.product_color_id
    left join public.sizes z on z.id=v.size_id
    left join public.inventory_balances b on b.variant_id=v.id and b.warehouse_id=t.default_warehouse_id
    left join lateral public.resolve_price_detail(v.id,p_list,v_currency,now()) q on true
    where p.status='published' and v.is_active
      and (p_product is null or p.id=p_product)
      and (not p_available or coalesce(b.quantity_on_hand,0)>coalesce(b.quantity_reserved,0))
      and (p_category is null or exists(select 1 from public.product_categories pc
        where pc.product_id=p.id and pc.category_id=p_category))
      and (p_color is null or c.name=p_color) and (p_size is null or z.name=p_size)
      and (case when p_barcode then exists(select 1 from public.barcodes bc
         where bc.variant_id=v.id and bc.is_active and bc.barcode=p_query)
       else coalesce(p_query,'')='' or position(lower(p_query) in lower(p.name))>0
         or position(lower(p_query) in lower(v.sku))>0
         or exists(select 1 from public.barcodes bc
           where bc.variant_id=v.id and bc.is_active and bc.barcode=p_query) end)
    order by p.name,v.id limit 60 offset greatest(0,least(coalesce(p_offset,0),10000));
end $$;

-- Independent facets use the same permitted list and terminal warehouse as
-- catalog lookup but never the current search, selected facets or page.
create function public.pos_catalog_facets(p_session bigint,p_list bigint)
returns jsonb language plpgsql security definer set search_path to ''
as $$
declare t public.pos_terminals; result jsonb;
begin
  perform erp.require_perm(array['sales.create']);
  t:=erp.pos_require_session(p_session,false);
  if not exists(select 1 from public.price_lists l where l.id=p_list and l.is_active
    and exists(select 1 from erp.allowed_price_list_ids(t.branch_id,t.id) a(id) where a.id=l.id)) then
    perform erp.raise_err('ERP23','PRICE_LIST_NOT_ALLOWED','قائمة الأسعار غير مسموحة');
  end if;
  if not exists(select 1 from public.warehouses w where w.id=t.default_warehouse_id
    and w.branch_id=t.branch_id and w.is_sellable and w.is_active) then
    perform erp.raise_err('ERP11','WAREHOUSE_NOT_ALLOWED','Invalid POS warehouse');
  end if;
  perform erp.require_warehouse(t.default_warehouse_id);
  with variants as materialized (
    select p.id product_id,c.name::text color,z.name::text size
      from public.product_variants v join public.products p on p.id=v.product_id
      left join public.product_colors c on c.id=v.product_color_id
      left join public.sizes z on z.id=v.size_id
      where p.status='published' and v.is_active
  )
  select jsonb_build_object(
    'colors',coalesce((select jsonb_agg(color order by color)
      from (select distinct color from variants where color is not null) x),'[]'::jsonb),
    'sizes',coalesce((select jsonb_agg(size order by size)
      from (select distinct size from variants where size is not null) x),'[]'::jsonb),
    'category_ids',coalesce((select jsonb_agg(category_id order by category_id)
      from (select distinct pc.category_id from public.product_categories pc
        join variants v on v.product_id=pc.product_id) x),'[]'::jsonb))
    into result;
  return result;
end $$;

create function public.pos_held_drafts(p_session bigint)
returns table(uuid uuid,invoice_number text,updated_at timestamptz,customer_name text,
  piece_count text,total_amount text,currency_id bigint,cashier text)
language plpgsql security definer set search_path to ''
as $$
declare t public.pos_terminals;
begin
  perform erp.require_perm(array['sales.create']);
  t:=erp.pos_require_session(p_session,false);
  return query select s.uuid,s.invoice_number::text,s.updated_at,p.name::text,
    coalesce((select sum(i.quantity) from public.sale_items i where i.sale_id=s.id),0)::text,
    s.total_amount::text,s.currency_id,coalesce(vs.cashier_username::text,s.created_by::text)
    from public.sales s left join public.v_pos_session_summary vs on vs.pos_session_id=s.pos_session_id left join public.customers c on c.id=s.customer_id
    left join public.parties p on p.id=c.party_id
    where s.pos_session_id=p_session and s.doc_status='DRAFT' and s.created_by=auth.uid()
    order by s.updated_at desc;
end $$;

revoke all on function public.pos_catalog_lookup(bigint,bigint,text,boolean,boolean,bigint,text,text,integer,bigint,bigint) from public, anon, authenticated;
grant execute on function public.pos_catalog_lookup(bigint,bigint,text,boolean,boolean,bigint,text,text,integer,bigint,bigint) to authenticated;
revoke all on function public.pos_held_drafts(bigint) from public, anon, authenticated;
grant execute on function public.pos_held_drafts(bigint) to authenticated;

create function public.pos_customer_search(p_session bigint,p_query text default '',p_offset integer default 0)
returns table(id bigint,name text,phone text,default_price_list_id bigint)
language plpgsql security definer set search_path to ''
as $$
declare t public.pos_terminals;
begin
  perform erp.require_perm(array['sales.create']);
  t:=erp.pos_require_session(p_session,false);
  return query select c.id,p.name::text,p.phone::text,c.default_price_list_id
    from public.customers c join public.parties p on p.id=c.party_id
    where c.is_active and p.is_active and (
      coalesce(p_query,'')='' or position(lower(p_query) in lower(p.name))>0
      or position(p_query in coalesce(p.phone,''))>0)
    order by p.name,c.id limit 60 offset greatest(0,least(coalesce(p_offset,0),10000));
end $$;

create function public.pos_sale_policy(p_session bigint)
returns jsonb language plpgsql security definer set search_path to ''
as $$
declare t public.pos_terminals;
begin
  perform erp.require_perm(array['sales.create']);
  t:=erp.pos_require_session(p_session,false);
  return jsonb_build_object('discount_cap_percent',erp.discount_cap_percent(t.branch_id)::text,
    'exceptional',erp.has_permission('discount.exceptional'));
end $$;

create function public.pos_customer_context(p_session bigint,p_customer bigint,p_currency bigint)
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

create function public.pos_reconciliations(p_branch bigint)
returns table(id bigint,session_id bigint,currency_id bigint,count_date timestamptz,
  expected_amount text,counted_amount text,difference_amount text,status text,reason text,reversal_of_id bigint)
language plpgsql security definer set search_path to ''
as $$
begin
  if auth.uid() is null or not (erp.has_permission('accounting.post') or
       (erp.has_permission('reconcile.cash') and erp.has_permission('pos.manage'))) then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','Reconciliation reversal permission required');
  end if;
  perform erp.require_branch(p_branch);
  return query select r.id,r.pos_session_id,a.currency_id,r.count_date,r.expected_amount::text,
    r.counted_amount::text,r.difference_amount::text,r.status::text,r.reason,r.reversal_of_id
    from public.cash_reconciliations r join public.pos_sessions s on s.id=r.pos_session_id
    join public.pos_terminals t on t.id=s.pos_terminal_id and t.branch_id=p_branch
    join public.financial_accounts a on a.id=r.financial_account_id
    where s.status='CLOSED'
    order by r.count_date desc,r.id desc limit 100;
end $$;

revoke all on function public.pos_customer_search(bigint,text,integer) from public, anon, authenticated;
grant execute on function public.pos_customer_search(bigint,text,integer) to authenticated;
revoke all on function public.pos_sale_policy(bigint) from public, anon, authenticated;
grant execute on function public.pos_sale_policy(bigint) to authenticated;
revoke all on function public.pos_customer_context(bigint,bigint,bigint) from public, anon, authenticated;
grant execute on function public.pos_customer_context(bigint,bigint,bigint) to authenticated;
revoke all on function public.pos_reconciliations(bigint) from public, anon, authenticated;
grant execute on function public.pos_reconciliations(bigint) to authenticated;

-- Private helper functions must not be invocable via Data API or SQL by app roles.

revoke all on function erp.pos_require_session(bigint,boolean) from public, anon, authenticated;
revoke all on function erp.pos_tender_accounts(bigint) from public, anon, authenticated;
revoke all on function public.pos_payment_accounts(bigint) from public, anon, authenticated;
grant execute on function public.pos_payment_accounts(bigint) to authenticated;
revoke all on function erp.pos_number(text,boolean) from public, anon, authenticated;
revoke all on function public.pos_open_shift(uuid,bigint,jsonb) from public, anon, authenticated;
grant execute on function public.pos_open_shift(uuid,bigint,jsonb) to authenticated;
revoke all on function erp.pos_shift_guard_v57() from public, anon, authenticated;
revoke all on function erp.pos_opening_guard_v57() from public, anon, authenticated;
revoke all on function erp.pos_ledger_lock_v57() from public, anon, authenticated;
revoke all on function erp.pos_sale_snapshot(bigint) from public, anon, authenticated;
revoke all on function public.pos_save_draft(bigint,uuid,jsonb,jsonb) from public, anon, authenticated;
grant execute on function public.pos_save_draft(bigint,uuid,jsonb,jsonb) to authenticated;
revoke all on function erp.pos_sale_post_guard_v57() from public, anon, authenticated;
revoke all on function erp.pos_expected_for_account(bigint,bigint,bigint) from public, anon, authenticated;
revoke all on function erp.pos_plan_payment(bigint,bigint,bigint,jsonb,jsonb,timestamptz) from public, anon, authenticated;
revoke all on function public.pos_payment_preview(bigint,bigint,jsonb,jsonb,uuid) from public, anon, authenticated;
grant execute on function public.pos_payment_preview(bigint,bigint,jsonb,jsonb,uuid) to authenticated;
revoke all on function public.pos_checkout_status(uuid) from public, anon, authenticated;
grant execute on function public.pos_checkout_status(uuid) to authenticated;
revoke all on function public.pos_checkout(bigint,uuid,jsonb,jsonb,jsonb,jsonb,numeric,boolean,jsonb) from public, anon, authenticated;
grant execute on function public.pos_checkout(bigint,uuid,jsonb,jsonb,jsonb,jsonb,numeric,boolean,jsonb) to authenticated;
revoke all on function erp.pos_cash_accounts_to_count(bigint,bigint) from public, anon, authenticated;
revoke all on function erp.pos_cash_count_plan(bigint,bigint,jsonb) from public, anon, authenticated;
revoke all on function public.pos_expected_cash(bigint,jsonb,uuid,text) from public, anon, authenticated;
grant execute on function public.pos_expected_cash(bigint,jsonb,uuid,text) to authenticated;
revoke all on function public.pos_cash_currencies(bigint) from public, anon, authenticated;
grant execute on function public.pos_cash_currencies(bigint) to authenticated;
revoke all on function erp.pos_recon_expected_guard_v57() from public, anon, authenticated;
revoke all on function public.pos_close_shift(bigint,jsonb,uuid) from public, anon, authenticated;
grant execute on function public.pos_close_shift(bigint,jsonb,uuid) to authenticated;
revoke all on function public.pos_opening_currencies(bigint) from public, anon, authenticated;
grant execute on function public.pos_opening_currencies(bigint) to authenticated;
revoke all on function erp.pos_draft_guard_v57() from public, anon, authenticated;
revoke all on function erp.pos_require_draft(bigint,uuid) from public, anon, authenticated;
revoke all on function public.pos_read_draft(bigint,uuid) from public, anon, authenticated;
grant execute on function public.pos_read_draft(bigint,uuid) to authenticated;
revoke all on function public.pos_discard_draft(bigint,uuid) from public, anon, authenticated;
grant execute on function public.pos_discard_draft(bigint,uuid) to authenticated;
revoke all on function public.pos_refresh_draft_prices(bigint,uuid) from public, anon, authenticated;
grant execute on function public.pos_refresh_draft_prices(bigint,uuid) to authenticated;
revoke all on function public.pos_shift_summary(bigint) from public, anon, authenticated;
grant execute on function public.pos_shift_summary(bigint) to authenticated;
revoke all on function public.pos_reverse_reconciliation(bigint,text) from public, anon, authenticated;
grant execute on function public.pos_reverse_reconciliation(bigint,text) to authenticated;

revoke all on function public.pos_catalog_facets(bigint,bigint) from public, anon, authenticated;
grant execute on function public.pos_catalog_facets(bigint,bigint) to authenticated;
revoke all on function public.pos_remaining_tender(bigint,uuid,jsonb,bigint,text) from public, anon, authenticated;
grant execute on function public.pos_remaining_tender(bigint,uuid,jsonb,bigint,text) to authenticated;

commit;
