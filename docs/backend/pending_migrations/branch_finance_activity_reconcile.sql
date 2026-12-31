-- Integration test for an isolated copy with roles, branch 1/2 and warehouses
-- 1, 2, 4, 44 in branch 1 and warehouse 5 in branch 2. Run as one transaction.
-- No passwords, no tokens, no business record mutations. All fixture rows roll back.
begin;
do $fixture$
declare
  party bigint;
  emp bigint;
  uid uuid := gen_random_uuid();
  login text := 'qa433_' || left(uid::text,8);
begin
  insert into public.parties(party_type,name) values('PERSON',login) returning id into party;
  insert into public.employees(party_id,branch_id) values(party,1) returning id into emp;
  insert into auth.users(id,aud,role,email,created_at,updated_at)
  values(uid,'authenticated','authenticated',login || '@example.invalid',now(),now());
  insert into public.users(id,employee_id,username,email,is_active,must_change_password)
  values(uid,emp,login,login || '@example.invalid',true,false);
  insert into public.user_roles(user_id,role_id)
    select uid,id from public.roles where code='ACCOUNTANT' and is_active;
  insert into public.user_branch_access(user_id,branch_id,can_view,can_operate)
    values(uid,1,true,false);
  perform set_config('request.jwt.claim.sub',uid::text,true);
  perform set_config('request.jwt.claims',jsonb_build_object('sub',uid,'role','authenticated')::text,true);
end;
$fixture$;
set local role authenticated;
do $$
declare
  p_branch bigint := 1;
  p_topic text;
  p_from date := '2026-01-01';
  p_through date := '2026-12-31';
  p_warehouses bigint[] := array[1,2,4,44];
  result jsonb := '{}';

  v_rows jsonb;

  v_limited boolean := false;
begin
  foreach p_topic in array array['income','stock','movement','vouchers','balances'] loop
  begin
  v_limited := false;

  v_rows := public.branch_finance_activity(p_branch,p_topic,p_from,p_through,p_warehouses);
  v_limited := (v_rows->>'limited')::boolean;
  if p_topic = 'balances' or v_limited or v_rows->>'topic' <> p_topic then
    raise exception 'Incorrect scope for accountant';
  end if;
  v_rows := v_rows->'rows';
  if p_topic = 'income' then
    if exists (
      with wanted as (
        select j.entry_date as day,sum(l.credit_base-l.debit_base) as net
        from public.journal_entry_lines l
        join public.gl_accounts a on a.id=l.gl_account_id
        join public.journal_entries j on j.id=l.journal_entry_id
        where a.account_type in ('EXPENSE','REVENUE')
          and j.entry_date between p_from and p_through and j.branch_id=p_branch
          and j.status in ('POSTED','REVERSED') and coalesce(j.source_type,'') <> 'YEAR_CLOSE'
        group by 1
      ), actual as (
        select day,revenue-expense as net
        from jsonb_to_recordset(v_rows) x(day date,revenue numeric,expense numeric)
      )
      select 1 from wanted full join actual using(day) where wanted.net is distinct from actual.net
    ) then raise exception 'Income reconciliation'; end if;
  elsif p_topic = 'balances' then
    if exists (
      with expected as (
        select a.financial_account_id as id,
          coalesce(sum(t.amount) filter(where t.direction='IN'),0)
          - coalesce(sum(t.amount) filter(where t.direction='OUT'),0) as balance
        from public.v_financial_account_balances a
        left join public.financial_transactions t on t.financial_account_id=a.financial_account_id
        where a.branch_id=p_branch group by 1
      ), actual as (
        select * from jsonb_to_recordset(v_rows) x(id bigint, amount numeric)
      )
      select 1 from expected full join actual using(id) where balance is distinct from amount
    ) then raise exception 'Balance reconciliation'; end if;
  elsif p_topic = 'vouchers' then
    if exists (
      with expected as (
        select erp.local_date(p.payment_date) as day, l.currency_id,l.direction,
          p.reversal_of_payment_id is not null as reversal,sum(l.amount) as amount
        from public.payment_lines l join public.payments p on p.id=l.payment_id
        where p.status='POSTED' and p.branch_id=p_branch
          and p.payment_type in ('CUSTOMER_RECEIPT','REFUND','SUPPLIER_PAYMENT')
          and erp.local_date(p.payment_date) between p_from and p_through
        group by 1,2,3,4
      ), actual as (
        select * from jsonb_to_recordset(v_rows)
          x(day date,currency_id bigint,direction text,reversal boolean,amount numeric)
      )
      select 1 from expected e full join actual a using(day,currency_id,direction,reversal)
      where e.amount is distinct from a.amount
    ) then raise exception 'Voucher reconciliation'; end if;
  else
    if exists (
      with source as (
        select b.warehouse_id, b.variant_id,'stock' as kind,b.quantity_on_hand as amount
        from public.inventory_balances b where p_topic='stock' and b.quantity_on_hand<>0
        union all
        select m.warehouse_id,m.variant_id,
          case when m.movement_type='SALE_OUT' then 'sold' else 'purchased' end,m.quantity
        from public.stock_movements m where p_topic='movement'
          and ((m.movement_type='SALE_OUT' and erp.has_permission('sales.view'))
            or (m.movement_type='PURCHASE_IN' and erp.has_permission('purchasing.view')))
          and erp.local_date(m.movement_date) between p_from and p_through
      ), expected as (
        select s.warehouse_id as warehouse,s.kind,
          coalesce(nullif(btrim(u.symbol),''),'#'||s.variant_id) as unit_key,sum(s.amount) as qty
        from source s join public.product_variants v on v.id=s.variant_id
        left join public.units u on u.id=v.unit_id
        where s.warehouse_id=any(p_warehouses) group by 1,2,3
      ), actual as (
        select warehouse,kind,coalesce(unit,'#'||unresolved_variant) as unit_key, qty
        from jsonb_to_recordset(v_rows)
          x(warehouse bigint,kind text,unit text,unresolved_variant bigint,qty numeric)
      )
      select 1 from expected e full join actual a using(warehouse,kind,unit_key)
      where e.qty is distinct from a.qty
    ) then raise exception 'Quantity reconciliation'; end if;
  end if;
  result := result || jsonb_build_object(p_topic,jsonb_build_array(coalesce(jsonb_array_length(v_rows),0),v_limited));
  exception when insufficient_privilege then
    if p_topic <> 'balances' then raise; end if;
    result := result || jsonb_build_object(p_topic,sqlerrm);
  end;
  end loop;
  begin
    perform public.branch_finance_activity(2,'income',p_from,p_through,'{}');
    raise exception 'Cross-branch income access';
  exception when insufficient_privilege then null;
  end;
  begin
    perform public.branch_finance_activity(1,'stock',p_from,p_through,'{1,5}');
    raise exception 'Foreign warehouse accepted';
  exception when insufficient_privilege then null;
  end;
  perform set_config('test.outcome',result::text,true);
end;$$; select current_setting('test.outcome') as results;
with stock as (
  select w.id warehouse_id,c.currency_id,
    count(*) filter(where c.average_cost is null or c.currency_id is null) as gaps,
    sum(c.average_cost*i.quantity_on_hand) as valuation
  from public.warehouses w join public.inventory_balances i on i.warehouse_id=w.id
  left join public.variant_costs c on i.variant_id=c.variant_id
  where w.branch_id=1 and i.quantity_on_hand<>0 group by 1,2
), inventory as (
  select * from jsonb_to_recordset(public.get_d1_report('valuation',null,null,1,null,'','',1,100,'dimension',true)->'rows')
    d(warehouse_id bigint,currency_id bigint,valuation numeric,incomplete int)
), sales as (
  select * from jsonb_to_recordset(public.get_d1_report('profit','2026-01-01','2026-12-31',1,null,'','',1,100,'dimension',true)->'rows')
    x(day date,currency_id bigint,net numeric,cost numeric,profit numeric,incomplete int)
), fx as (
  select * from jsonb_to_recordset(public.get_fx_display_amounts(
    (select jsonb_agg(jsonb_build_object('amount','10.00','currency_id',id)) from public.currencies where is_active),
    array(select id from public.currencies where is_active order by id limit 2),'BOOK',1)->'amounts')
    x(source_amount numeric,source_currency_id bigint,currency_id bigint,amount numeric)
)
select (select count(*) from inventory) inventory_groups,
 (select count(*) from inventory i full join stock s using(warehouse_id,currency_id)
    where s.gaps is distinct from i.incomplete or i.valuation is distinct from s.valuation) stock_mismatches,
 (select count(*) from sales where net is null or cost is null) sales_missing,
 (select count(*) from sales where profit is distinct from net-cost) profit_mismatches,
 (select count(*) from fx) fx_pairs,
 (select count(*) from fx where source_currency_id=currency_id and source_amount<>amount) identity_errors;
rollback;
