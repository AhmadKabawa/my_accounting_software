do $check$ begin assert (select md5(replace(prosrc,chr(13),'')) from pg_proc where oid='public.pos_shift_balances(bigint)'::regprocedure)='819d01a5a12c7cca5caf58d597966d93', 'Unexpected POS baseline'; end $check$;
CREATE OR REPLACE FUNCTION public.pos_shift_balances(p_session bigint)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare s public.pos_sessions; t public.pos_terminals; result jsonb;
begin
  if auth.uid() is null or not (erp.has_permission('pos.manage') or erp.has_permission('accounting.post')) then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','Shift balances not permitted');
  end if;
  select ps.* into s from public.pos_sessions ps
    join public.pos_terminals pt on pt.id=ps.pos_terminal_id
    where ps.id=p_session and ps.cashier_user_id is distinct from auth.uid()
      and erp.can_access_branch(pt.branch_id);
  if s.id is null then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','Shift balances not permitted');
  end if;
  select * into t from public.pos_terminals where id=s.pos_terminal_id;
  if s.status<>'OPEN' then
    perform erp.raise_err('ERP22','INVALID_STATE','Shift is not open');
  end if;
  with movements as (
    select tr.financial_account_id account_id,tr.currency_id,
      case when fa.type='CASH' then 'CASH' else coalesce(pl.payment_method,'OTHER') end payment_method,
      tr.direction,tr.amount,coalesce(pl.line_type='CHANGE_GIVEN',false) is_change
    from public.financial_transactions tr join public.financial_accounts fa on fa.id=tr.financial_account_id
    left join public.payment_lines pl on pl.id=tr.source_payment_line_id
    where tr.pos_session_id=p_session
  ), keys as (
    select a.account_id,a.currency_id,'CASH'::text payment_method
      from erp.pos_cash_accounts_to_count(p_session,t.id) a
    union select m.account_id,m.currency_id,m.payment_method from movements m
  ), amounts as (
    select k.account_id,k.currency_id,k.payment_method,
      case when k.payment_method='CASH' then coalesce((select b.opening_amount
        from public.pos_session_balances b where b.pos_session_id=p_session and b.currency_id=k.currency_id),0)
        else 0 end opening,
      coalesce(sum(m.amount) filter(where m.direction='IN' and not m.is_change),0) receipts,
      coalesce(sum(m.amount) filter(where m.direction='OUT' and not m.is_change),0) payouts,
      coalesce(sum(case when m.direction='OUT' then m.amount else -m.amount end)
        filter(where m.is_change),0) change_given
    from keys k left join movements m using(account_id,currency_id,payment_method)
    group by k.account_id,k.currency_id,k.payment_method
  )
  select jsonb_build_object('session_id',p_session,'as_of',now(),'lines',
    coalesce(jsonb_agg(jsonb_build_object('currency_id',a.currency_id,'currency_code',c.code,
      'payment_method',a.payment_method,'account_id',a.account_id,'opening',a.opening::text,
      'receipts',a.receipts::text,'payouts',a.payouts::text,'change_given',a.change_given::text,
      'expected',(a.opening+a.receipts-a.payouts-a.change_given)::text)
      order by a.currency_id,a.payment_method,a.account_id),'[]'::jsonb))
  into result from amounts a join public.currencies c on c.id=a.currency_id;
  return result;
end $function$;
notify pgrst, 'reload schema';
