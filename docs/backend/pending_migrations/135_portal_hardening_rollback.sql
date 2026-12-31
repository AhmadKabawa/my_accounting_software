-- Only before traffic. Refuse to discard retired identity protection.
lock table public.sales_carts in share row exclusive mode;
do $$ begin
 if exists(select from erp.portal_sale_keys where retired) then
  raise exception 'Retired portal UUIDs exist. Require a forward fix.';
 end if;
end $$;
drop trigger trg_portal_check_sale_key on public.sales;
drop trigger trg_portal_key_transition on public.sales_carts;
drop function erp.portal_check_sale_key(),erp.portal_key_transition();
drop table erp.portal_sale_keys;
create or replace function erp.portal_variants(b bigint,ctx jsonb,pid bigint default null)
 returns table(vid bigint,product bigint,sku text,pc bigint,sz bigint,qty numeric,price numeric)
 language sql stable set search_path='' as $$
 select v.id,v.product_id,v.sku::text,v.product_color_id,v.size_id,
 greatest(0,coalesce(inv.n,0)),case when (ctx->>'price_visible')::boolean then vp.amount end
 from public.product_variants v join public.products p on p.id=v.product_id
 left join lateral (select sum(i.quantity_on_hand-i.quantity_reserved) n
   from public.inventory_balances i join public.warehouses w on i.warehouse_id=w.id
   where w.branch_id=b and w.is_active and w.is_sellable and i.variant_id=v.id) inv on true
 left join lateral (select amount from public.variant_prices where variant_id=v.id
   and price_list_id=(ctx->>'price_list_id')::bigint and currency_id=(ctx->>'currency_id')::bigint
   and valid_from<=now() and (valid_to is null or valid_to>now())
   order by valid_from desc,id desc limit 1) vp on true
 where p.status='published' and v.is_active and (pid is null or pid=p.id);
$$;
create or replace function public.portal_save_cart(p_branch bigint,p_uuid uuid,p_header jsonb,p_items jsonb,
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
create or replace function erp.portal_compare(v bigint,l bigint,cur bigint,seen numeric,b bigint) returns jsonb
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
drop function erp.portal_quote(bigint,bigint,bigint);
