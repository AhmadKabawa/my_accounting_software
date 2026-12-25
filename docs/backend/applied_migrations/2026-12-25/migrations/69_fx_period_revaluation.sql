create table erp.fx_period_revaluations (
  id bigint generated always as identity primary key,
  branch_id bigint not null references public.branches,
  period_id bigint not null references public.fiscal_periods,
  valued_on date not null,
  positions jsonb not null check(jsonb_typeof(positions)='array'),
  journal_id bigint unique references public.journal_entries,
  reversal_journal_id bigint unique references public.journal_entries,
  created_by uuid not null references public.users,
  unique(branch_id,period_id),
  check(reversal_journal_id is null or journal_id is not null)
);
alter table erp.fx_period_revaluations enable row level security;
revoke all on erp.fx_period_revaluations from public,anon,authenticated;

create function erp.fx_period_positions(p_branch bigint,p_at date)
returns jsonb language sql stable security definer set search_path to ''
as $$
  with balances as materialized (
    select l.gl_account_id, g.code, g.name, l.party_id, p.name as party_name, l.currency_id,
      sum(l.debit-l.credit) as native,sum(l.debit_base-l.credit_base) as carry
    from public.journal_entries j
    join public.journal_entry_lines l on l.journal_entry_id=j.id
    join public.gl_accounts g on g.id=l.gl_account_id
    left join public.parties p on p.id=l.party_id
    where j.branch_id=p_branch and j.entry_date<=p_at and j.status in ('POSTED','REVERSED')
      and l.currency_id<>erp.base_currency_id()
      and (g.account_type='LIABILITY' or exists(
        select 1 from public.financial_accounts f
        where f.gl_account_id=l.gl_account_id and f.branch_id=p_branch and f.type='CASH'
          and f.currency_id=l.currency_id
      ) or exists(
        select 1 from public.gl_account_mappings m where m.gl_account_id=l.gl_account_id
          and (m.branch_id is null or m.branch_id=p_branch)
          and m.mapping_key in ('AR_CUSTOMERS','SUPPLIER_ADVANCES','EMPLOYEE_ADVANCES')
      ))
    group by l.gl_account_id,g.code,g.name,l.party_id,p.name,l.currency_id
    having sum(l.debit-l.credit)<>0 or sum(l.debit_base-l.credit_base)<>0
  ), quotes as materialized (
    select c.currency_id,(erp.fx_quote(c.currency_id,'BOOK',least(statement_timestamp(),
      ((p_at+1)::timestamp at time zone coalesce(nullif(erp.get_setting('TIMEZONE',p_branch,auth.uid()),''),'UTC'))
      -interval '1 microsecond'),p_branch)->>'quote')::numeric as book
    from (select distinct currency_id from balances where native<>0) c
  )
  select coalesce(jsonb_agg(jsonb_build_object(
    'gl',b.gl_account_id,'code',b.code,'name',b.name,'party',b.party_id,'party_name',b.party_name,
    'currency_id',b.currency_id,'native',b.native::text,'carrying_base',b.carry::text,'book_quote',q.book::text,
    'adjustment',(case when b.native=0 then -b.carry else round(b.native/q.book,4)-b.carry end)::text
  ) order by b.gl_account_id,b.party_id,b.currency_id),'[]'::jsonb)
  from balances b left join quotes q using(currency_id);
$$;
revoke all on function erp.fx_period_positions(bigint,date) from public,anon,authenticated;

create function public.save_fx_period_revaluation(p_branch bigint,p_period bigint)
returns bigint language plpgsql security definer set search_path to ''
as $$
declare
  v_period public.fiscal_periods;
  v_id bigint;
begin
  perform erp.require_perm(array['accounting.post']);
  perform erp.require_branch(p_branch);
  select * into v_period from public.fiscal_periods where id=p_period;
  if not found or v_period.status<>'OPEN' or v_period.end_date>erp.local_date() then
    perform erp.raise_err('ERP22','INVALID_STATE','Choose an open period that has reached its closing date');
  end if;
  insert into erp.fx_period_revaluations(branch_id,period_id,valued_on,positions,created_by)
  values(p_branch,p_period,v_period.end_date,erp.fx_period_positions(p_branch,v_period.end_date),auth.uid())
  on conflict(branch_id,period_id) do update set
    valued_on=excluded.valued_on,positions=excluded.positions
  where erp.fx_period_revaluations.journal_id is null returning id into v_id;
  if v_id is null then
    perform erp.raise_err('ERP02','DOC_BAD_TRANSITION','The revaluation is already posted');
  end if;
  return v_id;
end
$$;

create function public.post_fx_period_revaluation(p_branch bigint,p_period bigint)
returns bigint language plpgsql security definer set search_path to ''
as $$
declare
  v_draft erp.fx_period_revaluations;
  v_position jsonb;
  v_diff numeric;
  v_lines jsonb:='[]'::jsonb;
  v_base bigint:=erp.base_currency_id();
  v_jid bigint;
begin
  perform erp.require_perm(array['accounting.post']);
  perform erp.require_branch(p_branch);
  perform pg_advisory_xact_lock(hashtextextended('fx-period-revaluation:'||p_branch,0));
  select * into v_draft from erp.fx_period_revaluations
  where branch_id=p_branch and period_id=p_period for update;
  if not found then
    perform erp.raise_err('ERP02','DOC_BAD_TRANSITION','Create and review a revaluation draft first');
  end if;
  if v_draft.journal_id is not null then return v_draft.journal_id; end if;
  if not exists(select 1 from public.fiscal_periods
      where id=p_period and end_date=v_draft.valued_on and status='OPEN') then
    perform erp.raise_err('ERP02','DOC_BAD_TRANSITION','The fiscal period has changed or is no longer open');
  end if;
  if exists(select 1 from erp.fx_period_revaluations r
    where r.branch_id=p_branch and r.valued_on<v_draft.valued_on
      and r.journal_id is not null and r.reversal_journal_id is null) then
    perform erp.raise_err('ERP02','DOC_BAD_TRANSITION','Reverse the earlier revaluation before posting this one');
  end if;
  if exists(select 1 from erp.fx_period_revaluations r
    where r.branch_id=p_branch and r.valued_on>v_draft.valued_on and r.journal_id is not null) then
    perform erp.raise_err('ERP02','DOC_BAD_TRANSITION','A later period already has a posted revaluation');
  end if;
  lock table public.journal_entries,public.exchange_rates in share row exclusive mode;
  if v_draft.positions is distinct from erp.fx_period_positions(p_branch,v_draft.valued_on) then
    perform erp.raise_err('ERP02','DOC_BAD_TRANSITION','Balances or quotes changed. Refresh the draft before posting');
  end if;
  for v_position in select value from jsonb_array_elements(v_draft.positions)
  loop
    v_diff:=(v_position->>'adjustment')::numeric;
    continue when v_diff=0;
    v_lines:=v_lines||
      erp.jl_line((v_position->>'gl')::bigint,(v_position->>'party')::bigint,
        v_base,1,abs(v_diff),v_diff<0,abs(v_diff),'إعادة تقييم رصيد أجنبي')||
      erp.jl_line(erp.gl(case when v_diff>0 then 'FX_GAIN' else 'FX_LOSS' end,p_branch),
        null,v_base,1,abs(v_diff),v_diff>0,abs(v_diff),'فرق صرف غير محقق');
  end loop;
  if jsonb_array_length(v_lines)=0 then
    perform erp.raise_err('ERP22','INVALID_STATE','The period has no FX adjustment to post');
  end if;
  perform erp.sys_begin();
  v_jid:=erp.post_journal(v_draft.valued_on,p_branch,'إعادة تقييم العملات / FX revaluation',
    'FX_REVALUATION',v_draft.id,v_lines);
  update erp.fx_period_revaluations set journal_id=v_jid where id=v_draft.id;
  return v_jid;
end
$$;

create function public.reverse_fx_period_revaluation(p_branch bigint,p_period bigint)
returns bigint language plpgsql security definer set search_path to ''
as $$
declare
  v_draft erp.fx_period_revaluations;
  v_jid bigint;
  v_date date;
begin
  perform erp.require_perm(array['accounting.post']);
  perform erp.require_branch(p_branch);
  perform pg_advisory_xact_lock(hashtextextended('fx-period-revaluation:'||p_branch,0));
  select * into v_draft from erp.fx_period_revaluations
  where branch_id=p_branch and period_id=p_period for update;
  if v_draft.journal_id is null then
    perform erp.raise_err('ERP02','DOC_BAD_TRANSITION','Only a posted revaluation can be reversed');
  end if;
  if v_draft.reversal_journal_id is not null then return v_draft.reversal_journal_id; end if;
  v_date:=v_draft.valued_on+1;
  if v_date>erp.local_date() or not exists(select 1 from public.fiscal_periods
    where start_date=v_date and status='OPEN') then
    perform erp.raise_err('ERP02','DOC_BAD_TRANSITION','The following fiscal period has not opened');
  end if;
  perform erp.sys_begin();
  v_jid:=erp.reverse_journal(v_draft.journal_id,v_date,'عكس إعادة تقييم العملات / FX revaluation reversal');
  update erp.fx_period_revaluations set reversal_journal_id=v_jid where id=v_draft.id;
  return v_jid;
end
$$;

create function public.get_fx_period_revaluation(p_branch bigint,p_period bigint default null)
returns jsonb language plpgsql stable security definer set search_path to ''
as $$
begin
  perform erp.require_perm(array['accounting.view','accounting.post']);
  if not exists(select 1 from public.branches where id=p_branch)
    or not erp.can_access_branch(p_branch,false) then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','Branch is not accessible');
  end if;
  return jsonb_build_object(
    'base',erp.base_currency_id(),
    'currencies',coalesce((select jsonb_agg(jsonb_build_object('id',id,'code',code,'decimal_places',decimal_places,
      'rounding_method',rounding_method) order by code,id) from public.currencies),'[]'::jsonb),
    'periods',coalesce((select jsonb_agg(to_jsonb(p) order by p.end_date desc) from (
      select f.id,f.name,f.end_date,
        f.status='OPEN' and f.end_date<=erp.local_date() as can_draft,
        f.end_date<erp.local_date() and exists(select 1 from public.fiscal_periods n
          where n.start_date=f.end_date+1 and n.status='OPEN') as can_reverse
      from public.fiscal_periods f where f.end_date<=erp.local_date()
      order by f.end_date desc) p),'[]'::jsonb),
    'draft',(select jsonb_build_object('id',id,'positions',positions,'journal_id',journal_id,
      'reversal_journal_id',reversal_journal_id,'valued_on',valued_on)
      from erp.fx_period_revaluations where branch_id=p_branch and period_id=p_period));
end
$$;

revoke all on function public.save_fx_period_revaluation(bigint,bigint),
  public.post_fx_period_revaluation(bigint,bigint),public.reverse_fx_period_revaluation(bigint,bigint),
  public.get_fx_period_revaluation(bigint,bigint) from public,anon;
grant execute on function public.save_fx_period_revaluation(bigint,bigint),
  public.post_fx_period_revaluation(bigint,bigint),public.reverse_fx_period_revaluation(bigint,bigint),
  public.get_fx_period_revaluation(bigint,bigint) to authenticated;
notify pgrst,'reload schema';
