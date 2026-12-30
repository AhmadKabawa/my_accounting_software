-- Approved test project only. All owner history fixtures roll back.
begin;
set local lock_timeout='4s';
set local statement_timeout='45s';
create function pg_temp.drawer_actor(p_role bigint,p_branch bigint,p_terminal bigint)
returns uuid language plpgsql as $$
declare
  actor uuid:=gen_random_uuid();
  tag text:='pos-drawer-'||actor::text;
  party_id bigint;
  employee_id bigint;
begin
  insert into auth.users(id,email,aud,role)
  values(actor,tag||'@example.invalid','authenticated','authenticated');
  insert into public.parties(party_type,name) values('PERSON',tag) returning id into party_id;
  insert into public.employees(party_id,branch_id) values(party_id,p_branch) returning id into employee_id;
  insert into public.users(id,employee_id,username,email)
  values(actor,employee_id,'td_'||replace(actor::text,'-',''),tag||'@example.invalid');
  insert into public.user_roles(user_id,role_id) values(actor,p_role);
  insert into public.user_branch_access(user_id,branch_id,can_view,can_operate)
  values(actor,p_branch,true,true);
  if p_terminal is not null then
    insert into public.user_pos_terminals(user_id,pos_terminal_id,is_default)
    values(actor,p_terminal,true);
  end if;
  return actor;
end $$;

create function pg_temp.drawer_jwt(p_actor uuid) returns void language sql as $$
  select set_config('request.jwt.claim.sub',p_actor::text,true),
    set_config('request.jwt.claims',jsonb_build_object('sub',p_actor,'role','authenticated')::text,true)
$$;

do $history$
declare
  v_branch bigint;
  outside_branch bigint;
  bank bigint;
  ccy bigint:=erp.base_currency_id();
  writer_role bigint;
  owner_only_role bigint;
  sales_role bigint;
  staff uuid;
  outside_actor uuid;
  owner_only uuid;
  sales_actor uuid;
  owner_party bigint;
  reason_id bigint;
  first_id bigint;
  next_id bigint;
  foreign_id bigint;
  reversed_id bigint;
  response jsonb;
  tag text:='ob7_'||left(replace(gen_random_uuid()::text,'-',''),14);
  paid_at timestamptz:=now()-interval '1 minute';
begin
  select t.branch_id,a.account_id into strict v_branch,bank
  from public.pos_terminals t cross join lateral erp.pos_tender_accounts(t.id) a
  where t.is_active and a.account_type='BANK' and a.currency_id=ccy order by t.id limit 1;
  select min(b.id) into outside_branch from public.branches b where b.id<>v_branch;
  if outside_branch is null then raise exception 'Another branch is required'; end if;
  select r.id into strict reason_id from public.payment_reasons r
  where r.is_active and r.payment_type='OWNER_CONTRIBUTION' and r.gl_account_id is not null order by r.id limit 1;

  insert into public.roles(code,name) values(tag,tag) returning id into writer_role;
  insert into public.roles(code,name) values(tag||'_owner',tag||'_owner') returning id into owner_only_role;
  insert into public.roles(code,name) values(tag||'_sales',tag||'_sales') returning id into sales_role;
  insert into public.role_permissions(role_id,permission_id)
    select writer_role,p.id from public.permissions p where p.code in ('owner.transactions','finance.view','finance.payments','payment.cancel')
    union all select owner_only_role,p.id from public.permissions p where p.code='owner.transactions'
    union all select sales_role,p.id from public.permissions p where p.code in ('owner.transactions','sales.view');
  staff:=pg_temp.drawer_actor(writer_role,v_branch,null);
  outside_actor:=pg_temp.drawer_actor(writer_role,outside_branch,null);
  owner_only:=pg_temp.drawer_actor(owner_only_role,v_branch,null);
  sales_actor:=pg_temp.drawer_actor(sales_role,v_branch,null);

  insert into public.parties(party_type,name) values('PERSON',tag) returning id into owner_party;
  insert into public.owners(party_id,is_active) values(owner_party,true);
  insert into public.payments(branch_id,party_id,payment_type,reason_id,payment_date,status)
    values(v_branch,owner_party,'OWNER_CONTRIBUTION',reason_id,paid_at,'DRAFT') returning id into first_id;
  insert into public.payment_lines(payment_id,financial_account_id,currency_id,amount,direction,line_type,payment_method)
    values(first_id,bank,ccy,4,'IN','PAYMENT','BANK_TRANSFER');
  insert into public.payments(branch_id,party_id,payment_type,payment_date,status)
    values(v_branch,owner_party,'OWNER_WITHDRAWAL',paid_at,'DRAFT') returning id into next_id;
  insert into public.payments(branch_id,party_id,payment_type,payment_date,status)
    values(outside_branch,owner_party,'OWNER_CONTRIBUTION',paid_at,'DRAFT') returning id into foreign_id;
  perform pg_temp.drawer_jwt(staff);
  set local role authenticated;

  if (select p.id from public.payments p where p.party_id=owner_party and p.payment_type in ('OWNER_WITHDRAWAL','OWNER_CONTRIBUTION')
      order by p.payment_date desc,p.id desc limit 1) is distinct from next_id
    or (select p.id from public.payments p where p.party_id=owner_party and p.payment_type in ('OWNER_WITHDRAWAL','OWNER_CONTRIBUTION')
      order by p.payment_date desc,p.id desc limit 1 offset 1) is distinct from first_id
    or exists(select 1 from public.payments p where p.id=foreign_id)
    or not exists(select 1 from public.payments p join public.payment_reasons r on r.id=p.reason_id
          join public.payment_lines l on l.payment_id=p.id
          join public.financial_accounts a on a.id=l.financial_account_id
          join public.currencies c on c.id=l.currency_id
          where p.id=first_id and r.name is not null and a.name is not null and l.amount=4 and c.code is not null) then
    raise exception 'Movement page ordering, scope or nested fields changed';
  end if;
  perform public.post_payment(first_id);
  response:=public.reverse_payment(first_id,'Roll-back-only owner history');
  reversed_id:=(response->>'reversal_payment_id')::bigint;
  if not exists(select 1 from public.payments p where p.id=first_id and p.status='REVERSED')
    or not exists(select 1 from public.payments p where p.id=reversed_id and p.status='POSTED' and p.reversal_of_payment_id=first_id) then
    raise exception 'Reversal states not exposed to an authorized history actor';
  end if;
  reset role;

  perform pg_temp.drawer_jwt(owner_only);
  set local role authenticated;
  if not exists(select 1 from public.owners o where o.party_id=owner_party)
     or exists(select 1 from public.payments p where p.party_id=owner_party) then
    raise exception 'Owner-only permission grants an unexpected financial history read';
  end if;
  reset role;
  perform pg_temp.drawer_jwt(sales_actor);
  set local role authenticated;
  if not exists(select 1 from public.payment_lines l where l.payment_id=first_id)
     or exists(select 1 from public.financial_accounts a where a.id=bank) then
    raise exception 'Optional account label did not follow financial account RLS';
  end if;
  reset role;
  perform pg_temp.drawer_jwt(outside_actor);
  set local role authenticated;
  if exists(select 1 from public.payments p where p.id in (first_id,next_id,reversed_id))
     or not exists(select 1 from public.payments p where p.id=foreign_id) then
    raise exception 'Branch payment history scope mismatch';
  end if;
  reset role;
end $history$;
select 'OWNER_MOVEMENT_PAGING_AND_SCOPE_PASS' as outcome;
rollback;
