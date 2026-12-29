-- Verify the deployed 59 catalog against the actual open test shift.
-- All assertions are read-only; JWT and role changes are transaction-local.
begin;
do $$
declare s record; n bigint; memberships bigint; empty_categories bigint; all_products bigint;
begin
  select ps.cashier_user_id,ps.pos_terminal_id,pt.branch_id into s
    from public.pos_sessions ps join public.pos_terminals pt on pt.id=ps.pos_terminal_id
    where ps.status='OPEN' and pt.is_active order by ps.id limit 1;
  if s.cashier_user_id is null then raise exception 'Open TEST cashier shift required'; end if;
  select count(*) into n from public.categories where is_active;
  select count(*) into memberships from public.product_categories pc
    join public.categories c on c.id=pc.category_id and c.is_active
    join public.products p on p.id=pc.product_id and p.status='published'
    where exists(select 1 from public.product_variants v where v.product_id=p.id and v.is_active);
  select count(*) into empty_categories from public.categories c where c.is_active and not exists(
    select 1 from public.product_categories pc join public.products p on p.id=pc.product_id
    where pc.category_id=c.id and p.status='published'
      and exists(select 1 from public.product_variants v where v.product_id=p.id and v.is_active));
  select count(*) into all_products from public.products p where p.status='published'
    and exists(select 1 from public.product_variants v where v.product_id=p.id and v.is_active);
  perform set_config('pos.test59.categories',n::text,true);
  perform set_config('pos.test59.memberships',memberships::text,true);
  perform set_config('pos.test59.empty',empty_categories::text,true);
  perform set_config('pos.test59.products',all_products::text,true);
  perform set_config('pos.test59.terminal',s.pos_terminal_id::text,true);
  perform set_config('pos.test59.branch',s.branch_id::text,true);
  perform set_config('request.jwt.claims',jsonb_build_object('sub',s.cashier_user_id,'role','authenticated')::text,true);
  perform set_config('request.jwt.claim.sub',s.cashier_user_id::text,true);
  if has_function_privilege('anon','public.pos_catalog_categories(bigint)','execute')
    or not has_function_privilege('authenticated','public.pos_catalog_categories(bigint)','execute')
    then raise exception 'Unexpected RPC grants'; end if;
end $$;
set local role authenticated;
do $$
declare t bigint:=current_setting('pos.test59.terminal')::bigint; l record; n bigint; memberships bigint; zeros bigint;
begin
  select count(*),coalesce(sum(product_count),0),count(*) filter(where product_count=0 and sold_30d='0')
    into n,memberships,zeros from public.pos_catalog_categories(t);
  if n<>current_setting('pos.test59.categories')::bigint
    or memberships<>current_setting('pos.test59.memberships')::bigint
    or zeros<>current_setting('pos.test59.empty')::bigint then
    raise exception 'Active categories or empty-category count mismatch';
  end if;
  for l in select * from public.get_allowed_price_lists(current_setting('pos.test59.branch')::bigint,t,null) loop
    if (select count(*) from public.pos_catalog_products(t,l.price_list_id,l.currency_id,'',null,false,'NAME',100,0))
       <>least(current_setting('pos.test59.products')::bigint,100)
       then raise exception 'Published catalog eligibility mismatch'; end if;
    if exists(select 1 from public.pos_catalog_categories(t) c where c.product_count=0
        and exists(select 1 from public.pos_catalog_products(t,l.price_list_id,l.currency_id,'',c.category_id,false,'NAME',100,0)))
      then raise exception 'Empty category exposed a product'; end if;
  end loop;
end $$;
reset role;
select '59 active categories, zero counts, published product eligibility and authenticated grant passed' result;
rollback;
