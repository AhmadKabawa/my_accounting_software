-- PRICING: one default price list + atomic default switch.
-- PENDING ONLY. Do not apply to production as part of this PR.
-- The preflight below runs against the target database at migration time and
-- aborts before DDL if historical data already contains multiple defaults.

begin;

do $preflight$
declare
  v_count integer;
  v_ids text;
begin
  select count(*), string_agg(format('%s (%s)', id, name), ', ' order by id)
    into v_count, v_ids
    from public.price_lists
   where is_default is true;

  if v_count > 1 then
    raise exception
      'Cannot create ux_price_lists_one_default: found % default price lists: %',
      v_count, v_ids
      using errcode = '23514',
            hint = 'Resolve the duplicate defaults explicitly, then re-run this pending migration.';
  end if;
end
$preflight$;

create unique index if not exists ux_price_lists_one_default
  on public.price_lists (is_default)
  where is_default is true;


-- Keep list currency stable once price rows or rules refer to it, and keep
-- the active default usable. Escalating the parent row lock serializes this
-- check against FK inserts that take KEY SHARE on price_lists.
create or replace function erp.guard_price_list_update()
returns trigger
language plpgsql
security invoker
set search_path to 'public', 'pg_temp'
as $function$
begin
  if tg_op = 'INSERT' then
    if new.is_default is true and new.is_active is false then
      raise exception 'An inactive price list cannot be inserted as the default'
        using errcode = '23514', constraint = 'price_list_default_must_be_active';
    end if;
    return new;
  end if;

  if new.is_default is true and new.is_active is false then
    raise exception 'An inactive price list cannot be the default'
      using errcode = '23514', constraint = 'price_list_default_must_be_active';
  end if;

  if new.currency_id is distinct from old.currency_id then
    perform 1 from public.price_lists where id = old.id for update;
    if exists (select 1 from public.variant_prices where price_list_id = old.id)
       or exists (select 1 from public.price_rules where price_list_id = old.id) then
      raise exception 'Price list currency is immutable while prices or rules reference the list'
        using errcode = '23503', constraint = 'price_list_currency_in_use';
    end if;
  end if;

  if old.is_default is true and new.is_active is false then
    raise exception 'The default price list cannot be deactivated'
      using errcode = '23514', constraint = 'price_list_default_must_be_active';
  end if;
  return new;
end
$function$;

drop trigger if exists trg_guard_price_list_insert on public.price_lists;
create trigger trg_guard_price_list_insert
before insert on public.price_lists
for each row execute function erp.guard_price_list_update();

drop trigger if exists trg_guard_price_list_update on public.price_lists;
create trigger trg_guard_price_list_update
before update of currency_id, is_active, is_default on public.price_lists
for each row execute function erp.guard_price_list_update();

revoke all on function erp.guard_price_list_update() from public, anon;
grant execute on function erp.guard_price_list_update() to authenticated, service_role;

create or replace function public.set_default_price_list(p_price_list_id bigint)
returns void
language plpgsql
security invoker
set search_path to 'public', 'pg_temp'
as $function$
declare
  v_is_active boolean;
begin
  perform erp.require_perm(array['pricing.manage']);

  -- Serialize all default switches, including switches targeting different rows.
  perform pg_advisory_xact_lock(716420, 1);

  select is_active
    into v_is_active
    from public.price_lists
   where id = p_price_list_id
   for update;

  if not found then
    raise exception 'Price list % does not exist', p_price_list_id
      using errcode = 'P0002';
  end if;

  if not v_is_active then
    raise exception 'An inactive price list cannot be the default'
      using errcode = '23514';
  end if;

  -- Both updates run in the same caller transaction. The partial unique index
  -- protects the invariant even if another writer bypasses this RPC.
  update public.price_lists
     set is_default = false
   where is_default is true
     and id <> p_price_list_id;

  update public.price_lists
     set is_default = true
   where id = p_price_list_id
     and is_default is not true;
end
$function$;

revoke all on function public.set_default_price_list(bigint) from public, anon;
grant execute on function public.set_default_price_list(bigint) to authenticated, service_role;

commit;
