-- C2: pending migration 80. Owner authorization required for durable installation.
begin;

create table erp.pos_collection_requests (
  actor uuid not null,
  request_id uuid not null,
  branch_id bigint not null references public.branches(id),
  pos_session_id bigint not null references public.pos_sessions(id),
  payment_id bigint unique references public.payments(id),
  request jsonb not null,
  response jsonb not null,
  created_at timestamptz not null default now(),
  primary key(actor,request_id),
  check (payment_id is not null or response->>'status'='CANCELLED')
);
alter table erp.pos_collection_requests enable row level security;
revoke all on erp.pos_collection_requests from public,anon,authenticated;

-- Lock sale rows for ordinary payment, advance application, and sale refund.
-- Their existing posting core rechecks doc_due_paid *after* obtaining locks.
create function erp.pos_lock_payment_sales(p_payment bigint) returns void
language plpgsql security definer set search_path to '' as $$
begin
  perform s.id from public.sales s where s.id in (
    select a.sale_id from public.payment_allocations a
      where a.payment_id=p_payment and a.sale_id is not null
    union
    select r.sale_id from public.payment_allocations a join public.sales_returns r on r.id=a.sales_return_id
      where a.payment_id=p_payment
  ) order by s.id for update;
end $$;
revoke all on function erp.pos_lock_payment_sales(bigint) from public,anon,authenticated;

-- Guard against changes by a parallel backend implementer. Preserve existing
-- accounting and ACLs; add only the common, sorted sale lock before cash work.
do $patch$
declare src text; anchor text; addition text;
begin
  src:=pg_get_functiondef('erp.post_payment_core(bigint)'::regprocedure);
  anchor:='  perform erp.assert_session_open(pay.pos_session_id);';
  addition:='  perform erp.pos_lock_payment_sales(pay.id);'||chr(10);
  if length(src)-length(replace(src,anchor,''))<>length(anchor)
     or strpos(src,'erp.pos_lock_payment_sales')>0 then
    raise exception '80 payment core drift: review before installation';
  end if;
  execute replace(src,anchor,addition||anchor);
  src:=pg_get_functiondef('public.reverse_payment(bigint,text)'::regprocedure);
  anchor:='  v_session := erp.pos_lock_open_ledger_session(pay.pos_session_id);';
  if length(src)-length(replace(src,anchor,''))<>length(anchor)
     or strpos(src,'erp.pos_lock_payment_sales')>0 then
    raise exception '80 reverse payment drift: review before installation';
  end if;
  execute replace(src,anchor,addition||anchor);
end $patch$;

-- Read-only preflight (no session row lock before sale rows are locked).
create function erp.pos_collection_scope(p_session bigint) returns public.pos_terminals
language plpgsql stable security definer set search_path to '' as $$
declare s public.pos_sessions; t public.pos_terminals;
begin
  if auth.uid() is null or not erp.has_permission('pos.session') or not erp.has_permission('finance.payments') then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','Collection requires POS and payment permission');
  end if;
  select * into s from public.pos_sessions where id=p_session;
  if s.id is null or s.cashier_user_id is distinct from auth.uid() then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','Collection requires own shift');
  end if;
  if s.status<>'OPEN' then perform erp.raise_err('ERP22','INVALID_STATE','Shift is not open'); end if;
  select * into t from public.pos_terminals where id=s.pos_terminal_id and is_active;
  if t.id is null or not erp.can_access_branch(t.branch_id,true)
    or not exists(select 1 from public.user_pos_terminals a where a.user_id=auth.uid() and a.pos_terminal_id=t.id) then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','Collection requires operating assigned terminal');
  end if;
  return t;
end $$;

-- Eligible = actual remaining from canonical posting contract, not the
-- historical v_open_documents projection (N-06). OPEN POS invoices excluded
-- entirely: do not infer payment totals during a cashier's blind count.
create function erp.pos_collection_debts(p_branch bigint,p_customer bigint,p_currency bigint default null)
returns table(sale_id bigint,invoice_number text,currency_id bigint,remaining numeric,due_date date,sale_date timestamptz)
language sql stable security definer set search_path to '' as $$
  select s.id,s.invoice_number::text,s.currency_id,d.o_due-d.o_paid,s.due_date,s.sale_date
  from public.sales s
  cross join lateral erp.doc_due_paid('SALE',s.id) d
  where s.branch_id=p_branch and s.customer_id=p_customer and s.doc_status='POSTED'
    and (p_currency is null or s.currency_id=p_currency)
    and (s.pos_session_id is null or exists(select 1 from public.pos_sessions ps where ps.id=s.pos_session_id and ps.status='CLOSED'))
    and d.o_cur=s.currency_id and d.o_due>d.o_paid
$$;
revoke all on function erp.pos_collection_scope(bigint),erp.pos_collection_debts(bigint,bigint,bigint)
  from public,anon,authenticated;

create function public.pos_collection_customers(p_session bigint,p_search text default '',p_offset integer default 0)
returns jsonb language plpgsql stable security definer set search_path to '' as $$
declare t public.pos_terminals; result jsonb; q text:=lower(btrim(coalesce(p_search,'')));
begin
  t:=erp.pos_collection_scope(p_session);
  if p_offset is null or p_offset not between 0 and 10000 or length(q)>100 then
    perform erp.raise_err('ERP22','INVALID_STATE','Invalid customer search');
  end if;
  with matches as (
    select c.id,p.name::text name
    from public.customers c join public.parties p on p.id=c.party_id
    where c.is_active and p.is_active
      and (q='' or strpos(lower(p.name),q)>0 or strpos(coalesce(p.phone,''),q)>0)
      and exists(select 1 from erp.pos_collection_debts(t.branch_id,c.id))
    order by lower(p.name),c.id limit 31 offset p_offset
  ), numbered as (
    select *,row_number() over(order by lower(name),id) position from matches
  )
  select jsonb_build_object('session_id',p_session,'branch_id',t.branch_id,
    'rows',coalesce(jsonb_agg(to_jsonb(n)-'position' order by position) filter(where position<=30),'[]'::jsonb),
    'has_more',count(*)>30) into result from numbered n;
  return result;
end $$;

create function public.pos_collection_context(p_session bigint,p_customer bigint)
returns jsonb language plpgsql stable security definer set search_path to '' as $$
declare t public.pos_terminals; customer_name text; result jsonb;
begin
  t:=erp.pos_collection_scope(p_session);
  select p.name into customer_name from public.customers c join public.parties p on p.id=c.party_id
    where c.id=p_customer and c.is_active and p.is_active
      and exists(select 1 from public.sales s where s.customer_id=p_customer and s.branch_id=t.branch_id
        and s.doc_status='POSTED' and (s.pos_session_id is null or exists(select 1 from public.pos_sessions ps
          where ps.id=s.pos_session_id and ps.status='CLOSED')));
  if customer_name is null then perform erp.raise_err('ERP22','INVALID_STATE','Customer unavailable'); end if;
  with debts as (
    select d.currency_id,sum(d.remaining)::text amount from erp.pos_collection_debts(t.branch_id,p_customer) d
    group by d.currency_id
  ), items as (
    select d.currency_id,d.amount,c.code::text currency_code,c.decimal_places,
      coalesce((select jsonb_agg(jsonb_build_object('id',a.account_id,'name',a.account_name) order by a.account_id)
        from erp.pos_tender_accounts(t.id) a where a.account_type='CASH' and a.currency_id=d.currency_id),'[]'::jsonb) accounts
    from debts d join public.currencies c on c.id=d.currency_id
  )
  select jsonb_build_object('session_id',p_session,'branch_id',t.branch_id,'customer_id',p_customer,
    'customer_name',customer_name,'currencies',coalesce(jsonb_agg(to_jsonb(items) order by currency_id),'[]'::jsonb))
    into result from items;
  return result;
end $$;

create function erp.pos_collection_reply(p_row erp.pos_collection_requests) returns jsonb
language plpgsql stable security definer set search_path to '' as $$
declare current_status text;
begin
  if auth.uid() is distinct from p_row.actor or not erp.can_access_branch(p_row.branch_id,true) then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','Collection branch unavailable');
  end if;
  if p_row.payment_id is null then return p_row.response; end if;
  select p.status into current_status from public.payments p where p.id=p_row.payment_id;
  if current_status is distinct from 'POSTED' then
    -- Never allow a reversed or otherwise non-posted voucher to be repeated.
    return p_row.response||jsonb_build_object('status',coalesce(current_status,'UNKNOWN'));
  end if;
  return p_row.response;
end $$;
revoke all on function erp.pos_collection_reply(erp.pos_collection_requests) from public,anon,authenticated;

create function public.pos_collection_status(p_request_id uuid) returns jsonb
language plpgsql security definer set search_path to '' as $$
declare actor_id uuid:=auth.uid(); existing erp.pos_collection_requests;
begin
  if actor_id is null or not erp.has_permission('pos.session') or not erp.has_permission('finance.payments') then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','Collection unavailable');
  end if;
  if p_request_id is null then perform erp.raise_err('ERP22','INVALID_STATE','Missing request UUID'); end if;
  perform pg_advisory_xact_lock(hashtextextended('pos-collection:'||actor_id::text||':'||p_request_id::text,0));
  select * into existing from erp.pos_collection_requests r where r.actor=actor_id and r.request_id=p_request_id;
  if not found then return jsonb_build_object('status','NOT_FOUND','request_id',p_request_id); end if;
  return erp.pos_collection_reply(existing);
end $$;

create function public.pos_post_collection(p_request jsonb) returns jsonb
language plpgsql security definer set search_path to '' as $$
<<req>>
declare
  actor_id uuid:=auth.uid(); request_id uuid; session_id bigint; customer_id bigint; currency_id bigint; account_id bigint;
  amount numeric; remaining numeric; take numeric; t public.pos_terminals; t_locked public.pos_terminals;
  existing erp.pos_collection_requests; customer_party bigint; customer_name text; cur public.currencies;
  locked_ids bigint[]:='{}'; row_id bigint; rec record;
  payment_id bigint; line_id bigint; result jsonb; receipt jsonb; allocation_rows jsonb:='[]'::jsonb;
  payment_at timestamptz:=now(); reference text;
begin
  if actor_id is null or not erp.has_permission('pos.session') or not erp.has_permission('finance.payments') then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','Collection unavailable');
  end if;
  if jsonb_typeof(p_request) is distinct from 'object'
    or p_request-array['request_id','session_id','customer_id','currency_id','account_id','amount']<>'{}'::jsonb
    or jsonb_typeof(p_request->'amount') is distinct from 'string' then
    perform erp.raise_err('ERP22','INVALID_STATE','Invalid collection request');
  end if;
  request_id:=(p_request->>'request_id')::uuid;
  session_id:=(p_request->>'session_id')::bigint;
  customer_id:=(p_request->>'customer_id')::bigint;
  currency_id:=(p_request->>'currency_id')::bigint;
  account_id:=(p_request->>'account_id')::bigint;
  amount:=erp.pos_number(p_request->>'amount',false);
  if request_id is null or session_id is null or customer_id is null or currency_id is null or account_id is null then
    perform erp.raise_err('ERP22','INVALID_STATE','Missing collection identity');
  end if;
  perform pg_advisory_xact_lock(hashtextextended('pos-collection:'||actor_id::text||':'||request_id::text,0));
  select * into existing from erp.pos_collection_requests r
    where r.actor=actor_id and r.request_id=req.request_id;
  if found then
    if existing.request is distinct from p_request then
      perform erp.raise_err('ERP22','INVALID_STATE','Request UUID used with another payload');
    end if;
    return erp.pos_collection_reply(existing);
  end if;
  t:=erp.pos_collection_scope(session_id);
  select c.party_id,p.name into customer_party,customer_name
    from public.customers c join public.parties p on p.id=c.party_id
    where c.id=req.customer_id and c.is_active and p.is_active;
  if customer_party is null then perform erp.raise_err('ERP22','INVALID_STATE','Customer unavailable'); end if;
  select * into cur from public.currencies c where c.id=currency_id and c.is_active;
  if cur.id is null or erp.round_currency(amount,currency_id)<>amount then
    perform erp.raise_err('ERP22','INVALID_STATE','Invalid native currency amount');
  end if;

  -- Do not invert the return path (sale row -> session row). Only IDs
  -- actually locked are eligible in this request, then re-read exact due.
  for row_id in select s.id from public.sales s
    where s.id in (select d.sale_id from erp.pos_collection_debts(t.branch_id,req.customer_id,req.currency_id) d)
    order by s.id for update
  loop locked_ids:=array_append(locked_ids,row_id); end loop;
  t_locked:=erp.pos_require_session(session_id,false);
  if t_locked.id is distinct from t.id or t_locked.branch_id is distinct from t.branch_id
    or not exists(select 1 from erp.pos_tender_accounts(t.id) a
      where a.account_id=req.account_id and a.currency_id=req.currency_id and a.account_type='CASH') then
    perform erp.raise_err('ERP22','INVALID_STATE','Cashbox or currency unavailable in this shift');
  end if;
  perform erp.assert_period_open(erp.local_date(payment_at));
  if amount>(select coalesce(sum(d.remaining),0) from erp.pos_collection_debts(t.branch_id,req.customer_id,req.currency_id) d
    where d.sale_id=any(locked_ids)) then
    perform erp.raise_err('ERP22','INVALID_STATE','Collection exceeds eligible outstanding debt');
  end if;

  reference:='POS-COL-'||request_id::text;
  insert into public.payments(branch_id,party_id,pos_session_id,payment_type,payment_context,payment_date,status,reference_number)
    values(t.branch_id,customer_party,session_id,'CUSTOMER_RECEIPT','REGULAR_PAYMENT',payment_at,'DRAFT',reference)
    returning id into payment_id;
  insert into public.payment_lines(payment_id,financial_account_id,currency_id,amount,direction,line_type,payment_method)
    values(payment_id,account_id,currency_id,amount,'IN','PAYMENT','CASH') returning id into line_id;
  remaining:=amount;
  for rec in select d.* from erp.pos_collection_debts(t.branch_id,req.customer_id,req.currency_id) d
    where d.sale_id=any(locked_ids)
    order by d.due_date asc nulls last,d.sale_date,d.sale_id
  loop
    exit when remaining=0;
    take:=least(rec.remaining,remaining);
    if erp.round_currency(take,currency_id)<>take then
      perform erp.raise_err('ERP22','INVALID_STATE','Outstanding debt is not rounded to native currency');
    end if;
    insert into public.payment_allocations(payment_id,payment_line_id,party_id,sale_id,debt_currency_id,source_currency_id,
      settled_amount,source_amount,allocation_type)
      values(payment_id,line_id,customer_party,rec.sale_id,currency_id,currency_id,take,take,'DEBT');
    allocation_rows:=allocation_rows||jsonb_build_array(jsonb_build_object('sale_id',rec.sale_id,
      'invoice_number',rec.invoice_number,'amount',take::text));
    remaining:=remaining-take;
  end loop;
  if remaining<>0 then perform erp.raise_err('ERP22','INVALID_STATE','Collection allocation changed'); end if;
  result:=public.post_payment(payment_id);
  if not exists(select 1 from public.payments p where p.id=payment_id and p.status='POSTED'
        and p.pos_session_id=session_id and p.created_by=actor_id)
     or (select count(*) from public.financial_transactions f where f.source_payment_line_id=line_id)<>1
     or not exists(select 1 from public.financial_transactions f where f.source_payment_line_id=line_id
        and f.pos_session_id=session_id and f.financial_account_id=account_id
        and f.currency_id=req.currency_id and f.direction='IN' and f.amount=req.amount) then
    perform erp.raise_err('ERP22','INVALID_STATE','Collection was not attributed to the requested shift');
  end if;
  receipt:=jsonb_build_object('status','POSTED','request_id',request_id,'payment_id',payment_id,
    'journal_id',result->'journal_id','reference',reference,'session_id',session_id,'branch_id',t.branch_id,
    'terminal_name',t.name,'customer_id',customer_id,'customer_name',customer_name,'currency_id',currency_id,
    'currency_code',cur.code,'decimal_places',cur.decimal_places,'account_id',account_id,'amount',amount::text,
    'payment_date',payment_at,'allocations',allocation_rows);
  insert into erp.pos_collection_requests(actor,request_id,branch_id,pos_session_id,payment_id,request,response)
    values(actor_id,request_id,t.branch_id,session_id,payment_id,p_request,receipt);
  return receipt;
end $$;

-- Durable cancellation prevents a delayed HTTP request from posting after the
-- cashier has changed the payload. Status NOT_FOUND alone never permits discard.
create function public.pos_cancel_collection(p_request jsonb) returns jsonb
language plpgsql security definer set search_path to '' as $$
<<req>>
declare actor_id uuid:=auth.uid(); request_id uuid; session_id bigint;
  existing erp.pos_collection_requests; s public.pos_sessions; t public.pos_terminals; response jsonb;
begin
  if actor_id is null or not erp.has_permission('pos.session') or not erp.has_permission('finance.payments') then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','Collection unavailable');
  end if;
  if jsonb_typeof(p_request) is distinct from 'object' or
    p_request-array['request_id','session_id','customer_id','currency_id','account_id','amount']<>'{}'::jsonb then
    perform erp.raise_err('ERP22','INVALID_STATE','Invalid collection request');
  end if;
  request_id:=(p_request->>'request_id')::uuid; session_id:=(p_request->>'session_id')::bigint;
  if request_id is null or session_id is null then perform erp.raise_err('ERP22','INVALID_STATE','Missing request identity'); end if;
  perform pg_advisory_xact_lock(hashtextextended('pos-collection:'||actor_id::text||':'||request_id::text,0));
  select * into existing from erp.pos_collection_requests r where r.actor=actor_id and r.request_id=req.request_id;
  if found then
    if existing.request is distinct from p_request then perform erp.raise_err('ERP22','INVALID_STATE','Request UUID used with another payload'); end if;
    return erp.pos_collection_reply(existing);
  end if;
  select * into s from public.pos_sessions where id=session_id and cashier_user_id=actor_id;
  select * into t from public.pos_terminals where id=s.pos_terminal_id;
  if s.id is null or t.id is null or not erp.can_access_branch(t.branch_id,true) then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','Collection branch unavailable');
  end if;
  response:=jsonb_build_object('status','CANCELLED','request_id',request_id,'session_id',session_id,'branch_id',t.branch_id);
  insert into erp.pos_collection_requests(actor,request_id,branch_id,pos_session_id,request,response)
    values(actor_id,request_id,t.branch_id,session_id,p_request,response);
  return response;
end $$;
revoke all on function public.pos_cancel_collection(jsonb) from public,anon,authenticated;
grant execute on function public.pos_cancel_collection(jsonb) to authenticated;

revoke all on function public.pos_collection_customers(bigint,text,integer),public.pos_collection_context(bigint,bigint),
 public.pos_collection_status(uuid),public.pos_post_collection(jsonb) from public,anon,authenticated;
grant execute on function public.pos_collection_customers(bigint,text,integer),public.pos_collection_context(bigint,bigint),
 public.pos_collection_status(uuid),public.pos_post_collection(jsonb) to authenticated;
commit;
