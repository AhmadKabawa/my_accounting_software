-- Additive ordered pages for deferred expenses and FX revaluation.
begin;
create function public.get_deferred_expense_page(
  p_branch bigint, p_search text, p_filter text, p_sort text,
  p_ascending boolean, p_page integer, p_limit integer
)
returns jsonb language plpgsql stable security definer set search_path to ''
as $$
declare
  -- The existing read validates the caller, branch, dates and lookups.
  v_data jsonb := public.get_deferred_expenses(p_branch, null);
  v_term text := lower(btrim(coalesce(p_search, '')));
  v_asc boolean := coalesce(p_ascending, false);
  v_limit integer := least(100, greatest(1, coalesce(p_limit, 25)));
  v_offset bigint := (greatest(1, coalesce(p_page, 1))::bigint - 1) * v_limit;
  v_output jsonb;
begin
  if coalesce(p_sort, '') not in ('date','document','status')
      or coalesce(p_filter, 'all') not in ('all','open','settled') then
    raise exception using errcode = '22023', message = 'Invalid deferred expense query';
  end if;
  with scoped as materialized (
    select a.id, a.category_id, c.name as category, a.currency_id, a.expense_date,
           a.amount, a.notes, a.amount - coalesce(s.paid, 0) as remaining
    from erp.deferred_expense_accruals a
    join public.expense_categories c on c.id = a.category_id
    left join lateral (select sum(settled_amount) as paid
       from erp.deferred_expense_settlements where accrual_id = a.id) s on true
    where a.branch_id = p_branch
      and (v_term = '' or a.id::text = v_term or strpos(lower(a.notes), v_term) > 0
           or strpos(lower(c.name), v_term) > 0)
  ), matching as materialized (
    select * from scoped
    where p_filter is null or p_filter = 'all'
       or (p_filter = 'open' and remaining > 0)
       or (p_filter = 'settled' and remaining <= 0)
  ), ordered as (
    select matching.*, row_number() over (order by
      case when p_sort = 'date' and v_asc then expense_date end asc,
      case when p_sort = 'date' and not v_asc then expense_date end desc,
      case when p_sort = 'document' and v_asc then id end asc,
      case when p_sort = 'document' and not v_asc then id end desc,
      case when p_sort = 'status' and v_asc then remaining <= 0 end asc,
      case when p_sort = 'status' and not v_asc then remaining <= 0 end desc,
      id desc) as seq
    from matching
  )
  select jsonb_build_object(
    'documents', coalesce((select jsonb_agg(jsonb_build_object(
      'id', id, 'category_id', category_id, 'category', category, 'currency_id', currency_id,
      'expense_date', expense_date, 'amount', amount::text, 'notes', notes,
      'remaining', remaining::text) order by seq)
      from ordered where seq > v_offset and seq <= v_offset + v_limit), '[]'::jsonb),
    'exact_count', (select count(*) from matching),
    'open_count', (select count(*) from scoped where remaining > 0),
    'settled_count', (select count(*) from scoped where remaining <= 0)
  ) into v_output;
  return v_data || v_output;
end
$$;

create function public.get_fx_revaluation_page(
  p_branch bigint, p_search text, p_filter text, p_sort text,
  p_ascending boolean, p_page integer, p_limit integer
)
returns jsonb language plpgsql stable security definer set search_path to ''
as $$
declare
  v_data jsonb := public.get_fx_period_revaluation(p_branch, null);
  v_term text := lower(btrim(coalesce(p_search, '')));
  v_asc boolean := coalesce(p_ascending, false);
  v_limit integer := least(100, greatest(1, coalesce(p_limit, 25)));
  v_offset bigint := (greatest(1, coalesce(p_page, 1))::bigint - 1) * v_limit;
  v_output jsonb;
begin
  if coalesce(p_sort, '') not in ('end','name','status')
    or coalesce(p_filter, 'all') not in ('all','notStarted','draft','posted','reversed') then
    raise exception using errcode = '22023', message = 'Invalid revaluation query';
  end if;
  with scoped as materialized (
    select period_json, (period_json->>'id')::bigint as id,
           lower(period_json->>'name') as name, (period_json->>'end_date')::date as end_date,
           case when r.id is null then 0 when r.journal_id is null then 1
                when r.reversal_journal_id is null then 2 else 3 end as status_order
    from jsonb_array_elements(v_data->'periods') as p(period_json)
    left join erp.fx_period_revaluations r on r.period_id = (period_json->>'id')::bigint
      and r.branch_id = p_branch
    where v_term = '' or period_json->>'id' = v_term or strpos(lower(period_json->>'name'), v_term) > 0
  ), labeled as materialized (
    select scoped.*, (array['notStarted','draft','posted','reversed'])[status_order + 1] as status
    from scoped
  ), matching as materialized (
    select * from labeled where p_filter is null or p_filter = 'all' or status = p_filter
  ), ordered as (
    select matching.*, row_number() over (order by
      case when p_sort = 'end' and v_asc then end_date end asc,
      case when p_sort = 'end' and not v_asc then end_date end desc,
      case when p_sort = 'name' and v_asc then name end asc,
      case when p_sort = 'name' and not v_asc then name end desc,
      case when p_sort = 'status' and v_asc then status_order end asc,
      case when p_sort = 'status' and not v_asc then status_order end desc,
      id desc) as seq
    from matching
  )
  select jsonb_build_object(
    'periods', coalesce((select jsonb_agg(period_json || jsonb_build_object('revaluation_status', status)
      order by seq) from ordered where seq > v_offset and seq <= v_offset + v_limit), '[]'::jsonb),
    'exact_count', (select count(*) from matching),
    'status_counts', (select jsonb_build_object(
      'notStarted', count(*) filter (where status_order = 0),
      'draft', count(*) filter (where status_order = 1),
      'posted', count(*) filter (where status_order = 2),
      'reversed', count(*) filter (where status_order = 3)
    ) from scoped)
  ) into v_output;
  return v_data || v_output;
end
$$;

revoke all on function public.get_deferred_expense_page(bigint,text,text,text,boolean,integer,integer),
  public.get_fx_revaluation_page(bigint,text,text,text,boolean,integer,integer) from public, anon;
grant execute on function public.get_deferred_expense_page(bigint,text,text,text,boolean,integer,integer),
  public.get_fx_revaluation_page(bigint,text,text,text,boolean,integer,integer) to authenticated;

notify pgrst, 'reload schema';
commit;
