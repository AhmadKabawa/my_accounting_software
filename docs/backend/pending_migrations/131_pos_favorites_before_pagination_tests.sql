-- Run the candidate and this fixture in an outer transaction ending in ROLLBACK.
create function pg_temp.drawer_actor(p_role bigint,p_branch bigint,p_terminal bigint)
returns uuid language plpgsql as $$
declare
  actor uuid:=gen_random_uuid();
  tag text:='pos-drawer-'||actor::text;
  party_id bigint;
  employee_id bigint;
begin
  insert into auth.users(id,email,aud,role)
  values(actor,tag||'@example.invalid','authenticated','authenticated');
  insert into public.parties(party_type,name) values('PERSON',tag) returning id into party_id;
  insert into public.employees(party_id,branch_id) values(party_id,p_branch) returning id into employee_id;
  insert into public.users(id,employee_id,username,email)
  values(actor,employee_id,'td_'||replace(actor::text,'-',''),tag||'@example.invalid');
  insert into public.user_roles(user_id,role_id) values(actor,p_role);
  insert into public.user_branch_access(user_id,branch_id,can_view,can_operate)
  values(actor,p_branch,true,true);
  if p_terminal is not null then
    insert into public.user_pos_terminals(user_id,pos_terminal_id,is_default)
    values(actor,p_terminal,true);
  end if;
  return actor;
end $$;

create function pg_temp.drawer_jwt(p_actor uuid) returns void language sql as $$
  select set_config('request.jwt.claim.sub',p_actor::text,true),
    set_config('request.jwt.claims',jsonb_build_object('sub',p_actor,'role','authenticated')::text,true)
$$;

do $favorites$
declare
  v_branch bigint;
  terminal bigint;
  ccy bigint;
  list_id bigint;
  actor uuid;
  coworker uuid;
  r_id bigint;
  first_product bigint;
  second_product bigint;
  favorite bigint;
  opening jsonb;
  tag text:='pos131_'||left(replace(gen_random_uuid()::text,'-',''),15);
begin
  select t.id,t.branch_id into strict terminal,v_branch
  from public.pos_terminals t join public.warehouses w on w.id=t.default_warehouse_id
  where t.is_active and w.branch_id=t.branch_id and w.is_sellable and w.is_active
  order by t.id limit 1;
  select jsonb_agg(jsonb_build_object('currency_id',a.currency_id,'amount','100') order by a.currency_id)
    into opening from erp.pos_tender_accounts(terminal) a where a.account_type='CASH';
  insert into public.roles(code,name) values(tag,tag) returning id into r_id;
  insert into public.role_permissions(role_id,permission_id)
    select r_id,p.id from public.permissions p where p.code in ('sales.create','pos.session','reconcile.cash');
  actor:=pg_temp.drawer_actor(r_id,v_branch,terminal);
  coworker:=pg_temp.drawer_actor(r_id,v_branch,terminal);

  select p.id,p.currency_id into strict list_id,ccy from public.price_lists p
    where p.is_active and p.merged_into_id is null
      and (not exists(select 1 from public.pos_terminal_price_lists l where l.pos_terminal_id=terminal)
           or exists(select 1 from public.pos_terminal_price_lists l where l.pos_terminal_id=terminal and l.price_list_id=p.id))
    order by p.id limit 1;
  insert into public.user_price_lists(user_id,price_list_id,is_default) values(actor,list_id,true);
  perform pg_temp.drawer_jwt(actor);
  set local role authenticated;
  perform public.pos_open_shift(gen_random_uuid(),terminal,opening);
  select product_id into strict first_product
    from public.pos_catalog_products(terminal,list_id,ccy,'',null,false,'NAME',1,0);
  select product_id into strict second_product
    from public.pos_catalog_products(terminal,list_id,ccy,'',null,false,'NAME',1,1);
  select product_id into strict favorite
    from public.pos_catalog_favorite_products(terminal,list_id,ccy,array[second_product],'',null,false,'NAME',1,0);
  if first_product=second_product or favorite is distinct from second_product
     or exists(select 1 from public.pos_catalog_favorite_products(terminal,list_id,ccy,array[]::bigint[],'',null,false))
     or exists(select 1 from public.pos_catalog_favorite_products(terminal,list_id,ccy,array[second_product],'unmatched_'||tag,null,false))
     or (select to_jsonb(p) from public.pos_catalog_products(terminal,list_id,ccy,'',null,false,'BEST_SELLING',1,0) p)
        is distinct from (select to_jsonb(p) from public.pos_catalog_favorite_products(terminal,list_id,ccy,null,'',null,false,'BEST_SELLING',1,0) p) then
    raise exception 'POS favorites filtering, pagination, search or legacy parity failed';
  end if;
  reset role;
  perform pg_temp.drawer_jwt(coworker);
  set local role authenticated;
  begin
    perform 1 from public.pos_catalog_favorite_products(terminal,list_id,ccy,array[second_product]);
    raise exception 'A user without their own open shift obtained POS catalog';
  exception when sqlstate 'ERP16' then null;
  end;
  reset role;
end $favorites$;
select 'POS_131_FAVORITES_BEFORE_PAGE_PASS' as outcome;
