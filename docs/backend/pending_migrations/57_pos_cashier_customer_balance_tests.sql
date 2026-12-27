-- Read-only company-balance regression after migration 57, inside a
-- rollback transaction. Set explicit open, uncounted session and customer:
-- SELECT set_config('pos.test.open_session','<session id>',true);
-- SELECT set_config('pos.test.customer','<customer id>',true);
-- SELECT set_config('pos.test.currency','<invoice currency id>',true);
do $$
declare
  v_session bigint:=nullif(current_setting('pos.test.open_session',true),'')::bigint;
  v_customer bigint:=nullif(current_setting('pos.test.customer',true),'')::bigint;
  v_currency bigint:=nullif(current_setting('pos.test.currency',true),'')::bigint;
  actor uuid; party bigint; expected jsonb; pairs jsonb;
begin
  if v_session is null or v_customer is null or v_currency is null then
    raise exception 'Explicit session, customer and currency fixtures required';
  end if;
  select s.cashier_user_id into actor from public.pos_sessions s
    where s.id=v_session and s.status='OPEN';
  select c.party_id into party from public.customers c where c.id=v_customer and c.is_active;
  if actor is null or party is null
     or exists(select 1 from erp.pos_count_attempts a where a.session_id=v_session) then
    raise exception 'Fixture must be uncounted and have an active customer';
  end if;
  select coalesce(jsonb_agg(jsonb_build_object('currency_id',x.currency_id,
      'balance',x.balance::text) order by x.currency_id),'[]'::jsonb)
    into expected from (select l.currency_id,sum(l.debit-l.credit) balance
      from public.party_ledger_entries l where l.party_id=party group by l.currency_id) x;
  if jsonb_array_length(expected)=0 then raise exception 'Fixture must contain customer ledger entries'; end if;
  select jsonb_agg(distinct jsonb_build_object('party_id',l.party_id,'currency_id',l.currency_id))
    into pairs from public.party_ledger_entries l join public.payments p
      on l.source_type='PAYMENT' and l.source_id=p.id where p.pos_session_id=v_session;
  if pairs is null then raise exception 'Fixture must contain POS payment ledger entries'; end if;
  perform set_config('pos.test.customer_expected',expected::text,true);
  perform set_config('pos.test.party_pairs',pairs::text,true);
  perform set_config('request.jwt.claim.sub',actor::text,true);
end $$;

set local role authenticated;
do $$
declare context jsonb;
begin
  context:=public.pos_customer_context(
    current_setting('pos.test.open_session')::bigint,
    current_setting('pos.test.customer')::bigint,
    current_setting('pos.test.currency')::bigint);
  if (context->'balances') is distinct from current_setting('pos.test.customer_expected')::jsonb then
    raise exception 'Customer company aggregates or currency groups do not match the ledger';
  end if;
  if exists(select 1 from jsonb_array_elements(context->'balances') v
    where v ? 'branch_id' or v ? 'entries') then
    raise exception 'Customer context must never expose branch-level movements';
  end if;
  if exists(select 1 from public.v_party_balances v
    where exists(select 1 from jsonb_array_elements(current_setting('pos.test.party_pairs')::jsonb) j
      where (j->>'party_id')::bigint=v.party_id and (j->>'currency_id')::bigint=v.currency_id)) then
    raise exception 'Partial party totals visible during blind count';
  end if;
  if exists(select 1 from public.v_party_balances_by_branch v
    where exists(select 1 from jsonb_array_elements(current_setting('pos.test.party_pairs')::jsonb) j
      where (j->>'party_id')::bigint=v.party_id and (j->>'currency_id')::bigint=v.currency_id)) then
    raise exception 'Partial party/branch totals visible during blind count';
  end if;
end $$;
reset role;
