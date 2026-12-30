do $baseline$ begin
 assert to_regprocedure('public.deactivate_gl_account(bigint)') is null;
 assert (select count(*) from pg_constraint where confrelid='public.gl_accounts'::regclass and contype='f')=9,'GL references changed; review before installing';
 assert (select md5(replace(prosrc,chr(13),'')) from pg_proc where oid='erp.gl_account_guard()'::regprocedure)='1c7c30239a7e508721423c3000707b4e';
end $baseline$;

create function erp.gl_account_reference_counts(p_account bigint) returns jsonb
language sql stable security definer set search_path='' as $counts$
select jsonb_build_object(
    'active_children',(select count(*) from public.gl_accounts where parent_id=p_account and is_active),
    'deferred_expense_accruals',(select count(*) from erp.deferred_expense_accruals where liability_gl_id=p_account),
    'salary_accruals',(select count(*) from erp.salary_accruals where payable_gl_id=p_account),
    'expense_categories',(select count(*) from public.expense_categories where gl_account_id=p_account),
    'financial_accounts',(select count(*) from public.financial_accounts where gl_account_id=p_account),
    'gl_account_mappings',(select count(*) from public.gl_account_mappings where gl_account_id=p_account),
    'journal_entry_lines',(select count(*) from public.journal_entry_lines where gl_account_id=p_account),
    'payment_reasons',(select count(*) from public.payment_reasons where gl_account_id=p_account),
    'tax_rates',(select count(*) from public.tax_rates where gl_account_id=p_account)
);
$counts$;

create function erp.require_global_gl_management() returns void
language plpgsql stable security definer set search_path='' as $perm$
begin
  perform erp.require_perm(array['accounting.manage']);
  if auth.uid() is not null and exists(select 1 from public.branches b where b.is_active and not erp.can_access_branch(b.id,true)) then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','Global account management requires every active branch');
  end if;
end $perm$;

create function erp.guard_active_gl_reference() returns trigger
language plpgsql volatile security definer set search_path='' as $reference$
declare account_id bigint; target public.gl_accounts;
begin
  account_id:=(to_jsonb(new)->>tg_argv[0])::bigint;
  if account_id is null then return new; end if;
  if tg_op='UPDATE' and account_id is not distinct from (to_jsonb(old)->>tg_argv[0])::bigint then return new; end if;
  select * into target from public.gl_accounts where id=account_id for share;
  if target.id is null or not target.is_active or not target.is_postable then
    perform erp.raise_err('ERP09','GL_ACCOUNT_NOT_POSTABLE','Referenced GL account must be active and postable');
  end if;
  return new;
end $reference$;
create trigger acc01_active_gl_reference before insert or update of liability_gl_id on erp.deferred_expense_accruals
  for each row execute function erp.guard_active_gl_reference('liability_gl_id');
create trigger acc01_active_gl_reference before insert or update of payable_gl_id on erp.salary_accruals
  for each row execute function erp.guard_active_gl_reference('payable_gl_id');
create trigger acc01_active_gl_reference before insert or update of gl_account_id on public.expense_categories
  for each row execute function erp.guard_active_gl_reference('gl_account_id');
create trigger acc01_active_gl_reference before insert or update of gl_account_id on public.financial_accounts
  for each row execute function erp.guard_active_gl_reference('gl_account_id');
create trigger acc01_active_gl_reference before insert or update of gl_account_id on public.gl_account_mappings
  for each row execute function erp.guard_active_gl_reference('gl_account_id');
create trigger acc01_active_gl_reference before insert or update of gl_account_id on public.journal_entry_lines
  for each row execute function erp.guard_active_gl_reference('gl_account_id');
create trigger acc01_active_gl_reference before insert or update of gl_account_id on public.payment_reasons
  for each row execute function erp.guard_active_gl_reference('gl_account_id');
create trigger acc01_active_gl_reference before insert or update of gl_account_id on public.tax_rates
  for each row execute function erp.guard_active_gl_reference('gl_account_id');

create function erp.guard_gl_account_deactivation() returns trigger
language plpgsql volatile security definer set search_path='' as $guard$
declare refs jsonb; parent_active boolean;
begin
  if new.is_active and new.parent_id is not null
    and (tg_op='INSERT' or new.parent_id is distinct from old.parent_id or new.is_active is distinct from old.is_active) then
    select a.is_active into parent_active from public.gl_accounts a where a.id=new.parent_id for share;
    if parent_active is distinct from true then
      perform erp.raise_err('ERP22','INVALID_STATE','An active child needs an active parent','GL_PARENT_INACTIVE');
    end if;
  end if;
  if tg_op='UPDATE' and ((old.is_active and not new.is_active) or (old.is_postable and not new.is_postable)) then
    perform erp.require_global_gl_management();
    if current_setting('transaction_isolation')<>'read committed' then
      raise exception using errcode='25001',message='GL deactivation requires READ COMMITTED';
    end if;
    refs:=erp.gl_account_reference_counts(old.id);
    if old.is_system or exists(select 1 from jsonb_each_text(refs) r
       where r.value::bigint>0 and (not new.is_active or r.key<>'active_children')) then
      perform erp.raise_err('ERP22','INVALID_STATE','Account is protected or referenced','GL_ACCOUNT_IN_USE');
    end if;
  end if;
  return new;
end $guard$;

-- Serialize parent, postability and activation changes with the existing hierarchy lock.
drop trigger acc01_serialize_gl_hierarchy on public.gl_accounts;
create trigger acc01_serialize_gl_hierarchy before insert or update of parent_id,is_postable,is_active on public.gl_accounts
for each statement execute function erp.lock_gl_hierarchy_write();
create trigger acc01_guard_gl_deactivation before insert or update of is_active,is_postable,parent_id on public.gl_accounts
for each row execute function erp.guard_gl_account_deactivation();

create function public.gl_account_deactivation_snapshot(p_account bigint) returns jsonb
language plpgsql stable security definer set search_path='' as $snapshot$
declare a public.gl_accounts; refs jsonb; valid_mapping_count bigint; invalid_mapping_count bigint;
begin
  perform erp.require_global_gl_management();
  select * into a from public.gl_accounts where id=p_account;
  if a.id is null then perform erp.raise_err('ERP22','INVALID_STATE','GL account unavailable'); end if;
  refs:=erp.gl_account_reference_counts(a.id);
  select count(*) filter(where g.is_active and g.is_postable),
    count(*) filter(where not(g.is_active and g.is_postable))
  into valid_mapping_count,invalid_mapping_count
  from public.gl_account_mappings m join public.gl_accounts g on g.id=m.gl_account_id;
  return jsonb_build_object('account_id',a.id,'active',a.is_active,'system',a.is_system,
    'references',refs,'valid_mapping_count',valid_mapping_count,'invalid_mapping_count',invalid_mapping_count,
    'can_deactivate',a.is_active and not a.is_system
      and not exists(select 1 from jsonb_each_text(refs) r where r.value::bigint>0));
end $snapshot$;

create function public.deactivate_gl_account(p_account bigint) returns jsonb
language plpgsql volatile security definer set search_path='' as $deactivate$
declare target public.gl_accounts;
begin
  perform erp.require_global_gl_management();
  -- The UPDATE obtains the hierarchy lock before locking its account row.
  update public.gl_accounts a set is_active=false where a.id=p_account and a.is_active returning a.* into target;
  if not found and not exists(select 1 from public.gl_accounts a where a.id=p_account) then
    perform erp.raise_err('ERP22','INVALID_STATE','GL account unavailable');
  end if;
  return public.gl_account_deactivation_snapshot(p_account);
end $deactivate$;
revoke execute on function erp.gl_account_reference_counts(bigint),erp.require_global_gl_management(),
 erp.guard_active_gl_reference(),erp.guard_gl_account_deactivation() from public,anon,authenticated;
revoke execute on function public.gl_account_deactivation_snapshot(bigint),public.deactivate_gl_account(bigint) from public,anon;
grant execute on function public.gl_account_deactivation_snapshot(bigint),public.deactivate_gl_account(bigint) to authenticated,service_role;
notify pgrst,'reload schema';
