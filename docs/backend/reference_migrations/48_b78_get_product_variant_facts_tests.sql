-- B-78 tests. TEST PROJECT ONLY. Both transactions end in rollback. Run as postgres.
-- Uses test-project products 8-11 and 24, branches 1 and 2, price lists 2 and 4.
begin;
create temp table b78_log(step text, detail text);
create temp table b78_users(role text, uid uuid);
do $test$
declare
  u record; v_uid uuid; v_party bigint; v_emp bigint; v_code text;
  v_price boolean; v_cost boolean; v_qty boolean; v_bad int; v_prod bigint;
  v_sig text := 'public.get_product_variant_facts(bigint,bigint,bigint)';
  v_first bigint;
begin
  for v_code in select unnest(array['CASHIER','WAREHOUSE','ACCOUNTANT','PURCHASER','AUDITOR','MANAGER','NONE']) loop
    v_uid := gen_random_uuid();
    insert into auth.users(id,email) values(v_uid,'b78-'||lower(v_code)||'@example.invalid');
    insert into public.parties(party_type,name) values('PERSON','B78 '||v_code) returning id into v_party;
    insert into public.employees(party_id) values(v_party) returning id into v_emp;
    insert into public.users(id,employee_id,username) values(v_uid,v_emp,'b78_'||lower(v_code));
    insert into public.user_roles(user_id,role_id) select v_uid,id from public.roles where code=v_code;
    insert into public.user_branch_access(user_id,branch_id,can_view) values(v_uid,1,true);
    insert into public.user_price_lists(user_id,price_list_id) values(v_uid,2);
    insert into b78_users values(v_code,v_uid);
  end loop;
  grant select on b78_users to authenticated;
  grant insert on b78_log to authenticated;

  -- stock in central / another branch must not leak into branch 1
  select min(id) into v_first from public.product_variants where product_id=8;
  insert into public.inventory_balances(variant_id,warehouse_id,quantity_on_hand)
  values (v_first,3,100),(v_first,5,200)
  on conflict (variant_id,warehouse_id) do update set quantity_on_hand=excluded.quantity_on_hand;

  for u in select * from b78_users where role<>'NONE' loop
    perform set_config('request.jwt.claims', json_build_object('sub',u.uid,'role','authenticated')::text, true);
    set local role authenticated;
    v_price := erp.has_any_permission(array['sales.view','pricing.manage']);
    v_cost := erp.has_permission('costs.view');
    v_qty := erp.has_permission('inventory.view');
    for v_prod in select unnest(array[8,9,10,11,24]::bigint[]) loop
      select count(*) into v_bad from public.get_product_variant_facts(v_prod,1) f
      where (not v_price and (f.price is not null or f.price_currency_id is not null))
         or (not v_cost and (f.average_cost is not null or f.last_purchase_cost is not null or f.cost_currency_id is not null))
         or (not v_qty and (f.quantity is not null or f.unit_id is not null));
      if v_bad<>0 then raise exception 'leak role=% product=%',u.role,v_prod; end if;
      with facts as (select * from public.get_product_variant_facts(v_prod,1) where is_active),
      mine as (
        select 'price' measure, max(price_currency_id) cur, null::bigint unit, min(price) mn, max(price) mx,
               null::numeric total, count(*) filter(where price is null) miss, count(*) n
          from facts where v_price having count(*)>0
        union all
        select m.measure, f.cost_currency_id, null, min(m.a), max(m.a), null, count(*) filter(where m.a is null), count(*)
          from facts f cross join lateral (values('average_cost',f.average_cost),('last_purchase_cost',f.last_purchase_cost)) m(measure,a)
          where v_cost group by 1,2
        union all
        select 'quantity', null, unit_id, min(quantity), max(quantity), sum(quantity),
               count(*) filter(where quantity is null), count(*) from facts where v_qty group by 3
      ),
      roll as (
        select r.measure, r.currency_id cur, r.unit_id unit, r.minimum::numeric mn, r.maximum::numeric mx,
               r.total::numeric total, r.missing_count miss, r.variant_count n
          from public.get_product_rollups(array[v_prod],array['price','quantity','average_cost','last_purchase_cost'],1) r
      ),
      diff as (
        (select measure,cur,coalesce(unit,-1),mn,mx,total,miss,n from mine
         except all select measure,cur,coalesce(unit,-1),mn,mx,total,miss,n from roll)
        union all
        (select measure,cur,coalesce(unit,-1),mn,mx,total,miss,n from roll
         except all select measure,cur,coalesce(unit,-1),mn,mx,total,miss,n from mine)
      )
      select count(*) into v_bad from diff;
      if v_bad<>0 then raise exception 'rollup mismatch role=% product=% rows=%',u.role,v_prod,v_bad; end if;
    end loop;
    insert into b78_log
      select u.role, format('p8 rows=%s price=%s qty=%s qty_sum=%s avg=%s last=%s', count(*), count(f.price), count(f.quantity), sum(f.quantity),
        count(f.average_cost), count(f.last_purchase_cost))
      from public.get_product_variant_facts(8,1) f;
    insert into b78_log
      select u.role||' p24', format('rows=%s price=%s qty=%s avg=%s', count(*), count(f.price), count(f.quantity), count(f.average_cost))
      from public.get_product_variant_facts(24,1) f;
    select count(*) into v_bad from public.get_product_variant_facts(8) f
     where f.quantity is not null or f.price is not null;
    if v_bad<>0 then raise exception 'null branch leak %',u.role; end if;
    begin perform * from public.get_product_variant_facts(8,2); raise exception 'branch accepted %',u.role;
    exception when sqlstate 'ERP16' then null; end;
    if v_price and not erp.has_permission('pricing.manage') then
      begin perform * from public.get_product_variant_facts(8,1,4); raise exception 'list accepted %',u.role;
      exception when sqlstate 'ERP16' then null; end;
      if not exists(select 1 from public.get_product_variant_facts(8,null,2) f where f.price is not null)
        then raise exception 'explicit list without branch %',u.role; end if;
    elsif not v_price then
      if exists(select 1 from public.get_product_variant_facts(8,1,4) f where f.price is not null)
        then raise exception 'price leak via list %',u.role; end if;
    else
      perform * from public.get_product_variant_facts(8,1,4);
    end if;
    begin perform * from public.get_product_variant_facts(999999999,1); raise exception 'missing product accepted';
    exception when sqlstate 'ERP22' then null; end;
    begin perform * from public.get_product_variant_facts(null,1); raise exception 'null product accepted';
    exception when sqlstate 'ERP22' then null; end;
    reset role;
  end loop;

  select uid into v_uid from b78_users where role='NONE';
  perform set_config('request.jwt.claims', json_build_object('sub',v_uid,'role','authenticated')::text, true);
  begin set local role authenticated; perform * from public.get_product_variant_facts(8,1); raise exception 'no-role accepted';
  exception when sqlstate 'ERP16' then null; end; reset role;
  perform set_config('request.jwt.claims','',true);
  begin perform * from public.get_product_variant_facts(8,1); raise exception 'no login accepted';
  exception when sqlstate 'ERP16' then null; end;
  if has_function_privilege('anon',v_sig,'execute') or not has_function_privilege('authenticated',v_sig,'execute')
     or exists(select 1 from pg_proc p, aclexplode(p.proacl) a where p.oid=v_sig::regprocedure and a.grantee=0)
  then raise exception 'acl'; end if;
  insert into b78_log values('ERP16 no-role/no-login + ACL','ok');
end $test$;
select * from b78_log;
rollback;

-- A price stored in a currency without a rate: that price is null, everything else is returned.
begin;
create temp table b78_fx(step text, detail text);
do $fx$
declare v_cur bigint; v_first bigint; v_price numeric; v_avg numeric; v_others int;
begin
  perform set_config('request.jwt.claims','{"sub":"e509914b-a309-4da1-8dab-210860c32e35","role":"authenticated"}',true);
  insert into public.currencies(code,name,decimal_places,rounding_increment,rounding_method,is_base,is_active)
  values('XTS','B78 no rate',2,0,'HALF_UP',false,true) returning id into v_cur;
  select min(id) into v_first from public.product_variants where product_id=8;
  update public.variant_prices set valid_to=now()-interval '2 seconds'
   where variant_id=v_first and price_list_id=2 and (valid_to is null or valid_to>now());
  insert into public.variant_prices(variant_id,price_list_id,currency_id,amount,valid_from)
  values(v_first,2,v_cur,10,now()-interval '1 second');
  select f.price, f.average_cost into v_price, v_avg from public.get_product_variant_facts(8,1) f where f.variant_id=v_first;
  select count(f.price) into v_others from public.get_product_variant_facts(8,1) f where f.variant_id<>v_first;
  if v_price is not null or v_avg is null or v_others<>11 then
    raise exception 'ERP15 handling price=% avg=% others=%',v_price,v_avg,v_others; end if;
  insert into b78_fx values('no rate','one price null, cost present, 11 other prices present');
end $fx$;
select * from b78_fx;
rollback;
