-- CAT-02 variant-name provenance acceptance.
-- New writes are classified by comparing the stored name with the canonical
-- generated color/size/model name; pre-existing rows remain legacy/unknown.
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
    raise exception 'Test requires an authenticated user and active product type/brand';
  end if;

  perform set_config('request.jwt.claim.sub', v_user_id::text, true);
  perform set_config(
    'request.jwt.claims',
    jsonb_build_object('sub', v_user_id::text, 'role', 'authenticated')::text,
    true
  );
  perform set_config('test.variant_name_token', left(v_token, 20), true);
  perform set_config('test.variant_name_type_id', v_product_type_id::text, true);
  perform set_config('test.variant_name_brand_id', v_brand_id::text, true);
end;
$fixture$;

set local role authenticated;

do $acceptance$
declare
  v_token text := current_setting('test.variant_name_token');
  v_type_id bigint := current_setting('test.variant_name_type_id')::bigint;
  v_brand_id bigint := current_setting('test.variant_name_brand_id')::bigint;
  v_product jsonb;
  v_product_id bigint;
  v_model_code text;
  v_variant_id bigint;
  v_source text;
begin
  v_product := public.create_product_draft(
    jsonb_build_object(
      'name', 'Variant name provenance ' || v_token,
      'slug', 'variant-name-source-' || v_token,
      'product_type_id', v_type_id,
      'brand_id', v_brand_id,
      'generate_model_code', true
    ),
    '[]'::jsonb,
    '{}'::bigint[],
    false,
    false
  );
  v_product_id := (v_product->>'product_id')::bigint;
  v_model_code := v_product->>'model_code';

  insert into public.product_variants(product_id, sku, variant_name)
  values (v_product_id, 'VNS-' || v_token, 'Manual display name')
  returning id into v_variant_id;

  select variant_name_source into v_source
    from public.product_variants where id = v_variant_id;
  if v_source <> 'manual' then
    raise exception 'Manual variant name should be classified as manual; got %', v_source;
  end if;

  update public.product_variants
     set variant_name = v_model_code
   where id = v_variant_id;

  select variant_name_source into v_source
    from public.product_variants where id = v_variant_id;
  if v_source <> 'generated' then
    raise exception 'Canonical model-code name should be classified as generated; got %', v_source;
  end if;

  update public.product_variants
     set variant_name = 'Another manual name'
   where id = v_variant_id;

  select variant_name_source into v_source
    from public.product_variants where id = v_variant_id;
  if v_source <> 'manual' then
    raise exception 'Manual name edit should persist as manual; got %', v_source;
  end if;
end;
$acceptance$;

rollback;
