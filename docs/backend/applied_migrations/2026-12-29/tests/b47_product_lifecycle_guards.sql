-- Product lifecycle via the table and draft RPC, approved test project only.
begin;
set local lock_timeout='4s';
set local statement_timeout='35s';
do $setup$
declare
  a uuid := gen_random_uuid();
  fixture text := 'b47'||left(replace(a::text,'-',''),16);
  fixture_role bigint;
  fixture_party bigint;
  fixture_employee bigint;
  fixture_branch bigint;
begin
  select min(id) into fixture_branch from public.branches;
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
  perform set_config('closeout.b47_prefix',fixture,true);
end $setup$;


set local role authenticated;
do $lifecycle$
declare
  actor text := current_setting('closeout.b47_actor');
  tag text := current_setting('closeout.b47_prefix');
  open_type bigint;
  required_type bigint;
  p_id bigint;
  incomplete_id bigint;
  details text;
begin
  perform set_config('request.jwt.claim.sub',actor,true);
  perform set_config('request.jwt.claims',jsonb_build_object('sub',actor,'role','authenticated')::text,true);
  select t.id into strict open_type from public.product_types t
    where not exists(select 1 from public.product_type_option_sets s where s.product_type_id=t.id and s.is_required)
    and not exists(select 1 from public.product_type_attributes a where a.product_type_id=t.id and a.is_required)
    order by t.id limit 1;
  select t.id into strict required_type from public.product_types t
    where exists(select 1 from public.product_type_attributes x join public.attributes a on a.id=x.attribute_id
        where x.product_type_id=t.id and x.is_required and a.is_active)
    order by t.id limit 1;

  begin
    insert into public.products(name,slug,product_type_id,status)
      values(tag||'bad',tag||'bad',open_type,'published');
    raise exception 'Direct creation of a published product must fail';
  exception when sqlstate 'ERP29' then null;
  end;
  incomplete_id:=(public.create_product_draft(
    jsonb_build_object('name',tag||'required','slug',tag||'required','product_type_id',required_type),'[]','{}',false,false)->>'product_id')::bigint;
  if not exists(select 1 from public.product_missing_required(incomplete_id) where kind='attribute') then
    raise exception 'Required active attribute was absent from readiness';
  end if;
  begin
    update public.products set status='published' where id=incomplete_id and status='draft';
    raise exception 'Published a draft missing a required attribute';
  exception when sqlstate 'ERP28' then
    get stacked diagnostics details=pg_exception_detail;
    if details is distinct from 'REQUIRED_ATTRIBUTES_MISSING' then raise; end if;
  end;

  p_id:=(public.create_product_draft(jsonb_build_object('name',tag,'slug',tag,'product_type_id',open_type),
    '[]','{}',false,false)->>'product_id')::bigint;
  update public.products set status='published' where id=p_id and status='draft';
  if not found then raise exception 'Allowed draft publish matched zero rows'; end if;
  begin
    update public.products set product_type_id=required_type where id=p_id and status='published';
    raise exception 'Published definition was checked against the old type';
  exception when sqlstate 'ERP28' then
    get stacked diagnostics details=pg_exception_detail;
    if details is distinct from 'REQUIRED_ATTRIBUTES_MISSING' then raise; end if;
  end;

  update public.products set status='archived' where id=p_id and status='published';
  if not found then raise exception 'Allowed archive matched zero rows'; end if;
  update public.products set status='draft' where id=p_id and status='archived';
  if not found then raise exception 'Allowed restore matched zero rows'; end if;
  insert into public.product_variants(product_id,sku) values(p_id,upper(tag)||'LOCK');
  begin
    update public.products set product_type_id=required_type where id=p_id and status='draft';
    raise exception 'Changing type with an existing variant must fail';
  exception when sqlstate 'ERP28' then
    get stacked diagnostics details=pg_exception_detail;
    if details is distinct from 'PRODUCT_TYPE_LOCKED' then raise; end if;
  end;

  if exists(select 1 from public.products where slug=tag||'bad')
     or (select status from public.products where id=incomplete_id) is distinct from 'draft'
     or (select product_type_id from public.products where id=p_id) is distinct from open_type then
    raise exception 'Rejected lifecycle actions changed stored state';
  end if;
end $lifecycle$;
set constraints all immediate;
reset role;
select 'B47_LIFECYCLE_AND_TYPE_GUARDS_PASS' as outcome;
rollback;
