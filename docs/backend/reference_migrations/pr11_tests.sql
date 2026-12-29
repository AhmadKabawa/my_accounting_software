-- PR11 acceptance suite.
-- Run as the database owner in a disposable/controlled test session.
-- All fixture changes are rolled back; the only authenticated principal is the
-- existing active admin test user selected below. No migration is applied here.

begin;

do $setup$
declare
  v_actor uuid;
  v_role_id bigint;
  v_alert_product_id bigint;
begin
  select u.id into v_actor
    from public.users u
   where u.is_active
     and exists (
       select 1 from public.user_roles ur
       join public.roles r on r.id = ur.role_id and r.is_active
       join public.role_permissions rp on rp.role_id = r.id
       join public.permissions p on p.id = rp.permission_id
       where ur.user_id = u.id and p.code = 'pricing.manage'
     )
     and exists (
       select 1 from public.user_roles ur
       join public.roles r on r.id = ur.role_id and r.is_active
       join public.role_permissions rp on rp.role_id = r.id
       join public.permissions p on p.id = rp.permission_id
       where ur.user_id = u.id and p.code = 'costs.view'
     )
   order by u.created_at
   limit 1;

  if v_actor is null then
    raise exception 'PR11 test requires an active seed principal with pricing.manage and costs.view';
  end if;

  perform set_config('request.jwt.claim.sub', v_actor::text, true);
  perform set_config('request.jwt.claim.role', 'authenticated', true);

  -- Capture an existing cost-bearing alert before downgrading the seed user.
  select a.product_id into v_alert_product_id
    from public.get_price_alerts(2) a
   where a.cost_base is not null and a.margin_percent is not null
   limit 1;
  if v_alert_product_id is null then
    raise exception 'PR11 test requires one existing cost-bearing alert on price list 2';
  end if;
  perform set_config('pr11.test_alert_product_id', v_alert_product_id::text, true);

  -- Replace SUPER_ADMIN with a transaction-local least-privilege role so the
  -- actual cost/margin redaction branch is exercised, not merely inspected.
  insert into public.roles(code, name, is_system_role, is_active)
    values ('PR11_TEST_PRICING_' || txid_current()::text, 'PR11 pricing acceptance role', false, true)
    returning id into v_role_id;
  -- Grant the temporary role while the seed SUPER_ADMIN still authorizes setup.
  insert into public.role_permissions(role_id, permission_id)
    select v_role_id, p.id
      from public.permissions p
     where p.code in ('pricing.manage', 'masterdata.manage');
  insert into public.user_roles(user_id, role_id) values (v_actor, v_role_id);

  -- The guard intentionally blocks removal of the final SUPER_ADMIN. Disable only
  -- that trigger for this transaction-local test-user substitution, then restore it.
  execute 'alter table public.user_roles disable trigger trg_guard';
  delete from public.user_roles where user_id = v_actor and role_id <> v_role_id;
  execute 'alter table public.user_roles enable trigger trg_guard';

  if not erp.has_permission('pricing.manage')
     or not erp.has_permission('masterdata.manage')
     or erp.has_permission('costs.view')
     or erp.is_super_admin() then
    raise exception 'Failed to establish the least-privilege PR11 test principal';
  end if;
end
$setup$;

set local role authenticated;

-- PR11a: authenticated keeps SELECT but loses every direct write privilege.
do $table_lockdown$
declare
  v_table text;
  v_update_sql text;
  v_tables text[] := array[
    'public.price_rules',
    'public.price_rule_lines',
    'public.price_rule_targets'
  ];
begin
  foreach v_table in array v_tables loop
    if not has_table_privilege('authenticated', v_table, 'SELECT') then
      raise exception 'SELECT was unexpectedly revoked on %', v_table;
    end if;
    if has_table_privilege('authenticated', v_table, 'INSERT')
       or has_table_privilege('authenticated', v_table, 'UPDATE')
       or has_table_privilege('authenticated', v_table, 'DELETE')
       or has_table_privilege('authenticated', v_table, 'TRUNCATE') then
      raise exception 'Direct write privilege remains on %', v_table;
    end if;

    begin
      execute format('insert into %s default values', v_table);
      raise exception 'INSERT unexpectedly succeeded on %', v_table;
    exception when insufficient_privilege then
      null;
    end;

    v_update_sql := case v_table
      when 'public.price_rules' then format('update %s set name = name where false', v_table)
      when 'public.price_rule_lines' then format('update %s set percentage = percentage where false', v_table)
      else format('update %s set target_id = target_id where false', v_table)
    end;
    begin
      execute v_update_sql;
      raise exception 'UPDATE unexpectedly succeeded on %', v_table;
    exception when insufficient_privilege then
      null;
    end;

    begin
      execute format('delete from %s where false', v_table);
      raise exception 'DELETE unexpectedly succeeded on %', v_table;
    exception when insufficient_privilege then
      null;
    end;

    begin
      execute format('truncate table %s', v_table);
      raise exception 'TRUNCATE unexpectedly succeeded on %', v_table;
    exception when insufficient_privilege then
      null;
    end;
  end loop;
end
$table_lockdown$;

-- The supported RPC write path remains available after direct table lockdown.
do $rpc_write_path$
declare
  v_product_id bigint;
  v_rule jsonb;
  v_rule_id bigint;
  v_added jsonb;
begin
  select p.id into v_product_id from public.products p order by p.id limit 1;
  if v_product_id is null then raise exception 'PR11 test needs at least one product'; end if;
  if not exists (select 1 from public.price_lists where id = 2 and is_active and merged_into_id is null) then
    raise exception 'PR11 test expects active, unmerged price list 2';
  end if;

  v_rule := public.save_pricing_rule(jsonb_build_object(
    'code', 'PR11-RPC-' || txid_current()::text,
    'name', 'PR11 RPC lockdown acceptance',
    'status', 'active',
    'priority', -2147483648,
    'is_forced', true,
    'lines', jsonb_build_array(jsonb_build_object(
      'price_list_id', 2,
      'calculation_method', 'markup',
      'percentage', 1,
      'cost_basis', 'last_purchase',
      'is_active', true
    )),
    'targets', jsonb_build_array(jsonb_build_object(
      'target_type', 'product',
      'target_id', v_product_id
    ))
  ));
  v_rule_id := (v_rule->'rule'->>'id')::bigint;

  v_added := public.add_rule_target(v_rule_id, 'product', v_product_id);
  if coalesce((v_added->>'already_existed')::boolean, false) is not true then
    raise exception 'add_rule_target did not preserve idempotent duplicate behavior';
  end if;

  perform public.set_pricing_rule_status(v_rule_id, 'disabled');
  perform public.remove_rule_target(v_rule_id, 'product', v_product_id);
  perform public.delete_pricing_rule(v_rule_id);

  if exists (select 1 from public.price_rules where id = v_rule_id) then
    raise exception 'RPC delete did not remove the test rule';
  end if;
end
$rpc_write_path$;

-- PR11b: merged lists cannot be reactivated, unmerged through the API,
-- selected as default, or used for clear-price operations.
do $merged_list_guards$
declare
  v_error boolean;
  v_allowed bigint[];
begin
  if not exists (select 1 from public.price_lists where id = 1 and merged_into_id = 2) then
    raise exception 'PR11 test expects price list 1 to be merged into list 2';
  end if;

  v_error := false;
  begin
    update public.price_lists set is_active = true where id = 1;
  exception when sqlstate 'ERP22' then
    v_error := true;
  end;
  if not v_error then raise exception 'Merged price list was reactivated through the API'; end if;

  v_error := false;
  begin
    update public.price_lists set merged_into_id = null where id = 1;
  exception when sqlstate 'ERP22' then
    v_error := true;
  end;
  if not v_error then raise exception 'API changed merged_into_id'; end if;

  v_error := false;
  begin
    perform public.set_default_price_list(1);
  exception when check_violation then
    v_error := true;
  end;
  if not v_error then raise exception 'Merged price list was accepted as default'; end if;

  v_error := false;
  begin
    perform public.clear_variants_price(array[]::bigint[], 1);
  exception when sqlstate 'ERP22' then
    v_error := true;
  end;
  if not v_error then raise exception 'clear_variants_price accepted a merged list'; end if;

  select array_agg(id order by id) into v_allowed
    from erp.allowed_price_list_ids(null, null) as ids(id);
  if v_allowed @> array[1,3]::bigint[] then
    raise exception 'allowed_price_list_ids returned merged lists: %', v_allowed;
  end if;
  if not (v_allowed @> array[2,4]::bigint[]) then
    raise exception 'allowed_price_list_ids omitted expected active lists: %', v_allowed;
  end if;
end
$merged_list_guards$;

-- PR11c: assignment contracts, direct-target flag, matching metadata and winner lists.
do $assignments$
declare
  v_product_id bigint;
  v_rule jsonb;
  v_rule_id bigint;
  v_assignment record;
  v_target_count integer;
  v_error boolean;
begin
  select p.id into v_product_id from public.products p order by p.id limit 1;
  v_rule := public.save_pricing_rule(jsonb_build_object(
    'code', 'PR11-ASSIGN-' || txid_current()::text,
    'name', 'PR11 assignment acceptance',
    'status', 'active',
    'priority', -2147483648,
    'is_forced', true,
    'lines', jsonb_build_array(jsonb_build_object(
      'price_list_id', 2,
      'calculation_method', 'markup',
      'percentage', 1,
      'cost_basis', 'last_purchase',
      'is_active', true
    )),
    'targets', jsonb_build_array(jsonb_build_object(
      'target_type', 'product',
      'target_id', v_product_id
    ))
  ));
  v_rule_id := (v_rule->'rule'->>'id')::bigint;

  select * into v_assignment
    from public.get_product_rule_assignments(v_product_id) a
   where a.rule_id = v_rule_id;

  if not found then raise exception 'get_product_rule_assignments omitted the direct product rule'; end if;
  if v_assignment.has_direct_target is not true then
    raise exception 'has_direct_target was not true for a product target';
  end if;
  if not exists (
    select 1 from jsonb_array_elements(v_assignment.matched_via) as e(value)
     where e.value->>'target_type' = 'product' and (e.value->>'target_id')::bigint = v_product_id
  ) then
    raise exception 'matched_via omitted the direct product target';
  end if;
  if not (v_assignment.price_list_ids @> array[2]::bigint[])
     or not (v_assignment.winning_price_list_ids @> array[2]::bigint[]) then
    raise exception 'Assignment price-list or winning-price-list arrays are incorrect';
  end if;

  select count(*) into v_target_count
    from public.get_target_rules('product', v_product_id) t
   where t.rule_id = v_rule_id;
  if v_target_count <> 1 then raise exception 'get_target_rules omitted the direct target rule'; end if;

  v_error := false;
  begin
    perform * from public.get_target_rules('not-a-target-kind', v_product_id);
  exception when sqlstate 'ERP22' then
    v_error := true;
  end;
  if not v_error then raise exception 'get_target_rules did not reject an invalid target type with ERP22'; end if;

  v_error := false;
  begin
    perform * from public.get_product_rule_assignments(9223372036854775807);
  exception when sqlstate 'ERP22' then
    v_error := true;
  end;
  if not v_error then raise exception 'get_product_rule_assignments did not reject a missing product with ERP22'; end if;

  v_error := false;
  begin
    perform * from public.get_price_alerts_for_product(9223372036854775807, null);
  exception when sqlstate 'ERP22' then
    v_error := true;
  end;
  if not v_error then raise exception 'get_price_alerts_for_product did not reject a missing product with ERP22'; end if;

  perform public.set_pricing_rule_status(v_rule_id, 'disabled');
  perform public.delete_pricing_rule(v_rule_id);

  if not exists (
    select 1 from public.get_product_rule_assignments(v_product_id) a where a.rule_id = 9 and a.is_system
  ) then
    raise exception 'System rule 9 disappeared from product assignments';
  end if;
end
$assignments$;

-- Resolver regression: rules 3/4/9 remain visible through assignments and the
-- diagnostic candidate RPC agrees with resolve_price whenever a rule is the source.
do $resolver_regression$
declare
  v_product_id bigint;
  v_variant_id bigint;
  v_list_id bigint;
  v_winner bigint;
  v_source text;
  v_rule_id bigint;
  v_products integer := 0;
begin
  if not exists (select 1 from public.price_rules where id = 3 and status = 'active')
     or not exists (select 1 from public.price_rules where id = 4 and status = 'active')
     or not exists (select 1 from public.price_rules where id = 9 and is_system) then
    raise exception 'PR11 regression fixtures 3/4/9 are missing or changed';
  end if;

  for v_product_id in
    select distinct p.id
      from public.products p
     where exists (
       select 1 from public.price_rule_targets t
        where t.rule_id in (3,4)
          and (
            (t.target_type = 'product' and t.target_id = p.id)
            or (t.target_type = 'category' and exists (
              select 1 from public.product_categories pc where pc.product_id = p.id and pc.category_id = t.target_id
            ))
            or (t.target_type = 'tag' and exists (
              select 1 from public.product_tags pt where pt.product_id = p.id and pt.tag_id = t.target_id
            ))
            or (t.target_type = 'brand' and t.target_id = p.brand_id)
            or (t.target_type = 'product_type' and t.target_id = p.product_type_id)
          )
     )
     order by p.id
     limit 10
  loop
    v_products := v_products + 1;
    if not exists (
      select 1 from public.get_product_rule_assignments(v_product_id) a
       where a.rule_id = 9 and a.is_system
    ) then
      raise exception 'System rule 9 missing from assignments for product %', v_product_id;
    end if;

    for v_rule_id in
      select distinct t.rule_id
        from public.price_rule_targets t
       where t.rule_id in (3,4)
         and (
           (t.target_type = 'product' and t.target_id = v_product_id)
           or (t.target_type = 'category' and exists (
             select 1 from public.product_categories pc where pc.product_id = v_product_id and pc.category_id = t.target_id
           ))
           or (t.target_type = 'tag' and exists (
             select 1 from public.product_tags pt where pt.product_id = v_product_id and pt.tag_id = t.target_id
           ))
           or (t.target_type = 'brand' and t.target_id = (select p.brand_id from public.products p where p.id = v_product_id))
           or (t.target_type = 'product_type' and t.target_id = (select p.product_type_id from public.products p where p.id = v_product_id))
         )
    loop
      if not exists (
        select 1 from public.get_product_rule_assignments(v_product_id) a where a.rule_id = v_rule_id
      ) then
        raise exception 'Assignment RPC omitted matched regression rule % for product %', v_rule_id, v_product_id;
      end if;
    end loop;

    for v_list_id in
      select id from public.price_lists where is_active and merged_into_id is null order by id
    loop
      select v.id into v_variant_id
        from public.product_variants v
       where v.product_id = v_product_id and v.is_active
       order by v.is_default desc, v.id
       limit 1;
      if v_variant_id is null then continue; end if;

      select a.rule_id into v_winner
        from public.get_product_applicable_rules(v_product_id, v_list_id) a
       where a.is_winning
       limit 1;
      select rp.source into v_source
        from public.resolve_price(v_variant_id, v_list_id, null, now()) rp
       limit 1;

      if v_source like 'RULE:%' then
        v_rule_id := split_part(v_source, ':', 2)::bigint;
        if v_winner is distinct from v_rule_id then
          raise exception 'resolve_price winner mismatch for product %, list %: source %, candidate %',
            v_product_id, v_list_id, v_source, v_winner;
        end if;
      end if;
    end loop;
  end loop;

  if v_products = 0 then
    raise exception 'No product currently matches rules 3 or 4; resolver regression could not run';
  end if;
end
$resolver_regression$;

-- PR11d: old alert RPC remains equivalent for the selected product and every
-- active/unmerged list; the new all-lists form must identify its source list.
do $product_alerts$
declare
  v_product_id bigint;
  v_list_id bigint;
  v_bad boolean;
  v_definition text;
begin
  select p.id into v_product_id
    from public.products p
   where exists (select 1 from public.product_variants v where v.product_id = p.id)
   order by p.id limit 1;
  if v_product_id is null then raise exception 'PR11 test needs a product with at least one variant'; end if;

  for v_list_id in
    select id from public.price_lists where is_active and merged_into_id is null order by id
  loop
    select exists (
      (select variant_id, product_id, sku, alert_type, status, effective_price, currency_id,
              fixed_amount, fixed_currency_id, rule_id, rule_price, difference, cost_base,
              margin_percent, min_margin_percent
         from public.get_price_alerts(v_list_id)
        where product_id = v_product_id
       except all
       select variant_id, product_id, sku, alert_type, status, effective_price, currency_id,
              fixed_amount, fixed_currency_id, rule_id, rule_price, difference, cost_base,
              margin_percent, min_margin_percent
         from public.get_price_alerts_for_product(v_product_id, v_list_id))
      union all
      (select variant_id, product_id, sku, alert_type, status, effective_price, currency_id,
              fixed_amount, fixed_currency_id, rule_id, rule_price, difference, cost_base,
              margin_percent, min_margin_percent
         from public.get_price_alerts_for_product(v_product_id, v_list_id)
       except all
       select variant_id, product_id, sku, alert_type, status, effective_price, currency_id,
              fixed_amount, fixed_currency_id, rule_id, rule_price, difference, cost_base,
              margin_percent, min_margin_percent
         from public.get_price_alerts(v_list_id)
        where product_id = v_product_id)
    ) into v_bad;
    if v_bad then raise exception 'Product alert results differ from the legacy RPC for list %', v_list_id; end if;
  end loop;

  if exists (
    select 1 from public.get_price_alerts_for_product(v_product_id, null) a
     where a.product_id <> v_product_id
  ) then
    raise exception 'All-lists product alert RPC returned another product';
  end if;

  if exists (
    select 1 from public.get_price_alerts_for_product(v_product_id, 2) a
     where a.price_list_id <> 2
  ) then
    raise exception 'Single-list product alert RPC returned another price list';
  end if;

  v_bad := false;
  begin
    perform * from public.get_price_alerts_for_product(v_product_id, 1);
  exception when sqlstate 'ERP22' then
    v_bad := true;
  end;
  if not v_bad then raise exception 'Product alert RPC accepted a merged price list'; end if;

  if not exists (
    select 1
      from public.get_price_alerts_for_product(
        current_setting('pr11.test_alert_product_id')::bigint, 2
      ) a
     where a.cost_base is null and a.margin_percent is null
  ) then
    raise exception 'Product alert RPC did not redact cost/margin for pricing.manage without costs.view';
  end if;

  if not exists (
    select 1
      from public.get_price_alerts(2) a
     where a.product_id = current_setting('pr11.test_alert_product_id')::bigint
       and a.cost_base is null and a.margin_percent is null
  ) then
    raise exception 'Legacy alert RPC did not preserve cost/margin redaction';
  end if;

  v_definition := pg_get_functiondef('erp.price_alerts(bigint,bigint)'::regprocedure);
  if position('v_cost_ok' in v_definition) = 0
     or position('cost_base' in v_definition) = 0
     or position('margin_percent' in v_definition) = 0 then
    raise exception 'Internal alert helper lost the cost/margin permission guard';
  end if;
end
$product_alerts$;

-- RPC execution is limited to authenticated/service roles; internal helpers
-- are not callable directly by the authenticated client.
do $function_acl$
begin
  if has_function_privilege('anon', 'public.get_product_rule_assignments(bigint)', 'EXECUTE')
     or has_function_privilege('anon', 'public.get_target_rules(text,bigint)', 'EXECUTE')
     or has_function_privilege('anon', 'public.get_price_alerts_for_product(bigint,bigint)', 'EXECUTE') then
    raise exception 'A PR11 public RPC is executable by anon';
  end if;
  if has_function_privilege('authenticated', 'erp.product_matching_targets(bigint)', 'EXECUTE')
     or has_function_privilege('authenticated', 'erp.price_alerts(bigint,bigint)', 'EXECUTE') then
    raise exception 'An internal PR11 helper is directly executable by authenticated';
  end if;
  if not has_function_privilege('authenticated', 'public.get_product_rule_assignments(bigint)', 'EXECUTE')
     or not has_function_privilege('authenticated', 'public.get_target_rules(text,bigint)', 'EXECUTE')
     or not has_function_privilege('authenticated', 'public.get_price_alerts_for_product(bigint,bigint)', 'EXECUTE') then
    raise exception 'An authenticated PR11 RPC lost its execute grant';
  end if;
end
$function_acl$;

-- Permission failures stay ERP16; invalid target kinds stay ERP22.
do $permission_errors$
declare
  v_error boolean;
  v_actor text := current_setting('request.jwt.claim.sub', true);
  v_product_id bigint;
begin
  select id into v_product_id from public.products order by id limit 1;

  perform set_config('request.jwt.claim.sub', '00000000-0000-0000-0000-000000000001', true);
  v_error := false;
  begin
    perform * from public.get_product_rule_assignments(v_product_id);
  exception when sqlstate 'ERP16' then
    v_error := true;
  end;
  if not v_error then raise exception 'get_product_rule_assignments did not enforce ERP16'; end if;

  v_error := false;
  begin
    perform * from public.get_target_rules('unknown', v_product_id);
  exception when sqlstate 'ERP16' then
    v_error := true;
  end;
  if not v_error then raise exception 'get_target_rules did not check permission before returning data'; end if;

  v_error := false;
  begin
    perform * from public.get_price_alerts_for_product(v_product_id, null);
  exception when sqlstate 'ERP16' then
    v_error := true;
  end;
  if not v_error then raise exception 'get_price_alerts_for_product did not enforce ERP16'; end if;

  perform set_config('request.jwt.claim.sub', v_actor, true);
end
$permission_errors$;

rollback;

-- Runtime cost/margin redaction requires a non-super-admin authenticated principal
-- with pricing.manage but without costs.view. The current project has only a SUPER_ADMIN
-- user, so the suite verifies the deployed helper's permission-guard source above;
-- the redacted branch must be exercised when such a least-privilege test principal exists.
