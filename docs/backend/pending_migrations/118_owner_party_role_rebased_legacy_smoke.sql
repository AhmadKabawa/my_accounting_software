-- Legacy B75 smoke, run on the baseline and again on the 118 candidate.
-- Roll back the outer test transaction. No HTTP/JWT requests.
do $legacy$
declare
  tag text := 'b75' || left(replace(gen_random_uuid()::text,'-',''),16);
  actor uuid := gen_random_uuid();
  role_id bigint;
  actor_party bigint;
  employee_id bigint;
  target_branch bigint;
  customer_result jsonb;
  supplier_result jsonb;
begin
  select min(id) into target_branch from public.branches;
  insert into public.roles(code,name) values(tag,tag) returning id into role_id;
  insert into public.role_permissions(role_id,permission_id)
    select role_id,id from public.permissions where code in ('parties.view','parties.manage');
  insert into auth.users(id,email,aud,role)
    values(actor,tag||'@example.invalid','authenticated','authenticated');
  insert into public.parties(party_type,name) values('PERSON',tag) returning id into actor_party;
  insert into public.employees(party_id,branch_id,employee_code)
    values(actor_party,target_branch,tag) returning id into employee_id;
  insert into public.users(id,employee_id,username,email) values(actor,employee_id,tag,tag||'@example.invalid');
  insert into public.user_roles(user_id,role_id) values(actor,role_id);
  perform set_config('request.jwt.claim.sub',actor::text,true);
  perform set_config('request.jwt.claims',jsonb_build_object('sub',actor,'role','authenticated')::text,true);
  set local role authenticated;
  customer_result := public.save_party_role(null,
    jsonb_build_object('party_type','PERSON','name',tag||'customer'),
    'CUSTOMER',null,'{}','[{"label":"office","address":"test","is_default":true}]');
  if customer_result->>'role' is distinct from 'CUSTOMER'
     or jsonb_array_length(customer_result->'addresses') is distinct from 1 then
    raise exception 'Legacy customer and address were not saved together';
  end if;
  supplier_result := public.save_party_role(null,
    jsonb_build_object('party_type','PERSON','name',tag||'supplier'),
    'SUPPLIER',null,'{}',null);
  if supplier_result->>'role' is distinct from 'SUPPLIER' or supplier_result->>'role_id' is null then
    raise exception 'Legacy supplier creation failed';
  end if;
  reset role;
end $legacy$;
