-- Pending: do not deploy from this feature branch.
-- RLS is authoritative, including general entries and visible branches.
begin;
create function public.party_statement(
  p_party_id bigint,
  p_currency_id bigint,
  p_from timestamptz,
  p_until timestamptz
) returns jsonb
language plpgsql stable security invoker set search_path = ''
as $$
begin
  perform erp.require_perm(array['parties.view','accounting.view','finance.view','reports.view']);
  if p_party_id is null or p_currency_id is null or
     p_from is null or p_until is null or p_from >= p_until then
    raise exception 'Invalid statement scope' using errcode = '22023';
  end if;
  return (
    with ledger as (
      select l.id, l.entry_date, l.entry_type, l.debit, l.credit,
             l.source_type, l.source_id
      from public.party_ledger_entries l
      where l.party_id = p_party_id and l.currency_id = p_currency_id
        and l.entry_date < p_until
    ), opening as (
      select coalesce(sum(debit-credit), 0) as amount
      from ledger where entry_date < p_from
    ), period_rows as (
      select l.*, (select amount from opening) +
        sum(debit-credit) over (order by entry_date,id
          rows between unbounded preceding and current row) as running
      from ledger l where entry_date >= p_from
    ), totals as (
      select coalesce(sum(debit),0) as debit,
             coalesce(sum(credit),0) as credit
      from period_rows
    )
    select jsonb_build_object(
      'currency_id', p_currency_id,
      'opening', opening.amount::text,
      'total_debit', totals.debit::text,
      'total_credit', totals.credit::text,
      'closing', (opening.amount + totals.debit - totals.credit)::text,
      'movements', coalesce((
        select jsonb_agg(jsonb_build_object(
          'id', id, 'entry_date', entry_date, 'entry_type', entry_type,
          'debit', debit::text, 'credit', credit::text,
          'source_type', source_type, 'source_id', source_id,
          'running', running::text) order by entry_date,id)
        from period_rows), '[]'::jsonb)
    )
    from opening cross join totals
  );
end;
$$;
revoke all on function public.party_statement(bigint,bigint,timestamptz,timestamptz) from public, anon;
grant execute on function public.party_statement(bigint,bigint,timestamptz,timestamptz) to authenticated;
comment on function public.party_statement(bigint,bigint,timestamptz,timestamptz) is
  'RLS-visible party/currency ledger; inclusive lower and exclusive upper bound; debit-credit sign per A-76. Amounts as exact text. No document balance inference.';
commit;
