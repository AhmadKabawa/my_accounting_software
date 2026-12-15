-- B-57 integration acceptance: the complete product save must roll back all
-- earlier variant writes when a later barcode section is invalid, then accept
-- a valid required option value. Also verify the database blocks unsafe direct
-- deactivation through an authenticated UPDATE. All fixture data rolls back.
begin;

do $fixture$
declare
  v_token text := replace(gen_random_uuid()::text, '-', '');
  v_type_id bigint;
  v_set_id bigint;
  v_option_id bigint;
  v_product_id bigint;
  v_updated_at timestamptz;
  v_user_id uuid;
  v_warehouse_id bigint;
begin
  insert into public.product_types(name, code)
  values ('B57 atomic test ' || v_token, 'B57A' || left(v_token, 20))
  returning id into v_type_id;

  insert into public.option_sets(name, code)
  values ('B57 atomic required ' || v_token, 'B57R' || left(v_token, 20))
  returning id into v_set_id;

  insert into public.options(option_set_id, name, code)
  values (v_set_id, 'B57 atomic option ' || v_token, 'B57V' || left(v_token, 20))
  returning id into v_option_id;

  insert into public.product_type_option_sets(product_type_id, option_set_id, is_required)
  values (v_type_id, v_set_id, true);

  insert into public.products(name, slug, product_type_id)
  values ('B57 atomic product ' || v_token, 'b57-atomic-' || v_token, v_type_id)
  returning id, updated_at into v_product_id, v_updated_at;

  select id into v_user_id from auth.users order by created_at limit 1;
  select id into v_warehouse_id from public.warehouses order by id limit 1;

  if v_user_id is null or v_warehouse_id is null then
    raise exception 'Test requires an authenticated user and at least one warehouse';
  end if;

  perform set_config('request.jwt.claim.sub', v_user_id::text, true);
  perform set_config(
    'request.jwt.claims',
    jsonb_build_object('sub', v_user_id::text, 'role', 'authenticated')::text,
    true
  );
  perform set_config('test.b57_product_id', v_product_id::text, true);
  perform set_config('test.b57_updated_at', v_updated_at::text, true);
  perform set_config('test.b57_option_set_id', v_set_id::text, true);
  perform set_config('test.b57_option_id', v_option_id::text, true);
  perform set_config('test.b57_warehouse_id', v_warehouse_id::text, true);
  perform set_config('test.b57_token', left(v_token, 16), true);
end;
$fixture$;

set local role authenticated;

do $atomic_save$
declare
  v_product_id bigint := current_setting('test.b57_product_id')::bigint;
  v_updated_at timestamptz := current_setting('test.b57_updated_at')::timestamptz;
  v_set_id bigint := current_setting('test.b57_option_set_id')::bigint;
  v_option_id bigint := current_setting('test.b57_option_id')::bigint;
  v_token text := current_setting('test.b57_token');
  v_result jsonb;
  v_count integer;
  v_variant_id bigint;
begin
  -- The valid variant is inserted before the invalid barcode is processed.
  -- The function error must roll the entire RPC call back to its savepoint.
  begin
    perform public.save_product_definition_full(
      v_product_id,
      v_updated_at,
      jsonb_build_object(
        'variants',
        jsonb_build_array(jsonb_build_object(
          'temp_id', 'rollback-variant',
          'sku', 'B57-ROLLBACK-' || v_token,
          'option_values', jsonb_build_array(jsonb_build_object(
            'option_set_id', v_set_id,
            'option_id', v_option_id
          ))
        )),
        'barcodes',
        jsonb_build_array(jsonb_build_object(
          'variant_temp_id', 'missing-variant',
          'barcode', 'B57-INVALID-' || v_token,
          'barcode_type', 'CODE128',
          'source', 'factory',
          'is_primary', false,
          'is_active', true
        ))
      )
    );
    raise exception 'Expected invalid barcode reference to abort the full save';
  exception
    when sqlstate 'ERP22' then null;
  end;

  select count(*) into v_count
    from public.product_variants
   where product_id = v_product_id;

  if v_count <> 0 then
    raise exception 'B-57 rollback failed: variant rows remained after barcode failure';
  end if;

  -- The same atomic RPC succeeds when the required option value is supplied.
  v_result := public.save_product_definition_full(
    v_product_id,
    v_updated_at,
    jsonb_build_object(
      'variants',
      jsonb_build_array(jsonb_build_object(
        'temp_id', 'valid-variant',
        'sku', 'B57-VALID-' || v_token,
        'option_values', jsonb_build_array(jsonb_build_object(
          'option_set_id', v_set_id,
          'option_id', v_option_id
        ))
      ))
    )
  );

  v_variant_id := (v_result->'variant_id_map'->>'valid-variant')::bigint;
  if v_variant_id is null then
    raise exception 'B-57 did not return the persisted variant id map';
  end if;

  set constraints all immediate;

  select count(*) into v_count
    from public.variant_option_values vov
   where vov.variant_id = v_variant_id
     and vov.option_set_id = v_set_id
     and vov.option_id = v_option_id;

  if v_count <> 1 then
    raise exception 'B-57 did not persist the required variant option value';
  end if;

  perform set_config('test.b57_variant_id', v_variant_id::text, true);
end;
$atomic_save$;

-- Stock fixtures are inserted as the database owner because authenticated
-- users do not have direct INSERT privilege on inventory_balances.
reset role;

do $stock_fixture$
begin
  insert into public.inventory_balances(
    variant_id, warehouse_id, quantity_on_hand, quantity_reserved
  ) values (
    current_setting('test.b57_variant_id')::bigint,
    current_setting('test.b57_warehouse_id')::bigint,
    1,
    0
  );
end;
$stock_fixture$;

set local role authenticated;

do $blocked_deactivation$
declare
  v_product_id bigint := current_setting('test.b57_product_id')::bigint;
  v_variant_id bigint := current_setting('test.b57_variant_id')::bigint;
  v_is_protected boolean;
begin
  select s.is_protected
    into v_is_protected
    from public.get_product_variant_usage_status(v_product_id) s
   where s.variant_id = v_variant_id;

  if v_is_protected is distinct from true then
    raise exception 'Usage RPC did not report the variant protected by stock';
  end if;

  begin
    update public.product_variants
       set is_active = false
     where id = v_variant_id;
    raise exception 'Expected stock-backed variant deactivation to be rejected';
  exception
    when sqlstate 'ERP22' then null;
  end;
end;
$blocked_deactivation$;

reset role;

do $clear_stock$
begin
  update public.inventory_balances
     set quantity_on_hand = 0, quantity_reserved = 0
   where variant_id = current_setting('test.b57_variant_id')::bigint
     and warehouse_id = current_setting('test.b57_warehouse_id')::bigint;
end;
$clear_stock$;

set local role authenticated;

do $allowed_deactivation$
declare
  v_product_id bigint := current_setting('test.b57_product_id')::bigint;
  v_variant_id bigint := current_setting('test.b57_variant_id')::bigint;
  v_is_protected boolean;
begin
  update public.product_variants
     set is_active = false
   where id = v_variant_id;

  select s.is_protected
    into v_is_protected
    from public.get_product_variant_usage_status(v_product_id) s
   where s.variant_id = v_variant_id;

  if v_is_protected is distinct from false then
    raise exception 'Variant without stock or document usage should be deactivatable';
  end if;
end;
$allowed_deactivation$;

-- Trusted backend jobs may call the integrity guard without an end-user JWT.
reset role;
set local role service_role;

do $service_role_integrity$
begin
  perform set_config('request.jwt.claim.sub', '', true);
  perform set_config('request.jwt.claims', '{"role":"service_role"}', true);
  perform erp.assert_variant_option_integrity(
    current_setting('test.b57_variant_id')::bigint
  );
end;
$service_role_integrity$;

reset role;
rollback;
