-- اختبار B-75 (SQL مُحاكى: request.jwt.claims + SET LOCAL ROLE، وليس REST). ينتهي بـRAISE EXCEPTION فيُلغى كل شيء.
do $t$
declare
  r text := E'\n';
  u_m uuid := gen_random_uuid(); u_a uuid := gen_random_uuid(); u_p uuid := gen_random_uuid();
  uid uuid; pid bigint; eid bigint; v_role bigint;
  res jsonb; res2 jsonb; resp jsonb; n int; n2 int; cur bigint; dp int;
  p1 bigint; c1 bigint; p2 bigint; c2 bigint; a_other bigint; a_new int;
begin
  alter table public.users disable trigger user;
  alter table public.employees disable trigger user;
  alter table public.parties disable trigger user;
  alter table public.user_roles disable trigger user;
  alter table public.roles disable trigger user;
  alter table public.role_permissions disable trigger user;
  foreach uid in array array[u_m,u_a,u_p] loop
    insert into public.parties(party_type,name) values('PERSON','tmp_b75_user') returning id into pid;
    insert into public.employees(party_id,employee_code) values(pid,'tmp75-'||substr(uid::text,1,8)) returning id into eid;
    insert into auth.users(id,email,aud,role) values(uid,'tmp75-'||substr(uid::text,1,8)||'@test.local','authenticated','authenticated');
    insert into public.users(id,employee_id,username,email) values(uid,eid,'tmp75'||substr(uid::text,1,8),'tmp75-'||substr(uid::text,1,8)||'@test.local');
  end loop;
  insert into public.roles(code,name,is_active) values('TMP75_SUP','tmp supplier-only',true) returning id into v_role;
  insert into public.role_permissions(role_id,permission_id) select v_role,id from public.permissions where code in ('purchasing.create','parties.view','purchasing.view');
  insert into public.user_roles(user_id,role_id) values (u_m,2),(u_a,7),(u_p,v_role);
  alter table public.users enable trigger user;
  alter table public.employees enable trigger user;
  alter table public.parties enable trigger user;
  alter table public.user_roles enable trigger user;
  alter table public.roles enable trigger user;
  alter table public.role_permissions enable trigger user;
  select id, decimal_places into cur, dp from public.currencies where is_base limit 1;
  r := r || format('base currency=%s decimal_places=%s', cur, dp) || E'\n';

  -- ===== المدير =====
  perform set_config('request.jwt.claims', json_build_object('sub',u_m::text,'role','authenticated')::text, true);
  set local role authenticated;

  -- T1 إنشاء زبون + عنوانين (واحد افتراضي)
  begin
    res := public.save_party_role(null, '{"name":"tmp75 زبون","party_type":"PERSON","phone":"0911","code":"TMP75-C1"}'::jsonb, 'CUSTOMER', null,
      jsonb_build_object('customer_code','TMP75-C1','credit_limit',100,'credit_limit_currency_id',cur),
      '[{"label":"home","address":"a1","is_default":true},{"label":"work","address":"a2"}]'::jsonb);
    p1 := (res->>'party_id')::bigint; c1 := (res->>'role_id')::bigint;
    select count(*) into n from public.customer_addresses where customer_id=c1;
    select count(*) into n2 from public.customer_addresses where customer_id=c1 and is_default;
    r := r || format('T1 create customer: addresses=%s defaults=%s json_addresses=%s -> %s', n, n2, jsonb_array_length(res->'addresses'), case when n=2 and n2=1 and jsonb_array_length(res->'addresses')=2 then 'PASS' else 'FAIL' end) || E'\n';
  exception when others then r := r || format('T1 FAIL sqlstate=%s msg=%s', sqlstate, sqlerrm) || E'\n'; end;

  -- T2 تكرار الدور
  begin
    perform public.save_party_role(p1, null, 'CUSTOMER', null, '{}'::jsonb, null);
    r := r || 'T2 duplicate role -> FAIL (no error)' || E'\n';
  exception when others then r := r || format('T2 duplicate role sqlstate=%s -> %s', sqlstate, case when sqlstate='ERP22' then 'PASS' else 'FAIL' end) || E'\n'; end;

  -- T3 rollback كامل: طرف جديد + عنوان بلا نص
  begin
    perform public.save_party_role(null, '{"name":"tmp75_rb","party_type":"PERSON"}'::jsonb, 'CUSTOMER', null, '{}'::jsonb, '[{"label":"x"}]'::jsonb);
    r := r || 'T3 rollback -> FAIL (no error)' || E'\n';
  exception when others then
    select count(*) into n from public.parties where name='tmp75_rb';
    r := r || format('T3 failing address -> sqlstate=%s leftover parties=%s -> %s', sqlstate, n, case when sqlstate='ERP22' and n=0 then 'PASS' else 'FAIL' end) || E'\n';
  end;

  -- T3b حد ائتمان: دقة زائدة، سالب، دون عملة
  begin
    perform public.save_party_role(null, '{"name":"tmp75_rb2","party_type":"PERSON"}'::jsonb, 'CUSTOMER', null, jsonb_build_object('credit_limit',0.0000123,'credit_limit_currency_id',cur), null);
    r := r || 'T3b scale -> FAIL (no error)' || E'\n';
  exception when others then r := r || format('T3b excess precision sqlstate=%s -> %s', sqlstate, case when sqlstate='ERP22' then 'PASS' else 'FAIL' end) || E'\n'; end;
  begin
    perform public.save_party_role(null, '{"name":"tmp75_rb3","party_type":"PERSON"}'::jsonb, 'CUSTOMER', null, '{"credit_limit":50}'::jsonb, null);
    r := r || 'T3c no currency -> FAIL (no error)' || E'\n';
  exception when others then r := r || format('T3c limit without currency sqlstate=%s -> %s', sqlstate, case when sqlstate='ERP22' then 'PASS' else 'FAIL' end) || E'\n'; end;
  select count(*) into n from public.parties where name like 'tmp75_rb%';
  r := r || format('T3d leftovers after failures=%s -> %s', n, case when n=0 then 'PASS' else 'FAIL' end) || E'\n';

  -- T4 عنوانان افتراضيان في الحمولة
  begin
    perform public.save_party_role(p1, null, 'CUSTOMER', c1, '{}'::jsonb, '[{"address":"x","is_default":true},{"address":"y","is_default":true}]'::jsonb);
    r := r || 'T4 two defaults -> FAIL (no error)' || E'\n';
  exception when others then r := r || format('T4 two defaults sqlstate=%s -> %s', sqlstate, case when sqlstate='ERP22' then 'PASS' else 'FAIL' end) || E'\n'; end;

  -- T5 تبديل الافتراضي
  begin
    res := public.save_party_role(p1, null, 'CUSTOMER', c1, '{}'::jsonb, '[{"label":"new","address":"a3","is_default":true}]'::jsonb);
    select count(*) into n from public.customer_addresses where customer_id=c1 and is_default;
    select count(*) into n2 from public.customer_addresses where customer_id=c1 and is_default and address='a3';
    select count(*) into a_new from public.customer_addresses where customer_id=c1;
    r := r || format('T5 switch default: defaults=%s new_is_default=%s total=%s (no implicit delete) -> %s', n, n2, a_new, case when n=1 and n2=1 and a_new=3 then 'PASS' else 'FAIL' end) || E'\n';
  exception when others then r := r || format('T5 FAIL sqlstate=%s msg=%s', sqlstate, sqlerrm) || E'\n'; end;

  -- T6 عنوان يخص زبوناً آخر
  begin
    res2 := public.save_party_role(null, '{"name":"tmp75 زبون2","party_type":"COMPANY"}'::jsonb, 'CUSTOMER', null, '{}'::jsonb, '[{"address":"other"}]'::jsonb);
    p2 := (res2->>'party_id')::bigint; c2 := (res2->>'role_id')::bigint;
    a_other := (res2->'addresses'->0->>'id')::bigint;
    begin
      perform public.save_party_role(p1, null, 'CUSTOMER', c1, '{}'::jsonb, jsonb_build_array(jsonb_build_object('id',a_other,'address','hijack')));
      r := r || 'T6 foreign address -> FAIL (no error)' || E'\n';
    exception when others then r := r || format('T6 foreign address sqlstate=%s -> %s', sqlstate, case when sqlstate='ERP22' then 'PASS' else 'FAIL' end) || E'\n'; end;
  exception when others then r := r || format('T6 setup FAIL sqlstate=%s msg=%s', sqlstate, sqlerrm) || E'\n'; end;

  -- T7 طرف بالدورين (زبون + مورد)
  begin
    res := public.save_party_role(p1, null, 'SUPPLIER', null, '{"supplier_code":"TMP75-S1","company_name":"شركة tmp75","payment_terms_days":30}'::jsonb, null);
    select count(*) into n from public.customers where party_id=p1;
    select count(*) into n2 from public.suppliers where party_id=p1;
    r := r || format('T7 both roles: customers=%s suppliers=%s -> %s', n, n2, case when n=1 and n2=1 then 'PASS' else 'FAIL' end) || E'\n';
  exception when others then r := r || format('T7 FAIL sqlstate=%s msg=%s', sqlstate, sqlerrm) || E'\n'; end;

  -- T10 تعارض النسخة
  begin
    perform public.save_party_role(p2, '{"name":"stale","expected_updated_at":"2000-01-01T00:00:00Z"}'::jsonb, 'CUSTOMER', c2, '{}'::jsonb, null);
    r := r || 'T10 stale -> FAIL (no error)' || E'\n';
  exception when others then r := r || format('T10 stale party version sqlstate=%s -> %s', sqlstate, case when sqlstate='ERP33' then 'PASS' else 'FAIL' end) || E'\n'; end;
  begin
    resp := public.save_party_role(p2, jsonb_build_object('name','fresh tmp75','expected_updated_at',res2->>'party_updated_at'), 'CUSTOMER', c2, '{}'::jsonb, null);
    r := r || format('T10b fresh version accepted -> %s', case when (select name from public.parties where id=p2)='fresh tmp75' then 'PASS' else 'FAIL' end) || E'\n';
  exception when others then r := r || format('T10b FAIL sqlstate=%s msg=%s', sqlstate, sqlerrm) || E'\n'; end;
  begin
    perform public.save_party_role(p1, null, 'SUPPLIER', (select id from public.suppliers where party_id=p1), '{"supplier_code":"X","expected_updated_at":"2000-01-01T00:00:00Z"}'::jsonb, null);
    r := r || 'T10c stale role -> FAIL (no error)' || E'\n';
  exception when others then r := r || format('T10c stale role version sqlstate=%s -> %s', sqlstate, case when sqlstate='ERP33' then 'PASS' else 'FAIL' end) || E'\n'; end;

  -- T11 مفتاح غير مسموح، مدة سداد سالبة، دور لا يخص الطرف
  begin
    perform public.save_party_role(p2, '{"hack":1}'::jsonb, 'CUSTOMER', c2, '{}'::jsonb, null);
    r := r || 'T11 unknown key -> FAIL' || E'\n';
  exception when others then r := r || format('T11 unknown key sqlstate=%s -> %s', sqlstate, case when sqlstate='ERP22' then 'PASS' else 'FAIL' end) || E'\n'; end;
  begin
    perform public.save_party_role(p1, null, 'SUPPLIER', (select id from public.suppliers where party_id=p1), '{"payment_terms_days":-5}'::jsonb, null);
    r := r || 'T11b negative terms -> FAIL' || E'\n';
  exception when others then r := r || format('T11b negative terms sqlstate=%s -> %s', sqlstate, case when sqlstate='ERP22' then 'PASS' else 'FAIL' end) || E'\n'; end;
  begin
    perform public.save_party_role(p2, null, 'CUSTOMER', c1, '{}'::jsonb, null);
    r := r || 'T11c role of other party -> FAIL' || E'\n';
  exception when others then r := r || format('T11c role id of other party sqlstate=%s -> %s', sqlstate, case when sqlstate='ERP22' then 'PASS' else 'FAIL' end) || E'\n'; end;

  -- T12 تكرار code الطرف (23505) دون أثر جزئي
  begin
    perform public.save_party_role(null, '{"name":"tmp75_dupcode","party_type":"PERSON","code":"TMP75-C1"}'::jsonb, 'CUSTOMER', null, '{}'::jsonb, null);
    r := r || 'T12 dup code -> FAIL' || E'\n';
  exception when others then
    select count(*) into n from public.parties where name='tmp75_dupcode';
    r := r || format('T12 duplicate party code sqlstate=%s leftover=%s -> %s', sqlstate, n, case when sqlstate='23505' and n=0 then 'PASS' else 'FAIL' end) || E'\n';
  end;
  reset role;

  -- ===== مورد فقط (purchasing.create + parties.view، بلا parties.manage) =====
  perform set_config('request.jwt.claims', json_build_object('sub',u_p::text,'role','authenticated')::text, true);
  set local role authenticated;
  begin
    res := public.save_party_role(p2, null, 'SUPPLIER', null, '{"supplier_code":"TMP75-S2","payment_terms_days":10}'::jsonb, null);
    select count(*) into n from public.suppliers where party_id=p2;
    r := r || format('T8 supplier-only user adds SUPPLIER role to existing party: suppliers=%s -> %s', n, case when n=1 then 'PASS' else 'FAIL' end) || E'\n';
  exception when others then r := r || format('T8 FAIL sqlstate=%s msg=%s', sqlstate, sqlerrm) || E'\n'; end;
  begin
    perform public.save_party_role(p2, '{"name":"hijack"}'::jsonb, 'SUPPLIER', (select id from public.suppliers where party_id=p2), '{}'::jsonb, null);
    r := r || 'T8b modify party -> FAIL' || E'\n';
  exception when others then r := r || format('T8b supplier-only modify party sqlstate=%s -> %s', sqlstate, case when sqlstate='ERP16' then 'PASS' else 'FAIL' end) || E'\n'; end;
  begin
    perform public.save_party_role(p2, null, 'CUSTOMER', c2, '{}'::jsonb, null);
    r := r || 'T8c customer role -> FAIL' || E'\n';
  exception when others then r := r || format('T8c supplier-only CUSTOMER role sqlstate=%s -> %s', sqlstate, case when sqlstate='ERP16' then 'PASS' else 'FAIL' end) || E'\n'; end;
  begin
    perform public.save_party_role(null, '{"name":"tmp75_np","party_type":"PERSON"}'::jsonb, 'SUPPLIER', null, '{}'::jsonb, null);
    r := r || 'T8d new party -> FAIL' || E'\n';
  exception when others then r := r || format('T8d supplier-only create new party sqlstate=%s -> %s', sqlstate, case when sqlstate='ERP16' then 'PASS' else 'FAIL' end) || E'\n'; end;
  reset role;

  -- ===== مدقق: قراءة فقط =====
  perform set_config('request.jwt.claims', json_build_object('sub',u_a::text,'role','authenticated')::text, true);
  set local role authenticated;
  begin
    perform public.save_party_role(p2, null, 'SUPPLIER', null, '{}'::jsonb, null);
    r := r || 'T9 auditor -> FAIL' || E'\n';
  exception when others then r := r || format('T9 auditor sqlstate=%s -> %s', sqlstate, case when sqlstate='ERP16' then 'PASS' else 'FAIL' end) || E'\n'; end;
  reset role;

  -- ===== anon =====
  perform set_config('request.jwt.claims', json_build_object('role','anon')::text, true);
  set local role anon;
  begin
    perform public.save_party_role(null, '{"name":"x","party_type":"PERSON"}'::jsonb, 'CUSTOMER', null, '{}'::jsonb, null);
    r := r || 'T13 anon -> FAIL' || E'\n';
  exception when insufficient_privilege then r := r || 'T13 anon EXECUTE denied SQLSTATE 42501 -> PASS' || E'\n';
            when others then r := r || format('T13 anon sqlstate=%s -> FAIL', sqlstate) || E'\n'; end;
  reset role;

  raise exception 'B75_TEST_RESULT%', r;
end
$t$;
