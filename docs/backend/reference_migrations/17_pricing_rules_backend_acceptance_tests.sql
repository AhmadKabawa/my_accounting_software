-- PRICE-1/PR-207 backend contract acceptance.
-- Confirms the existing live RPC contract handles multiple lines and targets.
-- All created rule data is rolled back at the end; run only on test projects.
begin;

do $fixture$
declare
  v_user_id uuid;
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
end;
$fixture$;

set local role authenticated;

do $acceptance$
declare
  v_token text := replace(gen_random_uuid()::text, '-', '');
  v_product_id bigint;
  v_product_type_id bigint;
  v_price_list_ids bigint[];
  v_saved jsonb;
  v_rule_id bigint;
  v_matches jsonb;
  v_target_count integer;
  v_line_count integer;
  v_applicable_count integer;
begin
  select p.id, p.product_type_id
    into v_product_id, v_product_type_id
    from public.products p
    join public.product_types pt on pt.id = p.product_type_id and pt.is_active
   where p.status <> 'archived'
   order by p.id
   limit 1;

  select array_agg(q.id order by q.id)
    into v_price_list_ids
    from (
      select pl.id
        from public.price_lists pl
       where pl.is_active and pl.merged_into_id is null
       order by pl.id
       limit 2
    ) q;

  if v_product_id is null or coalesce(cardinality(v_price_list_ids), 0) < 2 then
    raise exception 'Test requires one active product and two active non-merged price lists';
  end if;

  v_saved := public.save_pricing_rule(
    jsonb_build_object(
      'name', 'Backend multi-target test ' || left(v_token, 12),
      'status', 'active',
      'priority', 17,
      'is_forced', false,
      'lines', jsonb_build_array(
        jsonb_build_object(
          'price_list_id', v_price_list_ids[1],
          'calculation_method', 'markup',
          'percentage', 12,
          'cost_basis', 'last_purchase',
          'is_active', true
        ),
        jsonb_build_object(
          'price_list_id', v_price_list_ids[2],
          'calculation_method', 'markup',
          'percentage', 18,
          'cost_basis', 'average',
          'is_active', true
        )
      ),
      'targets', jsonb_build_array(
        jsonb_build_object('target_type', 'product', 'target_id', v_product_id),
        jsonb_build_object('target_type', 'product_type', 'target_id', v_product_type_id)
      )
    )
  );

  v_rule_id := (v_saved->'rule'->>'id')::bigint;
  if v_rule_id is null then
    raise exception 'save_pricing_rule did not return the persisted rule id';
  end if;

  select jsonb_array_length(coalesce(v_saved->'lines', '[]'::jsonb))
    into v_line_count;
  select jsonb_array_length(coalesce(v_saved->'targets', '[]'::jsonb))
    into v_target_count;

  if v_line_count <> 2 or v_target_count <> 2 then
    raise exception 'Expected two saved lines and two saved targets; got lines %, targets %',
      v_line_count, v_target_count;
  end if;

  select to_jsonb(a)
    into v_matches
    from public.get_product_rule_assignments(v_product_id) a
   where a.rule_id = v_rule_id;

  if v_matches is null then
    raise exception 'Product assignment RPC did not return the saved rule';
  end if;

  if jsonb_array_length(coalesce(v_matches->'matched_via', '[]'::jsonb)) <> 2 then
    raise exception 'Expected both direct-product and product-type matching targets';
  end if;

  select count(*) into v_applicable_count
    from public.get_product_applicable_rules(v_product_id, v_price_list_ids[1]) a
   where a.rule_id = v_rule_id;

  if v_applicable_count <> 1 then
    raise exception 'Applicable-rule RPC did not return the saved rule for price list 2';
  end if;

  -- A user without pricing.manage must not be able to write a rule.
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
    perform public.save_pricing_rule(
      jsonb_build_object(
        'name', 'Unauthorized pricing rule ' || left(v_token, 8),
        'status', 'draft'
      )
    );
    raise exception 'Expected pricing.manage to be enforced';
  exception
    when sqlstate 'ERP16' then null;
  end;
end;
$acceptance$;

rollback;
