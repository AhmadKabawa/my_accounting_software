-- Additive read for payroll. The original read remains available to older clients.
begin;
create function public.get_payroll_month_page(
  p_branch bigint, p_month date, p_search text, p_employee bigint,
  p_status text, p_sort text, p_ascending boolean, p_page integer, p_limit integer
)
returns jsonb language plpgsql stable security definer set search_path to ''
as $$
declare
  -- Keep the exact existing permission and branch checks.
  v_data jsonb := public.get_payroll(p_branch, p_month);
  v_limit integer := least(100, greatest(1, coalesce(p_limit, 25)));
  v_offset bigint := (greatest(1, coalesce(p_page, 1))::bigint - 1) * v_limit;
  v_term text := lower(btrim(coalesce(p_search, '')));
  v_ascending boolean := coalesce(p_ascending, true);
  v_output jsonb;
begin
  if coalesce(p_sort, '') not in ('name', 'dueDate', 'status')
     or coalesce(p_status, 'all') not in ('all', 'accrued', 'outstanding') then
    raise exception using errcode = '22023', message = 'Invalid payroll query';
  end if;
  with scoped as materialized (
    select row_json,
           (row_json->>'id')::bigint as id,
           lower(row_json->>'name') as name,
           (row_json#>>'{accrual,id}')::bigint as accrual_id,
           (row_json#>>'{accrual,currency_id}')::bigint as currency_id,
           (row_json#>>'{accrual,amount}')::numeric as accrued,
           (row_json#>>'{accrual,remaining}')::numeric as remaining,
           (row_json#>>'{accrual,due_on}')::date as due_on
      from jsonb_array_elements(v_data->'employees') as source(row_json)
     where (p_employee is null or (row_json->>'id')::bigint = p_employee)
       and (v_term = '' or strpos(lower(row_json->>'name'), v_term) > 0
            or row_json->>'id' = v_term)
  ), with_paid as materialized (
    select s.*, coalesce(sum(m.settled) filter (where p.id is not null), 0) as paid,
           case when accrual_id is null then 2 when remaining = 0 then 1 else 0 end as accrual_status
      from scoped s
      left join erp.payroll_movements m on m.accrual_id = s.accrual_id
        and m.branch_id = p_branch and m.kind = 'PAY'
      left join public.payments p on p.id = m.payment_id and p.status = 'POSTED'
     group by s.row_json, s.id, s.name, s.accrual_id, s.currency_id, s.accrued, s.remaining, s.due_on
  ), matching as materialized (
    select * from with_paid
    where p_status is null or p_status = 'all'
       or (p_status = 'accrued' and accrual_id is not null)
       or (p_status = 'outstanding' and remaining > 0)
  ), ranked as (
    select matching.*, row_number() over (order by
      case when p_sort = 'name' and v_ascending then name end asc,
      case when p_sort = 'name' and not v_ascending then name end desc,
      case when p_sort = 'dueDate' and v_ascending then due_on end asc nulls last,
      case when p_sort = 'dueDate' and not v_ascending then due_on end desc nulls first,
      case when p_sort = 'status' and v_ascending then accrual_status end asc,
      case when p_sort = 'status' and not v_ascending then accrual_status end desc,
      id) as seq
    from matching
  )
  select jsonb_build_object(
    'employee_count', (select count(*) from matching),
    'accrual_count', (select count(accrual_id) from with_paid),
    'outstanding_count', (select count(*) from with_paid where remaining > 0),
    'employees', coalesce((select jsonb_agg(
      case when accrual_id is null then row_json
        else jsonb_set(row_json, '{accrual,paid}', to_jsonb(paid::text)) end
      order by seq) from ranked where seq > v_offset and seq <= v_offset + v_limit), '[]'::jsonb),
    'currency_totals', coalesce((select jsonb_agg(jsonb_build_object(
      'currency_id', currency_id, 'accrued', accrued::text, 'paid', paid::text,
      'outstanding', outstanding::text) order by currency_id) from (
        select currency_id, sum(accrued) as accrued, sum(paid) as paid,
               sum(remaining) as outstanding
        from matching where currency_id is not null group by currency_id
      ) totals), '[]'::jsonb),
    'accounts', coalesce((select jsonb_agg(row_json || jsonb_build_object('type', a.type)
      order by a.name, a.id) from jsonb_array_elements(v_data->'accounts') as source(row_json)
      join public.financial_accounts a on a.id = (source.row_json->>'id')::bigint
        and a.branch_id = p_branch), '[]'::jsonb),
    'advances', coalesce((select jsonb_agg(row_json order by row_json->>'date', (row_json->>'id')::bigint)
      from jsonb_array_elements(v_data->'advances') as first(row_json)
      where exists (select 1 from ranked where id = (first.row_json->>'employee_id')::bigint
        and seq > v_offset and seq <= v_offset + v_limit)), '[]'::jsonb)
  ) into v_output;

  return v_data || v_output;
end
$$;

revoke all on function public.get_payroll_month_page(bigint,date,text,bigint,text,text,boolean,integer,integer)
  from public, anon;
grant execute on function public.get_payroll_month_page(bigint,date,text,bigint,text,text,boolean,integer,integer)
  to authenticated;

notify pgrst, 'reload schema';
commit;
