-- P4: staff carts, cashier inbox/claim/return, conversion triggers. Needs 132. Apply atomically.
create table public.sales_carts(
 id bigint generated always as identity primary key,
 uuid uuid not null unique,
 branch_id bigint not null references public.branches(id),
 status text not null default 'OPEN' check (status in ('OPEN','SENT','CLAIMED','CONVERTED','RETURNED','CANCELLED','EXPIRED')),
 order_day date, order_no int,
 customer_id bigint references public.customers(id),
 note text check (length(note)<=500), return_reason text, cancel_reason text,
 currency_id bigint not null references public.currencies(id),
 price_list_id bigint references public.price_lists(id),
 created_by uuid not null, created_at timestamptz not null default now(),
 updated_at timestamptz not null default clock_timestamp(),
 sent_at timestamptz, expires_at timestamptz,
 claimed_by uuid, claimed_session_id bigint references public.pos_sessions(id),
 claimed_sale_uuid uuid, claimed_at timestamptz,
 sale_id bigint references public.sales(id),
 unique(branch_id,order_day,order_no));
create unique index sales_carts_claim_uq on public.sales_carts(claimed_sale_uuid) where claimed_sale_uuid is not null;
create index sales_carts_inbox_ix on public.sales_carts(branch_id,status,sent_at);
create index sales_carts_mine_ix on public.sales_carts(created_by,branch_id);
create index sales_carts_session_ix on public.sales_carts(claimed_session_id) where status='CLAIMED';

create table public.sales_cart_items(
 id bigint generated always as identity primary key,
 cart_id bigint not null references public.sales_carts(id) on delete cascade,
 variant_id bigint not null references public.product_variants(id),
 quantity numeric not null check (quantity>0 and quantity<=9999),
 seen_unit_price numeric, note text check (length(note)<=300),
 unique(cart_id,variant_id));

create table erp.portal_order_counters(branch_id bigint, day date, last_no int not null, primary key(branch_id,day));

alter table public.sales_carts enable row level security;
alter table public.sales_cart_items enable row level security;
alter table erp.portal_order_counters enable row level security;
revoke all on public.sales_carts,public.sales_cart_items,erp.portal_order_counters from public,anon,authenticated;

create function erp.portal_currency(c bigint) returns jsonb language sql stable set search_path='' as $$
 select jsonb_build_object('currency_id',id,'code',code,'decimal_places',decimal_places,'rounding_method',rounding_method)
 from public.currencies where id=c;
$$;

create function erp.portal_available(v bigint,b bigint,w bigint default null) returns numeric
language sql stable set search_path='' as $$
 select coalesce(sum(i.quantity_on_hand-i.quantity_reserved),0) from public.inventory_balances i
 join public.warehouses x on x.id=i.warehouse_id
 where i.variant_id=v and x.branch_id=b and x.is_active and x.is_sellable and (w is null or x.id=w);
$$;

-- Price alert only; pos_save_draft stays authoritative.
create function erp.portal_compare(v bigint,l bigint,cur bigint,seen numeric,b bigint) returns jsonb
language plpgsql stable set search_path='' as $$
declare lc bigint; a numeric; rate numeric;
begin
 select currency_id into lc from public.price_lists where id=l;
 if lc is not null then select amount into a from public.resolve_price_detail(v,l,lc,now()); end if;
 if a is null or seen is null then return '{"price_compare":"NO_PRICE","price_changed":null}'; end if;
 if lc=cur then
  return jsonb_build_object('price_compare','SAME_CURRENCY','price_changed',round(a,4)<>seen);
 end if;
 begin
  rate:=(erp.fx_operational_conversion(lc,cur,now(),b,'PRICE')->>'rate')::numeric;
 exception when others then rate:=null;
 end;
 if rate is null then return '{"price_compare":"NO_RATE","price_changed":null}'; end if;
 return jsonb_build_object('price_compare','CONVERTED',
  'price_changed',round(erp.round_currency(round(a,4)*rate,cur),4)<>seen);
end $$;

create function erp.portal_user_name(u uuid) returns text language sql stable set search_path='' as $$
 select coalesce((select coalesce(p.name,x.username)::text from public.users x
  left join public.employees e on e.id=x.employee_id left join public.parties p on p.id=e.party_id where x.id=u),'');
$$;

create function erp.portal_customer(c bigint) returns jsonb language sql stable set search_path='' as $$
 select jsonb_build_object('customer_id',k.id,'name',p.name,'phone',p.phone)
 from public.customers k join public.parties p on p.id=k.party_id where k.id=c;
$$;

create function erp.portal_cart_json(cid bigint) returns jsonb language sql stable set search_path='' as $$
 select jsonb_build_object('uuid',c.uuid,'order_no',c.order_no,'status',c.status,'branch_id',c.branch_id,
  'customer',erp.portal_customer(c.customer_id),'note',c.note,'return_reason',c.return_reason,
  'created_by_name',erp.portal_user_name(c.created_by),'sent_at',c.sent_at,'expires_at',c.expires_at,
  'updated_at',c.updated_at,'currency_id',c.currency_id,'currency',erp.portal_currency(c.currency_id),
  'price_list_id',c.price_list_id,
  'approx_total',(select case when count(*)=count(seen_unit_price)
     then erp.round_currency(sum(quantity*seen_unit_price),c.currency_id)::text end
     from public.sales_cart_items where cart_id=c.id),
  'items',coalesce((select jsonb_agg(jsonb_build_object('variant_id',v.id,'product_id',p.id,'product_name',p.name,
     'sku',v.sku,'color',pc.name,'size',s.name,
     'image_url',coalesce((select image_url from public.color_images where product_color_id=pc.id
        order by is_primary desc,sort_order,id limit 1),
       (select image_url from public.product_images where product_id=p.id order by is_primary desc,sort_order,id limit 1)),
     'quantity',i.quantity::text,'seen_unit_price',i.seen_unit_price::text,'note',i.note) order by i.id)
   from public.sales_cart_items i join public.product_variants v on v.id=i.variant_id
   join public.products p on p.id=v.product_id
   left join public.product_colors pc on pc.id=v.product_color_id
   left join public.sizes s on s.id=v.size_id where i.cart_id=c.id),'[]'))
 from public.sales_carts c where c.id=cid;
$$;

create function erp.portal_expire(b bigint) returns void language sql set search_path='' as $$
 update public.sales_carts set status='EXPIRED',updated_at=clock_timestamp()
 where branch_id=b and status='SENT' and expires_at<now();
$$;

create function public.portal_customer_search(p_branch bigint,p_query text,p_offset int default 0)
returns jsonb language plpgsql stable security definer set search_path='' as $$
declare q text:=btrim(coalesce(p_query,'')); r jsonb;
begin
 perform erp.portal_guard(p_branch,'sales_portal.order');
 if length(q)<2 then perform erp.portal_rule('QUERY_TOO_SHORT'); end if;
 with found as (
  select k.id,p.name,p.phone,row_number() over(order by p.name,k.id) n
  from public.customers k join public.parties p on p.id=k.party_id
  where k.is_active and p.is_active and (strpos(lower(p.name),lower(q))>0 or strpos(coalesce(p.phone,''),q)>0)
  order by n limit 21 offset greatest(0,coalesce(p_offset,0)))
 select jsonb_build_object('has_more',count(*)>20,'items',coalesce(jsonb_agg(
  jsonb_build_object('customer_id',id,'name',name,'phone',phone) order by n)
  filter (where n<=greatest(0,coalesce(p_offset,0))+20),'[]')) into r from found;
 return r;
end $$;

create function public.portal_save_cart(p_branch bigint,p_uuid uuid,p_header jsonb,p_items jsonb,
 p_expected_updated_at timestamptz default null) returns jsonb
language plpgsql security definer set search_path='' as $$
declare c public.sales_carts; j jsonb; v bigint; qty numeric; price numeric;
 l bigint; cur bigint; cust bigint:=(p_header->>'customer_id')::bigint;
begin
 perform erp.portal_guard(p_branch,'sales_portal.order',true);
 if p_uuid is null then perform erp.portal_rule('CART_NOT_EDITABLE'); end if;
 perform pg_advisory_xact_lock(hashtextextended('portal.cart.'||p_uuid,0));
 select * into c from public.sales_carts where uuid=p_uuid for update;
 if c.id is not null then
  if c.created_by<>auth.uid() or c.branch_id<>p_branch then
   perform erp.raise_err('ERP16','PERMISSION_DENIED','Cart denied');
  end if;
  if c.status not in ('OPEN','RETURNED') then perform erp.portal_rule('CART_NOT_EDITABLE'); end if;
 end if;
 if c.updated_at is distinct from p_expected_updated_at then perform erp.portal_rule('CART_CHANGED'); end if;
 if jsonb_typeof(p_items) is distinct from 'array' or jsonb_array_length(p_items)=0 then
  perform erp.portal_rule('CART_EMPTY');
 end if;
 if jsonb_array_length(p_items)>200 then perform erp.portal_rule('QUANTITY_INVALID'); end if;
 if (select count(*)<>count(distinct e->>'variant_id') from jsonb_array_elements(p_items) e) then
  perform erp.portal_rule('DUPLICATE_ITEM');
 end if;
 if cust is not null and not exists(select 1 from public.customers k join public.parties p on p.id=k.party_id
   where k.id=cust and k.is_active and p.is_active) then
  perform erp.portal_rule('CUSTOMER_INVALID');
 end if;
 select id,currency_id into l,cur from public.price_lists
  where is_active and is_default and merged_into_id is null order by id limit 1;
 cur:=coalesce(cur,erp.base_currency_id());
 if c.id is null then
  insert into public.sales_carts(uuid,branch_id,currency_id,price_list_id,created_by)
  values(p_uuid,p_branch,cur,l,auth.uid()) returning * into c;
 end if;
 update public.sales_carts set status='OPEN',customer_id=cust,
  note=nullif(btrim(p_header->>'note'),''),currency_id=cur,price_list_id=l,updated_at=clock_timestamp()
  where id=c.id;
 delete from public.sales_cart_items where cart_id=c.id;
 for j in select value from jsonb_array_elements(p_items) loop
  v:=(j->>'variant_id')::bigint; qty:=(j->>'quantity')::numeric;
  if qty is null or not (qty>0 and qty<=9999) then perform erp.portal_rule('QUANTITY_INVALID'); end if;
  if not exists(select 1 from public.product_variants x join public.products p on p.id=x.product_id
    where x.id=v and x.is_active and p.status='published') then
   perform erp.portal_rule('VARIANT_NOT_SELLABLE');
  end if;
  price:=null;
  if l is not null then select round(amount,4) into price from public.resolve_price_detail(v,l,cur,now()); end if;
  insert into public.sales_cart_items(cart_id,variant_id,quantity,seen_unit_price,note)
  values(c.id,v,qty,price,nullif(btrim(j->>'note'),''));
 end loop;
 return erp.portal_cart_json(c.id);
end $$;

create function public.portal_send_cart(p_uuid uuid) returns jsonb
language plpgsql security definer set search_path='' as $$
declare c public.sales_carts; d date; no int; hours int; warnings jsonb:='[]';
begin
 select * into c from public.sales_carts where uuid=p_uuid for update;
 perform erp.portal_guard(c.branch_id,'sales_portal.order',true);
 if c.id is null or c.created_by<>auth.uid() then
  perform erp.raise_err('ERP16','PERMISSION_DENIED','Cart denied');
 end if;
 if c.status in ('CANCELLED','EXPIRED') or (c.status='SENT' and c.expires_at<now()) then
  perform erp.portal_rule('CART_NOT_SENDABLE');
 end if;
 if c.status in ('OPEN','RETURNED') then
  if not exists(select 1 from public.sales_cart_items where cart_id=c.id) then
   perform erp.portal_rule('CART_EMPTY');
  end if;
  d:=coalesce(c.order_day,erp.local_date(now())); no:=c.order_no;
  if no is null then
   insert into erp.portal_order_counters as n values(c.branch_id,d,1)
   on conflict (branch_id,day) do update set last_no=n.last_no+1 returning n.last_no into no;
  end if;
  hours:=(erp.portal_policy(c.branch_id)->'values'->>'order_expiry_hours')::int;
  update public.sales_carts set status='SENT',order_day=d,order_no=no,return_reason=null,
   sent_at=now(),expires_at=now()+make_interval(hours=>hours),updated_at=clock_timestamp() where id=c.id;
  select coalesce(jsonb_agg(jsonb_build_object('variant_id',i.variant_id,'type',
     case when a.n<=0 then 'UNAVAILABLE' else 'INSUFFICIENT' end) order by i.id),'[]') into warnings
  from public.sales_cart_items i join public.product_variants v on v.id=i.variant_id
  join public.products p on p.id=v.product_id
  cross join lateral (select case when v.is_active and p.status='published'
     then erp.portal_available(v.id,c.branch_id) else 0 end n) a
  where i.cart_id=c.id and a.n<i.quantity;
 end if;
 return jsonb_build_object('cart',erp.portal_cart_json(c.id),'warnings',warnings);
end $$;

create function public.portal_cancel_cart(p_uuid uuid,p_reason text default null) returns jsonb
language plpgsql security definer set search_path='' as $$
declare c public.sales_carts;
begin
 select * into c from public.sales_carts where uuid=p_uuid for update;
 if c.id is not null and c.created_by=auth.uid() then
  perform erp.portal_guard(c.branch_id,'sales_portal.order',true);
 else
  perform erp.portal_guard(c.branch_id,'sales_portal.settings',true);
  if c.id is null then perform erp.raise_err('ERP16','PERMISSION_DENIED','Cart denied'); end if;
 end if;
 if c.status='CLAIMED' then perform erp.portal_rule('CART_CLAIMED'); end if;
 if c.status='CONVERTED' then perform erp.portal_rule('CART_LOCKED'); end if;
 if c.status not in ('OPEN','SENT','RETURNED') then perform erp.portal_rule('CART_NOT_CANCELLABLE'); end if;
 update public.sales_carts set status='CANCELLED',cancel_reason=nullif(btrim(p_reason),''),
  updated_at=clock_timestamp() where id=c.id;
 return erp.portal_cart_json(c.id);
end $$;

create function public.portal_my_carts(p_branch bigint,p_query jsonb default '{}') returns jsonb
language plpgsql security definer set search_path='' as $$
declare n int:=least(60,greatest(1,coalesce((p_query->>'limit')::int,24)));
 off int:=greatest(0,coalesce((p_query->>'offset')::int,0));
 one uuid:=(p_query->>'uuid')::uuid; full_cart boolean:=coalesce((p_query->>'include_items')::boolean,false);
 q text:=ltrim(btrim(coalesce(p_query->>'q','')),'#');
 d date:=coalesce((p_query->>'day')::date,erp.local_date(now()));
 by_no boolean:=coalesce(p_query->>'sort','')='order_no';
 up boolean:=coalesce((p_query->>'ascending')::boolean,false); r jsonb;
begin
 perform erp.portal_guard(p_branch,'sales_portal.order');
 perform erp.portal_expire(p_branch);
 with matched as (
  select c.* from public.sales_carts c where c.branch_id=p_branch and c.created_by=auth.uid()
  and case when one is not null then c.uuid=one else
   erp.local_date(coalesce(c.sent_at,c.created_at))=d
   and (q='' or c.order_no::text=q)
   and (coalesce(jsonb_array_length(p_query->'status'),0)=0
     or c.status in (select upper(jsonb_array_elements_text(p_query->'status')))) end),
 page as (
  select m.*,row_number() over(order by
    case when by_no and up then m.order_no end asc nulls last,
    case when by_no and not up then m.order_no end desc nulls last,
    case when not by_no and up then m.sent_at end asc nulls last,
    case when not by_no and not up then m.sent_at end desc nulls last,
    m.uuid) seq
  from matched m order by seq limit n offset off)
 select jsonb_build_object('total',(select count(*) from matched),
  'has_more',(select count(*)>off+n from matched),
  'items',coalesce((select jsonb_agg(case when one is not null and full_cart then erp.portal_cart_json(c.id) else
    jsonb_build_object('uuid',c.uuid,'order_no',c.order_no,'status',c.status,
    'customer_name',erp.portal_customer(c.customer_id)->>'name','line_count',i.lines,'piece_count',i.pieces::text,
    'approx_total',i.total::text,'currency_id',c.currency_id,'currency',erp.portal_currency(c.currency_id),
    'return_reason',c.return_reason,'sent_at',c.sent_at,'updated_at',c.updated_at) end order by c.seq)
   from page c cross join lateral (select count(*) lines,coalesce(sum(quantity),0) pieces,
    case when count(*)=count(seen_unit_price) then erp.round_currency(sum(quantity*seen_unit_price),c.currency_id) end total
    from public.sales_cart_items where cart_id=c.id) i),'[]')) into r;
 return r;
end $$;

-- Open shift owned by the caller. Locks the shift row before any cart row.
create function erp.portal_cashier(s bigint) returns public.pos_terminals
language plpgsql set search_path='' as $$
begin
 perform erp.require_perm(array['sales.create']);
 if not exists(select 1 from public.pos_sessions where id=s and status='OPEN' and cashier_user_id=auth.uid()) then
  perform erp.portal_rule('NO_OPEN_SESSION');
 end if;
 return erp.pos_require_session(s,false);
end $$;

create function public.portal_cart_inbox(p_branch bigint,p_session bigint,p_query jsonb default '{}') returns jsonb
language plpgsql security definer set search_path='' as $$
declare t public.pos_terminals; l bigint; r jsonb;
 n int:=least(60,greatest(1,coalesce((p_query->>'limit')::int,24)));
 off int:=greatest(0,coalesce((p_query->>'offset')::int,0));
 q text:=ltrim(btrim(coalesce(p_query->>'q','')),'#');
 by_no boolean:=coalesce(p_query->>'sort','')='order_no';
 up boolean:=coalesce((p_query->>'ascending')::boolean,true);
begin
 t:=erp.portal_cashier(p_session);
 if t.branch_id is distinct from p_branch then perform erp.portal_rule('BRANCH_MISMATCH'); end if;
 perform erp.portal_expire(p_branch);
 select id into l from public.price_lists where is_active and is_default and merged_into_id is null order by id limit 1;
 with matched as (
  select c.* from public.sales_carts c where c.branch_id=p_branch
  and (c.status='SENT' or (c.status='CLAIMED' and c.claimed_by=auth.uid() and c.claimed_session_id=p_session))
  and (q='' or c.order_no::text=q)),
 page as (
  select m.*,row_number() over(order by
    case when by_no and up then m.order_no end asc,
    case when by_no and not up then m.order_no end desc,
    case when not by_no and up then m.sent_at end asc,
    case when not by_no and not up then m.sent_at end desc,
    m.uuid) seq
  from matched m order by seq limit n offset off)
 select jsonb_build_object('total',(select count(*) from matched),
  'has_more',(select count(*)>off+n from matched),
  'sent_count',(select count(*) from public.sales_carts where branch_id=p_branch and status='SENT'),
  'items',coalesce((select jsonb_agg(jsonb_build_object('uuid',c.uuid,'order_no',c.order_no,'status',c.status,
    'created_by_name',erp.portal_user_name(c.created_by),
    'customer_name',erp.portal_customer(c.customer_id)->>'name',
    'line_count',i.lines,'piece_count',i.pieces::text,'sent_at',c.sent_at,'expires_at',c.expires_at,
    'claimed_by_me',c.status='CLAIMED',
    'claimed_sale_uuid',case when c.status='CLAIMED' then c.claimed_sale_uuid end,
    'price_changed',i.changed,'availability_warning',i.short) order by c.seq)
   from page c cross join lateral (
    select count(*) lines,sum(x.quantity) pieces,
     case when bool_or(k.v) then true when count(k.v)=count(*) then false end changed,
     bool_or(erp.portal_available(x.variant_id,p_branch,t.default_warehouse_id)<x.quantity) short
    from public.sales_cart_items x cross join lateral (select
      (erp.portal_compare(x.variant_id,l,c.currency_id,x.seen_unit_price,p_branch)->>'price_changed')::boolean v) k
    where x.cart_id=c.id) i),'[]')) into r;
 return r;
end $$;

create function public.portal_claim_cart(p_session bigint,p_uuid uuid,p_sale_uuid uuid,p_list bigint) returns jsonb
language plpgsql security definer set search_path='' as $$
declare t public.pos_terminals; c public.sales_carts; items jsonb;
begin
 t:=erp.portal_cashier(p_session);
 if not exists(select 1 from public.price_lists x where x.id=p_list and x.is_active
   and exists(select 1 from erp.allowed_price_list_ids(t.branch_id,t.id) a(id) where a.id=x.id)) then
  perform erp.raise_err('ERP23','PRICE_LIST_NOT_ALLOWED','Price list not allowed');
 end if;
 select * into c from public.sales_carts where uuid=p_uuid for update;
 if c.id is null then perform erp.portal_rule('CART_NOT_FOUND'); end if;
 if c.branch_id<>t.branch_id then perform erp.portal_rule('BRANCH_MISMATCH'); end if;
 if p_sale_uuid is null then perform erp.portal_rule('SALE_UUID_IN_USE'); end if;
 if c.status='CLAIMED' then
  if c.claimed_by is distinct from auth.uid() or c.claimed_session_id is distinct from p_session
     or c.claimed_sale_uuid is distinct from p_sale_uuid then
   perform erp.portal_rule('CART_ALREADY_CLAIMED');
  end if;
 else
  if c.status='EXPIRED' or (c.status='SENT' and c.expires_at<now()) then perform erp.portal_rule('CART_EXPIRED'); end if;
  if c.status<>'SENT' then perform erp.portal_rule('CART_NOT_CLAIMABLE'); end if;
  if exists(select 1 from public.sales where uuid=p_sale_uuid)
     or exists(select 1 from public.sales_carts where claimed_sale_uuid=p_sale_uuid) then
   perform erp.portal_rule('SALE_UUID_IN_USE');
  end if;
  update public.sales_carts set status='CLAIMED',claimed_by=auth.uid(),claimed_session_id=p_session,
   claimed_sale_uuid=p_sale_uuid,claimed_at=now(),updated_at=clock_timestamp() where id=c.id;
 end if;
 select coalesce(jsonb_agg(jsonb_build_object('product_id',v.product_id,'variant_id',v.id,
   'quantity',i.quantity::text,'seen_unit_price',i.seen_unit_price::text,'seen_currency_id',c.currency_id,
   'availability_warning',a.n<i.quantity,
   'other_warehouse_has_stock',erp.portal_available(v.id,t.branch_id)-a.n>0)
   ||erp.portal_compare(v.id,p_list,c.currency_id,i.seen_unit_price,t.branch_id) order by i.id),'[]') into items
 from public.sales_cart_items i join public.product_variants v on v.id=i.variant_id
 cross join lateral (select erp.portal_available(v.id,t.branch_id,t.default_warehouse_id) n) a
 where i.cart_id=c.id;
 return jsonb_build_object('cart',jsonb_build_object('uuid',c.uuid,'order_no',c.order_no,
   'customer',erp.portal_customer(c.customer_id),'note',c.note),'items',items);
end $$;

-- Release (reason null) or return, by the claiming shift only.
create function erp.portal_unclaim(s bigint,u uuid,reason text) returns jsonb
language plpgsql set search_path='' as $$
declare t public.pos_terminals; c public.sales_carts;
begin
 t:=erp.portal_cashier(s);
 select * into c from public.sales_carts where uuid=u for update;
 if c.id is null or c.branch_id<>t.branch_id then perform erp.portal_rule('CART_NOT_FOUND'); end if;
 if c.status<>'CLAIMED' or c.claimed_by is distinct from auth.uid() or c.claimed_session_id is distinct from s then
  perform erp.portal_rule('CART_NOT_CLAIMED_BY_YOU');
 end if;
 update public.sales_carts set status=case when reason is null then 'SENT' else 'RETURNED' end,
  return_reason=reason,claimed_by=null,claimed_session_id=null,claimed_sale_uuid=null,claimed_at=null,
  updated_at=clock_timestamp() where id=c.id;
 return erp.portal_cart_json(c.id);
end $$;

create function public.portal_release_cart(p_session bigint,p_uuid uuid) returns jsonb
language sql security definer set search_path='' as $$ select erp.portal_unclaim(p_session,p_uuid,null); $$;

create function public.portal_return_cart(p_session bigint,p_uuid uuid,p_reason text) returns jsonb
language plpgsql security definer set search_path='' as $$
declare reason text:=btrim(coalesce(p_reason,''));
begin
 if length(reason) not between 1 and 300 then perform erp.portal_rule('REASON_REQUIRED'); end if;
 return erp.portal_unclaim(p_session,p_uuid,reason);
end $$;

create function erp.portal_sale_sync() returns trigger language plpgsql security definer set search_path='' as $$
declare s public.sales;
begin
 if tg_op='DELETE' then s:=old; else s:=new; end if;
 if tg_op<>'DELETE' and s.doc_status='POSTED' then
  update public.sales_carts set status='CONVERTED',sale_id=s.id,updated_at=clock_timestamp()
  where claimed_sale_uuid=s.uuid and status='CLAIMED' and branch_id=s.branch_id;
 elsif tg_op='DELETE' or s.doc_status='CANCELLED' then
  update public.sales_carts set status='SENT',claimed_by=null,claimed_session_id=null,
   claimed_sale_uuid=null,claimed_at=null,updated_at=clock_timestamp()
  where claimed_sale_uuid=s.uuid and status='CLAIMED';
 end if;
 return null;
end $$;

create function erp.portal_session_sync() returns trigger language plpgsql security definer set search_path='' as $$
begin
 update public.sales_carts set status='SENT',claimed_by=null,claimed_session_id=null,
  claimed_sale_uuid=null,claimed_at=null,updated_at=clock_timestamp()
 where claimed_session_id=new.id and status='CLAIMED';
 return null;
end $$;

create trigger trg_portal_sale_sync after insert or delete or update of doc_status on public.sales
 for each row execute function erp.portal_sale_sync();
create trigger trg_portal_session_sync after update of status on public.pos_sessions
 for each row when (new.status='CLOSED') execute function erp.portal_session_sync();

revoke all on function erp.portal_currency(bigint),erp.portal_available(bigint,bigint,bigint),
 erp.portal_compare(bigint,bigint,bigint,numeric,bigint),erp.portal_user_name(uuid),erp.portal_customer(bigint),
 erp.portal_cart_json(bigint),erp.portal_expire(bigint),erp.portal_cashier(bigint),erp.portal_unclaim(bigint,uuid,text),
 erp.portal_sale_sync(),erp.portal_session_sync(),
 public.portal_customer_search(bigint,text,int),public.portal_save_cart(bigint,uuid,jsonb,jsonb,timestamptz),
 public.portal_send_cart(uuid),public.portal_cancel_cart(uuid,text),public.portal_my_carts(bigint,jsonb),
 public.portal_cart_inbox(bigint,bigint,jsonb),public.portal_claim_cart(bigint,uuid,uuid,bigint),
 public.portal_release_cart(bigint,uuid),public.portal_return_cart(bigint,uuid,text) from public,anon,authenticated;
grant execute on function
 public.portal_customer_search(bigint,text,int),public.portal_save_cart(bigint,uuid,jsonb,jsonb,timestamptz),
 public.portal_send_cart(uuid),public.portal_cancel_cart(uuid,text),public.portal_my_carts(bigint,jsonb),
 public.portal_cart_inbox(bigint,bigint,jsonb),public.portal_claim_cart(bigint,uuid,uuid,bigint),
 public.portal_release_cart(bigint,uuid),public.portal_return_cart(bigint,uuid,text) to authenticated;
