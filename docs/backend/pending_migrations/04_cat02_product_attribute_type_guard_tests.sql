-- CAT-02 attribute ownership regression tests.
-- Run after migration 04 on a disposable/test project as the database owner.
-- All fixtures and writes are rolled back.
begin;

do $$
declare
  v_type_a bigint;
  v_type_b bigint;
  v_attr_a bigint;
  v_attr_b bigint;
  v_product_valid bigint;
  v_product_legacy bigint;
  v_updated_at timestamptz;
  v_rows integer;
begin
  select id into strict v_type_a from public.product_types where code = 'T43_TYPE';
  select id into strict v_type_b from public.product_types where code = 'TOPS';
  select id into strict v_attr_a from public.attributes where code = 'T43_ATTR_TEXT';
  select id into strict v_attr_b from public.attributes where code = 'fabric weight';

  insert into public.products(name, slug, product_type_id)
  values ('CAT02 guard valid', 'cat02-guard-valid-' || gen_random_uuid()::text, v_type_a)
  returning id into v_product_valid;

  insert into public.product_attribute_values(product_id, attribute_id, value_text)
  values (v_product_valid, v_attr_a, 'valid');
  raise notice 'CAT02-GUARD-01 PASS: valid type attribute accepted';

  begin
    insert into public.product_attribute_values(product_id, attribute_id, value_text)
    values (v_product_valid, v_attr_b, 'invalid');
    raise exception 'CAT02-GUARD-02 FAIL: foreign attribute accepted';
  exception when sqlstate 'ERP27' then
    raise notice 'CAT02-GUARD-02 PASS: foreign attribute rejected with ERP27';
  end;

  insert into public.products(name, slug, product_type_id)
  values ('CAT02 guard legacy', 'cat02-guard-legacy-' || gen_random_uuid()::text, v_type_a)
  returning id, updated_at into v_product_legacy, v_updated_at;

  alter table public.product_attribute_values disable trigger trg_pav_guard;
  insert into public.product_attribute_values(product_id, attribute_id, value_text)
  values (v_product_legacy, v_attr_b, 'legacy');
  alter table public.product_attribute_values enable trigger trg_pav_guard;

  update public.product_attribute_values
     set value_text = 'legacy-edited'
   where product_id = v_product_legacy and attribute_id = v_attr_b;
  if not found then
    raise exception 'CAT02-GUARD-03 FAIL: legacy value row was not updated';
  end if;
  raise notice 'CAT02-GUARD-03 PASS: unchanged legacy attribute_id remains editable';

  insert into public.product_attribute_values(product_id, attribute_id, value_text)
  values (v_product_legacy, v_attr_a, 'old-type');
  select updated_at into v_updated_at from public.products where id = v_product_legacy;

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
    select 1 from public.product_attribute_values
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
