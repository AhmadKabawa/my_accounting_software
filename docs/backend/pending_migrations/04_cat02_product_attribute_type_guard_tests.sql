-- CAT-02 attribute ownership regression tests.
-- Run after migration 04 on a disposable/test project as the database owner.
-- Fixtures and all writes are rolled back; trigger bypass exists only to seed
-- one pre-migration legacy row inside this transaction.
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
    raise exception 'CAT02 tests require a SUPER_ADMIN fixture in user_roles';
  end if;
end;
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
  v_type_a bigint;
  v_type_b bigint;
  v_attr_a bigint;
  v_attr_b bigint;
  v_product_valid bigint;
  v_product_legacy bigint;
  v_product_other bigint;
begin
  select id into strict v_type_a from public.product_types where code = 'T43_TYPE';
  select id into strict v_type_b from public.product_types where code = 'TOPS';
  select id into strict v_attr_a from public.attributes where code = 'T43_ATTR_TEXT';
  select id into strict v_attr_b from public.attributes where code = 'fabric weight';

  insert into public.products(name, slug, product_type_id)
  values ('CAT02 guard valid', 'cat02-guard-valid-' || gen_random_uuid()::text, v_type_a)
  returning id into v_product_valid;

  insert into public.products(name, slug, product_type_id)
  values ('CAT02 guard legacy', 'cat02-guard-legacy-' || gen_random_uuid()::text, v_type_a)
  returning id into v_product_legacy;

  insert into public.products(name, slug, product_type_id)
  values ('CAT02 guard other type', 'cat02-guard-other-' || gen_random_uuid()::text, v_type_b)
  returning id into v_product_other;

  perform set_config('test.product_valid_id', v_product_valid::text, true);
  perform set_config('test.product_legacy_id', v_product_legacy::text, true);
  perform set_config('test.product_other_id', v_product_other::text, true);
  perform set_config('test.type_b_id', v_type_b::text, true);
  perform set_config('test.attr_a_id', v_attr_a::text, true);
  perform set_config('test.attr_b_id', v_attr_b::text, true);

  -- Valid attribute assignment is accepted.
  insert into public.product_attribute_values(product_id, attribute_id, value_text)
  values (v_product_valid, v_attr_a, 'valid');
  raise notice 'CAT02-GUARD-01 PASS: valid type attribute accepted';
end;
$$;

-- Seed a legacy cross-type value exactly as if it predated the guard.
reset role;
alter table public.product_attribute_values disable trigger trg_pav_guard;
insert into public.product_attribute_values(product_id, attribute_id, value_text)
values (
  current_setting('test.product_legacy_id')::bigint,
  current_setting('test.attr_b_id')::bigint,
  'legacy'
);
alter table public.product_attribute_values enable trigger trg_pav_guard;

set local role authenticated;

do $$
declare
  v_product_valid bigint := current_setting('test.product_valid_id')::bigint;
  v_product_legacy bigint := current_setting('test.product_legacy_id')::bigint;
  v_product_other bigint := current_setting('test.product_other_id')::bigint;
  v_type_b bigint := current_setting('test.type_b_id')::bigint;
  v_attr_a bigint := current_setting('test.attr_a_id')::bigint;
  v_attr_b bigint := current_setting('test.attr_b_id')::bigint;
  v_updated_at timestamptz;
  v_rows integer;
begin
  -- A foreign-type assignment is rejected with ERP27 / ATTRIBUTE_VALUE_INVALID.
  begin
    insert into public.product_attribute_values(product_id, attribute_id, value_text)
    values (v_product_valid, v_attr_b, 'invalid');
    raise exception 'CAT02-GUARD-02 FAIL: foreign attribute accepted';
  exception when sqlstate 'ERP27' then
    raise notice 'CAT02-GUARD-02 PASS: foreign attribute rejected with ERP27';
  end;

  -- Moving an otherwise valid attribute row to a product of another type
  -- is also a new assignment and must be rejected.
  begin
    update public.product_attribute_values
       set product_id = v_product_other
     where product_id = v_product_valid
       and attribute_id = v_attr_a;
    raise exception 'CAT02-GUARD-02B FAIL: product_id reassignment accepted';
  exception when sqlstate 'ERP27' then
    raise notice 'CAT02-GUARD-02B PASS: product_id reassignment rejected with ERP27';
  end;

  -- Updating a legacy value without changing attribute_id remains allowed.
  update public.product_attribute_values
     set value_text = 'legacy-edited'
   where product_id = v_product_legacy
     and attribute_id = v_attr_b;
  if not found then
    raise exception 'CAT02-GUARD-03 FAIL: legacy value row was not updated';
  end if;
  raise notice 'CAT02-GUARD-03 PASS: unchanged legacy attribute_id remains editable';

  -- Add a value valid for the old type, then change type without an attributes
  -- payload. The save function must remove only values outside the new type.
  insert into public.product_attribute_values(product_id, attribute_id, value_text)
  values (v_product_legacy, v_attr_a, 'old-type');
  select updated_at into v_updated_at
    from public.products
   where id = v_product_legacy;

  perform public.save_product_definition(
    v_product_legacy,
    v_updated_at,
    jsonb_build_object('header', jsonb_build_object('product_type_id', v_type_b))
  );

  select count(*) into v_rows
    from public.product_attribute_values
   where product_id = v_product_legacy;
  if v_rows <> 1 then
    raise exception 'CAT02-GUARD-04 FAIL: expected one retained new-type row, got %', v_rows;
  end if;
  if not exists (
    select 1
      from public.product_attribute_values
     where product_id = v_product_legacy
       and attribute_id = v_attr_b
       and value_text = 'legacy-edited'
  ) then
    raise exception 'CAT02-GUARD-04 FAIL: matching attribute was not preserved';
  end if;
  raise notice 'CAT02-GUARD-04 PASS: type change removes values outside new type in the same transaction';
end;
$$;

rollback;
