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
