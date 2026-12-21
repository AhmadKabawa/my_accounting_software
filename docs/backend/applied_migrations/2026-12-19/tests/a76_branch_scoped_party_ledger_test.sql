-- اختبار A-76 (SQL مُحاكى بـ request.jwt.claims + SET LOCAL ROLE، وليس REST).
-- يُشغَّل بعد تطبيق a76_01. ينتهي دائماً بـRAISE EXCEPTION فيُلغى كل شيء (ROLLBACK) ويظهر الناتج في رسالة الخطأ.
do $t$
declare
  r text := E'\n';
  su uuid := 'e509914b-a309-4da1-8dab-210860c32e35';
  u_b2 uuid := gen_random_uuid(); u_b1 uuid := gen_random_uuid(); u_nr uuid := gen_random_uuid();
  uid uuid; pid bigint; eid bigint; n int; b numeric; exp_b numeric; s text;
  v_all numeric; v_s20 numeric; v_orph numeric;
begin
  alter table public.users disable trigger user;
  alter table public.employees disable trigger user;
  alter table public.parties disable trigger user;
  alter table public.user_roles disable trigger user;
  alter table public.user_branch_access disable trigger user;
  alter table public.sales disable trigger user;
  alter table public.party_ledger_entries disable trigger user;

  foreach uid in array array[u_b2,u_b1,u_nr] loop
    insert into public.parties(party_type,name) values('PERSON','tmp_a76') returning id into pid;
    insert into public.employees(party_id,employee_code) values(pid,'tmp76-'||substr(uid::text,1,8)) returning id into eid;
    insert into auth.users(id,email,aud,role) values(uid,'tmp76-'||substr(uid::text,1,8)||'@test.local','authenticated','authenticated');
    insert into public.users(id,employee_id,username,email) values(uid,eid,'tmp76'||substr(uid::text,1,8),'tmp76-'||substr(uid::text,1,8)||'@test.local');
  end loop;
  insert into public.user_roles(user_id,role_id) values (u_b2,5),(u_b1,5);          -- ACCOUNTANT
  insert into public.user_branch_access(user_id,branch_id,can_view,can_operate) values (u_b2,2,true,false),(u_b1,1,true,false);

  -- بيانات: فاتورة البيع 20 تنتقل للفرع 2؛ قيد افتتاحي عام؛ قيد يتيم.
  update public.sales set branch_id = 2 where id = 20;
  insert into public.party_ledger_entries(party_id,currency_id,entry_date,entry_type,debit,credit,source_type,source_id) values
    (5,1,now(),'OPENING',100,0,'OPENING',1),
    (5,1,now(),'SALE',7,0,'SALE',999999);

  select sum(debit-credit) into v_all  from public.party_ledger_entries where party_id=5 and currency_id=1;
  select sum(debit-credit) into v_s20  from public.party_ledger_entries where party_id=5 and currency_id=1 and source_type='SALE' and source_id=20;
  select sum(debit-credit) into v_orph from public.party_ledger_entries where party_id=5 and currency_id=1 and source_id=999999;
  r := r || format('fixture: all=%s sale20=%s orphan=%s', v_all, v_s20, v_orph) || E'\n';

  -- 1) مستخدم الفرع 2
  perform set_config('request.jwt.claims', json_build_object('sub',u_b2::text,'role','authenticated')::text, true);
  set local role authenticated;
  select count(*) into n from public.party_ledger_entries;
  r := r || format('[branch2 user] ledger rows visible=%s (expect 2: sale20 + opening) -> %s', n, case when n=2 then 'PASS' else 'FAIL' end) || E'\n';
  select count(*) into n from public.party_ledger_entries where source_type='SALE' and source_id<>20;
  r := r || format('[branch2 user] sees other-branch sales=%s (expect 0) -> %s', n, case when n=0 then 'PASS' else 'FAIL' end) || E'\n';
  select balance into b from public.v_party_balances where party_id=5 and currency_id=1;
  exp_b := v_s20 + 100;
  r := r || format('[branch2 user] v_party_balances p5 balance=%s expect=%s -> %s', b, exp_b, case when b=exp_b then 'PASS' else 'FAIL' end) || E'\n';
  select string_agg(coalesce(branch_id::text,'NULL')||'='||balance, ', ' order by branch_id) into s from public.v_party_balances_by_branch where party_id=5 and currency_id=1;
  r := r || '[branch2 user] by_branch p5: ' || coalesce(s,'(none)') || E'\n';
  reset role;

  -- 2) مستخدم الفرع 1
  perform set_config('request.jwt.claims', json_build_object('sub',u_b1::text,'role','authenticated')::text, true);
  set local role authenticated;
  select count(*) into n from public.party_ledger_entries;
  r := r || format('[branch1 user] ledger rows=%s (expect 12) -> %s', n, case when n=12 then 'PASS' else 'FAIL' end) || E'\n';
  select count(*) into n from public.party_ledger_entries where source_type='SALE' and source_id in (20,999999);
  r := r || format('[branch1 user] sees sale20/orphan=%s (expect 0) -> %s', n, case when n=0 then 'PASS' else 'FAIL' end) || E'\n';
  select balance into b from public.v_party_balances where party_id=5 and currency_id=1;
  exp_b := v_all - v_s20 - v_orph;
  r := r || format('[branch1 user] v_party_balances p5 balance=%s expect=%s -> %s', b, exp_b, case when b=exp_b then 'PASS' else 'FAIL' end) || E'\n';
  select string_agg(coalesce(branch_id::text,'NULL')||'='||balance, ', ' order by branch_id) into s from public.v_party_balances_by_branch where party_id=5 and currency_id=1;
  r := r || '[branch1 user] by_branch p5: ' || coalesce(s,'(none)') || E'\n';
  reset role;

  -- 3) مستخدم بلا دور
  perform set_config('request.jwt.claims', json_build_object('sub',u_nr::text,'role','authenticated')::text, true);
  set local role authenticated;
  select count(*) into n from public.party_ledger_entries;
  r := r || format('[no-role user] ledger rows=%s (expect 0) -> %s', n, case when n=0 then 'PASS' else 'FAIL' end) || E'\n';
  select count(*) into n from public.v_party_balances_by_branch;
  r := r || format('[no-role user] by_branch rows=%s (expect 0) -> %s', n, case when n=0 then 'PASS' else 'FAIL' end) || E'\n';
  reset role;

  -- 4) مدير النظام
  perform set_config('request.jwt.claims', json_build_object('sub',su::text,'role','authenticated')::text, true);
  set local role authenticated;
  select count(*) into n from public.party_ledger_entries;
  r := r || format('[super admin] ledger rows=%s (expect 14) -> %s', n, case when n=14 then 'PASS' else 'FAIL' end) || E'\n';
  select string_agg(coalesce(branch_id::text,'NULL')||'='||balance, ', ' order by branch_id) into s from public.v_party_balances_by_branch where party_id=5 and currency_id=1;
  r := r || '[super admin] by_branch p5: ' || coalesce(s,'(none)') || E'\n';
  reset role;

  -- 5) anon
  perform set_config('request.jwt.claims', json_build_object('role','anon')::text, true);
  set local role anon;
  begin
    perform 1 from public.v_party_balances_by_branch limit 1;
    r := r || '[anon] view readable -> FAIL' || E'\n';
  exception when insufficient_privilege then
    r := r || '[anon] view denied SQLSTATE 42501 -> PASS' || E'\n';
  end;
  begin
    perform erp.ledger_entry_branch_id('SALE',1);
    r := r || '[anon] helper callable -> FAIL' || E'\n';
  exception when insufficient_privilege then
    r := r || '[anon] helper denied SQLSTATE 42501 -> PASS' || E'\n';
  end;
  reset role;

  raise exception 'A76_TEST_RESULT%', r;
end
$t$;
