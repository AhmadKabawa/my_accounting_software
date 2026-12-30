-- Test project only. A synthetic standalone journal is seeded inside a rollback-only transaction.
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

do $journal$
declare
  branch_id bigint;
  other_branch bigint;
  bank_gl bigint;
  expense_gl bigint;
  base_currency bigint:=erp.base_currency_id();
  accounting_role bigint;
  actor uuid;
  outsider uuid;
  journal_id bigint;
  reversal_id bigint;
  result jsonb;
  tag text:='journb71_'||left(replace(gen_random_uuid()::text,'-',''),16);
begin
  select t.branch_id,fa.gl_account_id into strict branch_id,bank_gl
    from public.pos_terminals t cross join lateral erp.pos_tender_accounts(t.id) a
    join public.financial_accounts fa on fa.id=a.account_id
    where t.is_active and a.account_type='BANK' and a.currency_id=base_currency and fa.gl_account_id is not null
    order by t.id limit 1;
  select min(id) into other_branch from public.branches b where b.id<>branch_id;
  select e.gl_account_id into strict expense_gl from public.expense_categories e
    where e.is_active and e.gl_account_id is not null and e.gl_account_id<>bank_gl order by e.id limit 1;
  if other_branch is null then raise exception 'A second test branch is required'; end if;

  insert into public.roles(code,name) values(tag,tag) returning id into accounting_role;
  insert into public.role_permissions(role_id,permission_id)
    select accounting_role,id from public.permissions where code in ('accounting.post','accounting.view');
  actor:=pg_temp.drawer_actor(accounting_role,branch_id,null);
  outsider:=pg_temp.drawer_actor(accounting_role,other_branch,null);
  perform pg_temp.drawer_jwt(actor);
  journal_id:=erp.post_journal(erp.local_date(),branch_id,tag,'MANUAL',null,
    jsonb_build_array(erp.jl_line(expense_gl,null,base_currency,1,6,false,6,'Synthetic debit',false),
      erp.jl_line(bank_gl,null,base_currency,1,6,true,6,'Synthetic credit',false)),null);

  set local role authenticated;
  begin
    update public.journal_entry_lines l set description='Rejected change' where l.journal_entry_id=journal_id;
    raise exception 'Posted journal lines did not reject the edit';
  exception when sqlstate 'ERP03' then null;
  end;
  reset role;
  perform pg_temp.drawer_jwt(outsider);
  set local role authenticated;
  begin
    perform public.reverse_journal_entry(journal_id,'Wrong branch');
    raise exception 'Wrong branch could reverse the synthetic journal';
  exception when sqlstate 'ERP16' then null;
  end;
  reset role;
  perform pg_temp.drawer_jwt(actor);
  set local role authenticated;
  result:=public.reverse_journal_entry(journal_id,'Rollback-only journal reversal');
  reversal_id:=(result->>'reversal_journal_id')::bigint;
  if public.reverse_journal_entry(journal_id,'Replay') is distinct from result then
    raise exception 'Reversal replay did not return the same result';
  end if;
  reset role;
  if not exists(select 1 from public.journal_entries j where j.id=journal_id and j.status='REVERSED')
    or (select count(*) from public.journal_entries j where j.reversal_of_id=journal_id)<>1
    or not exists(select 1 from public.journal_entry_lines l
      where l.journal_entry_id=reversal_id and l.gl_account_id=expense_gl and l.credit_base=6)
    or not exists(select 1 from public.journal_entry_lines l
      where l.journal_entry_id=reversal_id and l.gl_account_id=bank_gl and l.debit_base=6) then
    raise exception 'Expected one balanced inverse of the original journal';
  end if;
end $journal$;
select 'B71_JOURNAL_LOCK_AND_ACC03_REVERSAL_PASS' as outcome;
rollback;
