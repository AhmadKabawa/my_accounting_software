-- CAT-02 Sales Units rule assignment regression.
-- Rollback-only: proves global non-forced rules are returned as context and
-- cannot be linked from a product screen. Run only on an isolated test DB.
begin;

do $fixture$
declare v_user_id uuid;
begin
  select id into v_user_id from auth.users order by created_at limit 1;
  if v_user_id is null then raise exception 'Test requires an authenticated user'; end if;
  perform set_config('request.jwt.claim.sub', v_user_id::text, true);
  perform set_config('request.jwt.claims',
    jsonb_build_object('sub', v_user_id::text, 'role', 'authenticated')::text, true);
end;
$fixture$;

set local role authenticated;

do $acceptance$
declare
  v_product_id bigint;
  v_rule_id bigint;
  v_seen boolean;
  v_matched jsonb;
  v_err boolean := false;
begin
  select id into v_product_id from public.products order by id limit 1;
  if v_product_id is null then raise exception 'Test requires an existing product'; end if;

  insert into public.price_rules(code, name, status, priority, is_forced, is_active)
  values (
    'CAT02-GLOBAL-CONTEXT-' || replace(gen_random_uuid()::text, '-', ''),
    'CAT-02 global context fixture',
    'draft',
    2147483000,
    false,
    false
  ) returning id into v_rule_id;

  select exists (
    select 1 from public.get_product_rule_assignments(v_product_id) a
     where a.rule_id = v_rule_id
       and not a.has_direct_target
       and a.matched_via = '[]'::jsonb
  ) into v_seen;

  if not v_seen then
    raise exception 'Global non-forced rule was not returned as context with empty matched_via';
  end if;

  begin
    perform public.add_rule_target(v_rule_id, 'product', v_product_id);
  exception when sqlstate 'ERP22' then
    v_err := true;
  end;
  if not v_err then
    raise exception 'Global non-forced rule was linkable from the product screen';
  end if;
end
$acceptance$;

rollback;
