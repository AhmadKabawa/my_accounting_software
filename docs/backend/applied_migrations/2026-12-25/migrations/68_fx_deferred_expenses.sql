-- Invoice-free accrued operating expenses. Existing cash expenses are untouched.
do $$
declare
  v_parent bigint;
begin
  select id into strict v_parent from public.gl_accounts where code='21' and account_type='LIABILITY';
  insert into public.gl_accounts(parent_id,code,name,account_type,normal_balance,is_postable,is_system)
  values(v_parent,'2104','مصاريف مستحقة','LIABILITY','CREDIT',true,true);
end
$$;

create table erp.deferred_expense_accruals (
  id bigint generated always as identity primary key,
  branch_id bigint not null references public.branches,
  category_id bigint not null references public.expense_categories,
  liability_gl_id bigint not null references public.gl_accounts,
  currency_id bigint not null references public.currencies,
  expense_date date not null,
  amount numeric not null check(amount>0),
  book_quote numeric not null check(book_quote>0),
  notes text not null check(length(notes) between 1 and 500),
  request_id uuid not null,
  created_by uuid not null references public.users,
  unique(branch_id,request_id)
);
alter table erp.deferred_expense_accruals enable row level security;

create table erp.deferred_expense_settlements (
  id bigint generated always as identity primary key,
  accrual_id bigint not null references erp.deferred_expense_accruals,
  account_id bigint not null references public.financial_accounts,
  payment_date date not null,
  source_currency_id bigint not null references public.currencies,
  source_amount numeric not null check(source_amount>0),
  source_book_quote numeric not null check(source_book_quote>0),
  settlement_rate numeric not null check(settlement_rate>0),
  settled_amount numeric not null check(settled_amount>0),
  request_id uuid not null,
  created_by uuid not null references public.users,
  unique(accrual_id,request_id)
);
alter table erp.deferred_expense_settlements enable row level security;
revoke all on erp.deferred_expense_accruals,erp.deferred_expense_settlements from public,anon,authenticated;

create function public.post_deferred_expense(
  p_branch bigint,p_category bigint,p_currency bigint,p_date date,
  p_amount numeric,p_notes text,p_request uuid
)
returns bigint language plpgsql security definer set search_path to ''
as $$
declare
  v_existing erp.deferred_expense_accruals;
  v_expense_gl bigint;
  v_liability_gl bigint;
  v_quote numeric;
  v_base numeric;
  v_id bigint;
begin
  perform erp.require_perm(array['finance.expenses']);
  perform erp.require_branch(p_branch);
  if p_request is null or p_date is null or p_date>erp.local_date()
    or p_amount is null or p_amount<=0 or p_amount>=1e16
    or p_amount<>erp.round_currency(p_amount,p_currency)
    or coalesce(length(btrim(p_notes)),0) not between 1 and 500
    or not exists(select 1 from public.currencies where id=p_currency and is_active) then
    perform erp.raise_err('ERP22','INVALID_STATE','Invalid accrued expense');
  end if;
  perform pg_advisory_xact_lock(hashtextextended('deferred-expense:'||p_branch||':'||p_request,0));
  select * into v_existing from erp.deferred_expense_accruals
  where branch_id=p_branch and request_id=p_request;
  if found then
    if row(v_existing.category_id,v_existing.currency_id,v_existing.expense_date,v_existing.amount,v_existing.notes)
      is distinct from row(p_category,p_currency,p_date,p_amount,btrim(p_notes)) then
      perform erp.raise_err('ERP22','INVALID_STATE','An expense with different details uses this request key');
    end if;
    return v_existing.id;
  end if;

  select c.gl_account_id into v_expense_gl from public.expense_categories c
  join public.gl_accounts g on g.id=c.gl_account_id
  where c.id=p_category and c.is_active and g.is_active and g.is_postable and g.account_type='EXPENSE';
  select id into v_liability_gl from public.gl_accounts
  where code='2104' and is_active and is_postable and account_type='LIABILITY';
  if v_expense_gl is null or v_liability_gl is null then
    perform erp.raise_err('ERP22','INVALID_STATE','Expense and liability accounts must be active and postable');
  end if;

  v_quote:=(erp.fx_quote(p_currency,'BOOK',least(statement_timestamp(),
    ((p_date+1)::timestamp at time zone coalesce(nullif(erp.get_setting('TIMEZONE',p_branch,auth.uid()),''),'UTC'))
    - interval '1 microsecond'),p_branch)->>'quote')::numeric;
  v_base:=round(p_amount/v_quote,4);
  if v_base<=0 then
    perform erp.raise_err('ERP22','INVALID_STATE','Expense is below ledger precision');
  end if;
  insert into erp.deferred_expense_accruals(
    branch_id,category_id,liability_gl_id,currency_id,expense_date,amount,book_quote,notes,request_id,created_by
  ) values (p_branch,p_category,v_liability_gl,p_currency,p_date,p_amount,v_quote,btrim(p_notes),p_request,auth.uid())
  returning id into v_id;

  perform erp.sys_begin();
  perform erp.post_journal(p_date,p_branch,'مصروف مستحق / Deferred expense','DEFERRED_EXPENSE',v_id,
    '[]'::jsonb||erp.jl_line(v_expense_gl,null,p_currency,1/v_quote,p_amount,false,v_base,btrim(p_notes))||
    erp.jl_line(v_liability_gl,null,p_currency,1/v_quote,p_amount,true,v_base,btrim(p_notes)));
  return v_id;
end
$$;

create function public.settle_deferred_expense(
  p_branch bigint,p_accrual bigint,p_account bigint,p_date date,p_amount numeric,p_request uuid
)
returns bigint language plpgsql security definer set search_path to ''
as $$
declare
  v_accrual erp.deferred_expense_accruals;
  v_existing erp.deferred_expense_settlements;
  v_account public.financial_accounts;
  v_at timestamptz;
  v_quote numeric;
  v_rate numeric;
  v_settled numeric;
  v_remaining numeric;
  v_carried numeric;
  v_cash numeric;
  v_diff numeric;
  v_base_currency bigint:=erp.base_currency_id();
  v_lines jsonb;
  v_id bigint;
begin
  perform erp.require_perm(array['finance.expenses']);
  perform erp.require_perm(array['finance.payments']);
  perform erp.require_branch(p_branch);
  select * into v_accrual from erp.deferred_expense_accruals
  where id=p_accrual and branch_id=p_branch for update;
  if not found or p_request is null or p_date is null
    or p_date<v_accrual.expense_date or p_date>erp.local_date()
    or p_amount is null or p_amount<=0 or p_amount>=1e16 then
    perform erp.raise_err('ERP22','INVALID_STATE','Invalid accrued expense settlement');
  end if;
  select * into v_existing from erp.deferred_expense_settlements
  where accrual_id=p_accrual and request_id=p_request;
  if found then
    if row(v_existing.account_id,v_existing.payment_date,v_existing.source_amount)
      is distinct from row(p_account,p_date,p_amount) then
      perform erp.raise_err('ERP22','INVALID_STATE','A settlement with different details uses this request key');
    end if;
    return v_existing.id;
  end if;

  select * into v_account from public.financial_accounts
  where id=p_account and branch_id=p_branch and type='CASH' and is_active and gl_account_id is not null;
  if not found or p_amount<>erp.round_currency(p_amount,v_account.currency_id) then
    perform erp.raise_err('ERP22','INVALID_STATE','Select an active cash account in this branch and enter a valid amount');
  end if;
  v_at:=least(statement_timestamp(),((p_date+1)::timestamp at time zone
    coalesce(nullif(erp.get_setting('TIMEZONE',p_branch,auth.uid()),''),'UTC'))-interval '1 microsecond');
  v_quote:=(erp.fx_quote(v_account.currency_id,'BOOK',v_at,p_branch)->>'quote')::numeric;
  v_rate:=(erp.fx_operational_conversion(v_account.currency_id,v_accrual.currency_id,v_at,p_branch,'PAYMENT')->>'rate')::numeric;
  v_settled:=erp.round_currency(p_amount*v_rate,v_accrual.currency_id);
  select v_accrual.amount-coalesce(sum(settled_amount),0) into v_remaining
  from erp.deferred_expense_settlements where accrual_id=p_accrual;
  if v_settled<=0 or v_settled>v_remaining then
    perform erp.raise_err('ERP22','INVALID_STATE','Settlement must be positive and cannot exceed the remaining accrual');
  end if;
  v_carried:=round(v_remaining/v_accrual.book_quote,4)-round((v_remaining-v_settled)/v_accrual.book_quote,4);
  v_cash:=round(p_amount/v_quote,4);
  if v_carried<=0 or v_cash<=0 then
    perform erp.raise_err('ERP22','INVALID_STATE','Settlement is below ledger precision');
  end if;
  v_diff:=v_carried-v_cash;
  v_lines:='[]'::jsonb||erp.jl_line(v_accrual.liability_gl_id,null,v_accrual.currency_id,1/v_accrual.book_quote,
      v_settled,false,v_carried,'تسديد مصروف مستحق')||
    erp.jl_line(v_account.gl_account_id,null,v_account.currency_id,1/v_quote,p_amount,true,v_cash,'دفعة نقدية');
  if v_diff<>0 then
    v_lines:=v_lines||erp.jl_line(erp.gl(case when v_diff>0 then 'FX_GAIN' else 'FX_LOSS' end,p_branch),
      null,v_base_currency,1,abs(v_diff),v_diff>0,abs(v_diff),'فرق صرف محقق');
  end if;
  insert into erp.deferred_expense_settlements(
    accrual_id,account_id,payment_date,source_currency_id,source_amount,source_book_quote,
    settlement_rate,settled_amount,request_id,created_by
  ) values (p_accrual,p_account,p_date,v_account.currency_id,p_amount,v_quote,v_rate,v_settled,p_request,auth.uid())
  returning id into v_id;
  perform erp.sys_begin();
  perform erp.post_journal(p_date,p_branch,'تسديد مصروف مستحق / Deferred expense payment',
    'DEFERRED_EXPENSE_PAYMENT',v_id,v_lines);
  insert into public.financial_transactions(
    financial_account_id,transaction_type,direction,amount,currency_id,reference_type,reference_id,transaction_date
  ) values(v_account.id,'EXPENSE','OUT',p_amount,v_account.currency_id,'DEFERRED_EXPENSE_PAYMENT',v_id,v_at);
  return v_id;
end
$$;

create function public.get_deferred_expenses(p_branch bigint,p_before bigint default null)
returns jsonb language plpgsql stable security definer set search_path to ''
as $$
begin
  perform erp.require_perm(array['finance.expenses','accounting.view','accounting.post']);
  if not exists(select 1 from public.branches where id=p_branch)
    or not erp.can_access_branch(p_branch,false) then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','Branch is not accessible');
  end if;
  return jsonb_build_object(
    'documents',coalesce((
      select jsonb_agg(to_jsonb(d) order by d.id desc) from (
        select a.id,a.category_id,c.name as category,a.currency_id,a.expense_date,a.amount::text,a.notes,
          (a.amount-coalesce(s.paid,0))::text as remaining
        from erp.deferred_expense_accruals a
        join public.expense_categories c on c.id=a.category_id
        left join lateral (select sum(settled_amount) as paid from erp.deferred_expense_settlements
          where accrual_id=a.id) s on true
        where a.branch_id=p_branch and (p_before is null or a.id<p_before)
        order by a.id desc limit 26) d
    ),'[]'::jsonb),
    'categories',coalesce((select jsonb_agg(jsonb_build_object('id',c.id,'name',c.name) order by c.name,c.id)
      from public.expense_categories c join public.gl_accounts g on g.id=c.gl_account_id
      where c.is_active and g.is_active and g.is_postable and g.account_type='EXPENSE'),'[]'::jsonb),
    'accounts',coalesce((select jsonb_agg(jsonb_build_object('id',id,'name',name,'currency_id',currency_id) order by name,id)
      from public.financial_accounts where branch_id=p_branch and type='CASH' and is_active and gl_account_id is not null),'[]'::jsonb),
    'currencies',coalesce((select jsonb_agg(jsonb_build_object('id',id,'code',code,'active',is_active,
      'decimal_places',decimal_places,'rounding_method',rounding_method) order by code,id)
      from public.currencies),'[]'::jsonb),
    'business_date',erp.local_date());
end
$$;

revoke all on function public.post_deferred_expense(bigint,bigint,bigint,date,numeric,text,uuid),
  public.settle_deferred_expense(bigint,bigint,bigint,date,numeric,uuid),
  public.get_deferred_expenses(bigint,bigint) from public,anon;
grant execute on function public.post_deferred_expense(bigint,bigint,bigint,date,numeric,text,uuid),
  public.settle_deferred_expense(bigint,bigint,bigint,date,numeric,uuid),
  public.get_deferred_expenses(bigint,bigint) to authenticated;
notify pgrst,'reload schema';
