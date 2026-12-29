-- Batch barcode ownership RPC acceptance. Read-only against existing test data.
begin;

do $acceptance$
declare
  v_user_id uuid;
  v_existing_barcode text;
  v_missing_barcode text := 'BATCH-NOT-FOUND-' || replace(gen_random_uuid()::text, '-', '');
  v_count integer;
  v_owner_count integer;
begin
  select id into v_user_id from auth.users order by created_at limit 1;
  if v_user_id is null then
    raise exception 'Test requires an authenticated test user';
  end if;

  select b.barcode into v_existing_barcode
    from public.barcodes b
   order by b.id
   limit 1;

  if v_existing_barcode is null then
    raise exception 'Test requires at least one existing barcode';
  end if;

  perform set_config('request.jwt.claim.sub', v_user_id::text, true);
  perform set_config(
    'request.jwt.claims',
    jsonb_build_object('sub', v_user_id::text, 'role', 'authenticated')::text,
    true
  );

  select count(*) into v_count
    from public.find_barcode_owners(array[
      v_existing_barcode,
      ' ' || v_existing_barcode || ' ',
      v_missing_barcode,
      ''
    ]);

  if v_count <> 1 then
    raise exception 'Expected one deduplicated owner result, got %', v_count;
  end if;

  select count(*) into v_owner_count
    from public.find_barcode_owners(array[v_existing_barcode])
   where barcode = v_existing_barcode
     and barcode_id is not null
     and variant_id is not null
     and product_id is not null
     and sku is not null;

  if v_owner_count <> 1 then
    raise exception 'Batch barcode preflight did not return the expected owner';
  end if;

  select count(*) into v_count
    from public.find_barcode_owners(array[]::text[]);

  if v_count <> 0 then
    raise exception 'Empty barcode batch should return no rows';
  end if;
end;
$acceptance$;

rollback;
