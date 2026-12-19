-- PR-207: complete pricing rule list detail RPC acceptance.
-- Uses an existing rule so the test does not create pricing fixtures.
begin;

do $fixture$
declare
  v_user_id uuid;
begin
  select id into v_user_id from auth.users order by created_at limit 1;
  if v_user_id is null then raise exception 'Test requires an authenticated user'; end if;
  perform set_config('request.jwt.claim.sub', v_user_id::text, true);
  perform set_config(
    'request.jwt.claims',
    jsonb_build_object('sub', v_user_id::text, 'role', 'authenticated')::text,
    true
  );
end;
$fixture$;

set local role authenticated;

do $acceptance$
declare
  v_rows jsonb;
  v_first jsonb;
  v_rule_id bigint;
  v_detail jsonb;
begin
  select id into v_rule_id
    from public.price_rules
   order by id
   limit 1;
  if v_rule_id is null then raise exception 'Test requires at least one pricing rule'; end if;

  v_rows := public.list_pricing_rule_details(null, null, null, 100, 0);
  if jsonb_typeof(v_rows) <> 'array' or jsonb_array_length(v_rows) = 0 then
    raise exception 'List pricing rule details must return a non-empty JSON array';
  end if;

  select value into v_detail
    from jsonb_array_elements(v_rows) value
   where (value->'rule'->>'id')::bigint = v_rule_id;

  if v_detail is null then raise exception 'Expected existing rule % in list payload', v_rule_id; end if;

  if jsonb_typeof(v_detail->'lines') <> 'array' or jsonb_typeof(v_detail->'targets') <> 'array' then
    raise exception 'Rule detail payload must include lines and targets arrays';
  end if;

  if exists (
    select 1
      from jsonb_array_elements(v_detail->'lines') line
     where line->>'price_list_name' is null
  ) then
    raise exception 'Each pricing line must include a displayable price_list_name';
  end if;
end;
$acceptance$;

rollback;
