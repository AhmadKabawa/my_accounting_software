-- Run on a disposable test database after 53_party_statement.sql.
-- Uses the known A-76 test fixture roles/user and rolls the inserts back.
begin;
do $$
declare
  restricted_uid uuid := gen_random_uuid();
  employee_party bigint;
  employee bigint;
  su uuid := 'e509914b-a309-4da1-8dab-210860c32e35';
  u uuid;
  c record;
  value jsonb;
  expected numeric;
  opening numeric;
  period_debit numeric;
  period_credit numeric;
  period_start timestamptz := '2026-12-01T00:00:00Z';
  period_end timestamptz := '2027-01-01T00:00:00Z';
begin
  if has_function_privilege('anon',
    'public.party_statement(bigint,bigint,timestamptz,timestamptz)', 'EXECUTE') then
    raise exception 'anon can execute party_statement';
  end if;

  -- Same disposable simulated-JWT setup as the existing A-76 acceptance test.
  alter table public.users disable trigger user;
  alter table public.employees disable trigger user;
  alter table public.parties disable trigger user;
  alter table public.user_roles disable trigger user;
  alter table public.user_branch_access disable trigger user;
  alter table public.party_ledger_entries disable trigger user;
  insert into public.parties(party_type,name)
    values('PERSON','tmp_statement_test') returning id into employee_party;
  insert into public.employees(party_id,employee_code)
    values(employee_party,'statement-'||substr(restricted_uid::text,1,8))
    returning id into employee;
  insert into auth.users(id,email,aud,role)
    values(restricted_uid,restricted_uid||'@test.local','authenticated','authenticated');
  insert into public.users(id,employee_id,username,email)
    values(restricted_uid,employee,'stmt'||substr(restricted_uid::text,1,8),
      restricted_uid||'@test.local');
  insert into public.user_roles(user_id,role_id) values(restricted_uid,5);
  insert into public.user_branch_access(user_id,branch_id,can_view,can_operate)
    values(restricted_uid,1,true,false);

  insert into public.party_ledger_entries(party_id,currency_id,entry_date,
    entry_type,debit,credit,source_type,source_id)
    select employee_party, id, period_start - interval '1 day',
      'OPENING', 10, 0, 'OPENING', 1 from public.currencies order by id limit 2;
  insert into public.party_ledger_entries(party_id,currency_id,entry_date,
    entry_type,debit,credit,source_type,source_id)
    select employee_party,id,period_start,'ADJUSTMENT',0,3,'ADJUSTMENT',1
    from public.currencies order by id limit 2;
  insert into public.party_ledger_entries(party_id,currency_id,entry_date,
    entry_type,debit,credit,source_type,source_id)
    select employee_party,id,period_start,'ADJUSTMENT',5,0,'ADJUSTMENT',2
    from public.currencies order by id limit 2;
  insert into public.party_ledger_entries(party_id,currency_id,entry_date,
    entry_type,debit,credit,source_type,source_id)
    select employee_party,id,period_end,'ADJUSTMENT',99,0,'ADJUSTMENT',3
    from public.currencies order by id limit 2;

  foreach u in array array[restricted_uid,su] loop
    perform set_config('request.jwt.claims',
      json_build_object('sub',u::text,'role','authenticated')::text,true);
    set local role authenticated;
    for c in select id from public.currencies order by id limit 2 loop
      value := public.party_statement(employee_party,c.id,period_start,period_end);
      if (value->>'opening')::numeric <> 10 or
         (value->>'total_debit')::numeric <> 5 or
         (value->>'total_credit')::numeric <> 3 or
         (value->>'closing')::numeric <> 12 or
         jsonb_array_length(value->'movements') <> 2 or
         (value->'movements'->0->>'running')::numeric <> 7 or
         (value->'movements'->1->>'running')::numeric <> 12 then
        raise exception 'Opening/closing/order/currency aggregation incorrect';
      end if;
    end loop;
    -- Compare existing branch-scoped fixture to the exact RLS-visible ledger
    -- rather than an unrestricted total.
    for c in select distinct currency_id from public.party_ledger_entries
      where party_id=5 loop
      select coalesce(sum(debit-credit),0),
        coalesce(sum(debit-credit) filter(where entry_date<period_start),0),
        coalesce(sum(debit) filter(where entry_date>=period_start),0),
        coalesce(sum(credit) filter(where entry_date>=period_start),0)
      into expected,opening,period_debit,period_credit
      from public.party_ledger_entries where party_id=5
        and currency_id=c.currency_id and entry_date<period_end;
      value := public.party_statement(5,c.currency_id,period_start,period_end);
      if (value->>'closing')::numeric <> expected or
         (value->>'opening')::numeric <> opening or
         (value->>'total_debit')::numeric <> period_debit or
         (value->>'total_credit')::numeric <> period_credit then
        raise exception 'RLS-visible aggregate mismatch';
      end if;
    end loop;
    reset role;
  end loop;
end;
$$;
rollback;
