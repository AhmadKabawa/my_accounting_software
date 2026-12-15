-- CAT-02 generated variant SKU reservation acceptance.
-- Verifies normalization, duplicate-base deduplication, monotonic allocation,
-- input validation and permission denial. All counter writes roll back.
begin;

do $fixture$
declare
  v_user_id uuid;
  v_base text := 'TST-' || upper(left(replace(gen_random_uuid()::text, '-', ''), 18));
begin
  select id into v_user_id from auth.users order by created_at limit 1;
  if v_user_id is null then
    raise exception 'Test requires an authenticated user';
  end if;

  perform set_config('request.jwt.claim.sub', v_user_id::text, true);
  perform set_config(
    'request.jwt.claims',
    jsonb_build_object('sub', v_user_id::text, 'role', 'authenticated')::text,
    true
  );
  perform set_config('test.variant_sku_base', v_base, true);
end;
$fixture$;

set local role authenticated;

do $acceptance$
declare
  v_base text := current_setting('test.variant_sku_base');
  v_first text;
  v_second text;
  v_third text;
  v_allocated text[];
  v_count integer;
begin
  select array_agg(reserved_sku order by ordinality)
    into v_allocated
    from public.reserve_variant_skus(array[v_base, ' ' || lower(v_base) || ' '])
         with ordinality as reservations(base_sku, reserved_sku, ordinality);
  if v_allocated <> array[v_base, v_base || '-2'] then
    raise exception 'Repeated normalized bases must reserve distinct ordered SKUs: %', v_allocated;
  end if;

  select count(*) into v_count
    from public.reserve_variant_skus(array[v_base, v_base]);
  if v_count <> 2 then
    raise exception 'Duplicate bases in one batch must produce two reservations';
  end if;

  select reserved_sku into v_third
    from public.reserve_variant_skus(array[v_base]);
  if v_third <> v_base || '-5' then
    raise exception 'Unexpected monotonic suffix allocation: %', v_third;
  end if;

  begin
    perform * from public.reserve_variant_skus(array[repeat('A', 101)]);
    raise exception 'Expected overlong base SKU to be rejected';
  exception
    when sqlstate 'ERP22' then null;
  end;

  perform set_config('request.jwt.claim.sub', gen_random_uuid()::text, true);
  perform set_config(
    'request.jwt.claims',
    jsonb_build_object('sub', current_setting('request.jwt.claim.sub'), 'role', 'authenticated')::text,
    true
  );

  begin
    perform * from public.reserve_variant_skus(array[v_base || '-DENIED']);
    raise exception 'Expected catalog.manage permission to be enforced';
  exception
    when sqlstate 'ERP16' then null;
  end;
end;
$acceptance$;

rollback;
