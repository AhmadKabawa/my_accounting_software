-- Read-only planner checks against a test target after 57 inside ROLLBACK.
-- To verify pending 57 without deploying, combine its body with this test
-- in one transaction (remove 57 COMMIT and this BEGIN). No live shift is
-- selected: p_session=NULL deliberately exercises only the private planner.
-- Requires one active terminal with base and foreign CASH accounts and
-- historical approved foreign quotes. Does not test checkout/posting/RLS.
begin;
set local lock_timeout='2s';
set local statement_timeout='20s';

do $$
declare term bigint; branch bigint; base bigint:=erp.base_currency_id(); foreign_cur bigint;
  base_cash bigint; foreign_cash bigint; bank bigint; bank_cur bigint;
  rate numeric; foreign_amount numeric; change_native numeric; deduction numeric;
  tenders jsonb; plan jsonb; older jsonb; p_at timestamptz; missing_at timestamptz;
  failed boolean;
begin
  select id,branch_id into term,branch from public.pos_terminals where is_active limit 1;
  select account_id into base_cash from erp.pos_tender_accounts(term) where currency_id=base and account_type='CASH';
  select account_id,currency_id into foreign_cash,foreign_cur
    from erp.pos_tender_accounts(term) where currency_id<>base and account_type='CASH' limit 1;
  if base_cash is null or foreign_cash is null then raise exception 'two CASH accounts required'; end if;
  rate:=(erp.fx_operational_conversion(foreign_cur,base,now(),branch,'RECEIPT')->>'rate')::numeric;
  foreign_amount:=ceil(10/rate);
  select greatest(1::numeric,coalesce(rounding_increment,0)) into change_native
    from public.currencies where id=foreign_cur;
  deduction:=round(change_native*erp.resolve_rate(foreign_cur,null,now())/erp.resolve_rate(base,null,now()),4);
  tenders:=jsonb_build_array(
    jsonb_build_object('account_id',base_cash,'method','CASH','amount',(20+deduction)::text),
    jsonb_build_object('account_id',foreign_cash,'method','CASH','amount',foreign_amount::text));
  plan:=erp.pos_plan_payment(term,null,base,tenders,jsonb_build_object(
    'account_id',foreign_cash,'parent_index',0,'amount',round(change_native,4)::text),now());
  if (plan->>'paid')::numeric<>20+erp.round_currency(foreign_amount*rate,base)
     or (plan->'change'->>'currency_id')::bigint<>foreign_cur
     or (plan->'tenders'->0->>'currency_id')::bigint<>base then
    raise exception 'mixed-currency change plan mismatch';
  end if;
  select min(rate_date)-interval '1 second' into missing_at from public.exchange_rates where is_approved;
  failed:=false;
  begin
    perform erp.pos_plan_payment(term,null,base,tenders,null,missing_at);
  exception when others then if sqlstate<>'ERP15' then raise; end if; failed:=true; end;
  if not failed then raise exception 'missing FX accepted'; end if;
  select max(rate_date) into p_at from public.exchange_rates
    where is_approved and from_currency_id=base and to_currency_id=foreign_cur
      and rate_date<(select max(rate_date) from public.exchange_rates
        where is_approved and from_currency_id=base and to_currency_id=foreign_cur and rate_date<=now());
  if p_at is null then raise exception 'previous approved quote missing'; end if;
  older:=erp.pos_plan_payment(term,null,base,tenders,null,p_at);
  if older is not distinct from erp.pos_plan_payment(term,null,base,tenders,null,now()) then
    raise exception 'previous and current payment quote identical';
  end if;
  failed:=false;
  begin
    perform erp.pos_plan_payment(term,null,base,jsonb_build_array(
      jsonb_build_object('account_id',base_cash,'method','CASH','amount',(100+round((foreign_amount+1)*erp.resolve_rate(foreign_cur,null,now()),4))::text),
      jsonb_build_object('account_id',foreign_cash,'method','CASH','amount',foreign_amount::text)),
      jsonb_build_object('account_id',foreign_cash,'parent_index',0,'amount',(foreign_amount+1)::text),now());
  exception when others then
    if sqlstate<>'ERP22' or sqlerrm<>'لا يوجد نقد كاف لإرجاع الباقي' then raise; end if;
    failed:=true;
  end;
  if not failed then raise exception 'unfunded change accepted'; end if;
end $$;
select 'two currencies / different-currency change / missing FX / historical quote / insufficient drawer plan checks passed; no shift or ledger writes' as result;
rollback;