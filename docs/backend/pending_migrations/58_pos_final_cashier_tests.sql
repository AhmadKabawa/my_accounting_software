-- POS 58: run on approved test data in a single transaction; no fixture survives.
begin;
-- Create only rollback-scoped TEST identities with actual application roles.
do $$
declare t public.pos_terminals; r record; u uuid; party bigint; emp bigint;
  list_id bigint; cur bigint; test_terminal bigint; other_branch bigint;
begin
  select * into t from public.pos_terminals where is_active and cashbox_id is not null
    and default_warehouse_id is not null order by id limit 1;
  select l.id,l.currency_id into list_id,cur from public.price_lists l join public.currencies c on c.id=l.currency_id
    where l.is_active and c.is_base and l.merged_into_id is null order by l.id limit 1;
  if t.id is null or list_id is null then raise exception 'TEST fixture requires active terminal and base price list'; end if;
  select id into other_branch from public.branches where id<>t.branch_id and is_active order by id limit 1;
  if other_branch is null then raise exception 'TEST fixture requires another branch'; end if;
  insert into public.pos_terminals(branch_id,name,code,cashbox_id,default_bank_account_id,default_warehouse_id)
    values(t.branch_id,'TEST POS 58','TEST58-'||substr(gen_random_uuid()::text,1,8),
      t.cashbox_id,t.default_bank_account_id,t.default_warehouse_id) returning id into test_terminal;
  perform set_config('pos.test58.terminal',test_terminal::text,true);
  perform set_config('pos.test58.list',list_id::text,true);
  perform set_config('pos.test58.currency',cur::text,true);
  for r in select * from (values ('cashier','CASHIER'),('manager','MANAGER'),
    ('accountant','ACCOUNTANT'),('outside','MANAGER'),('other_cashier','CASHIER')) x(label,role_code)
  loop
    u:=gen_random_uuid();
    insert into auth.users(id,aud,role) values(u,'authenticated','authenticated');
    insert into public.parties(party_type,name) values('PERSON','TEST POS58 '||r.label) returning id into party;
    insert into public.employees(party_id,branch_id) values(party,t.branch_id) returning id into emp;
    insert into public.users(id,employee_id,username) values(u,emp,'TEST58-'||r.label||'-'||substr(u::text,1,8));
    insert into public.user_roles(user_id,role_id) select u,id from public.roles where code=r.role_code;
    insert into public.user_branch_access(user_id,branch_id,can_view,can_operate)
      values(u,case when r.label='outside' then other_branch else t.branch_id end,true,true);
    if r.role_code='CASHIER' then
      insert into public.user_pos_terminals(user_id,pos_terminal_id,is_default) values(u,test_terminal,true);
      insert into public.user_price_lists(user_id,price_list_id,is_default) values(u,list_id,true);
    end if;
    perform set_config('pos.test58.'||r.label,u::text,true);
  end loop;
  -- A published TEST product with a 2x2 matrix; do not publish existing drafts.
  declare product bigint; type_id bigint; color_id bigint; size_id bigint; variant bigint; cat bigint;
    tag text:=substr(gen_random_uuid()::text,1,8); col text; sz record;
  begin
    select pt.id into type_id from public.product_types pt where pt.is_active
      and not exists(select 1 from public.product_type_option_sets o where o.product_type_id=pt.id and o.is_required)
      order by pt.id limit 1;
    insert into public.products(name,slug,product_type_id,status)
      values('TEST POS58 matrix','test-pos58-'||tag,type_id,'draft') returning id into product;
    insert into public.categories(name,slug) values('TEST POS58 category','test-pos58-cat-'||tag) returning id into cat;
    insert into public.product_categories(product_id,category_id,is_primary) values(product,cat,true);
    insert into public.product_sizes(product_id,size_id)
      select product,id from public.sizes where is_active order by id limit 2;
    foreach col in array array['TEST red','TEST blue'] loop
      insert into public.product_colors(product_id,name) values(product,col) returning id into color_id;
      for sz in select id from public.sizes where is_active order by id limit 2 loop
        size_id:=sz.id;
        insert into public.product_variants(product_id,sku,variant_key,product_color_id,size_id)
          values(product,'TEST58-'||tag||'-'||color_id||'-'||size_id,'TEST',color_id,size_id) returning id into variant;
        insert into public.barcodes(variant_id,barcode,barcode_type,is_primary,source)
          values(variant,'TEST58-'||variant,'CODE128',true,'internal');
        insert into public.variant_prices(variant_id,price_list_id,currency_id,amount)
          values(variant,list_id,cur,10);
      end loop;
    end loop;
    update public.products set status='published' where id=product;
    perform set_config('pos.test58.product',product::text,true);
  end;
  perform set_config('pos.test58.customer',coalesce((select id::text from public.customers
    where is_active and credit_limit_currency_id is not null order by id limit 1),''),true);
end $$;

do $$
declare f record;
begin
  for f in select p.oid,p.proname from pg_proc p join pg_namespace n on n.oid=p.pronamespace
    where n.nspname='public' and p.proname in ('pos_catalog_products','pos_product_variants',
      'pos_catalog_categories','pos_shift_balances') loop
    if has_function_privilege('anon',f.oid,'execute') or
       not has_function_privilege('authenticated',f.oid,'execute') then
      raise exception 'Bad grants: %',f.proname;
    end if;
  end loop;
end $$;
set local role authenticated;
select set_config('request.jwt.claims',jsonb_build_object('sub',current_setting('pos.test58.cashier'),'role','authenticated')::text,true),
       set_config('request.jwt.claim.sub',current_setting('pos.test58.cashier'),true);
do $$
declare t bigint:=current_setting('pos.test58.terminal')::bigint;
  pl bigint:=current_setting('pos.test58.list')::bigint;
  cur bigint:=current_setting('pos.test58.currency')::bigint;
  ss bigint; opening jsonb; p record; v record; customer jsonb; rejected boolean:=false;
begin
  select jsonb_agg(jsonb_build_object('currency_id',currency_id,'amount','100'))
    into opening from public.pos_opening_currencies(t);
  if jsonb_array_length(opening)<2 then raise exception 'Two opening currencies required'; end if;
  ss:=(public.pos_open_shift(gen_random_uuid(),t,opening)->>'session_id')::bigint;
  perform set_config('pos.test58.session',ss::text,true);
  select * into p from public.pos_catalog_products(t,pl,cur,'',null,false,'NAME',100,0)
    where product_id=current_setting('pos.test58.product')::bigint;
  if p.product_id is null or p.variant_count<2 then raise exception 'Multi-variant fixture missing'; end if;
  if (select count(*) from public.pos_product_variants(t,pl,cur,p.product_id))<>p.variant_count
    or p.single_variant_id is not null then raise exception 'Variant matrix mismatch'; end if;
  if (select count(*) from public.pos_catalog_products(t,pl,cur,'',null,false,'NAME',100,0))
    <> (select count(distinct product_id) from public.pos_catalog_products(t,pl,cur,'',null,false,'NAME',100,0))
    then raise exception 'Duplicate product'; end if;
  select * into v from public.pos_product_variants(t,pl,cur,p.product_id) where barcode is not null limit 1;
  if v.variant_id is null or not exists(select 1 from public.pos_catalog_products(t,pl,cur,v.barcode,
      null,false,'NAME',100,0) q where q.product_id=p.product_id and q.matched_variant_id=v.variant_id)
    then raise exception 'Barcode variant match failed'; end if;
  perform * from public.pos_catalog_products(t,pl,cur,'',null,true,'BEST_SELLING',1,0);
  perform * from public.pos_catalog_categories(t);
  if current_setting('pos.test58.customer')<>'' then
    customer:=public.pos_customer_context(ss,current_setting('pos.test58.customer')::bigint,cur);
    if not exists(select 1 from jsonb_array_elements(customer->'balances') b
      where (b->>'currency_id')::bigint=cur and b ? 'credit_limit') then
      raise exception 'Per-currency customer aggregates missing';
    end if;
  end if;
  begin perform public.pos_shift_balances(ss);
  exception when sqlstate 'ERP16' then rejected:=true; end;
  if not rejected then raise exception 'Cashier saw uncounted shift amounts'; end if;
end $$;
select 'cashier: catalog, matrix, search, categories, customer aggregates, blind balance passed' result;
select set_config('request.jwt.claims',jsonb_build_object('sub',current_setting('pos.test58.manager'),'role','authenticated')::text,true),
       set_config('request.jwt.claim.sub',current_setting('pos.test58.manager'),true);
do $$
declare x jsonb:=public.pos_shift_balances(current_setting('pos.test58.session')::bigint); line jsonb;
begin
  if jsonb_array_length(x->'lines')<2 then raise exception 'Manager expected cash lines'; end if;
  for line in select value from jsonb_array_elements(x->'lines') loop
    if (line->>'expected')::numeric<>(line->>'opening')::numeric+(line->>'receipts')::numeric
        -(line->>'payouts')::numeric-(line->>'change_given')::numeric
      or jsonb_typeof(line->'expected')<>'string' then raise exception 'Expected amount contract'; end if;
  end loop;
end $$;
select 'manager: authorized opening and expected decimal lines passed' result;
select set_config('request.jwt.claims',jsonb_build_object('sub',current_setting('pos.test58.accountant'),'role','authenticated')::text,true),
       set_config('request.jwt.claim.sub',current_setting('pos.test58.accountant'),true);
do $$ begin
  if jsonb_array_length(public.pos_shift_balances(current_setting('pos.test58.session')::bigint)->'lines')<2
    then raise exception 'Accountant cannot read shift'; end if;
end $$;
select 'accountant: branch shift balances passed' result;
select set_config('request.jwt.claims',jsonb_build_object('sub',current_setting('pos.test58.outside'),'role','authenticated')::text,true),
       set_config('request.jwt.claim.sub',current_setting('pos.test58.outside'),true);
do $$ declare rejected boolean:=false; begin
  begin perform public.pos_shift_balances(current_setting('pos.test58.session')::bigint);
  exception when sqlstate 'ERP16' then rejected:=true; end;
  if not rejected then raise exception 'Other-branch manager saw shift'; end if;
end $$;
select set_config('request.jwt.claims',jsonb_build_object('sub',current_setting('pos.test58.other_cashier'),'role','authenticated')::text,true),
       set_config('request.jwt.claim.sub',current_setting('pos.test58.other_cashier'),true);
do $$ declare rejected boolean:=false; begin
  begin perform * from public.pos_catalog_categories(current_setting('pos.test58.terminal')::bigint);
  exception when sqlstate 'ERP16' then rejected:=true; end;
  if not rejected then raise exception 'Cashier without shift saw assigned catalog'; end if;
end $$;
reset role;
select '58 TEST real roles: cashier, manager, accountant, other branch and no shift passed' result;
rollback;
