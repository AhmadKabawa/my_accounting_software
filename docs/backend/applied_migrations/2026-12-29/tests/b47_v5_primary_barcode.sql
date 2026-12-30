-- Test database only, synthetic barcode fixtures and actor. End in ROLLBACK.
begin;
set local lock_timeout = '3s';
set local statement_timeout = '20s';
do $setup$
declare
  a uuid := gen_random_uuid();
  fixture text := 'b47'||left(replace(a::text,'-',''),16);
  fixture_role bigint;
  fixture_party bigint;
  fixture_employee bigint;
  fixture_branch bigint;
  target bigint;
begin
  select min(id) into fixture_branch from public.branches;
  select v.id into strict target from public.product_variants v
  where v.is_active and not exists(select from public.barcodes b where b.variant_id=v.id and b.is_primary)
  order by v.id limit 1;
  insert into public.roles(code,name) values(fixture,fixture) returning id into fixture_role;
  insert into public.role_permissions(role_id,permission_id)
    select fixture_role,id from public.permissions where code='catalog.manage';
  insert into auth.users(id,email,aud,role) values(a,fixture||'@example.invalid','authenticated','authenticated');
  insert into public.parties(party_type,name) values('PERSON',fixture) returning id into fixture_party;
  insert into public.employees(party_id,branch_id,employee_code)
    values(fixture_party,fixture_branch,fixture) returning id into fixture_employee;
  insert into public.users(id,employee_id,username,email) values(a,fixture_employee,fixture,fixture||'@example.invalid');
  insert into public.user_roles(user_id,role_id) values(a,fixture_role);
  perform set_config('closeout.b47_actor',a::text,true);
  perform set_config('closeout.b47_target',target::text,true);
  perform set_config('closeout.b47_prefix',fixture,true);
end $setup$;
set local role authenticated;
do $check$
declare
  target bigint := current_setting('closeout.b47_target')::bigint;
  fixture text := current_setting('closeout.b47_prefix');
  actor text := current_setting('closeout.b47_actor');
  failed_constraint text;
begin
  perform set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000001',true);
  perform set_config('request.jwt.claims','{"sub":"00000000-0000-0000-0000-000000000001","role":"authenticated"}',true);
  begin
    insert into public.barcodes(variant_id,barcode,barcode_type,is_primary)
      values(target,fixture||'D','CODE128',false);
    raise exception 'Expected denial without catalog.manage';
  exception when insufficient_privilege then null;
  end;

  perform set_config('request.jwt.claim.sub',actor,true);
  perform set_config('request.jwt.claims',jsonb_build_object('sub',actor,'role','authenticated')::text,true);
  insert into public.barcodes(variant_id,barcode,barcode_type,is_primary)
    values(target,fixture||'P','CODE128',true),(target,fixture||'N','CODE128',false);
  begin
    insert into public.barcodes(variant_id,barcode,barcode_type,is_primary)
      values(target,fixture||'R','CODE128',false),(target,fixture||'S','CODE128',true);
    raise exception 'Expected a unique violation for the second primary barcode';
  exception when unique_violation then
    get stacked diagnostics failed_constraint=constraint_name;
    if failed_constraint is distinct from 'ux_barcodes_one_primary' then raise; end if;
  end;
  if exists(select from public.barcodes where barcode in (fixture||'D',fixture||'R',fixture||'S'))
     or (select count(*) from public.barcodes where variant_id=target and is_primary) <> 1
     or not exists(select from public.barcodes where barcode=fixture||'N' and not is_primary)
  then raise exception 'Barcode permission or atomicity assertion failed'; end if;
end $check$;
rollback;
select 'B47 V5: one primary, atomic rejected barcode batch and denial passed' as result;
