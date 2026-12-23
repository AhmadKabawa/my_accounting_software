-- B-77 tests. TEST PROJECT ONLY. Ends in rollback. Run as postgres.
-- v_super = the SUPER_ADMIN of the test project; uses its products 8, 9, 24.
begin;
create temp table b77_log(step text, detail text);
do $test$
declare
  v_super uuid := 'e509914b-a309-4da1-8dab-210860c32e35';
  v_noperm uuid := gen_random_uuid();
  v_party bigint; v_emp bigint; v_ids bigint[]; v_first bigint; v_cur bigint; v_cost numeric;
  v_batch uuid; v_bad int; v_n int; v_new_cur bigint; v_before text; v_after text; v_inv bigint;
  v_other bigint; v_code text; v_nocost bigint[];
begin
  -- fixtures (postgres): a user without roles, multi-branch stock, a SYP-denominated old average
  insert into auth.users(id,email) values(v_noperm,'b77-noperm@example.invalid');
  insert into public.parties(party_type,name) values('PERSON','B77 test') returning id into v_party;
  insert into public.employees(party_id) values(v_party) returning id into v_emp;
  insert into public.users(id,employee_id,username) values(v_noperm,v_emp,'b77_noperm');

  select array_agg(id order by id) into v_ids from public.product_variants where product_id=8;
  v_first := v_ids[1];
  insert into public.inventory_balances(variant_id,warehouse_id,quantity_on_hand)
  values (v_first,3,0.3333),(v_first,5,7.7777)
  on conflict (variant_id,warehouse_id) do update set quantity_on_hand=excluded.quantity_on_hand;
  update public.variant_costs set currency_id=2, average_cost=1234.5678 where variant_id=v_ids[2];

  perform set_config('request.jwt.claims', json_build_object('sub',v_super,'role','authenticated')::text, true);
  v_inv := erp.gl('INVENTORY',null);

  -- 1) preview equals execution, base and non-base currency, product with and without old cost
  for v_cur, v_cost, v_nocost in
    select * from (values (1::bigint, 37.12345::numeric, null::bigint[]), (2, 5000.5555, null)) t
    union all
    select 2, 777.77, array_agg(id order by id) from public.product_variants where product_id=24
  loop
    declare v_set bigint[] := coalesce(v_nocost, v_ids);
    begin
      select md5(coalesce(string_agg(t::text,'|' order by variant_id),'')) into v_before from public.variant_costs t;
      drop table if exists b77_prev;
      set local role authenticated;
      create temp table b77_prev as select * from public.preview_variants_cost(v_set,v_cost,v_cur);
      reset role;
      select md5(coalesce(string_agg(t::text,'|' order by variant_id),'')) into v_after from public.variant_costs t;
      if v_before<>v_after then raise exception 'preview wrote data'; end if;
      select count(*) into v_n from b77_prev;
      if v_n<>cardinality(v_set) then raise exception 'row count % <> %',v_n,cardinality(v_set); end if;

      select s.batch_id into v_batch from public.set_variants_cost(v_set,v_cost,v_cur,'b77 test') s;
      select count(*) into v_bad from b77_prev p
      join public.variant_costs c on c.variant_id=p.variant_id
      left join lateral (
        select sum(l.debit_base-l.credit_base) d
        from public.cost_adjustments a
        join public.journal_entries j on j.source_type='COST_ADJUSTMENT' and j.source_id=a.id
        join public.journal_entry_lines l on l.journal_entry_id=j.id and l.gl_account_id=v_inv
        where a.batch_id=v_batch and a.target_id=p.variant_id) x on true
      where p.new_average_cost<>c.average_cost
         or coalesce(p.valuation_delta,0)<>coalesce(x.d,0)
         or (p.old_average_cost is null and p.valuation_delta is not null);
      if v_bad<>0 then raise exception 'preview/execute mismatch cur=% rows=%',v_cur,v_bad; end if;
      insert into b77_log select 'match cur='||v_cur||' cost='||v_cost,
        format('rows=%s delta_sum=%s null_delta=%s rate=%s rate_date=%s', count(*), sum(valuation_delta),
          count(*) filter(where valuation_delta is null), min(exchange_rate), min(rate_date)) from b77_prev;
    end;
  end loop;

  -- 2) errors
  insert into public.currencies(code,name,decimal_places,rounding_increment,rounding_method,is_base,is_active)
  values('XTS','B77 no rate',2,0,'HALF_UP',false,true) returning id into v_new_cur;
  select id into v_other from public.product_variants where product_id=9 limit 1;
  for v_code, v_before in
    select * from (values
      ('ERP15', format('select * from public.preview_variants_cost(%L,10,%s)', v_ids, v_new_cur)),
      ('ERP15', format('select * from public.set_variants_cost(%L,10,%s,''x'')', v_ids, v_new_cur)),
      ('ERP22', format('select * from public.preview_variants_cost(%L,-1,1)', v_ids)),
      ('ERP22', format('select * from public.preview_variants_cost(%L,null,1)', v_ids)),
      ('ERP22', 'select * from public.preview_variants_cost(''{}'',1,1)'),
      ('ERP22', 'select * from public.preview_variants_cost(null,1,1)'),
      ('ERP22', format('select * from public.preview_variants_cost(%L,1,1)', v_ids || null::bigint)),
      ('ERP22', format('select * from public.preview_variants_cost(%L,1,1)', v_ids || v_other)),
      ('ERP22', 'select * from public.preview_variants_cost(array[999999999],1,1)'),
      ('ERP22', format('select * from public.preview_variants_cost(%L,1,999999)', v_ids)),
      ('ERP22', format('select * from public.preview_variants_cost(array_fill(%s::bigint,array[501]),1,1)', v_first))
    ) t
  loop
    begin
      set local role authenticated; execute v_before; reset role;
      raise exception 'no error for %', v_before;
    exception when others then
      if sqlstate<>v_code then raise exception 'expected % got % % (%)',v_code,sqlstate,sqlerrm,v_before; end if;
    end;
    reset role;
  end loop;
  insert into b77_log values('errors ERP15/ERP22','ok');

  update public.currencies set is_active=false where id=v_new_cur;
  begin
    perform * from public.preview_variants_cost(v_ids,1,v_new_cur); raise exception 'inactive accepted';
  exception when sqlstate 'ERP22' then null; end;

  -- duplicates are collapsed like execution
  select count(*) into v_n from public.preview_variants_cost(array[v_first,v_first],1,1);
  if v_n<>1 then raise exception 'dedupe'; end if;

  begin
    update public.fiscal_periods set status='CLOSED' where current_date between start_date and end_date;
    begin perform * from public.preview_variants_cost(v_ids,1,1); raise exception 'closed accepted';
    exception when sqlstate 'ERP08' then null; end;
    begin perform * from public.set_variants_cost(v_ids,1,1,'x'); raise exception 'closed exec accepted';
    exception when sqlstate 'ERP08' then null; end;
    insert into b77_log values('ERP08 preview+execute','ok');
    raise exception using errcode='P0002';  -- undo the period change (and its log row)
  exception when sqlstate 'P0002' then null; end;

  perform set_config('request.jwt.claims', json_build_object('sub',v_noperm,'role','authenticated')::text, true);
  begin set local role authenticated; perform * from public.preview_variants_cost(v_ids,1,1); raise exception 'noperm accepted';
  exception when sqlstate 'ERP16' then null; end; reset role;
  perform set_config('request.jwt.claims','',true);
  begin perform * from public.preview_variants_cost(v_ids,1,1); raise exception 'no login accepted';
  exception when sqlstate 'ERP16' then null; end;

  if has_function_privilege('anon','public.preview_variants_cost(bigint[],numeric,bigint)','execute')
     or not has_function_privilege('authenticated','public.preview_variants_cost(bigint[],numeric,bigint)','execute')
     or exists(select 1 from pg_proc p, aclexplode(p.proacl) a where p.oid='public.preview_variants_cost(bigint[],numeric,bigint)'::regprocedure and a.grantee=0)
  then raise exception 'acl'; end if;
  insert into b77_log values('ERP16 + ACL','ok');
end $test$;
select * from b77_log;
rollback;
