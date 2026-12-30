-- Run inside a transaction ending in ROLLBACK after candidate.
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

do $pricing$
declare
  v_branch bigint;
  perm bigint;
  denied_perm bigint;
  actor uuid;
  denied uuid;
  type_id bigint;
  product_id bigint;
  variant bigint;
  price_id bigint;
  list_id bigint;
  list_ccy bigint;
  other_ccy bigint;
  actual numeric;
  preview record;
  tag text:='cat129_'||left(replace(gen_random_uuid()::text,'-',''),14);
begin
  select min(id) into v_branch from public.branches;
  insert into public.roles(code,name) values(tag,tag) returning id into perm;
  insert into public.roles(code,name) values(tag||'_deny',tag||'_deny') returning id into denied_perm;
  insert into public.role_permissions(role_id,permission_id)
    select perm,p.id from public.permissions p where p.code in ('catalog.manage','pricing.manage');
  insert into public.role_permissions(role_id,permission_id)
    select denied_perm,p.id from public.permissions p where p.code='catalog.manage';
  actor:=pg_temp.drawer_actor(perm,v_branch,null);
  denied:=pg_temp.drawer_actor(denied_perm,v_branch,null);

  select p.id,p.currency_id into strict list_id,list_ccy from public.price_lists p where p.is_active order by p.id limit 1;
  select c.id into strict other_ccy from public.currencies c where c.is_active and c.id<>list_ccy order by c.id limit 1;
  perform pg_temp.drawer_jwt(actor);
  set local role authenticated;
  select p.id into strict type_id from public.product_types p
    where not exists(select 1 from public.product_type_option_sets s where s.product_type_id=p.id and s.is_required)
    order by p.id limit 1;
  insert into public.products(name,slug,product_type_id) values(tag,tag,type_id) returning id into product_id;
  insert into public.product_variants(product_id,sku) values(product_id,upper(tag)) returning id into variant;
  set constraints all immediate;
  insert into public.variant_prices(variant_id,price_list_id,currency_id,amount,valid_from,price_source,created_by)
    values(variant,list_id,list_ccy,17.2468,now()-interval '1 minute','manual',actor) returning id into price_id;
  select * into strict preview from public.preview_manual_variant_price(array[variant,variant],list_id,17.23505);
  select p.amount into strict actual from public.resolve_price_detail(variant,list_id,list_ccy) p;
  if preview.current_amount is distinct from actual or preview.difference_amount is distinct from preview.proposed_amount-actual
     or (select v.amount from public.variant_prices v where v.id=price_id) is distinct from 17.2468 then
    raise exception 'Preview result mismatched current resolution or wrote the price';
  end if;
  update public.variant_prices set amount=17.23505 where id=price_id;
  select p.amount into strict actual from public.resolve_price_detail(variant,list_id,list_ccy) p;
  if preview.proposed_amount is distinct from actual then raise exception 'Same-currency preview mismatched persisted resolution'; end if;

  select * into strict preview from public.preview_manual_variant_price(array[variant],list_id,1234.56795,other_ccy);
  update public.variant_prices set amount=1234.56795,currency_id=other_ccy where id=price_id;
  select p.amount into strict actual from public.resolve_price_detail(variant,list_id,list_ccy) p;
  if preview.proposed_amount is distinct from actual then raise exception 'Cross-currency preview mismatched persisted resolution'; end if;
  begin
    perform 1 from public.preview_manual_variant_price(array[-129::bigint],list_id,1);
    raise exception 'Unknown variant was accepted';
  exception when sqlstate 'ERP22' then null;
  end;
  reset role;

  perform pg_temp.drawer_jwt(denied);
  set local role authenticated;
  begin
    perform 1 from public.preview_manual_variant_price(array[variant],list_id,1);
    raise exception 'Pricing read was accepted without pricing.manage';
  exception when sqlstate 'ERP16' then null;
  end;
  reset role;
end $pricing$;
select 'CAT10_MANUAL_PRICE_PREVIEW_129_PASS' as outcome;
