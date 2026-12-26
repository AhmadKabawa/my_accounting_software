-- Rollback-only contract tests for an isolated Supabase-compatible database.
begin;

do $$
declare
  expense_fn regprocedure := 'public.expense_list_summary(bigint,timestamptz,timestamptz,bigint,bigint,text,text)'::regprocedure;
  voucher_fn regprocedure := 'public.payment_voucher_list_summary(bigint,timestamptz,timestamptz,text,text,bigint,bigint,text)'::regprocedure;
  category_id bigint;
begin
  if exists (select from pg_proc where oid in (expense_fn, voucher_fn) and prosecdef) then
    raise exception 'Summary RPCs must respect the caller RLS';
  end if;
  if has_function_privilege('anon', expense_fn, 'execute')
      or has_function_privilege('anon', voucher_fn, 'execute')
      or not has_function_privilege('authenticated', expense_fn, 'execute')
      or not has_function_privilege('authenticated', voucher_fn, 'execute') then
    raise exception 'Summary RPC grants differ from the authenticated-only contract';
  end if;

  insert into public.expense_categories(name) values ('Screen standard test category')
    returning id into category_id;
  if not exists (
    select from public.expense_categories c
    where c.id = category_id and c.payee_kind = 'ANY' and c.default_financial_account_id is null
  ) then
    raise exception 'Legacy-compatible category defaults changed';
  end if;
  begin
    update public.expense_categories set payee_kind = 'INVALID' where id = category_id;
    raise exception 'Invalid category payee type was accepted';
  exception when check_violation then null;
  end;
end;
$$;

set local role authenticated;
select set_config('request.jwt.claim.sub', '', true);
select set_config('request.jwt.claims', '{}', true);
do $$
begin
  begin
    perform public.expense_list_summary(-1);
    raise exception 'Unscoped expense summary was accepted';
  exception when sqlstate 'ERP16' then null;
  end;
  begin
    perform public.payment_voucher_list_summary(-1);
    raise exception 'Unscoped voucher summary was accepted';
  exception when sqlstate 'ERP16' then null;
  end;
end;
$$;

rollback;
