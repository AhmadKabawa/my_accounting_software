-- Rollback-only checks for 08_pricing_default_price_list.sql.
-- Run on an isolated test database after applying the pending migration there.
-- This script deliberately creates no persistent fixtures.

begin;

do $test$
declare
  v_index boolean;
  v_function boolean;
  v_invoker boolean;
  v_auth boolean;
  v_anon boolean;
  v_trigger boolean;
  v_insert_trigger boolean;
begin
  select exists (
    select 1 from pg_indexes
     where schemaname = 'public'
       and indexname = 'ux_price_lists_one_default'
       and indexdef ilike '%unique%'
       and indexdef ilike '%where (is_default is true)%'
  ) into v_index;
  if not v_index then
    raise exception 'Missing partial unique default index';
  end if;

  select exists (
    select 1
      from pg_proc p
      join pg_namespace n on n.oid = p.pronamespace
     where n.nspname = 'public'
       and p.proname = 'set_default_price_list'
       and pg_get_function_identity_arguments(p.oid) = 'p_price_list_id bigint'
  ) into v_function;
  if not v_function then
    raise exception 'Missing set_default_price_list(bigint)';
  end if;

  select p.prosecdef = false
    into v_invoker
    from pg_proc p
    join pg_namespace n on n.oid = p.pronamespace
   where n.nspname = 'public'
     and p.proname = 'set_default_price_list';
  if not coalesce(v_invoker, false) then
    raise exception 'set_default_price_list must remain SECURITY INVOKER';
  end if;

  select has_function_privilege('authenticated',
         'public.set_default_price_list(bigint)', 'EXECUTE')
    into v_auth;
  select has_function_privilege('anon',
         'public.set_default_price_list(bigint)', 'EXECUTE')
    into v_anon;
  if not coalesce(v_auth, false) or coalesce(v_anon, false) then
    raise exception 'Unexpected EXECUTE grants: authenticated=%, anon=%', v_auth, v_anon;
  end if;

  select exists (select 1 from pg_trigger t join pg_class c on c.oid=t.tgrelid
    join pg_namespace n on n.oid=c.relnamespace
    where n.nspname='public' and c.relname='price_lists'
      and t.tgname='trg_guard_price_list_update' and not t.tgisinternal)
    into v_trigger;
  if not v_trigger then raise exception 'Missing price list currency/default guard trigger'; end if;

  select exists (select 1 from pg_trigger t join pg_class c on c.oid=t.tgrelid
    join pg_namespace n on n.oid=c.relnamespace
    where n.nspname='public' and c.relname='price_lists'
      and t.tgname='trg_guard_price_list_insert' and not t.tgisinternal)
    into v_insert_trigger;
  if not v_insert_trigger then raise exception 'Missing price list default-on-insert guard trigger'; end if;
end
$test$;

rollback;
