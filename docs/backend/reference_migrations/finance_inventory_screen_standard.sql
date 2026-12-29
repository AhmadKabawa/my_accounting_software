-- Pending. Apply only through the controlled migration workflow.
begin;

alter table public.expense_categories
  add column payee_kind text not null default 'ANY',
  add column default_financial_account_id bigint
    references public.financial_accounts(id) on delete set null,
  add constraint expense_categories_payee_kind_check
    check (payee_kind in ('NONE', 'SUPPLIER', 'EMPLOYEE', 'ANY'));

comment on column public.expense_categories.default_financial_account_id is
  'Editable suggestion only. The client must validate the current branch, active account and permission.';

create function public.expense_list_summary(
  p_branch bigint,
  p_from timestamptz default null,
  p_until timestamptz default null,
  p_category bigint default null,
  p_account bigint default null,
  p_status text default null,
  p_reference text default null
) returns jsonb
language plpgsql stable security invoker set search_path = ''
as $$
begin
  perform erp.require_perm(array['finance.view', 'finance.expenses', 'accounting.view', 'reports.view']);
  if p_branch is null or erp.can_access_branch(p_branch, false) is not true then
    perform erp.raise_err('ERP16', 'PERMISSION_DENIED', 'Branch is not accessible');
  end if;
  if p_from >= p_until then
    raise exception 'p_until must be after p_from' using errcode = '22023';
  end if;

  return (
    with scoped as (
      select e.status, e.currency_id, e.amount, e.reversal_of_id is not null as reversal
      from public.expenses e
      where e.branch_id = p_branch
        and (p_from is null or e.expense_date >= p_from)
        and (p_until is null or e.expense_date < p_until)
        and (p_category is null or e.expense_category_id = p_category)
        and (p_account is null or e.financial_account_id = p_account)
        and (p_status is null or e.status = p_status)
        and (nullif(btrim(p_reference), '') is null
          or strpos(lower(e.reference_number), lower(btrim(p_reference))) > 0)
    ), statuses as (
      select status, count(*) as count from scoped group by status
    ), totals as (
      select currency_id, reversal, sum(amount)::text as amount
      from scoped where status = 'POSTED'
      group by currency_id, reversal
    )
    select jsonb_build_object(
      'total_count', (select count(*) from scoped),
      'status_counts', coalesce((select jsonb_object_agg(status, count) from statuses), '{}'::jsonb),
      'totals_by_currency', coalesce((
        select jsonb_agg(to_jsonb(t) order by currency_id, reversal) from totals t
      ), '[]'::jsonb)
    )
  );
end;
$$;

create function public.payment_voucher_list_summary(
  p_branch bigint,
  p_from timestamptz default null,
  p_until timestamptz default null,
  p_type text default null,
  p_status text default null,
  p_party bigint default null,
  p_account bigint default null,
  p_reference text default null
) returns jsonb
language plpgsql stable security invoker set search_path = ''
as $$
begin
  perform erp.require_perm(array['finance.payments']);
  if p_branch is null or erp.can_access_branch(p_branch, false) is not true then
    perform erp.raise_err('ERP16', 'PERMISSION_DENIED', 'Branch is not accessible');
  end if;
  if p_from >= p_until then
    raise exception 'p_until must be after p_from' using errcode = '22023';
  end if;

  return (
    with scoped as (
      select p.id, p.status, p.reversal_of_payment_id is not null as reversal
      from public.payments p
      where p.branch_id = p_branch
        and p.payment_type in ('SUPPLIER_PAYMENT', 'CUSTOMER_RECEIPT', 'REFUND')
        and (p_from is null or p.payment_date >= p_from)
        and (p_until is null or p.payment_date < p_until)
        and (p_type is null or p.payment_type = p_type)
        and (p_status is null or p.status = p_status)
        and (p_party is null or p.party_id = p_party)
        and (nullif(btrim(p_reference), '') is null
          or strpos(lower(p.reference_number), lower(btrim(p_reference))) > 0)
        and (p_account is null or exists (
          select 1 from public.payment_lines l
          where l.payment_id = p.id and l.financial_account_id = p_account
        ))
    ), statuses as (
      select status, count(*) as count from scoped group by status
    ), totals as (
      select l.currency_id, l.direction, s.reversal, sum(l.amount)::text as amount
      from scoped s join public.payment_lines l on l.payment_id = s.id
      where s.status = 'POSTED'
        and (p_account is null or l.financial_account_id = p_account)
      group by l.currency_id, l.direction, s.reversal
    )
    select jsonb_build_object(
      'total_count', (select count(*) from scoped),
      'status_counts', coalesce((select jsonb_object_agg(status, count) from statuses), '{}'::jsonb),
      'totals_by_currency', coalesce((
        select jsonb_agg(to_jsonb(t) order by currency_id, direction, reversal) from totals t
      ), '[]'::jsonb)
    )
  );
end;
$$;

revoke all on function public.expense_list_summary(bigint,timestamptz,timestamptz,bigint,bigint,text,text) from public, anon;
revoke all on function public.payment_voucher_list_summary(bigint,timestamptz,timestamptz,text,text,bigint,bigint,text) from public, anon;
grant execute on function public.expense_list_summary(bigint,timestamptz,timestamptz,bigint,bigint,text,text) to authenticated;
grant execute on function public.payment_voucher_list_summary(bigint,timestamptz,timestamptz,text,text,bigint,bigint,text) to authenticated;

notify pgrst, 'reload schema';
commit;
