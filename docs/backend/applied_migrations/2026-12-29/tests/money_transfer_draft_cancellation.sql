-- Approved test project only; no permanent rows.
begin;
set local lock_timeout='4s';
set local statement_timeout='35s';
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

do $cancel$
declare
  v_branch bigint;
  outside_branch bigint;
  cash_account bigint;
  bank_account bigint;
  manage_role bigint;
  view_role bigint;
  actor uuid;
  viewer uuid;
  outsider uuid;
  transfer bigint;
  draft_version timestamptz;
  cancelled_version timestamptz;
  tag text:='tbcancel_'||left(replace(gen_random_uuid()::text,'-',''),14);
begin
  select t.branch_id,a.account_id,z.account_id into strict v_branch,cash_account,bank_account
    from public.pos_terminals t cross join lateral erp.pos_tender_accounts(t.id) a
    cross join lateral erp.pos_tender_accounts(t.id) z
    join public.financial_accounts f on f.id=z.account_id
    where t.is_active and a.account_type='CASH' and z.account_type='BANK'
      and a.currency_id=z.currency_id and f.branch_id=t.branch_id order by t.id limit 1;
  select min(b.id) into outside_branch from public.branches b where b.id<>v_branch;
  if outside_branch is null then raise exception 'Second branch required'; end if;
  insert into public.roles(code,name) values(tag,tag) returning id into manage_role;
  insert into public.roles(code,name) values(tag||'_view',tag||'_view') returning id into view_role;
  insert into public.role_permissions(role_id,permission_id)
    select manage_role,id from public.permissions where code='finance.manage'
    union all select view_role,id from public.permissions where code='finance.view';
  actor:=pg_temp.drawer_actor(manage_role,v_branch,null);
  viewer:=pg_temp.drawer_actor(view_role,v_branch,null);
  outsider:=pg_temp.drawer_actor(manage_role,outside_branch,null);

  perform pg_temp.drawer_jwt(actor);
  set local role authenticated;
  insert into public.money_transfers(from_account_id,to_account_id,from_amount,to_amount,transfer_date,status)
    values(cash_account,bank_account,4,4,now(),'DRAFT') returning id,updated_at into transfer,draft_version;
  reset role;
  perform pg_temp.drawer_jwt(viewer);
  set local role authenticated;
  update public.money_transfers t set status='CANCELLED' where t.id=transfer and t.status='DRAFT' and t.updated_at=draft_version;
  if found then raise exception 'View-only actor cancelled the draft'; end if;
  reset role;
  perform pg_temp.drawer_jwt(outsider);
  set local role authenticated;
  update public.money_transfers t set status='CANCELLED' where t.id=transfer and t.status='DRAFT' and t.updated_at=draft_version;
  if found then raise exception 'Out-of-branch actor cancelled the draft'; end if;
  reset role;

  perform pg_temp.drawer_jwt(actor);
  set local role authenticated;
  update public.money_transfers t set status='CANCELLED' where t.id=transfer and t.status='DRAFT' and t.updated_at=draft_version
    returning t.updated_at into cancelled_version;
  if not found then raise exception 'Expected owned operating-scope cancellation'; end if;
  update public.money_transfers t set status='CANCELLED' where t.id=transfer and t.status='DRAFT' and t.updated_at=draft_version;
  if found then raise exception 'Cancelled draft transitioned a second time'; end if;
  begin
    perform public.post_money_transfer(transfer);
    raise exception 'Cancelled draft could be posted';
  exception when sqlstate 'ERP02' then null;
  end;
  reset role;
  if not exists(select 1 from public.money_transfers t where t.id=transfer and t.status='CANCELLED'
        and t.updated_at=cancelled_version and t.reversal_of_id is null)
     or exists(select 1 from public.financial_transactions f where f.source_money_transfer_id=transfer)
     or exists(select 1 from public.money_transfers t where t.reversal_of_id=transfer) then
    raise exception 'Draft cancellation created finance effects';
  end if;
end $cancel$;
select 'MONEY_TRANSFER_DRAFT_CANCELLATION_PASS' as outcome;
rollback;
