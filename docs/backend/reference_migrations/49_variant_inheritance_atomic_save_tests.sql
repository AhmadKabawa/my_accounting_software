-- Tests for 49 + 50. TEST PROJECT ONLY. Ends in rollback. Run as postgres.
-- Uses test-project product 24 (colors 18, 19), reference variant 49, branch 1, price list 2.
begin;
create temp table t49_out(line text);
do $test$
declare
  v_uid uuid; v_code text; v_party bigint; v_emp bigint; u jsonb := '{}';
  v_at timestamptz; v_pay jsonb; v_inh jsonb; v_one jsonb; v_res jsonb; v_log text[] := '{}';
  c record; v_got text; v_msg text; v_ids bigint[]; v_before bigint; v_n int; v_fail int := 0;
  v_sig text := 'public.save_product_with_variant_inheritance(bigint,timestamptz,jsonb,jsonb)';
begin
  foreach v_code in array array['MANAGER','WAREHOUSE','PURCHASER','CASHIER','NONE'] loop
    v_uid := gen_random_uuid();
    insert into auth.users(id,email) values(v_uid,'t49-'||lower(v_code)||'@example.invalid');
    insert into public.parties(party_type,name) values('PERSON','T49 '||v_code) returning id into v_party;
    insert into public.employees(party_id) values(v_party) returning id into v_emp;
    insert into public.users(id,employee_id,username) values(v_uid,v_emp,'t49_'||lower(v_code));
    insert into public.user_roles(user_id,role_id) select v_uid,id from public.roles where code=v_code;
    insert into public.user_branch_access(user_id,branch_id,can_view) values(v_uid,1,true);
    u := u || jsonb_build_object(v_code,v_uid);
  end loop;
  select updated_at into v_at from public.products where id=24;
  select count(*) into v_before from public.product_variants;
  v_pay := jsonb_build_object('variants', jsonb_build_array(
    jsonb_build_object('temp_id','n1','sku','T49-TEST-1','product_color_id',18,'unit_id',1,'is_active',true),
    jsonb_build_object('temp_id','n2','sku','T49-TEST-2','product_color_id',19,'unit_id',1,'is_active',true)));
  v_one := jsonb_build_object('temp_id','n1','branch_id',1,'price_list_id',2,'reason','t49',
    'price',jsonb_build_object('reference_id',49,'amount',30,'currency_id',1),
    'cost',jsonb_build_object('reference_id',49,'amount',20,'currency_id',1));
  v_inh := jsonb_build_array(v_one, v_one || '{"temp_id":"n2"}');

  for c in select * from (values
    ('ok price+cost','MANAGER',v_pay,v_inh,v_at,'OK'),
    ('ok price only','MANAGER',v_pay,jsonb_build_array(v_one-'cost'),v_at,'OK'),
    ('explicit price null','MANAGER',v_pay,jsonb_build_array(v_one||'{"price":null}'),v_at,'OK'),
    ('explicit cost null','MANAGER',v_pay,jsonb_build_array(v_one||'{"cost":null}'),v_at,'OK'),
    ('warehouse, both null','WAREHOUSE',v_pay,jsonb_build_array(v_one||'{"price":null,"cost":null}'),v_at,'ERP22'),
    ('stale amount','MANAGER',v_pay,jsonb_build_array(jsonb_set(v_one,'{price,amount}','31')),v_at,'ERP30'),
    ('stale currency','MANAGER',v_pay,jsonb_build_array(jsonb_set(v_one,'{cost,currency_id}','2')),v_at,'ERP30'),
    ('reference other product','MANAGER',v_pay,jsonb_build_array(jsonb_set(v_one,'{cost,reference_id}',to_jsonb((select min(id) from public.product_variants where product_id=8)))),v_at,'ERP30'),
    ('stale product version','MANAGER',v_pay,v_inh,v_at - interval '1 day','ERP30'),
    ('empty inheritance','MANAGER',v_pay,'[]',v_at,'ERP22'),
    ('not an array','MANAGER',v_pay,'{}',v_at,'ERP22'),
    ('duplicate temp_id','MANAGER',v_pay,jsonb_build_array(v_one,v_one),v_at,'ERP22'),
    ('unknown temp_id','MANAGER',v_pay,jsonb_build_array(v_one||'{"temp_id":"zz"}'),v_at,'ERP22'),
    ('inactive target','MANAGER',jsonb_set(v_pay,'{variants,0,is_active}','false'),jsonb_build_array(v_one),v_at,'ERP22'),
    ('empty reason','MANAGER',v_pay,jsonb_build_array(v_one||'{"reason":"  "}'),v_at,'ERP22'),
    ('neither price nor cost','MANAGER',v_pay,jsonb_build_array(v_one-'price'-'cost'),v_at,'ERP22'),
    ('mixed branch','MANAGER',v_pay,jsonb_build_array(v_one, v_one||'{"temp_id":"n2","branch_id":2}'),v_at,'ERP22'),
    ('branch denied','PURCHASER',v_pay,jsonb_build_array(v_one||'{"branch_id":2}'),v_at,'ERP16'),
    ('no role','NONE',v_pay,v_inh,v_at,'ERP16'),
    ('cashier','CASHIER',v_pay,v_inh,v_at,'ERP16'),
    ('warehouse price','WAREHOUSE',v_pay,jsonb_build_array(v_one-'cost'),v_at,'ERP16'),
    ('warehouse cost','WAREHOUSE',v_pay,jsonb_build_array(v_one-'price'),v_at,'ERP16'),
    ('purchaser cost (view only)','PURCHASER',v_pay,jsonb_build_array(v_one-'price'),v_at,'ERP16'),
    ('closed period after save','MANAGER',v_pay,v_inh,v_at,'ERP08')
  ) t(label,role,pay,inh,at,expected)
  loop
    v_got := 'OK'; v_msg := '';
    begin
      if c.expected='ERP08' then
        update public.fiscal_periods set status='CLOSED' where current_date between start_date and end_date;
      end if;
      perform set_config('request.jwt.claims', json_build_object('sub',u->>c.role,'role','authenticated')::text, true);
      set local role authenticated;
      v_res := public.save_product_with_variant_inheritance(24,c.at,c.pay,c.inh);
      reset role;
      select array_agg(value::bigint) into v_ids from jsonb_each_text(v_res->'variant_id_map')
        where key in (select p->>'temp_id' from jsonb_array_elements(c.inh) p);
      select format('prices=%s costs=%s batches=%s',
        (select count(*) from public.variant_prices where variant_id=any(v_ids) and price_list_id=2 and amount=30 and currency_id=1),
        (select count(*) from public.variant_costs where variant_id=any(v_ids) and average_cost=20 and currency_id=1),
        (select count(*) from public.cost_adjustments where target_id=any(v_ids) and batch_id is not null)) into v_msg;
      raise exception using errcode='P0002';
    exception
      when sqlstate 'P0002' then null;
      when others then v_got := sqlstate; v_msg := sqlerrm;
    end;
    reset role;
    select count(*) into v_n from public.product_variants;
    if v_n<>v_before then raise exception 'residue after %',c.label; end if;
    if v_got<>c.expected then v_fail := v_fail+1; end if;
    v_log := v_log || format('%s | expected=%s got=%s %s', c.label, c.expected, v_got, v_msg);
  end loop;
  if has_function_privilege('anon',v_sig,'execute') or not has_function_privilege('authenticated',v_sig,'execute')
  then v_fail := v_fail+1; end if;
  if v_fail<>0 then raise exception 'failures=% %',v_fail,array_to_string(v_log,' ;; '); end if;
  insert into t49_out select unnest(v_log);
end $test$;
select * from t49_out;
rollback;
