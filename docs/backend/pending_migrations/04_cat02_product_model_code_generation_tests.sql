-- CAT-02 model-code tests. Requires migration 04 first.
-- All product rows and counters created by this test are rolled back.
begin;

select set_config(
  'test.uid',
  coalesce((
    select ur.user_id::text
      from public.user_roles ur
      join public.roles r on r.id = ur.role_id
     where r.code = 'SUPER_ADMIN'
     order by ur.id
     limit 1
  ), ''),
  true
);

do $$
begin
  if coalesce(current_setting('test.uid', true), '') = '' then
    raise exception 'No SUPER_ADMIN user is available for this SQL test';
  end if;
end
$$;

set local role authenticated;
select set_config(
  'request.jwt.claims',
  json_build_object(
    'sub', current_setting('test.uid'),
    'role', 'authenticated'
  )::text,
  true
);

do $$
declare
  v_product_type_id bigint;
  v_brand_id bigint;
  v_manual jsonb;
  v_generated jsonb;
  v_blank jsonb;
  v_save_collision jsonb;
  v_result jsonb;
  v_preview_one text;
  v_preview_two text;
  v_model_code text;
  v_product_id bigint;
  v_updated_at timestamptz;
begin
  select id into v_product_type_id
    from public.product_types
   where code = 'T43_TYPE';
  select id into v_brand_id
    from public.brands
   where slug = 'sample-brand';

  assert v_product_type_id is not null, 'T43_TYPE seed is missing';
  assert v_brand_id is not null, 'sample-brand seed is missing';

  -- T1: suggestion is read-only and repeatable until a save allocates a number.
  v_preview_one := public.suggest_product_model_code(v_brand_id)->>'model_code';
  v_preview_two := public.suggest_product_model_code(v_brand_id)->>'model_code';
  assert v_preview_one = v_preview_two, 'T1: preview unexpectedly reserved a counter';

  -- T2: a manually occupied preview code is skipped by final allocation.
  v_manual := public.create_product_draft(
    jsonb_build_object(
      'name', 'Model code collision test',
      'slug', 'model-code-collision-' || floor(random() * 100000000)::bigint,
      'product_type_id', v_product_type_id,
      'brand_id', v_brand_id,
      'model_code', v_preview_one
    ),
    '[]'::jsonb,
    '{}'::bigint[],
    false,
    false
  );
  v_product_id := (v_manual->>'product_id')::bigint;
  select model_code into v_model_code
    from public.products where id = v_product_id;
  assert v_model_code = v_preview_one, 'T2: manual model code was not retained';

  v_generated := public.create_product_draft(
    jsonb_build_object(
      'name', 'Model code generated collision test',
      'slug', 'model-code-generated-' || floor(random() * 100000000)::bigint,
      'product_type_id', v_product_type_id,
      'brand_id', v_brand_id,
      'generate_model_code', true
    ),
    '[]'::jsonb,
    '{}'::bigint[],
    false,
    false
  );
  v_model_code := v_generated->>'model_code';
  assert v_model_code is not null and v_model_code <> v_preview_one,
    'T2: generator did not skip the occupied code';
  assert v_model_code like 'SAMPLE-BRAND-%', 'T2: brand prefix is wrong';
  assert right(v_model_code, 5) ~ '^[0-9]{5} and blank update both persist NULL, never an empty string.
  v_blank := public.create_product_draft(
    jsonb_build_object(
      'name', 'Model code blank test',
      'slug', 'model-code-blank-' || floor(random() * 100000000)::bigint,
      'product_type_id', v_product_type_id,
      'brand_id', v_brand_id,
      'model_code', ''
    ),
    '[]'::jsonb,
    '{}'::bigint[],
    false,
    false
  );
  v_product_id := (v_blank->>'product_id')::bigint;
  select model_code, updated_at into v_model_code, v_updated_at
    from public.products where id = v_product_id;
  assert v_model_code is null, 'T3: empty create value was not normalized to NULL';

  v_result := public.save_product_definition_full(
    v_product_id,
    v_updated_at,
    jsonb_build_object('header', jsonb_build_object('model_code', ''))
  );
  select model_code into v_model_code
    from public.products where id = v_product_id;
  assert v_model_code is null, 'T3: empty update value was not normalized to NULL';

  -- T4: explicit generation allocates on save, inside the same transaction.
  v_updated_at := (v_result->>'updated_at')::timestamptz;
  v_result := public.save_product_definition_full(
    v_product_id,
    v_updated_at,
    jsonb_build_object(
      'header',
      jsonb_build_object('brand_id', v_brand_id, 'generate_model_code', true)
    )
  );
  assert v_result->>'model_code' is not null, 'T4: save RPC did not return allocated code';
  assert v_result->>'model_code' <> v_preview_two,
    'T4: save RPC did not retry after model-code collision';
  assert right(v_result->>'model_code', 5) ~ '^[0-9]{5}
    'T4: save RPC did not return five-digit sequence';

  raise notice 'MODEL_CODE_TESTS_PASS: preview, create/save collision retry, NULL normalization, full save allocation';
end
$$;

do $security$
begin
  assert not (
    select prosecdef from pg_proc
     where oid = 'public.create_product_draft(jsonb,jsonb,bigint[],boolean,boolean)'::regprocedure
  ), 'create_product_draft must preserve SECURITY INVOKER';
  assert not (
    select prosecdef from pg_proc
     where oid = 'public.save_product_definition(bigint,timestamptz,jsonb)'::regprocedure
  ), 'save_product_definition must preserve SECURITY INVOKER';
  assert not (
    select prosecdef from pg_proc
     where oid = 'public.suggest_product_model_code(bigint)'::regprocedure
  ), 'suggest_product_model_code must preserve SECURITY INVOKER';
  assert not has_function_privilege(
    'anon', 'public.suggest_product_model_code(bigint)', 'EXECUTE'
  ), 'anonymous role must not execute model code suggestion';
  assert not has_table_privilege(
    'authenticated', 'erp.product_model_code_counters', 'SELECT'
  ), 'authenticated role must not read model code counters';
  assert not has_function_privilege(
    'authenticated', 'erp.product_model_code_prefix(bigint)', 'EXECUTE'
  ), 'authenticated role must not call internal brand prefix helper';
end
$security$;

select 'MODEL_CODE_TESTS_PASS' as test_result;

rollback;
, 'T2: sequence is not five digits';

  -- Reserve the next visible candidate manually so the save RPC must retry.
  v_preview_two := public.suggest_product_model_code(v_brand_id)->>'model_code';
  v_save_collision := public.create_product_draft(
    jsonb_build_object(
      'name', 'Model code save collision test',
      'slug', 'model-code-save-collision-' || floor(random() * 100000000)::bigint,
      'product_type_id', v_product_type_id,
      'brand_id', v_brand_id,
      'model_code', v_preview_two
    ),
    '[]'::jsonb,
    '{}'::bigint[],
    false,
    false
  );
  assert v_save_collision->>'model_code' = v_preview_two,
    'T2: manual save-collision fixture code was not retained';

  -- T3: blank create and blank update both persist NULL, never an empty string.
  v_blank := public.create_product_draft(
    jsonb_build_object(
      'name', 'Model code blank test',
      'slug', 'model-code-blank-' || floor(random() * 100000000)::bigint,
      'product_type_id', v_product_type_id,
      'brand_id', v_brand_id,
      'model_code', ''
    ),
    '[]'::jsonb,
    '{}'::bigint[],
    false,
    false
  );
  v_product_id := (v_blank->>'product_id')::bigint;
  select model_code, updated_at into v_model_code, v_updated_at
    from public.products where id = v_product_id;
  assert v_model_code is null, 'T3: empty create value was not normalized to NULL';

  v_result := public.save_product_definition_full(
    v_product_id,
    v_updated_at,
    jsonb_build_object('header', jsonb_build_object('model_code', ''))
  );
  select model_code into v_model_code
    from public.products where id = v_product_id;
  assert v_model_code is null, 'T3: empty update value was not normalized to NULL';

  -- T4: explicit generation allocates on save, inside the same transaction.
  v_updated_at := (v_result->>'updated_at')::timestamptz;
  v_result := public.save_product_definition_full(
    v_product_id,
    v_updated_at,
    jsonb_build_object(
      'header',
      jsonb_build_object('brand_id', v_brand_id, 'generate_model_code', true)
    )
  );
  assert v_result->>'model_code' is not null, 'T4: save RPC did not return allocated code';
  assert right(v_result->>'model_code', 5) ~ '^[0-9]{5}$',
    'T4: save RPC did not return five-digit sequence';

  raise notice 'MODEL_CODE_TESTS_PASS: preview, collision retry, NULL normalization, save allocation';
end
$$;

do $security$
begin
  assert not (
    select prosecdef from pg_proc
     where oid = 'public.create_product_draft(jsonb,jsonb,bigint[],boolean,boolean)'::regprocedure
  ), 'create_product_draft must preserve SECURITY INVOKER';
  assert not (
    select prosecdef from pg_proc
     where oid = 'public.save_product_definition(bigint,timestamptz,jsonb)'::regprocedure
  ), 'save_product_definition must preserve SECURITY INVOKER';
  assert not (
    select prosecdef from pg_proc
     where oid = 'public.suggest_product_model_code(bigint)'::regprocedure
  ), 'suggest_product_model_code must preserve SECURITY INVOKER';
  assert not has_function_privilege(
    'anon', 'public.suggest_product_model_code(bigint)', 'EXECUTE'
  ), 'anonymous role must not execute model code suggestion';
  assert not has_table_privilege(
    'authenticated', 'erp.product_model_code_counters', 'SELECT'
  ), 'authenticated role must not read model code counters';
  assert not has_function_privilege(
    'authenticated', 'erp.product_model_code_prefix(bigint)', 'EXECUTE'
  ), 'authenticated role must not call internal brand prefix helper';
end
$security$;

select 'MODEL_CODE_TESTS_PASS' as test_result;

rollback;
,
    'T4: save RPC did not return five-digit sequence';

  raise notice 'MODEL_CODE_TESTS_PASS: preview, collision retry, NULL normalization, save allocation';
end
$$;

do $security$
begin
  assert not (
    select prosecdef from pg_proc
     where oid = 'public.create_product_draft(jsonb,jsonb,bigint[],boolean,boolean)'::regprocedure
  ), 'create_product_draft must preserve SECURITY INVOKER';
  assert not (
    select prosecdef from pg_proc
     where oid = 'public.save_product_definition(bigint,timestamptz,jsonb)'::regprocedure
  ), 'save_product_definition must preserve SECURITY INVOKER';
  assert not (
    select prosecdef from pg_proc
     where oid = 'public.suggest_product_model_code(bigint)'::regprocedure
  ), 'suggest_product_model_code must preserve SECURITY INVOKER';
  assert not has_function_privilege(
    'anon', 'public.suggest_product_model_code(bigint)', 'EXECUTE'
  ), 'anonymous role must not execute model code suggestion';
  assert not has_table_privilege(
    'authenticated', 'erp.product_model_code_counters', 'SELECT'
  ), 'authenticated role must not read model code counters';
  assert not has_function_privilege(
    'authenticated', 'erp.product_model_code_prefix(bigint)', 'EXECUTE'
  ), 'authenticated role must not call internal brand prefix helper';
end
$security$;

select 'MODEL_CODE_TESTS_PASS' as test_result;

rollback;
, 'T2: sequence is not five digits';

  -- Reserve the next visible candidate manually so the save RPC must retry.
  v_preview_two := public.suggest_product_model_code(v_brand_id)->>'model_code';
  v_save_collision := public.create_product_draft(
    jsonb_build_object(
      'name', 'Model code save collision test',
      'slug', 'model-code-save-collision-' || floor(random() * 100000000)::bigint,
      'product_type_id', v_product_type_id,
      'brand_id', v_brand_id,
      'model_code', v_preview_two
    ),
    '[]'::jsonb,
    '{}'::bigint[],
    false,
    false
  );
  assert v_save_collision->>'model_code' = v_preview_two,
    'T2: manual save-collision fixture code was not retained';

  -- T3: blank create and blank update both persist NULL, never an empty string.
  v_blank := public.create_product_draft(
    jsonb_build_object(
      'name', 'Model code blank test',
      'slug', 'model-code-blank-' || floor(random() * 100000000)::bigint,
      'product_type_id', v_product_type_id,
      'brand_id', v_brand_id,
      'model_code', ''
    ),
    '[]'::jsonb,
    '{}'::bigint[],
    false,
    false
  );
  v_product_id := (v_blank->>'product_id')::bigint;
  select model_code, updated_at into v_model_code, v_updated_at
    from public.products where id = v_product_id;
  assert v_model_code is null, 'T3: empty create value was not normalized to NULL';

  v_result := public.save_product_definition_full(
    v_product_id,
    v_updated_at,
    jsonb_build_object('header', jsonb_build_object('model_code', ''))
  );
  select model_code into v_model_code
    from public.products where id = v_product_id;
  assert v_model_code is null, 'T3: empty update value was not normalized to NULL';

  -- T4: explicit generation allocates on save, inside the same transaction.
  v_updated_at := (v_result->>'updated_at')::timestamptz;
  v_result := public.save_product_definition_full(
    v_product_id,
    v_updated_at,
    jsonb_build_object(
      'header',
      jsonb_build_object('brand_id', v_brand_id, 'generate_model_code', true)
    )
  );
  assert v_result->>'model_code' is not null, 'T4: save RPC did not return allocated code';
  assert right(v_result->>'model_code', 5) ~ '^[0-9]{5}$',
    'T4: save RPC did not return five-digit sequence';

  raise notice 'MODEL_CODE_TESTS_PASS: preview, collision retry, NULL normalization, save allocation';
end
$$;

do $security$
begin
  assert not (
    select prosecdef from pg_proc
     where oid = 'public.create_product_draft(jsonb,jsonb,bigint[],boolean,boolean)'::regprocedure
  ), 'create_product_draft must preserve SECURITY INVOKER';
  assert not (
    select prosecdef from pg_proc
     where oid = 'public.save_product_definition(bigint,timestamptz,jsonb)'::regprocedure
  ), 'save_product_definition must preserve SECURITY INVOKER';
  assert not (
    select prosecdef from pg_proc
     where oid = 'public.suggest_product_model_code(bigint)'::regprocedure
  ), 'suggest_product_model_code must preserve SECURITY INVOKER';
  assert not has_function_privilege(
    'anon', 'public.suggest_product_model_code(bigint)', 'EXECUTE'
  ), 'anonymous role must not execute model code suggestion';
  assert not has_table_privilege(
    'authenticated', 'erp.product_model_code_counters', 'SELECT'
  ), 'authenticated role must not read model code counters';
  assert not has_function_privilege(
    'authenticated', 'erp.product_model_code_prefix(bigint)', 'EXECUTE'
  ), 'authenticated role must not call internal brand prefix helper';
end
$security$;

select 'MODEL_CODE_TESTS_PASS' as test_result;

rollback;
