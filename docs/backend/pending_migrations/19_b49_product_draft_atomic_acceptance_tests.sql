-- B-49 product draft creation acceptance.
-- Verifies the product header + linked rows are atomic, server model-code
-- generation works, and catalog.manage is enforced. All rows roll back.
begin;

do $fixture$
declare
  v_user_id uuid;
  v_product_type_id bigint;
  v_brand_id bigint;
  v_token text := replace(gen_random_uuid()::text, '-', '');
begin
  select id into v_user_id from auth.users order by created_at limit 1;
  select p.product_type_id, p.brand_id
    into v_product_type_id, v_brand_id
    from public.products p
    join public.product_types pt on pt.id = p.product_type_id and pt.is_active
   where p.brand_id is not null
   order by p.id
   limit 1;

  if v_user_id is null or v_product_type_id is null or v_brand_id is null then
    raise exception 'Test requires an authenticated user and an active product type/brand';
  end if;

  perform set_config('request.jwt.claim.sub', v_user_id::text, true);
  perform set_config(
    'request.jwt.claims',
    jsonb_build_object('sub', v_user_id::text, 'role', 'authenticated')::text,
    true
  );
  perform set_config('test.b49_type_id', v_product_type_id::text, true);
  perform set_config('test.b49_brand_id', v_brand_id::text, true);
  perform set_config('test.b49_token', left(v_token, 20), true);
end;
$fixture$;

set local role authenticated;

do $acceptance$
declare
  v_type_id bigint := current_setting('test.b49_type_id')::bigint;
  v_brand_id bigint := current_setting('test.b49_brand_id')::bigint;
  v_token text := current_setting('test.b49_token');
  v_bad_slug text := 'b49-rollback-' || v_token;
  v_good_slug text := 'b49-draft-' || v_token;
  v_result jsonb;
  v_product_id bigint;
  v_count integer;
  v_model_code text;
  v_status text;
begin
  -- A category FK failure occurs after the product insert in the function.
  -- The whole RPC call must leave no product behind.
  begin
    perform public.create_product_draft(
      jsonb_build_object(
        'name', 'B49 rollback ' || v_token,
        'slug', v_bad_slug,
        'product_type_id', v_type_id,
        'brand_id', v_brand_id,
        'generate_model_code', true
      ),
      jsonb_build_array(jsonb_build_object(
        'category_id', 9223372036854775807,
        'is_primary', true
      )),
      '{}'::bigint[],
      false,
      false
    );
    raise exception 'Expected invalid category reference to abort draft creation';
  exception
    when foreign_key_violation then null;
  end;

  select count(*) into v_count
    from public.products
   where slug = v_bad_slug;

  if v_count <> 0 then
    raise exception 'B-49 atomicity failed: product header remained after category failure';
  end if;

  v_result := public.create_product_draft(
    jsonb_build_object(
      'name', 'B49 draft ' || v_token,
      'slug', v_good_slug,
      'product_type_id', v_type_id,
      'brand_id', v_brand_id,
      'generate_model_code', true
    ),
    '[]'::jsonb,
    '{}'::bigint[],
    false,
    false
  );

  v_product_id := (v_result->>'product_id')::bigint;
  v_model_code := nullif(v_result->>'model_code', '');

  if v_product_id is null or v_model_code is null then
    raise exception 'B-49 did not return a persisted product id and generated model code';
  end if;

  select p.status into v_status
    from public.products p
   where p.id = v_product_id;

  if v_status is distinct from 'draft' then
    raise exception 'New products must start as draft; got %', v_status;
  end if;

  -- A caller without catalog.manage cannot create a draft.
  perform set_config('request.jwt.claim.sub', gen_random_uuid()::text, true);
  perform set_config(
    'request.jwt.claims',
    jsonb_build_object(
      'sub', current_setting('request.jwt.claim.sub'),
      'role', 'authenticated'
    )::text,
    true
  );

  begin
    perform public.create_product_draft(
      jsonb_build_object(
        'name', 'B49 unauthorized ' || v_token,
        'slug', 'b49-denied-' || v_token,
        'product_type_id', v_type_id
      ),
      '[]'::jsonb,
      '{}'::bigint[],
      false,
      false
    );
    raise exception 'Expected catalog.manage to be enforced';
  exception
    when sqlstate 'ERP16' then null;
  end;
end;
$acceptance$;

rollback;
