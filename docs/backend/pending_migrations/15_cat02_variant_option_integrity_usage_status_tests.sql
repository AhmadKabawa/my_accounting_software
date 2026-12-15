-- CAT-02 variant option integrity and usage-status acceptance checks.
-- Run only against a disposable/test Supabase project. All fixture data rolls back.
begin;

do $test$
declare
  v_token text := replace(gen_random_uuid()::text, '-', '');
  v_type_id bigint;
  v_set_id bigint;
  v_other_set_id bigint;
  v_option_id bigint;
  v_other_option_id bigint;
  v_product_id bigint;
  v_variant_id bigint;
  v_warehouse_id bigint;
  v_user_id uuid;
  v_is_protected boolean;
begin
  select id into v_user_id from auth.users order by created_at limit 1;
  if v_user_id is null then
    raise exception 'Test requires an authenticated test user';
  end if;
  perform set_config('request.jwt.claim.sub', v_user_id::text, true);
  perform set_config(
    'request.jwt.claims',
    jsonb_build_object('sub', v_user_id::text, 'role', 'authenticated')::text,
    true
  );

  insert into public.product_types(name, code)
  values ('B57 integrity test ' || v_token, 'B57T' || left(v_token, 20))
  returning id into v_type_id;

  insert into public.option_sets(name, code)
  values ('B57 required set ' || v_token, 'B57S' || left(v_token, 20))
  returning id into v_set_id;

  insert into public.options(option_set_id, name, code)
  values (v_set_id, 'B57 option ' || v_token, 'B57O' || left(v_token, 20))
  returning id into v_option_id;

  insert into public.product_type_option_sets(product_type_id, option_set_id, is_required)
  values (v_type_id, v_set_id, true);

  insert into public.products(name, slug, product_type_id)
  values ('B57 integrity product ' || v_token, 'b57-integrity-' || v_token, v_type_id)
  returning id into v_product_id;

  -- A variant without the required option must fail at transaction end.
  begin
    insert into public.product_variants(product_id, sku)
    values (v_product_id, 'B57-MISSING-' || left(v_token, 16));
    set constraints all immediate;
    raise exception 'Expected missing required option set to be rejected';
  exception
    when sqlstate 'ERP22' then
      set constraints all deferred;
  end;

  -- A complete variant succeeds.
  insert into public.product_variants(product_id, sku)
  values (v_product_id, 'B57-VALID-' || left(v_token, 16))
  returning id into v_variant_id;

  insert into public.variant_option_values(variant_id, option_set_id, option_id)
  values (v_variant_id, v_set_id, v_option_id);

  set constraints all immediate;

  -- A set not assigned to this product type must be rejected immediately.
  insert into public.option_sets(name, code)
  values ('B57 other set ' || v_token, 'B57X' || left(v_token, 20))
  returning id into v_other_set_id;

  insert into public.options(option_set_id, name, code)
  values (v_other_set_id, 'B57 other option ' || v_token, 'B57Y' || left(v_token, 20))
  returning id into v_other_option_id;

  begin
    insert into public.variant_option_values(variant_id, option_set_id, option_id)
    values (v_variant_id, v_other_set_id, v_other_option_id);
    raise exception 'Expected unassigned option set to be rejected';
  exception
    when sqlstate 'ERP22' then null;
  end;

  -- Removing the only value from a required set must fail and roll back.
  begin
    delete from public.variant_option_values
     where variant_id = v_variant_id and option_set_id = v_set_id;
    set constraints all immediate;
    raise exception 'Expected required option removal to be rejected';
  exception
    when sqlstate 'ERP22' then
      set constraints all deferred;
  end;

  -- Usage status must report a non-zero balance as protected.
  select id into v_warehouse_id from public.warehouses order by id limit 1;
  if v_warehouse_id is null then
    raise exception 'Test requires at least one warehouse';
  end if;

  insert into public.inventory_balances(
    variant_id, warehouse_id, quantity_on_hand, quantity_reserved
  ) values (v_variant_id, v_warehouse_id, 1, 0);

  select id into v_user_id from auth.users order by created_at limit 1;
  if v_user_id is null then
    raise exception 'Test requires an authenticated test user';
  end if;

  perform set_config('request.jwt.claim.sub', v_user_id::text, true);
  perform set_config(
    'request.jwt.claims',
    jsonb_build_object('sub', v_user_id::text, 'role', 'authenticated')::text,
    true
  );

  select s.is_protected
    into v_is_protected
    from public.get_product_variant_usage_status(v_product_id) s
   where s.variant_id = v_variant_id;

  if v_is_protected is distinct from true then
    raise exception 'Expected inventory balance to protect the variant';
  end if;

  -- A caller without catalog.manage must not be able to use the RPC.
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
    perform 1 from public.get_product_variant_usage_status(v_product_id);
    raise exception 'Expected catalog.manage permission to be enforced';
  exception
    when sqlstate 'ERP16' then null;
  end;

  begin
    perform erp.assert_variant_option_integrity(v_variant_id);
    raise exception 'Expected direct option-integrity probing to be permission-gated';
  exception
    when sqlstate 'ERP16' then null;
  end;
end;
$test$;

rollback;
