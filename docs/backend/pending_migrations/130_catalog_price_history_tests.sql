-- Run in the same test transaction after creating the candidate, then ROLLBACK.
create function pg_temp.price_history_actor(p_tag text,p_branch bigint,p_codes text[])
returns uuid language plpgsql as $actor$
declare
  actor_id uuid := gen_random_uuid();
  access_role bigint;
  party_id bigint;
  employee_id bigint;
begin
  insert into public.roles(code,name) values(p_tag,p_tag) returning id into access_role;
  insert into public.role_permissions(role_id,permission_id) select access_role,id from public.permissions where code=any(p_codes);
  insert into auth.users(id,email,aud,role) values(actor_id,p_tag||'@example.invalid','authenticated','authenticated');
  insert into public.parties(party_type,name) values('PERSON',p_tag) returning id into party_id;
  insert into public.employees(party_id,branch_id,employee_code) values(party_id,p_branch,p_tag) returning id into employee_id;
  insert into public.users(id,employee_id,username,email) values(actor_id,employee_id,p_tag,p_tag||'@example.invalid');
  insert into public.user_roles(user_id,role_id) values(actor_id,access_role);
  insert into public.user_branch_access(user_id,branch_id,can_view,can_operate) values(actor_id,p_branch,true,true);
  return actor_id;
end $actor$;

do $test$
declare
  tag text := 'p130_'||left(replace(gen_random_uuid()::text,'-',''),13);
  branch_id bigint;
  type_id bigint;
  product_id bigint;
  other_product bigint;
  variant_id bigint;
  other_variant bigint;
  list_id bigint;
  second_list bigint;
  base_currency bigint:=erp.base_currency_id();
  other_currency bigint;
  price_row bigint;
  self_editor uuid;
  peer_editor uuid;
  authorized_reader uuid;
  audit_only uuid;
  pricing_only uuid;
  actor uuid;
  row1 jsonb;
  row2 jsonb;
  detail text;
begin
  select b.id into strict branch_id from public.branches b where b.is_active order by b.id limit 1;
  select t.id into strict type_id from public.product_types t order by t.id limit 1;
  select c.id into strict other_currency from public.currencies c where c.is_active and c.id<>base_currency order by c.id limit 1;
  insert into public.products(product_type_id,name,slug,status) values(type_id,tag||' first',tag||'-first','draft') returning id into product_id;
  insert into public.products(product_type_id,name,slug,status) values(type_id,tag||' second',tag||'-second','draft') returning id into other_product;
  insert into public.product_variants(product_id,sku,variant_key) values(product_id,tag||'v','fixture') returning id into variant_id;
  insert into public.product_variants(product_id,sku,variant_key) values(other_product,tag||'w','fixture') returning id into other_variant;
  insert into public.price_lists(code,name,currency_id,price_type) values(tag||'list',tag||' list',base_currency,'retail') returning id into list_id;
  insert into public.price_lists(code,name,currency_id,price_type) values(tag||'second',tag||' second',base_currency,'retail') returning id into second_list;

  self_editor := pg_temp.price_history_actor(tag||'a',branch_id,array['pricing.manage','audit.view']);
  peer_editor := pg_temp.price_history_actor(tag||'b',branch_id,array['pricing.manage','audit.view']);
  authorized_reader := pg_temp.price_history_actor(tag||'c',branch_id,array['pricing.manage','audit.view','users.manage']);
  audit_only := pg_temp.price_history_actor(tag||'d',branch_id,array['audit.view']);
  pricing_only := pg_temp.price_history_actor(tag||'e',branch_id,array['pricing.manage']);

  if has_function_privilege('anon','public.list_variant_price_history(bigint,bigint,bigint,bigint,integer)','EXECUTE')
     or has_function_privilege('service_role','public.list_variant_price_history(bigint,bigint,bigint,bigint,integer)','EXECUTE') then
    raise exception 'New history endpoint unexpectedly accessible without an authenticated actor';
  end if;
  set local role authenticated;
  perform set_config('request.jwt.claim.sub',self_editor::text,true);
  perform set_config('request.jwt.claims',jsonb_build_object('sub',self_editor,'role','authenticated')::text,true);

  insert into public.variant_prices(variant_id,price_list_id,currency_id,amount,valid_from,price_source,reason)
    values(variant_id,list_id,base_currency,900000000012.3456,now(),'manual','fixture internal value')
    returning id into price_row;
  update public.variant_prices v set amount=900000000013.9876,currency_id=other_currency where v.id=price_row;
  update public.variant_prices v set valid_to=now()+interval '10 days' where v.id=price_row;
  insert into public.variant_prices(variant_id,price_list_id,currency_id,amount,valid_from)
    values(variant_id,second_list,base_currency,14.1234,now()),
          (other_variant,list_id,base_currency,15.1234,now());

  select to_jsonb(h) into strict row1
    from public.list_variant_price_history(product_id,variant_id,list_id,null,1) h;
  if row1->>'operation'<>'UPDATE' or row1->>'old_amount'<>'900000000012.3456'
     or row1->>'new_amount'<>'900000000013.9876' or (row1->>'old_currency_id')::bigint<>base_currency
     or (row1->>'new_currency_id')::bigint<>other_currency or row1->>'actor_username'<>tag||'a'
     or row1 ?| array['user_id','old_values','new_values','reason','ip_address'] then
    raise exception 'Latest price event did not preserve exact visible update projection';
  end if;
  select to_jsonb(h) into strict row2
    from public.list_variant_price_history(product_id,variant_id,list_id,(row1->>'audit_id')::bigint,1) h;
  if row2->>'operation'<>'CREATE' or row2->>'old_amount' is not null or row2->>'old_currency_id' is not null
    or row2->>'new_amount'<>'900000000012.3456' or (row2->>'new_currency_id')::bigint<>base_currency
    or exists (select 1 from public.list_variant_price_history(product_id,variant_id,list_id,(row2->>'audit_id')::bigint,1)) then
    raise exception 'Create price snapshot or stable pagination was incorrect';
  end if;
  if (select count(*) from public.list_variant_price_history(product_id))<>3
     or (select count(*) from public.list_variant_price_history(product_id,null,second_list))<>1
     or exists (select 1 from public.list_variant_price_history(product_id,other_variant))
     or (select count(*) from public.list_variant_price_history(other_product))<>1 then
    raise exception 'Product/variant/list isolation failed';
  end if;
  begin
    perform h.audit_id from public.list_variant_price_history(product_id,variant_id,list_id,null,101) h;
    raise exception 'Invalid page size was accepted';
  exception when sqlstate 'ERP22' then
    get stacked diagnostics detail=pg_exception_detail;
    if detail is distinct from 'PRICE_HISTORY_SCOPE_INVALID' then raise; end if;
  end;

  perform set_config('request.jwt.claim.sub',peer_editor::text,true);
  perform set_config('request.jwt.claims',jsonb_build_object('sub',peer_editor,'role','authenticated')::text,true);
  if exists (select 1 from public.list_variant_price_history(product_id) h where h.actor_username is not null)
     or (select count(*) from public.list_variant_price_history(product_id))<>3 then
    raise exception 'Actor name was exposed beyond users RLS, or an unauthorized name hid an otherwise visible event';
  end if;
  perform set_config('request.jwt.claim.sub',authorized_reader::text,true);
  perform set_config('request.jwt.claims',jsonb_build_object('sub',authorized_reader,'role','authenticated')::text,true);
  if (select count(*) from public.list_variant_price_history(product_id) h where h.actor_username=tag||'a')<>3 then
    raise exception 'Existing user visibility did not permit actor username';
  end if;
  foreach actor in array array[audit_only,pricing_only] loop
    perform set_config('request.jwt.claim.sub',actor::text,true);
    perform set_config('request.jwt.claims',jsonb_build_object('sub',actor,'role','authenticated')::text,true);
    begin
      perform h.audit_id from public.list_variant_price_history(product_id) h;
      raise exception 'An actor missing one permission received price history';
    exception when sqlstate 'ERP16' then null;
    end;
  end loop;
  reset role;
end $test$;

select 'CAT10_PRICE_HISTORY_SQL_PASS' as outcome;
